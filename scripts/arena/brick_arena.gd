class_name BrickArena extends Explore
## The "Sandkasten": toy bricks pop out of the sand of a big round sandbox, and everybody collects
## them into one jar together. After 90 seconds the family's bricks build a figure: the more bricks,
## the bigger it is, and there is always one. Nobody can lose, nobody is compared.
##
## It is picked like a world of Entdecken (data/worlds/sandkasten.tres, `mode_scene`) and shares its
## karts, split screen, floor map and steering help (Explore). Two toys drive along and help.
## The sandbox is built by tools/build_sandbox.gd. The headless checks live in ArenaSmoke.

enum Round { PLAY, LAST, BUILD, PARTY }

const SECONDS := 90.0
const RAIN_SECONDS := 15.0       ## at the end bricks also fall from the sky
const HELPERS: Array[String] = ["paper_traktor", "paper_bauarbeiterin", "paper_jumbo", "paper_elch"]
const HELPER_COUNT := 2
const HELPER_SPEED := 0.58       ## of the players' speed: they help, he collects
const HELPER_COLORS: Array[Color] = [Color("ff9f1c"), Color("9b6bff")]
const REACH_KID := 2.9           ## metres (flat) from the kart to a brick
const REACH := 2.3
const REACH_HELPER := 1.9
const HUNGRY_AFTER := 2.5        ## seconds without a brick: then they come closer to a kid ...
const HUNGRY_REACH := 4.0        ## ... and he reaches up to this much farther
const PULL := 0.3                ## steering toward the next brick with the stick at rest
const POP_EVERY := 1.15          ## seconds between two groups of bricks
const RAIN_EVERY := 0.16
const LYING := 26                ## bricks in the sand for one player ...
const LYING_MORE := 14           ## ... and more for the second
const LYING_RAIN := 34           ## more while it rains
const GOLD_EVERY := 6            ## every so many groups one golden brick (counts 5)
const MOLE_TIMES: Array[float] = [9.0, 30.0, 51.0, 70.0]
const GOALS: Array[int] = [50, 120, 210]        ## bricks for the three figures with one player
const GOALS_TWO: Array[int] = [90, 190, 330]
const FIGURE_AT := Vector3(0, 0, 15.0)

var phase := Round.PLAY
var clock := SECONDS
var helpers: Array[Explorer] = []
var bricks: Array[ArenaBrick] = []
var collected := 0               ## in the jar or on the way there
var landed := 0
var by_player := {}              ## player index -> bricks (only for the checks, never shown)
var level := 0
var figure: BrickFigure
var jar := BrickJar.new()
var mole := ArenaMole.new()

var _hud: ArenaHud
var _end: ArenaEnd
var _stage: RescueStage
var _holder := Node3D.new()
var _kinds: Array[String] = []
var _rng := RandomNumberGenerator.new()
var _spots: Array[Vector3] = []
var _pop_wait := 0.0
var _rain_wait := 0.0
var _groups := 0
var _moles := 0
var _turn := 0
var _guides := {}                ## Explorer -> [seconds until the next look, direction]
var _phase_time := 0.0
var _hunger := {}                ## Explorer -> seconds since his last brick

func _ready() -> void:
	super()
	_stage = RescueStage.new(get_node("Screens") as Control)
	add_child(_stage)
	# The big picture lies over the halves, but under the clock and the buttons.
	move_child(_stage, get_node("Screens").get_index() + 1)

func _add_smoke() -> void:
	add_child(ArenaSmoke.new(self))

func goals() -> Array[int]:
	return GOALS if explorers.size() < 2 else GOALS_TWO

func everyone() -> Array[Explorer]:
	var out := explorers.duplicate()
	out.append_array(helpers)
	return out

# --- Setup ---------------------------------------------------------------------------------

