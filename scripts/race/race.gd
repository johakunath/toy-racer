class_name Race extends Node
## The race scene. Reads the setup from the Game autoload and builds everything at runtime:
## the track, the karts (humans and AI), one camera + HUD per player (split screen for two),
## the countdown, laps and places, catch-up, soft kart bumps, pause and the finish screen.
## The headless checks live in RaceSmoke, what Entdecken shares in SplitScreen.

enum State { COUNTDOWN, RACING, FINISHED }

const KART_SCENE := preload("res://scenes/kart.tscn")
const COUNTDOWN_SECONDS := 3.0
const AI_SKILLS: Array[float] = [0.95, 0.9, 0.86]
## With a kid in the race, each AI kart aims for its own spot around the slowest human:
## two a little ahead, one behind (metres). They wait when far ahead but only speed up a
## little to hold their spot, so a kid who drives well (gas, good line, stars) can pass them,
## and a kid who does nothing ends up behind.
const AI_KID_GAPS: Array[float] = [12.0, 4.0, -14.0]
const AI_KID_MAX_PACE := 1.0
## Bumping into each other is fun: both karts get a small boost (at most every few seconds).
const BUMP_BOOST_SECONDS := 0.4
const BUMP_BOOST_STRENGTH := 0.12
const BUMP_BOOST_COOLDOWN := 2.5
const TICKLE_RANGE := 45.0       ## metres ahead a tickle bubble looks for a kart
const TICKLE_FLIGHT := 0.55      ## seconds the bubble flies
const BRICK_ROWS := 7            ## rows of bricks per lap
const BRICK_CLEAR := 7.0         ## metres kept free around stars, turbo pads and the start
## Item odds: this many metres behind the leader start to count as "behind", this many more
## count as last place (strong catch-up items).
const ITEM_GAP_FROM := 10.0
const ITEM_GAP_FULL := 50.0
const PODIUM_CLEAR := 18.0       ## metres round the podium (up to the camera) without stars and bricks
const FINISH_WAIT := 30.0        ## a finished kid waits at most this long for a grown-up
## Nodes of a track scene (written by the track builders) that the race looks up by name.
const STARS_NODE := "Stars"
const PADS_NODE := "BoostPads"

var track: Track
var racers: Array[Racer] = []
var humans: Array[Racer] = []
var huds: Array[PlayerHud] = []
var screens: Array[SplitScreen.Screen] = []
var state := State.COUNTDOWN
var race_time := 0.0
var ghost: Ghost                 ## time trial: the best drive so far
var resets := 0                  ## rescues so far (the checks want none at Kid speed)
var pause_menu: PauseMenu
var playground: Playground       ## free drive only
var coop: CoopHelp

var _world: Node3D
var _karts: Node3D
var _overlay: CanvasLayer
var _finish_screen: FinishScreen
var podium: Podium               ## after the race; everybody stands on it
var _stage: RescueStage          ## the podium's camera, one picture for everybody
var _row: HBoxContainer          ## the players' halves
var _countdown := COUNTDOWN_SECONDS + 1.0
var _countdown_shown := 99
var _finish_delay := -1.0
var _finish_cap := -1.0           ## seconds until the finish screen comes although a grown-up still drives
var _album_done := false
var _bricks_banked := false
var _kid_context := false
var _bump_ready_at := {}         ## Kart -> race time when it can get the next bump boost
var _ai_item_wait := {}          ## Racer -> seconds until the AI uses its item
var rainbows_laid := 0           ## for the checks
var _rainbows: Array[RainbowRoad] = []
var _brick_holder: Node3D
var _giant_bumped := {}          ## Kart -> race time until which a giant's bump leaves it alone
var _bubbles: Array[Dictionary] = []  ## tickle bubbles in flight
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	if Game.smoke:
		_rng.seed = Game.smoke_seed  # a test run can be replayed ("--seed=N")
	if Game.players.is_empty():
		_use_default_setup()
	if Game.mode in [Game.Mode.EXPLORE, Game.Mode.RESCUE, Game.Mode.DRAW, Game.Mode.SITE]:
		# "--mode=explore" (checks) or a stale setting: the open living room has its own scene.
		set_physics_process(false)
		set_process(false)
		set_process_unhandled_input(false)  # no pause menu exists in this frame
		Game.start_race.call_deferred()
		return
	_build_world()
	_spawn_racers()
	_place_bricks()
	_world.add_child(Roadside.new(track, racers))  # toy buildings and watching toys at the start
	if Game.weather != Atmosphere.Weather.OWN:
		var all: Array[Kart] = []
		var players := {}
		for racer in racers:
			all.append(racer.kart)
			if racer.is_human:
				players[racer.kart] = racer.color
		_world.add_child(RaceWeather.new(track, all, players))
	_build_views()
	coop = CoopHelp.new(track, humans, huds)  # magic rope and gifts between humans
	add_child(coop)
	_build_overlay()
	if Game.mode == Game.Mode.FREE_DRIVE:
		# Rings, the brick jar and "catch Papa": things to do when nobody races.
		playground = Playground.new()
		playground.name = "Playground"
		playground.setup(track, humans, huds)
		_world.add_child(playground)
	if Game.mode == Game.Mode.TIME_TRIAL and not humans.is_empty():
		ghost = Ghost.new()
		ghost.setup(self)
		_karts.add_child(ghost)
		huds[0].ghost = ghost
	Music.stop(0.6)  # quiet for the countdown; the race tune starts with "Los!"
	if humans.size() > 1:
		SplitScreen.cheaper_shadows(_world)
		var karts: Array[Kart] = []
		for racer in humans:
			karts.append(racer.kart)
		SplitScreen.own_engines(karts)
	_update_places()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	if Game.smoke:
		add_child(RaceSmoke.new(self))  # watches the race, prints the result, quits

