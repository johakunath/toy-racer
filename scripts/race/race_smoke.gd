class_name RaceSmoke extends Node
## The headless checks and dev helpers of the race scene ("-- --smoke ...", tools/check.ps1).
## A child of the race, only there in a test run: it watches the race, prints the SMOKE lines
## and quits with the result. Nothing in a normal game depends on it.
##
##   --seconds=N        stop after N seconds (default 240)
##   --shot=<png> --shot_at=<s|finish|hidden>   save a picture and quit
##   --pause_shot=<png> a picture of the pause menu
##   --boost_at=S --item_at=S --rescue_at=S     things that happen to the first player
##   --podium_at=S      straight to the podium, to look at it (--shot_at=finish --shot_wait=S after that)
##   --trace=T          ten lines a second about the first player, for 6 s from second T
##   --perf=1           frame rate report (run with a window and --disable-vsync)

const MIN_AIR := 0.8             ## seconds in the air off a jump ramp, at least
## "--shot_at=hidden": the track's meshes get ray-only colliders on a layer nothing else uses.
const SIGHT_LAYER := 1 << 19

var race: Race

var _time := 0.0
var _shot_wait := 0.0
var _perf_frames: Array[float] = []
var _sight_ready := false
## Level check: a kart on the ground must sit on the bit of road its progress says, also where
## the road crosses itself (a full search of the line, with height, must agree).
const LEVEL_EVERY := 6            ## physics ticks between two level checks
const LEVEL_GAP := 12             ## samples the full search may differ from the progress (6 m)
const LEVEL_HEIGHT := 1.6         ## metres between the kart and its line point, at most
var _level_checks := 0
var _level_faults := 0
var _podium_time := 0.0
var _podium_ok := false
const PODIUM_SECONDS := 9.0      ## by then everybody must stand on it and the buttons be awake

func _init(p_race: Race) -> void:
	race = p_race
	name = "RaceSmoke"

## The players of a test run, from the command line (the race scene started directly).
##   --players=1|2  --control=kid|full|mixed  --input=none|left|right|random|gas|skilled|keyboard
static func setup_players() -> void:
	var args := Game.smoke_args
	var count := int(args.get("players", "2"))
	Game.mode = {"free": Game.Mode.FREE_DRIVE, "trial": Game.Mode.TIME_TRIAL, "explore": Game.Mode.EXPLORE, "hide": Game.Mode.EXPLORE, "tag": Game.Mode.EXPLORE, "rescue": Game.Mode.RESCUE, "dispatch": Game.Mode.RESCUE, "draw": Game.Mode.DRAW}.get(args.get("mode", "race"), Game.Mode.RACE)
	Game.control_room = args.get("mode", "race") == "dispatch"
	Game.play = {"hide": Game.Play.HIDE, "tag": Game.Play.TAG}.get(args.get("mode", "race"), Game.Play.SEARCH)
	if args.has("drawing"):  # "--drawing=0..3": a race on a painted track (Drawing.sample)
		Game.track = DrawnTrack.def_for(Drawing.sample(int(args["drawing"])))
	if Game.mode in [Game.Mode.EXPLORE, Game.Mode.RESCUE, Game.Mode.DRAW]:
		return  # the explore scene reads the rest of the command line itself
	Game.speed_class = clampi(int(args.get("speed", "0")), 0, 2) as Game.SpeedClass
	Game.ai_count = clampi(int(args.get("ai", "3")), 0, Game.MAX_AI)
	Game.team_race = args.get("team", "0") == "1"
	# --cup=1 (the first cup) or --cup=<id in Cups> plays all its races one after another
	# (--cup_round=N starts at race N, from 0).
	if args.get("cup", "0") != "0" and not Game.cup:
		Game.cup = true
		Game.cup_id = Cups.of(args["cup"])["id"]
		Game.pick_cup_surprise()
		Game.cup_round = clampi(int(args.get("cup_round", "0")), 0, Game.cup_tracks().size() - 1)
		Game.track = Game.cup_tracks()[Game.cup_round]
	var control: String = args.get("control", "kid")
	for i in count:
		var is_full := control == "full" or (control == "mixed" and i == 1)
		# Full-mode test players are driven by the AI; kid test players by a fake child.
		var source: InputSource
		# "skilled" stands in for a kid who steers well and holds the gas: the AI line driver
		# at the controls, still going through the kid assist.
		if args.get("input", "none") == "keyboard":
			source = KeyboardSource.new(i)  # untouched keys: for pictures of the key hints
		elif is_full or args.get("input", "none") == "skilled":
			source = AiSource.new()
			source.id = "bot%d" % i
			source.label = "Test %d" % (i + 1)
			(source as AiSource).skill = 1.0
		else:
			source = TestSource.new(args.get("input", "none"), i)
		var driver_index := int(args.get("driver", str(i * 2))) + i * 2 if args.has("driver") else i * 2
		var kart_index := int(args.get("kart", "0")) + i if args.has("kart") else i  # --kart=N (menu order)
		Game.players.append(Game.make_player(source, Game.ControlMode.FULL if is_full else Game.ControlMode.KID, i, driver_index, kart_index))