## No lost things here: the jar, the mole and room for bricks.
func _spawn_things() -> void:
	_rng.seed = Game.smoke_seed if Game.smoke else int(Time.get_unix_time_from_system())
	_holder.name = "Bricks"
	world.add_child(_holder)
	world.add_child(jar)
	world.add_child(mole)
	mole.threw.connect(_mole_brick)
	for lvl in 3:
		var kinds: Array = BrickFigure.KINDS[lvl]
		_kinds.append(kinds[_rng.randi() % kinds.size()])
	if Game.smoke_args.has("figure"):  # "--figure=dino": pictures of one figure
		_kinds.fill(str(Game.smoke_args["figure"]))

func _spawn_explorers() -> void:
	super()
	var taken: Array[String] = []
	for e in explorers:
		e.assist.pull_hand = PULL
		by_player[e.player_index] = 0
	for cfg in Game.players:
		if cfg.driver:
			taken.append(cfg.driver.id)
	for id in HELPERS:
		if helpers.size() >= HELPER_COUNT:
			break
		if taken.has(id):
			continue
		for driver in Game.drivers:
			if driver.id == id:
				_add_helper(driver)

func _add_helper(driver: DriverDef) -> void:
	var n := helpers.size()
	var e := Explorer.new()
	e.source = ExploreBot.new(10 + n)
	e.control_mode = Game.ControlMode.FULL
	e.player_index = 10 + n
	e.color = HELPER_COLORS[n]
	e.display_name = driver.display_name
	var marker := world.get_node_or_null("Spots/Helper%d" % n) as Marker3D
	var kart := KART_SCENE.instantiate() as Kart
	_karts.add_child(kart)
	kart.setup(Game.karts[(n + 1) % Game.karts.size()], driver, e.color)
	kart.class_factor = Game.SPEED_FACTOR[Game.speed_class] * HELPER_SPEED
	kart.brick_bonus = false
	kart.stand_in(world)
	kart.place(marker.global_transform if marker else Transform3D(Basis.IDENTITY, Vector3(n * 8.0 - 4.0, 0.5, -26.0)))
	kart.frozen = false
	e.kart = kart
	e.assist.map = map
	(e.source as ExploreBot).kart = kart
	helpers.append(e)

func _build_overlay() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	_hud = ArenaHud.new(goals())
	overlay.add_child(_hud)
	_end = ArenaEnd.new()
	overlay.add_child(_end)
	_pause = PauseMenu.new()
	overlay.add_child(_pause)
	if Surf.unseen():
		return
	for lvl in 3:
		var photo := FigurePicture.new(_kinds[lvl])
		add_child(photo)
		_hud.set_picture(lvl, photo.get_texture())

# --- Main loop -----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not map.is_ready():
		_build_map()
		_find_spots()
	play_time += delta
	_phase_time += delta
	_tick_bricks(delta)
	match phase:
		Round.PLAY:
			clock -= delta
			_hud.set_time(clock / SECONDS)
			_drive(delta)
			_collect()
			_grow(delta)
			if clock <= 0.0:
				_time_up()
		Round.LAST:
			_roll_out()
			if _phase_time > 0.6 and landed >= collected:
				_begin_building()
		Round.BUILD:
			_roll_out()
			jar.show_part(1.0 - figure.progress())
			if figure.finished:
				_begin_party()
		Round.PARTY:
			if _phase_time > 4.5 and not _end.visible:
				_end.open()

func _build_map() -> void:
	var lo: Vector2 = world.get_meta("room_lo", Vector2(-46, -46))
	var hi: Vector2 = world.get_meta("room_hi", Vector2(46, 46))
	map.build(world.get_world_3d().direct_space_state, lo, hi)

## Every spot with free sand all around: here bricks can lie.
func _find_spots() -> void:
	var reach: float = world.get_meta("sand_radius", 36.0)
	for i in map.plane:
		if map.is_free(i) and map._neighbours(i).size() == 8:
			var at := map.center(i)
			if Vector2(at.x, at.z).length() < reach:
				_spots.append(at)