# --- Setup ---------------------------------------------------------------------------------

## Used when the race scene is started directly (F6 in the editor, or the headless smoke test).
func _use_default_setup() -> void:
	if Game.smoke:
		RaceSmoke.setup_players()
	else:
		Game.mode = Game.Mode.RACE
		Game.players.append(Game.make_player(KeyboardSource.new(0), Game.ControlMode.FULL, 0, 0, 0))

func _build_world() -> void:
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)
	Atmosphere.weather = Game.weather
	if Game.track.drawing:
		track = DrawnTrack.build(Game.track.drawing)
	else:
		track = (load(Game.track.scene_path) as PackedScene).instantiate() as Track
	_world.add_child(track)
	_karts = Node3D.new()
	_karts.name = "Karts"
	_world.add_child(_karts)

func _spawn_racers() -> void:
	# Player order = screen order: the first player gets the left half. The menu's panel order
	# decides it (W A S D left by default, the swap button changes it).
	var configs: Array[PlayerConfig] = Game.players.duplicate()
	var slot := 0
	for i in configs.size():
		var cfg := configs[i]
		var racer := _make_racer(cfg.kart, cfg.driver, slot, cfg.color())
		racer.is_human = true
		racer.player_index = i
		racer.source = cfg.source
		racer.control_mode = cfg.control_mode as Game.ControlMode
		racer.color = cfg.color()
		racer.display_name = cfg.driver.display_name if cfg.driver else "Spieler %d" % (i + 1)
		racer.assist.kid = cfg.control_mode == Game.ControlMode.KID
		if racer.assist.kid:
			racer.kart.max_spark_tier = 2
			racer.kart.free_start_boost = true
			racer.kart.auto_trick = true
		SplitScreen.wire_rumble(racer.kart, racer.source, racer.assist.kid,
			func() -> bool: return state != State.FINISHED and not racer.finished)
		if cfg.source is AiSource:
			_wire_ai(cfg.source as AiSource, racer, 0.93)
		SplitScreen.dress_kart(racer.kart, racer.player_index, racer.color)
		cfg.source.swallow_held()
		humans.append(racer)
		_kid_context = _kid_context or racer.assist.kid
		slot += 1

	var ai_count := Game.ai_count if Game.mode == Game.Mode.RACE else 0
	if Game.mode == Game.Mode.RACE and Game.team_race:
		ai_count = maxi(ai_count, 1)  # "us against the toys" needs toys
	var ai_drivers := _ai_driver_pool(configs)
	var ai_karts := Game.karts.filter(func(k: KartDef) -> bool: return k.ai_can_use)
	if ai_karts.is_empty():
		ai_karts = Game.karts.duplicate()
	ai_karts.shuffle()
	if Game.cup:
		# The same toys race the whole cup, so their stars add up.
		if Game.cup_ai_drivers.is_empty():
			Game.cup_ai_drivers.assign(ai_drivers)
			Game.cup_ai_karts.assign(ai_karts)
		ai_drivers = Game.cup_ai_drivers
		ai_karts = Game.cup_ai_karts
	var skills := AI_SKILLS.duplicate()
	skills.shuffle()
	# AI karts are painted in the colours the players did not take.
	var ai_paints: Array[Color] = Game.PLAYER_COLORS.filter(
		func(c: Color) -> bool: return not configs.any(func(cfg: PlayerConfig) -> bool: return cfg.color() == c))
	for i in ai_count:
		var driver: DriverDef = ai_drivers[i % ai_drivers.size()] if not ai_drivers.is_empty() else null
		var kart_def: KartDef = ai_karts[i % ai_karts.size()] if not ai_karts.is_empty() else null
		var favourite := Game.favourite_kart(driver)
		if favourite:
			kart_def = favourite  # the Sanitäter drives his Krankenwagen
		var racer := _make_racer(kart_def, driver, slot, ai_paints[i % ai_paints.size()] if not ai_paints.is_empty() else Color.WHITE)
		var ai := AiSource.new()
		_wire_ai(ai, racer, 1.0 if _kid_context else skills[i % skills.size()])
		racer.ai_number = i
		racer.source = ai
		racer.assist.is_ai = true
		racer.kart.auto_trick = true
		racer.kart.brick_bonus = not _kid_context
		racer.color = Color(0.75, 0.78, 0.85)
		racer.display_name = driver.display_name if driver else "Computer %d" % (i + 1)
		racer.kart.engine_db_offset = -9.0
		racer.kart.use_doppler()
		slot += 1
	_wire_personalities()

