class_name ExploreSmoke extends Node
## The headless checks and dev helpers of Entdecken ("-- --smoke --mode=explore ...",
## tools/check.ps1). A child of the explore scene, only there in a test run.
##
##   --seconds=N   stop after N seconds (default 90)
##   --finish=1    must find all 8 and reach "Gute Nacht"
##   --shot=<png> --shot_at=<s|found|carry|dim|night>   save a picture and quit
##   --top=1, --look=x,y,z,tx,ty,tz   a fixed camera on the first player's screen, for pictures
##   --found=N     the first N things are found at once (ending pictures); --leave=<id> keeps that one
##   --expect=<id> this lost thing must be found (a way up somewhere: "sock" on the car park roof)
##   --tour=1      through a PictureDoor into every world and back; what was found must stay found
##   --perf=1      frame rate report (run with a window and --disable-vsync)

var explore: Explore

## Drove through a door by chance: what counted in the worlds before.
static var _before := 0.0          ## seconds
static var _before_resets := 0
static var _before_driven := {}    ## player index -> metres
static var _tour_start := ""     ## the world a tour began in
static var _tour_carried := ""
static var _tour_found := {}      ## world id -> how many things were found when they left it
static var _tour_seconds := 0.0
static var _tour_resets := 0

var _night_time := 0.0
var _shot_done := false
var _perf_frames: Array[float] = []
var _carry_wait := 0.0
var _found_wait := 0.0
var _found_seen := 0

func _init(p_explore: Explore) -> void:
	explore = p_explore
	name = "ExploreSmoke"

func _ready() -> void:
	if Game.smoke_args.get("top", "0") == "1":
		_top_view()
	if Game.smoke_args.has("look"):
		_look_view(str(Game.smoke_args["look"]))

## "--top=1": the first player's screen looks straight down on the whole room (windows on the
## left, hall door on the right), for checking the layout.
func _top_view() -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 96.0
	camera.far = 1000.0
	explore.views[0].get_parent().add_child(camera)
	camera.look_at_from_position(Vector3(0, 300, 0), Vector3.ZERO, Vector3(1, 0, 0))
	camera.current = true

## "--look=x,y,z,tx,ty,tz": the first player's screen looks from one point at another
## (pictures of a corner of the room).
func _look_view(spec: String) -> void:
	var v := spec.split_floats(",")
	if v.size() < 6:
		return
	var camera := Camera3D.new()
	camera.fov = 70.0
	camera.far = 1000.0
	explore.views[0].get_parent().add_child(camera)
	camera.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3.UP)
	camera.current = true

func _process(delta: float) -> void:
	if Game.smoke_args.has("perf") and explore.state == Explore.State.PLAYING:
		_perf_frames.append(delta)

## Runs after the scene's own tick (a child node comes after its parent).
func _physics_process(delta: float) -> void:
	var args := Game.smoke_args
	var time := explore.play_time
	if explore._leaving:
		_leave()
		return
	if args.has("start_at") and PictureDoor.trips == 0 and time >= 0.2 and (time - delta < 0.2 or args.has("stay")):
		# "--start_at=x,z,yaw[,y]": the first kart starts there (pictures, the paint shop test),
		# and with "--stay=1" it is held there.
		var v := str(args["start_at"]).split_floats(",")
		var kart := explore.explorers[0].kart
		kart.place(Transform3D(Basis(Vector3.UP, v[2] if v.size() > 2 else 0.0), Vector3(v[0], v[3] if v.size() > 3 else 0.0, v[1])))
		kart.frozen = args.has("stay")
	if args.has("found") and PictureDoor.trips == 0 and time - delta < 0.5 and time >= 0.5:
		var n := clampi(int(args["found"]), 0, explore.things.size())
		for k in n:
			var thing := explore.things[k]
			if not thing.found and thing.carrier == null and thing.id != str(args.get("leave", "")):
				_find_now(thing)
	if args.has("tour"):
		_tour(delta)
		return
	if explore.state == Explore.State.NIGHT:
		_night_time += delta
	if args.has("shot") and not _shot_done:
		var at: String = args.get("shot_at", "8")
		var now := false
		if at == "night":
			now = _night_time > 2.6
		elif at == "dim":
			now = explore.state != Explore.State.PLAYING and explore.end_time > Explore.PARK_AT + 1.2
		elif at == "carry":
			_carry_wait = _carry_wait + delta if explore.explorers.any(func(e: Explorer) -> bool: return e.carrying != null) else 0.0
			now = _carry_wait > 1.2
		elif at == "found":
			now = _found_shot_wait(delta)
		else:
			now = time >= float(at)
			RaceSmoke.doze(explore, time >= float(at) - RaceSmoke.WAKE)
		if now:
			_shot_done = true
			get_viewport().get_texture().get_image().save_png(args["shot"])
			_stop()
			Game.quit_clean(0)
			return
	var limit := float(args.get("seconds", "90"))
	var done := explore.state == Explore.State.NIGHT and _night_time > 1.0 and not args.has("shot")
	if not done and _before + time < limit:
		return
	_report()