func _drive(delta: float) -> void:
	var all := everyone()
	for e in all:
		var guide := _guide_to_brick(e, delta)
		e.assist.guide = guide
		var bot := e.source as ExploreBot
		if bot:
			bot.guide = guide
		e.tick(delta)
		if e.assist.wants_reset:
			var before := resets
			_rescue(e)
			if helpers.has(e):
				resets = before  # a helper put back on free sand is nobody's trouble
	for i in all.size():
		for j in range(i + 1, all.size()):
			SplitScreen.soft_bump(all[i].kart, all[j].kart, all[i].assist.kid, all[j].assist.kid)

## The way to the next brick: near, and rather ahead than behind. Helpers leave those close to a
## player alone.
func _guide_to_brick(e: Explorer, delta: float) -> Vector3:
	var known: Array = _guides.get(e, [0.0, Vector3.ZERO])
	known[0] -= delta
	if known[0] > 0.0:
		return known[1]
	var pos := e.kart.ground_position()
	var fwd := e.kart.forward()
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var helper := helpers.has(e)
	var best := INF
	var way := Vector3.ZERO
	for brick in bricks:
		if brick.state == ArenaBrick.State.FLY:
			continue
		var to := brick.spot() - pos
		to.y = 0.0
		var d := to.length()
		if d < 0.1:
			continue
		var cost := d * (1.0 + 0.9 * fwd.angle_to(to / d) / PI)
		if helper:
			for human in explorers:
				if human.kart.ground_position().distance_to(brick.spot()) < 15.0:
					cost += 45.0
		if cost < best and _open_way(pos, brick.spot()):
			best = cost
			way = to / d
	_guides[e] = [0.2 + 0.05 * (e.player_index % 3), way]
	return way

## No castle, bucket or jar between two points (looked up on the floor map).
func _open_way(from: Vector3, to: Vector3) -> bool:
	var n := int(from.distance_to(to) / 1.6)
	for k in range(1, n):
		if not map.is_free(map.cell_at(from.lerp(to, float(k) / n) + Vector3(0, 2.0, 0))):
			return false
	return true

# --- Bricks --------------------------------------------------------------------------------

func _tick_bricks(delta: float) -> void:
	var karts: Array[Kart] = []
	for e in explorers:
		karts.append(e.kart)
	mole.tick(delta, karts)
	for k in range(bricks.size() - 1, -1, -1):
		var brick := bricks[k]
		if not brick.tick(delta):
			continue
		for v in brick.value:
			jar.add(Brick.COLORS[(brick.color_index + v) % Brick.COLORS.size()])
		landed += brick.value
		_hud.set_count(landed)
		bricks.remove_at(k)
		brick.queue_free()

func _collect() -> void:
	for e in everyone():
		var helper := helpers.has(e)
		var reach := REACH_HELPER if helper else REACH_KID if e.assist.kid else REACH
		_hunger[e] = float(_hunger.get(e, 0.0)) + get_physics_process_delta_time()
		if e.assist.kid:
			reach += clampf((_hunger[e] - HUNGRY_AFTER) * 0.8, 0.0, HUNGRY_REACH)
		var pos := e.kart.ground_position()
		for brick in bricks:
			if not brick.ripe():
				continue
			var d := brick.position - pos
			if Vector2(d.x, d.z).length() > reach or absf(d.y) > 4.0:
				continue
			brick.fly(jar.mouth())
			collected += brick.value
			_hunger[e] = 0.0
			if helper:
				continue
			by_player[e.player_index] += brick.value
			e.kart.add_brick()
			if brick.value > 1:
				UiKit.play(self, "found", -3.0)
				e.kart.boost(1.0, 0.35)
				_hop(e)

func _lying() -> int:
	var n := 0
	for brick in bricks:
		if brick.state != ArenaBrick.State.FLY:
			n += 1
	return n