func _make_racer(kart_def: KartDef, driver: DriverDef, slot: int, paint: Color) -> Racer:
	var racer := Racer.new()
	racer.laps = Game.race_laps()
	racer.stages = Track.STAGES if track.finish_s > 0.0 else 0
	racer.paint = paint
	var kart := KART_SCENE.instantiate() as Kart
	_karts.add_child(kart)
	kart.setup(kart_def, driver, paint)
	kart.class_factor = Game.SPEED_FACTOR[Game.speed_class]
	kart.place(track.grid_transform(slot))
	racer.kart = kart
	racer.driver = driver
	racer.kart_def = kart_def
	racer.progress = TrackProgress.new(track)
	racer.progress.snap_to(kart.ground_position())
	racer.progress.lap = -1
	racers.append(racer)
	kart.item_picker = _pick_item.bind(racer)
	kart.tickle_thrown.connect(_throw_tickle.bind(racer))
	kart.rainbow_started.connect(_lay_rainbow.bind(racer))
	return racer

# --- Items -------------------------------------------------------------------------------

## The item a racer gets from a star: kids always get good ones, a grown-up ahead of a kid gets
## small ones, everyone else by place (the further back, the better).
func _pick_item(racer: Racer) -> int:
	var ahead_of_kid := false
	if not racer.assist.kid:
		for other in humans:
			if other.assist.kid and other.progress.distance() < racer.progress.distance():
				ahead_of_kid = true
	var behind := float(racer.place - 1) / maxf(racers.size() - 1, 1.0)
	# Far behind the leader counts like last place, even when the others are close by.
	var lead := -INF
	for other in racers:
		if not other.finished:
			lead = maxf(lead, other.progress.distance())
	behind = maxf(behind, clampf((lead - racer.progress.distance() - ITEM_GAP_FROM) / ITEM_GAP_FULL, 0.0, 1.0))
	var item := Items.pick(_rng, racer.assist.kid, ahead_of_kid, behind)
	# No item that does nothing: a tickle needs somebody it may hit, a bubble somebody who
	# could tickle. Alone on the track (time trial, free drive) every star is a turbo, so a
	# best time never depends on luck.
	var can_tickle := false
	for other in racers:
		if other != racer and not other.assist.kid and not _same_team(racer, other):
			can_tickle = true
	if (item == Items.TICKLE and not can_tickle) or (item in [Items.BUBBLE, Items.RAINBOW] and racers.size() < 2) \
			or Game.mode == Game.Mode.TIME_TRIAL:
		item = Items.TURBO
	return item