const WAKE := 0.5               ## seconds before a picture in which the views are drawn (doze)

## The players' views are only drawn shortly before a picture is taken: without a graphics card
## (cloud sessions) every frame costs seconds.
static func doze(root: Node, awake: bool) -> void:
	for node in root.find_children("*", "SubViewport", true, false):
		var view := node as SubViewport
		if view.get_camera_3d() is ChaseCamera:
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if awake else SubViewport.UPDATE_DISABLED

## Frame rate report for "--perf" (also used by Entdecken).
static func print_perf(frames: Array[float], window_size: Vector2i, players: int) -> void:
	if frames.is_empty():
		return
	frames.sort()
	var total := 0.0
	for f in frames:
		total += f
	var worst := frames[int(frames.size() * 0.99)]
	print("PERF %s  %dx%d  players=%d  quality_step=%d  avg=%.0f fps  1%%-low=%.0f fps  frames=%d" % [
		RenderingServer.get_video_adapter_name(), window_size.x, window_size.y, players, SmoothPlay.step,
		frames.size() / total, 1.0 / worst, frames.size()])

func _process(delta: float) -> void:
	if Game.smoke_args.has("perf") and race.state == Race.State.RACING:
		_perf_frames.append(delta)

## Runs after the race's own tick (a child node comes after its parent).
func _physics_process(delta: float) -> void:
	var args := Game.smoke_args
	var humans := race.humans
	_time += delta
	var limit := float(args.get("seconds", "240"))
	if _passes(args, "boost_at", delta):
		humans[0].kart.boost(1.6, 0.4)  # for screenshots
	if _passes(args, "item_at", delta):
		humans[0].kart.receive_item(Items.TRIPLE_TURBO)  # HUD screenshots
	if _passes(args, "rescue_at", delta):
		race.reset_racer(humans[0])  # helicopter screenshots
	if args.has("item") and _time - delta <= 0.0:
		# "--item=giant": every star gives this item, to test it and to take pictures.
		var number := Items.ICONS.values().find("item_" + String(args["item"]))
		if number < 0:
			push_error("--item=%s: there is no such item" % args["item"])
		var wanted: int = Items.ALL[maxi(number, 0)]
		for racer in race.racers:
			racer.kart.item_picker = func() -> int: return wanted
			racer.kart.receive_item(wanted)
	if _passes(args, "podium_at", delta):
		race.finish_now()
	if args.has("pause_shot") and _time > 5.0 and not race.pause_menu.visible:
		race.pause_menu.open()
		await get_tree().create_timer(0.6, true).timeout
		get_viewport().get_texture().get_image().save_png(args["pause_shot"])
		Game.quit_clean(0)
		return
	var shot_now := false
	if args.has("shot"):
		if args.get("shot_at", "8") == "finish":
			doze(race, race.state == Race.State.FINISHED and race.podium == null)  # the podium has its own camera
			_shot_wait = _shot_wait + delta if race.state == Race.State.FINISHED else 0.0
			shot_now = _shot_wait > float(args.get("shot_wait", "4.0"))
			for stage in race.find_children("*", "RescueStage", true, false):
				(stage.get("_viewport") as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if _shot_wait > float(args.get("shot_wait", "4.0")) - WAKE else SubViewport.UPDATE_DISABLED
		elif args.get("shot_at", "8") == "hidden":
			# The first moment a player's kart is hidden from his camera (X-ray pictures).
			_shot_wait = _shot_wait + delta if _time > 4.0 and humans.any(_kart_hidden) else 0.0
			shot_now = _shot_wait > 0.15
		else:
			shot_now = _time >= float(args.get("shot_at", "8"))
			doze(race, _time >= float(args.get("shot_at", "8")) - WAKE)
	if shot_now:
		get_viewport().get_texture().get_image().save_png(args["shot"])
		_stop()
		Game.quit_clean(0)
		return
	if args.has("trace") and Engine.get_physics_frames() % maxi(1, int(Engine.physics_ticks_per_second * 0.1)) == 0:
		# To judge steering smoothness.
		var from := float(args["trace"])
		if _time >= from and _time < from + 6.0:
			var r := humans[0]
			print("TRACE t=%.1f s=%.0f lat=%+.2f head=%+.2f v=%.1f steer=%+.2f y=%.2f ground=%s" % [_time, r.progress.s(), r.progress.lateral, r.progress.heading_error, r.kart.speed(), r.kart.intent.steer, r.kart.sphere.global_position.y, r.kart.colliding])
	if race.state == Race.State.RACING and Engine.get_physics_frames() % LEVEL_EVERY == 0:
		_check_levels()
	var done := race.state == Race.State.FINISHED and not args.has("shot") and _podium_stands(delta)
	if Game.mode == Game.Mode.FREE_DRIVE:
		done = _time >= minf(limit, 25.0)
	if not done and _time < limit:
		return
	_report()

func _passes(args: Dictionary, key: String, delta: float) -> bool:
	return args.has(key) and _time - delta < float(args[key]) and _time >= float(args[key])

func _stop() -> void:
	set_physics_process(false)
	race.set_physics_process(false)

## True once everybody has landed on the podium and the buttons work (or that took too long).
func _podium_stands(delta: float) -> bool:
	_podium_time += delta
	var stage := race.podium
	if stage and stage.guests.size() == race.racers.size():
		var top := stage.guests[0]
		_podium_ok = race.finish_buttons_awake() and stage.guests.all(func(g: Podium.Guest) -> bool:
			return g.landed and g.visual.visible and g.y < 1.5 and g.spot.y <= top.spot.y and not g.racer.kart.is_visible_in_tree() \
				and (g.hops > 0 or not g.racer.is_human or Game.smoke_args.get("input") != "tap"))   # his key, his hop
	return _podium_ok or _podium_time > PODIUM_SECONDS

## Karts side by side push each other; one on a bridge above the other does not. (Moves them: last of all.)
func _bumps_know_height() -> bool:
	if race.racers.size() < 2:
		return true
	var a := race.racers[0].kart
	var b := race.racers[1].kart
	b.sphere.global_position = a.sphere.global_position + Vector3(0.6, 0, 0)
	var beside := SplitScreen.karts_touch(a, b)
	b.sphere.global_position = a.sphere.global_position + Vector3(0.6, 3.0, 0)
	var above := SplitScreen.karts_touch(a, b)
	if beside and not above:
		return true
	print("SMOKE   bumps: beside %s (true), one level above %s (false)" % [beside, above])
	return false

func _report() -> void:
	var ok := true
	var track := race.track
	if Game.smoke_args.has("cost"):
		SceneCost.report(race, race.racers[0].kart.ground_position())
	print("SMOKE track=%s mode=%s%s speed=%s time=%.1fs resets=%d jump_lips=%s" % [Game.track.id, Game.MODE_NAMES[Game.mode], " (Team)" if Game.team_race else "", Game.SPEED_NAMES[Game.speed_class], _time, race.resets, track.jump_lips])
	for racer in race.racers:
		print("SMOKE   %-12s human=%s place=%d laps=%d finished=%s time=%.1f dist=%.0fm wall_hits=%d boosted=%.0f%% tricks=%d bricks=%d wobbles=%d lanes=%d items=%d pads=%d jumps=%d air=%.2fs" % [
			racer.display_name, racer.is_human, racer.place, maxi(racer.progress.lap, 0), racer.finished,
			racer.finish_time, racer.progress.distance(), racer.kart.wall_hits,
			100.0 * racer.kart.boost_time / maxf(racer.finish_time if racer.finished else _time, 0.1),
			racer.kart.tricks, racer.kart.bricks_picked, racer.kart.wobbles, racer.side_lanes,
			racer.kart.items_got, racer.kart.pad_boosts, racer.kart.ramp_jumps, racer.kart.best_air])
		if not racer.is_human and racer.source is AiSource:
			print("SMOKE     mood: %s" % (racer.source as AiSource).mood_report())
		if racer.is_human:
			if Game.mode == Game.Mode.FREE_DRIVE:
				ok = ok and racer.progress.distance() > 60.0
			else:
				ok = ok and racer.finished
	var giants := 0
	var pushes := 0
	var biggest := 1.0
	for racer in race.racers:
		giants += racer.kart.giant.times
		biggest = maxf(biggest, racer.kart.giant.biggest)
		pushes += racer.kart.rainbow_boosts
	print("SMOKE   giants=%d (up to %.1f times) rainbows=%d pushes=%d" % [giants, biggest, race.rainbows_laid, pushes])
	if (Game.smoke_args.get("item") == "giant" and biggest < 1.7) or (Game.smoke_args.get("item") == "rainbow" and pushes < 5):
		print("SMOKE   the item did nothing")
		ok = false
	# The kid mode promise: at Kid speed nobody needs a rescue.
	if Game.speed_class == Game.SpeedClass.KID and race.resets > 0:
		print("SMOKE   a kart needed a reset at Kid speed")
		ok = false
	ok = _track_features() and ok
	print("SMOKE   level checks=%d faults=%d" % [_level_checks, _level_faults])
	ok = ok and _level_faults == 0
	if race.coop:
		ok = race.coop.smoke_report() and ok
	print_perf(_perf_frames, get_window().size, race.humans.size())
	if race.playground:
		print("SMOKE   " + race.playground.summary())
		if Game.smoke_args.get("input", "") == "skilled":
			ok = ok and race.playground.rings_done.values().max() > 0  # a good driver gets rings
	if race.ghost and race.ghost.run:
		var far := race.ghost.run.pose(race.ghost.run.seconds).origin.distance_to(race.track.pos_at(race.track.finish_s if race.track.finish_s > 0.0 else 0.0))
		print("SMOKE   ghost: %.1f s, %d entries, ends %.1f m from the line, gap %.1f s, beaten=%s" % [race.ghost.run.seconds, race.ghost.run.places.size(), far, race.ghost.gap, race.ghost.beaten])
		if far > 12.0 or absf(race.ghost.gap - (race.humans[0].finish_time - race.ghost.run.seconds)) > 0.5:
			print("SMOKE   the ghost does not drive like the player did")
			ok = false
	elif race.ghost and Game.smoke_args.get("ghost", "0") == "1" and ok and race.state == Race.State.FINISHED:
		print("SMOKE   once more, with the ghost of this drive")
		_stop()
		Game.start_race()
		return
	if Game.cup and race.state == Race.State.FINISHED:
		var stars := []
		for racer in race.racers:
			stars.append("%s=%d" % [racer.display_name, int(Game.cup_stars.get(racer.cup_key(), 0))])
		print("SMOKE   cup race %d/%d stars: %s" % [Game.cup_round + 1, Game.cup_tracks().size(), ", ".join(stars)])
		if ok and not Game.is_last_cup_race():
			_stop()
			Game.next_cup_race()
			return
	if race.state == Race.State.FINISHED:
		ok = album_has(["track_" + Game.track.id]) and ok
		print("SMOKE   podium: %s after %.1f s" % ["everybody on it" if _podium_ok else "NOT READY", _podium_time])
		ok = ok and _podium_ok
	ok = _bumps_know_height() and ok
	print("SMOKE RESULT: %s" % ("PASS" if ok else "FAIL"))
	_stop()
	Game.quit_clean(0 if ok else 1)

## Did what was done bring its stickers into the album?
static func album_has(ids: Array) -> bool:
	var ok := true
	for id: String in ids:
		if Game.album_count(id) == 0:
			print("SMOKE   the album has no sticker %s" % id)
			ok = false
	return ok

func _check_levels() -> void:
	var track := race.track
	for racer in race.racers:
		var kart := racer.kart
		if racer.finished or kart.frozen or not kart.colliding or kart.riding():
			continue
		_level_checks += 1
		var at := kart.ground_position()
		var full := track.closest_index(at)
		var gap := absi(full - racer.progress.index) % track.count
		gap = mini(gap, track.count - gap)
		var dy := absf(at.y - track.pos_at(racer.progress.s()).y)
		if gap > LEVEL_GAP or dy > LEVEL_HEIGHT:
			_level_faults += 1
			if _level_faults <= 3:
				print("SMOKE   %s on the wrong level: s=%.1f, full search s=%.1f, %.1f m off its line point" % [
					racer.display_name, racer.progress.s(), track.s_at(full), dy])

## Turbo arrows boost, every kart gets items (also at the back), jumps fly about a second.
func _track_features() -> bool:
	if Game.mode != Game.Mode.RACE:
		return true
	var track := race.track
	var ok := true
	if Atmosphere.weather == Atmosphere.Weather.NIGHT:
		var weather := race.find_child("RaceWeather", true, false) as RaceWeather
		print("SMOKE   %d lanterns light the road" % (weather.lanterns if weather else 0))
		if weather == null or weather.lanterns < 10:
			print("SMOKE   the road is dark at night")
			ok = false
	var pads := 0
	for racer in race.racers:
		pads += racer.kart.pad_boosts
		if track.has_node(Race.STARS_NODE) and racer.kart.items_got == 0:
			print("SMOKE   %s got no item from the stars" % racer.display_name)
			ok = false
		if not track.jump_lips.is_empty() and racer.is_human and (racer.kart.ramp_jumps == 0 or racer.kart.best_air < MIN_AIR):
			print("SMOKE   %s never flew %.1f s off the jump" % [racer.display_name, MIN_AIR])
			ok = false
	for racer in race.racers:
		if not track.loops.is_empty() and racer.is_human:
			print("SMOKE   %s rode the looping %d times" % [racer.display_name, racer.kart.loops_ridden])
			if racer.kart.loops_ridden < racer.laps:
				print("SMOKE   %s missed the looping" % racer.display_name)
				ok = false
	if not track.tubes.is_empty():
		var rides := PackedStringArray()
		for racer in race.racers:
			rides.append("%s %d" % [racer.display_name, racer.kart.tubes_ridden])
		print("SMOKE   tube slide rides: %s" % ", ".join(rides))
	if track.has_node(Race.PADS_NODE) and pads == 0:
		print("SMOKE   nobody got a boost from the turbo arrows")
		ok = false
	return ok

## "--shot_at=hidden": is something of the track between the player's camera and his kart?
## Scenery has no collision, so the first call gives the track's meshes ray-only colliders
## (karts never touch them).
func _kart_hidden(racer: Racer) -> bool:
	var track := race.track
	if not _sight_ready:
		_sight_ready = true
		for node in track.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi.mesh != null and mi.is_visible_in_tree():
				_add_sight_shape(mi, mi.mesh, Transform3D.IDENTITY)
		for node in track.find_children("*", "MultiMeshInstance3D", true, false):
			var mmi := node as MultiMeshInstance3D
			if mmi.multimesh == null or mmi.multimesh.mesh == null or not mmi.is_visible_in_tree():
				continue
			for i in mmi.multimesh.visible_instance_count if mmi.multimesh.visible_instance_count >= 0 else mmi.multimesh.instance_count:
				_add_sight_shape(mmi, mmi.multimesh.mesh, mmi.multimesh.get_instance_transform(i))
		return false
	var camera: ChaseCamera = null
	for screen in race.screens:
		if screen.camera.target == racer.kart:
			camera = screen.camera
	if camera == null:
		return false
	# Another kart right between the camera and his kart.
	var eye := camera.global_position
	var own := racer.kart.container.global_position + Vector3(0, 0.5, 0)
	for other in race.racers:
		if other == racer:
			continue
		var at := other.kart.container.global_position + Vector3(0, 0.5, 0)
		var along := (at - eye).dot((own - eye).normalized())
		if along > 1.0 and along < eye.distance_to(own) - 1.2 and Geometry3D.get_closest_point_to_segment(at, eye, own).distance_to(at) < 0.45:
			return true
	var space := track.get_world_3d().direct_space_state
	for up: float in [0.35, 0.9]:
		var kart_at := racer.kart.container.global_position + Vector3(0, up, 0)
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, kart_at, SIGHT_LAYER)
		if space.intersect_ray(query).is_empty():
			return false
	return true

## Small things (item stars, flowers, grass) do not count as hiding the kart.
func _add_sight_shape(parent: Node3D, mesh: Mesh, local: Transform3D) -> void:
	var size := mesh.get_aabb().get_longest_axis_size() * local.basis.get_scale().x * parent.global_basis.get_scale().x
	if size < 2.5:
		return
	var shape := mesh.create_trimesh_shape()
	if shape == null:
		return
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.collision_layer = SIGHT_LAYER
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	body.transform = local