## A kid who has not met a brick for a while gets the next ones even when plenty lie elsewhere.
func _somebody_hungry() -> bool:
	return explorers.any(func(e: Explorer) -> bool: return e.assist.kid and float(_hunger.get(e, 0.0)) > HUNGRY_AFTER * 1.6)

func raining() -> bool:
	return phase == Round.PLAY and clock < RAIN_SECONDS

func _grow(delta: float) -> void:
	var room := LYING + LYING_MORE * (explorers.size() - 1)
	_pop_wait -= delta
	if _pop_wait <= 0.0:
		_pop_wait = POP_EVERY
		if _lying() < room or _somebody_hungry():
			_pop_group()
	if raining():
		_rain_wait -= delta
		if _rain_wait <= 0.0 and _lying() < room + LYING_RAIN:
			_rain_wait = RAIN_EVERY
			var at: Vector3 = _spots[_rng.randi() % _spots.size()]
			_lay(at + Vector3(0, 26.0, 0), at, 0.0, 1.3, false)
	if _moles < MOLE_TIMES.size() and SECONDS - clock > MOLE_TIMES[_moles] and mole.state == ArenaMole.State.AWAY:
		_moles += 1
		var target := explorers[_moles % explorers.size()].kart
		mole.pop_up(_spot_ahead(target, 17.0, 24.0), target.ground_position())

## A spot in front of a kart, on free sand.
func _spot_ahead(kart: Kart, near: float, far: float) -> Vector3:
	var fwd := kart.forward()
	fwd.y = 0.0
	var pos := kart.ground_position()
	for attempt in 14:
		var spread := 0.5 + attempt * 0.2
		var to := pos + fwd.normalized().rotated(Vector3.UP, _rng.randf_range(-spread, spread)) * _rng.randf_range(near, far)
		var i := map.cell_at(to + Vector3(0, 6.0, 0))
		if map.is_free(i) and _spots.has(map.center(i)):
			return map.center(i)
	return _spots[_rng.randi() % _spots.size()]

## A few bricks pop out together, where somebody is heading: in a row, in a ring or in a heap.
func _pop_group() -> void:
	_groups += 1
	_turn = (_turn + 1) % explorers.size()
	var hungry := false
	for k in explorers.size():
		if explorers[k].assist.kid and float(_hunger.get(explorers[k], 0.0)) > HUNGRY_AFTER:
			_turn = k
			hungry = true
	var kart := explorers[_turn].kart
	var mid := _spot_ahead(kart, 7.0, 12.0) if hungry else _spot_ahead(kart, 13.0, 27.0) if _groups % 4 != 0 else _spots[_rng.randi() % _spots.size()]
	if _groups % GOLD_EVERY == 0:
		_lay(mid + Vector3(0, -1.2, 0), mid, 5.0, 0.9, true)
		return
	var away := mid - kart.ground_position()
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	var offsets: Array[Vector3] = []
	match _rng.randi() % 3:
		0:
			for k in 5:
				offsets.append(away * (k - 2) * 3.2)
		1:
			for k in 6:
				offsets.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 6.0) * 3.4)
		_:
			for k in 4:
				offsets.append(Vector3(_rng.randf_range(-2.4, 2.4), 0, _rng.randf_range(-2.4, 2.4)))
	for offset in offsets:
		_lay(mid + offset * 0.3 + Vector3(0, -1.2, 0), mid + offset, _rng.randf_range(3.0, 4.6), _rng.randf_range(0.7, 0.95), false)
	_puff(mid)

func _mole_brick() -> void:
	var a := _rng.randf() * TAU
	var to := mole.position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(4.0, 8.5)
	_lay(mole.position + Vector3(0, 1.4, 0), to, 5.0, 0.95, false)

## Lays one brick, if there is free sand at `to`.
func _lay(from: Vector3, to: Vector3, high: float, seconds: float, golden: bool) -> void:
	var i := map.cell_at(to + Vector3(0, 6.0, 0))
	if not map.is_free(i):
		return
	to.y = _sand_y(to)
	var brick := ArenaBrick.new(_rng.randi() % Brick.COLORS.size(), golden)
	_holder.add_child(brick)
	brick.pop(from, to, high, seconds)
	bricks.append(brick)