## Teammates in a team race (humans with humans).
func _same_team(a: Racer, b: Racer) -> bool:
	return Game.team_race and a.is_human and b.is_human

## A tickle bubble flies to the nearest kart ahead; when a player leads, back to the nearest one
## behind (the kid in front tickles his dad). Kid-mode players are never a target.
func _throw_tickle(thrower: Racer) -> void:
	var target: Racer = null
	var best := TICKLE_RANGE
	for other in racers:
		if other == thrower or other.finished or other.assist.kid or _same_team(thrower, other):
			continue
		var gap := other.progress.distance() - thrower.progress.distance()
		if gap > 0.5 and gap < best:
			best = gap
			target = other
	if target == null and thrower.is_human:
		best = TICKLE_RANGE
		for other in racers:
			if other == thrower or other.finished or other.assist.kid or _same_team(thrower, other):
				continue
			var gap := thrower.progress.distance() - other.progress.distance()
			if gap >= 0.0 and gap < best:
				best = gap
				target = other
	var bubble := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.35
	mesh.height = 0.7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.56, 0.78, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.4, 0.7)
	mat.emission_energy_multiplier = 1.5
	mat.rim_enabled = true
	mat.rim = 1.0
	mesh.material = mat
	bubble.mesh = mesh
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(bubble)
	var start := thrower.kart.ground_position() + Vector3(0, 1.2, 0)
	bubble.global_position = start
	_bubbles.append({"node": bubble, "from": start, "target": target, "t": 0.0,
		"forward": thrower.kart.forward()})
	UiKit.play(self, "pop", -4.0)

func _fly_bubbles(delta: float) -> void:
	for i in range(_bubbles.size() - 1, -1, -1):
		var b: Dictionary = _bubbles[i]
		b["t"] = float(b["t"]) + delta / TICKLE_FLIGHT
		var t: float = b["t"]
		var node: MeshInstance3D = b["node"]
		var target: Racer = b["target"]
		var to: Vector3
		if target:
			to = target.kart.ground_position() + Vector3(0, 0.8, 0)
		else:
			to = (b["from"] as Vector3) + (b["forward"] as Vector3) * 20.0
		var pos := (b["from"] as Vector3).lerp(to, minf(t, 1.0))
		pos.y += sin(minf(t, 1.0) * PI) * 1.5
		node.global_position = pos
		node.scale = Vector3.ONE * (1.0 + 0.15 * sin(t * 25.0))
		if t >= 1.0:
			if target and not target.finished:
				target.kart.wobble()
			node.queue_free()
			_bubbles.remove_at(i)

func _lay_rainbow(racer: Racer) -> void:
	var rainbow := RainbowRoad.new(racer.kart)
	_world.add_child(rainbow)
	_rainbows.append(rainbow)
	rainbows_laid += 1

## Rainbows push whoever is on them; giants sweep up the bricks beside them.
func _tick_big_items(delta: float) -> void:
	for i in range(_rainbows.size() - 1, -1, -1):
		_rainbows[i].tick(delta)
		if _rainbows[i].done():
			_rainbows[i].queue_free()
			_rainbows.remove_at(i)
	for i in racers.size():
		# Each kart is looked at every fourth tick.
		if (Engine.get_physics_frames() + i) % 4 != 0 or racers[i].finished:
			continue
		var kart := racers[i].kart
		# Racing around a kid the toys drive as fast as he can bear: no rainbow for them.
		if (racers[i].is_human or not _kid_context) and _rainbows.any(func(r: RainbowRoad) -> bool: return r.carries(kart)):
			kart.rainbow_push()
		if kart.giant.on() and _brick_holder:
			for brick: Brick in _brick_holder.get_children():
				if brick.global_position.distance_squared_to(kart.ground_position()) < Giant.REACH * Giant.REACH:
					brick.collect(kart)

# --- Bricks ------------------------------------------------------------------------------