## Off into another world: this node goes, the next one counts on.
func _leave() -> void:
	set_physics_process(false)
	if Game.smoke_args.has("tour"):
		return
	print("SMOKE   through the door at %.1fs, %d found in %s" % [_before + explore.play_time, explore.found, Game.world.id])
	_before += explore.play_time
	_before_resets += explore.resets
	for e in explore.explorers:
		_before_driven[e.player_index] = float(_before_driven.get(e.player_index, 0.0)) + e.distance

func _find_now(thing: LostThing) -> void:
	var friend: ToyFriend = explore.friends.get(thing.for_friend)
	if friend:
		# A friend's thing goes to the friend, as if it had been carried there.
		thing.fly_to(friend.hand_spot())
		friend.be_happy()
	else:
		thing.celebrate()
	explore.mark_found(thing, explore.explorers[0])

## "--tour=1": from door to door until they are back where they began. In every world two things
## are found: one that lies about and one for a friend.
func _tour(delta: float) -> void:
	var here := Game.world.id
	if explore._leaving or not explore.map.is_ready():
		return
	if explore.aim == null:
		if _tour_start == "":
			_tour_start = here
		print("SMOKE   door %d: in %s with %d found" % [PictureDoor.trips, here, explore.found])
		var kept := 0
		if PictureDoor.trips > 0 and here == _tour_start and _tour_carried != "":
			# The last player had a friend's thing on his kart when they left here.
			for thing in explore.things:
				if thing.id == _tour_carried:
					kept = 1 if thing.found else 0
					if not thing.found and explore.explorers.back().carrying != thing:
						_end_tour("%s fell off the kart in the door" % thing.id)
						return
		if explore.found != int(_tour_found.get(here, 0)) + kept:
			_end_tour("%d things should be in the box" % (int(_tour_found.get(here, 0)) + kept))
			return
		if PictureDoor.trips > 0 and here == _tour_start:
			_end_tour("" if _tour_found.size() == 4 and _tour_resets == 0 else "%d worlds, %d helicopter rescues" % [_tour_found.size(), _tour_resets])
			return
		for wanted: bool in [true, false]:
			for thing in explore.things:
				if not thing.found and (thing.for_friend != "") == wanted:
					_find_now(thing)
					break
		_tour_found[here] = explore.found
		if here == _tour_start:
			for thing in explore.things:
				if not thing.found and thing.for_friend != "" and _tour_carried == "":
					_tour_carried = thing.id
					explore._pick_up(explore.explorers.back(), thing)
		for door in explore.doors:
			if explore.aim == null or not _tour_found.has(door.target.id) or (_tour_found.size() > 3 and door.target.id == _tour_start):
				explore.aim = door
		for e in explore.explorers:
			e.assist.insist = 1.0
	_tour_seconds += delta
	if explore.play_time > 100.0:
		_end_tour("nobody got through the door to %s" % explore.aim.target.id)
	_tour_resets += explore.resets
	explore.resets = 0