func _sand_y(p: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 6.0, p.z), Vector3(p.x, -3.0, p.z), 1)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else p.y

## Sand sprays up where bricks come out.
func _puff(at: Vector3) -> void:
	if Surf.unseen():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 26
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -14.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var quad := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = load("res://assets/fx/dot.png")
	mat.albedo_color = Color(0.93, 0.76, 0.48, 0.85)
	quad.material = mat
	p.mesh = quad
	_holder.add_child(p)
	p.position = at
	p.emitting = true
	p.finished.connect(p.queue_free)

# --- The end of a round --------------------------------------------------------------------

func _enter(next: Round) -> void:
	phase = next
	_phase_time = 0.0

func _time_up() -> void:
	clock = 0.0
	_enter(Round.LAST)
	UiKit.play(self, "fanfare", -4.0)
	mole.pack_up()
	# What still lies in the sand sinks back into it.
	for k in range(bricks.size() - 1, -1, -1):
		if bricks[k].state != ArenaBrick.State.FLY:
			var brick := bricks[k]
			bricks.remove_at(k)
			var tween := brick.create_tween()
			tween.tween_property(brick, "position:y", brick.position.y - 2.5, 0.5)
			tween.tween_callback(brick.queue_free)

func _roll_out() -> void:
	for e in everyone():
		if not e.kart.frozen:
			e.kart.intent.clear()
			e.kart.intent.brake = 0.3 if e.kart.linear_speed > 0.02 else 0.0

## One big picture for everybody: the karts stand in a row, the jar pours itself out.
func _begin_building() -> void:
	_enter(Round.BUILD)
	level = 0
	for k in 3:
		if collected >= goals()[k]:
			level = k
	figure = BrickFigure.new(_kinds[level])
	figure.position = FIGURE_AT + Vector3(0, float(world.get_meta("sand_y", 0.0)), 0)
	world.add_child(figure)
	figure.build_from(jar.mouth())
	var n := 0
	for e in everyone():
		var spot := world.get_node_or_null("Spots/Park%d" % n) as Marker3D
		n += 1
		if spot == null:
			continue
		e.kart.place(spot.global_transform)
		e.kart.frozen = true
		e.kart.intent.clear()
		e.kart.drop_in(2.5, 0.5)
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	_hud.visible = false
	var tall := figure.height()
	var at := figure.position + Vector3(0, tall * 0.42, 0)
	_stage.open(at + Vector3(-9.0, 5.0, 17.0 + tall * 0.5), at + Vector3(0, 1.5, 0), 50.0)
	_stage.move(at + Vector3(6.0, 1.0, 11.0 + tall * 0.6), at + Vector3(0, 0.6, 0), 46.0, figure.seconds)

func _begin_party() -> void:
	_enter(Round.PARTY)
	jar.show_part(0.0)
	earn_world_stickers()
	UiKit.play(self, "applause", -3.0)
	UiKit.play(self, "fanfare", -5.0)
	for k in 5:
		_confetti(figure.position + Vector3((k - 2) * 3.4, figure.height() + 1.0, 1.0), Brick.COLORS[k % Brick.COLORS.size()])
	if Game.smoke:
		return
	for e in explorers:
		_hop(e)

func _confetti(at: Vector3, color: Color) -> void:
	if Surf.unseen():
		return
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 2.6
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -6.0, 0)
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	var box := BoxMesh.new()
	box.size = Vector3(0.28, 0.03, 0.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.4
	box.material = mat
	p.mesh = box
	world.add_child(p)
	p.position = at

## The pause menu only while somebody drives.
func _unhandled_input(event: InputEvent) -> void:
	if phase == Round.PLAY:
		super(event)

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if phase == Round.PLAY:
		super(device, connected)