## Rows of toy bricks along the racing line, kept clear of stars, turbo pads and the start.
func _place_bricks() -> void:
	if Game.mode == Game.Mode.TIME_TRIAL:
		return
	var taken: Array[float] = [0.0, track.length]
	for group_name in [STARS_NODE, PADS_NODE]:
		var group := track.get_node_or_null(group_name)
		if group == null:
			continue
		for child in group.get_children():
			taken.append(track.s_at(track.closest_index((child as Node3D).global_position)))
	var holder := Node3D.new()
	_brick_holder = holder
	holder.name = "Bricks"
	_world.add_child(holder)
	var patterns := [[-1.6, 0.0, 1.6], [-1.2, -0.4, 0.4, 1.2], [0.8, 1.6], [-1.6, -0.8]]
	var number := 0
	# A track from A to B is driven once: as many rows as in a whole race on a round one.
	var rows := BRICK_ROWS if track.finish_s <= 0.0 else BRICK_ROWS * 3
	for row in rows:
		var s := (row + 0.5) * track.road_length() / rows
		var clear := true
		for t in taken:
			if absf(s - t) < BRICK_CLEAR:
				clear = false
		if not clear:
			s += BRICK_CLEAR * 1.5
			clear = true
			for t in taken:
				if absf(s - t) < BRICK_CLEAR:
					clear = false
			if not clear:
				continue
		for lateral: float in patterns[row % patterns.size()]:
			var brick := Brick.new()
			brick.name = "Brick%d" % number
			number += 1
			holder.add_child(brick)
			brick.global_transform = track.transform_at(s, lateral)

func _wire_ai(ai: AiSource, racer: Racer, skill: float) -> void:
	# The AI gets the kart and progress, not the racer itself: no reference cycle.
	ai.kart = racer.kart
	ai.progress = racer.progress
	ai.track = track
	ai.skill = skill
	ai.lane = randf_range(-1.5, 1.5)

## AI karts drive with their toy's personality (DriverDef "AI personality"). They watch the
## kids (friendly honks, giving way, cheers) and the others (show-offs after an overtake).
func _wire_personalities() -> void:
	for racer in racers:
		var ai := racer.source as AiSource
		if racer.is_human or ai == null:
			continue
		var kids: Array[TrackProgress] = []
		var rivals: Array[TrackProgress] = []
		for other in racers:
			if other != racer:
				if other.is_human and other.assist.kid:
					kids.append(other.progress)
				else:
					rivals.append(other.progress)
		ai.set_personality(racer.driver, kids, rivals, racer.laps)

## AI karts get 3D drivers the humans did not pick (only our own toys since the Kenney figures went, 1 Dec 2026).
func _ai_driver_pool(configs: Array[PlayerConfig]) -> Array[DriverDef]:
	var taken := {}
	for cfg in configs:
		if cfg.driver:
			taken[cfg.driver.id] = true
	var pool: Array[DriverDef] = []
	for d in Game.drivers:
		if d.type == DriverDef.Type.MODEL and not taken.has(d.id):
			pool.append(d)
	if pool.is_empty():
		pool = Game.drivers.duplicate()
	pool.shuffle()
	return pool

func _build_views() -> void:
	var row := SplitScreen.make_row(self)
	_row = row
	for racer in humans:
		var screen := SplitScreen.add_screen(row, racer.kart, racer.player_index,
			racer.control_mode == Game.ControlMode.KID, humans.size() > 1, track)
		screens.append(screen)
		var hud := PlayerHud.new()
		screen.view.add_child(hud)
		hud.setup(racer, Game.mode, racers.size(), racers)
		huds.append(hud)

func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 10
	add_child(_overlay)
	pause_menu = PauseMenu.new()
	_overlay.add_child(pause_menu)
	_finish_screen = FinishScreen.new()
	_overlay.add_child(_finish_screen)

# --- Main loop -----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.COUNTDOWN:
		_tick_countdown(delta)
	elif state == State.RACING:
		race_time += delta

	var racing := state != State.COUNTDOWN
	for racer in racers:
		racer.tick(track, racing, delta)
		if racer.source is AiSource and racer.kart.has_item:
			# The AI waits a moment like a person would, then uses its item.
			if not _ai_item_wait.has(racer):
				_ai_item_wait[racer] = _rng.randf_range(0.6, 2.5)
			_ai_item_wait[racer] -= delta
			if _ai_item_wait[racer] <= 0.0:
				_ai_item_wait.erase(racer)
				racer.kart.use_item()
		if racer.assist.wants_reset:
			reset_racer(racer)
		if not track.forks.is_empty():
			var in_lane := absf(racer.progress.lateral) > track.half_width + 1.5
			if in_lane and not racer._in_side_lane:
				racer.side_lanes += 1
			racer._in_side_lane = in_lane

	if racing:
		_check_laps()
		_update_places()
		_update_pacing(delta)
		_soft_bumps()
		_tick_big_items(delta)

	if _finish_cap > 0.0 and _finish_delay < 0.0:
		_finish_cap -= delta
		if _finish_cap <= 0.0:
			_finish_delay = 0.5
	if _finish_delay > 0.0:
		_finish_delay -= delta
		if _finish_delay <= 0.0:
			_show_finish_screen()