func _end_tour(problem: String) -> void:
	print("SMOKE mode=Entdecken tour: %d doors in %.0f s%s" % [PictureDoor.trips, _tour_seconds, "" if problem == "" else ": " + problem])
	print("SMOKE RESULT: ", "PASS" if problem == "" else "FAIL")
	_stop()
	Game.quit_clean(0 if problem == "" else 1)

func _stop() -> void:
	set_physics_process(false)
	explore.set_physics_process(false)

func _report() -> void:
	var ok := true
	if Game.smoke_args.has("cost"):
		SceneCost.report(explore, explore.explorers[0].kart.ground_position())
	var map := explore.map
	print("SMOKE mode=Entdecken speed=%s time=%.1fs found=%d/%d resets=%d state=%s map_free=%d" % [
		Game.SPEED_NAMES[Game.speed_class], _before + explore.play_time, explore.found, explore.things.size(), explore.resets,
		Explore.State.keys()[explore.state], map.free_count()])
	for id: String in explore.friends:
		print("SMOKE   friend %s radius=%.1fm" % [id, (explore.friends[id] as ToyFriend).radius()])
	for e in explore.explorers:
		print("SMOKE   %-12s kid=%s dist=%.0fm found=%d backups=%d escapes=%d wall_hits=%d boosts=%d" % [
			e.display_name, e.assist.kid, e.distance, e.found, e.assist.backups, e.assist.escapes, e.kart.wall_hits, e.kart.pad_boosts])
		ok = ok and e.distance + float(_before_driven.get(e.player_index, 0.0)) > 40.0
		print("SMOKE     paint=%s at=%s" % [e.kart.visual.paint_color.to_html(false), str(e.kart.ground_position().snappedf(0.1))])
		if e.player_index < explore.views.size():
			print("SMOKE     camera at=%s" % str(explore.views[e.player_index].global_position.snappedf(0.1)))
	if Game.speed_class == Game.SpeedClass.KID and explore.resets + _before_resets > 0:
		print("SMOKE   a kart needed the helicopter at Kid speed")
		ok = false
	if Game.smoke_args.get("finish", "0") == "1" and explore.state != Explore.State.NIGHT:
		print("SMOKE   not everything was found")
		ok = false
	var expect := str(Game.smoke_args.get("expect", ""))
	if expect != "":
		var got := false
		for thing in explore.things:
			got = got or (thing.id == expect and thing.found)
		if not got:
			print("SMOKE   %s was not found" % expect)
			ok = false
	# Every lost thing, and how far it is on the floor map from the first start (-1: no way there).
	var start := explore.world.get_node_or_null("Spots/Start0") as Node3D
	for thing in explore.things:
		var field := map.field_to(thing.global_position) if map.is_ready() else PackedInt32Array()
		var steps := map.steps(field, start.global_position) if start and not field.is_empty() else -1
		print("SMOKE   thing %-7s found=%s carried=%s steps_from_start=%s" % [thing.id, thing.found, thing.carrier != null,
			str(steps) if steps < 100000 else "no way"])
	ok = OpenWeather.lit(explore) and ok
	if map.free_count() < 1000:
		print("SMOKE   the floor map is too small")
		ok = false
	ok = RaceSmoke.album_has(explore.things.filter(func(t: LostThing) -> bool: return t.found).map(func(t: LostThing) -> String: return "find_" + t.id)) and ok
	if explore.state == Explore.State.NIGHT:
		ok = RaceSmoke.album_has(["world_" + Game.world.id]) and ok
	var floor_play := explore.find_child("FloorPlay", true, false) as FloorPlay
	if floor_play:
		ok = floor_play.domino_drill() and ok
	RaceSmoke.print_perf(_perf_frames, get_window().size, explore.explorers.size())
	print("SMOKE RESULT: %s" % ("PASS" if ok else "FAIL"))
	_stop()
	Game.quit_clean(0 if ok else 1)

## "--shot_at=found": a moment after the first find (the celebration).
func _found_shot_wait(delta: float) -> bool:
	if explore.found > _found_seen:
		_found_seen = explore.found
		_found_wait = 0.0
	if _found_seen > 0:
		_found_wait += delta
	return _found_seen > 0 and _found_wait > 0.45