func _process(delta: float) -> void:
	_fly_bubbles(delta)
	for hud in huds:
		hud.refresh(race_time, delta)

func _tick_countdown(delta: float) -> void:
	_countdown -= delta
	var shown := int(ceil(_countdown))
	if shown != _countdown_shown and shown <= int(COUNTDOWN_SECONDS):
		_countdown_shown = shown
		if shown > 0:
			for hud in huds:
				hud.show_message(str(shown), 0.9)
			UiKit.play(self, "beep_low")
	if _countdown <= 0.0:
		state = State.RACING
		for racer in racers:
			racer.kart.frozen = false
			racer.assist.clear_timers(racer)
		for hud in huds:
			hud.show_message("Los!", 1.0, 230, UiKit.SUN)
		UiKit.play(self, "beep_high")
		Music.play_race(Game.track.id)

func _check_laps() -> void:
	if Game.mode == Game.Mode.FREE_DRIVE:
		# No finish here: the first whole round brings the stickers.
		if not _album_done and humans.any(func(r: Racer) -> bool: return r.progress.laps_done() >= 1):
			StickerPop.show_new(self, _earn_album_stickers())
		return
	for racer in racers:
		if racer.finished:
			continue
		var laps_done := racer.progress.laps_done()
		if laps_done > racer.lap_times.size():
			racer.note_lap(race_time)
			if laps_done >= Game.race_laps():
				_finish_racer(racer)
			elif racer.is_human and laps_done == Game.race_laps() - 1:
				huds[humans.find(racer)].show_message("Letzte Runde!", 1.6, 120, UiKit.SUN)
				Music.hurry()
				UiKit.play(self, "select")

func _finish_racer(racer: Racer) -> void:
	racer.finished = true
	racer.finish_time = race_time
	_update_places()
	if racer.is_human:
		var hud := huds[humans.find(racer)]
		hud.show_message("Ziel!", 0.0, 230, UiKit.SUN)
		UiKit.play(self, "fanfare", -4.0)
		# The kart keeps rolling on autopilot while the other player finishes.
		var auto := AiSource.new()
		_wire_ai(auto, racer, 0.6)
		racer.source = auto
		racer.assist.kid = false
		racer.assist.is_ai = true
		racer.kart.boost_cap = 0.0  # the kid assist set it; nothing else would clear it
		racer.kart.auto_trick = true
		racer.kart.catchup = 0.0
		if racer.kart.visual.driver:
			racer.kart.visual.driver.set_cheering(true)
		var all_done := true
		var kid_driving := false
		for h in humans:
			all_done = all_done and h.finished
			kid_driving = kid_driving or (h.assist.kid and not h.finished)
		if all_done:
			_finish_delay = 2.0
			_finish_cap = -1.0
		elif not kid_driving and _finish_cap < 0.0:
			# Only grown-ups are still out there: the finish screen comes after a while anyway
			# (they keep the place they have). A kid still driving is never cut off.
			_finish_cap = FINISH_WAIT
	else:
		racer.kart.pace = 0.6

func _update_places() -> void:
	var order := racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.finished != b.finished:
			return a.finished
		if a.finished and a.finish_time != b.finish_time:
			return a.finish_time < b.finish_time
		if not a.finished and a.progress.distance() != b.progress.distance():
			return a.progress.distance() > b.progress.distance()
		return racers.find(a) < racers.find(b))  # a dead heat: always the same order
	for i in order.size():
		(order[i] as Racer).place = i + 1

## Keeps the field together: a kid who is behind the other human gets a quiet boost,
## and AI karts wait a little when they are far ahead of the slowest human.
func _update_pacing(delta: float) -> void:
	for racer in humans:
		if racer.finished:
			continue
		var target := 0.0
		# Anyone behind the leading AI gets a little extra top speed to catch up.
		var ai_lead := -INF
		for other in racers:
			if not other.is_human:
				ai_lead = maxf(ai_lead, other.progress.distance())
		if ai_lead > -INF:
			target = clampf((ai_lead - racer.progress.distance() - 8.0) / 40.0, 0.0, 1.0) * 0.12
		if racer.assist.kid and humans.size() > 1 and Game.mode != Game.Mode.FREE_DRIVE:
			for other in humans:
				if other == racer:
					continue
				var gap := 60.0 if other.finished else other.progress.distance() - racer.progress.distance()
				target = maxf(target, clampf((gap - 6.0) / 35.0, 0.0, 1.0) * 0.3)
		racer.kart.catchup = lerpf(racer.kart.catchup, target, delta * 1.5)

	var slowest := INF
	var fastest := -INF
	for racer in humans:
		if not racer.finished:
			slowest = minf(slowest, racer.progress.distance())
			fastest = maxf(fastest, racer.progress.distance())
	for racer in racers:
		if racer.is_human or racer.finished:
			continue
		var pace := 1.0
		if slowest != INF:
			var lead := racer.progress.distance() - slowest
			var behind := fastest - racer.progress.distance()
			if _kid_context:
				var target_gap := AI_KID_GAPS[racer.ai_number % AI_KID_GAPS.size()]
				pace = clampf(1.0 + (target_gap - lead) / 40.0, 0.6, AI_KID_MAX_PACE)
			else:
				# Against grown-ups: a leading AI eases off early, a trailing one pushes a little.
				if lead > 8.0:
					pace = lerpf(1.0, 0.8, clampf((lead - 8.0) / 40.0, 0.0, 1.0))
				elif behind > 30.0:
					pace = lerpf(1.0, 1.06, clampf((behind - 30.0) / 60.0, 0.0, 1.0))
		racer.kart.pace = lerpf(racer.kart.pace, pace, delta * 1.5)
		var ai := racer.source as AiSource
		if ai:
			ai.slow = 1.0 - racer.kart.pace

## Karts push each other apart gently instead of colliding hard.
func _soft_bumps() -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a := racers[i].kart
			var b := racers[j].kart
			var closing := SplitScreen.soft_bump(a, b, racers[i].assist.kid, racers[j].assist.kid)
			if closing >= 0.0 and a.giant.on() != b.giant.on() and not _same_team(racers[i], racers[j]):
				_giant_bump(racers[i] if b.giant.on() else racers[j])
			if closing > 1.5:
				a.bumped.emit(clampf(closing / 10.0, 0.0, 0.6))
				b.bumped.emit(clampf(closing / 10.0, 0.0, 0.6))
				if racers[i].is_human or racers[j].is_human:
					_bump_boost(a)
					_bump_boost(b)

## Bumped by a giant: a short, funny wobble, but never for a kid.
func _giant_bump(small: Racer) -> void:
	if small.assist.kid or small.finished or race_time < float(_giant_bumped.get(small.kart, 0.0)):
		return
	_giant_bumped[small.kart] = race_time + 3.5
	small.kart.wobble()

func _bump_boost(kart: Kart) -> void:
	if race_time < float(_bump_ready_at.get(kart, 0.0)):
		return
	_bump_ready_at[kart] = race_time + BUMP_BOOST_COOLDOWN
	kart.rumble_requested.emit(0.4, 0.3, 0.1)
	if not kart.is_boosting():
		kart.boost(BUMP_BOOST_SECONDS, BUMP_BOOST_STRENGTH)

func reset_racer(racer: Racer) -> void:
	var safe := track.half_width - 1.3
	var lateral := clampf(racer.progress.lateral, -safe, safe)
	if absf(racer.progress.lateral) > track.half_width:
		lateral = 0.0
	racer.kart.place(track.transform_at(racer.progress.s(), lateral))
	# The toy helicopter lowers the kart onto the road and flies off.
	var heli := RescueHeli.new()
	heli.name = "RescueHeli"
	_world.add_child(heli)
	heli.carry(racer.kart)
	racer.assist.clear_timers(racer)
	if racer.kart.visual.driver:
		racer.kart.visual.driver.hop(1.5)
	if racer.is_human:
		UiKit.play(self, "pop")
	resets += 1

# --- Pause and finish ----------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if SplitScreen.is_pause_press(event) and state != State.FINISHED and not pause_menu.visible:
		pause_menu.open()
		get_viewport().set_input_as_handled()

## A player's controller went away (battery, cable): pause so nobody loses the race over it.
func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected or state == State.FINISHED or pause_menu.visible:
		return
	var sources: Array[InputSource] = []
	for racer in humans:
		sources.append(racer.source)
	if SplitScreen.is_players_pad(sources, device):
		pause_menu.open()

func _show_finish_screen() -> void:
	state = State.FINISHED
	Music.stop(0.8)
	for hud in huds:
		hud.hide_message()
		hud.visible = false  # place, laps and the item slot would show through behind the cards
	var record := false
	if Game.mode == Game.Mode.TIME_TRIAL and not humans.is_empty():
		record = Game.family.submit_time(Game.track, Game.speed_class, humans[0].finish_time)
		_finish_screen.ghost_beaten = ghost.finish(humans[0].finish_time)
	var picked := _bank_bricks()
	Game.family.unlock_sticker()  # a present after every race (the finish screen opens it)
	StickerPop.show_new(self, _earn_album_stickers(), FinishScreen.LOCK_SECONDS + 0.6)
	if Game.cup:
		var order: Array[Racer] = racers.duplicate()
		order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.place < b.place)
		Game.award_cup_stars(order)
	_finish_screen.open(racers, humans, record, picked, Game.team_race and Game.mode == Game.Mode.RACE)
	await _finish_screen.covered
	_open_podium()

## Checks and pictures: straight to the podium.
func finish_now() -> void:
	if state != State.FINISHED:
		_show_finish_screen()

func finish_buttons_awake() -> bool:
	return _finish_screen.buttons_awake()

## The karts are put away; their doubles come down on the podium in front of the finish arch.
func _open_podium() -> void:
	set_physics_process(false)
	_karts.visible = false
	_karts.process_mode = Node.PROCESS_MODE_DISABLED  # engines and running items fall silent too
	var weather := _world.get_node_or_null("RaceWeather") as RaceWeather
	if weather:
		weather.put_away_karts()
	podium = Podium.new()
	_world.add_child(podium)
	podium.setup(track, _finish_screen.order, _finish_screen.team_place, _finish_screen.cup_end)
	for thing: Node3D in _loose_things():
		if thing.global_position.distance_to(podium.global_position) < PODIUM_CLEAR:
			thing.hide()  # nobody drives any more, and it would stick out of a step
	_stage = RescueStage.new(_row)
	add_child(_stage)
	var air := Atmosphere.of(track)
	if air:
		_stage.camera.add_child(air.make_camera_weather())
	var far := podium.eye + (podium.eye - podium.aim) * 0.45 + Vector3.UP * 2.0
	_stage.open(far, podium.aim, podium.fov)
	_stage.move(podium.eye, podium.aim, podium.fov, 2.2)
	_finish_screen.show_podium(podium, _stage.camera)

## Stars, pads and bricks on the road.
func _loose_things() -> Array[Node]:
	var things: Array[Node] = []
	for title: String in [STARS_NODE, PADS_NODE]:
		var holder := track.get_node_or_null(title)
		if holder:
			things.append_array(holder.get_children())
	things.append_array(_world.find_children("*", "Brick", true, false))
	return things.filter(func(n: Node) -> bool: return n is Node3D)

## The album: this track, and what the players drove.
func _earn_album_stickers() -> Array[String]:
	var ids: Array[String] = ["track_" + Game.track.id]
	if Game.cup and Game.is_last_cup_race():
		ids.append("cup_" + Game.cup_id)
	for racer in humans:
		ids.append_array(Album.seat_stickers(racer.kart_def, racer.driver))
	_album_done = true
	return Game.family.earn(ids)

## Puts this race's bricks into the family jar, once. Also when the race is left through the
## pause menu, and in free drive, which has no finish screen.
func _bank_bricks() -> int:
	var picked := 0
	for racer in humans:
		picked += racer.kart.bricks_picked
	if picked > 0 and not _bricks_banked:
		Game.family.add_family_bricks(picked)
	_bricks_banked = true
	return picked

func _exit_tree() -> void:
	Atmosphere.weather = Atmosphere.Weather.OWN  # the menu and the open worlds have their own light
	_bank_bricks()
