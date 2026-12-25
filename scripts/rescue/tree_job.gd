class_name TreeJob extends RescueJob
## The big tree has lain down for a nap, right across the lawn. The crane pulls it up by its roots;
## apples and sleepyheads tumble out of the crown. First it is planted the wrong way round: the
## roots kick in the air. Hau ruck, it pops out like a carrot, turns a somersault and lands on its
## feet. That tickles its nose: it sneezes all its leaves away. Then every press makes it blossom.
## Left and right swing it on the hook. Left alone everything goes by itself.

enum Part { HOIST, OVER, WRONG, PULL, FLIP, WAKE, SNEEZE, BLOOM, PARTY, DONE }

const BIG := 2.9
const MID := 4.2                 ## the tree turns about this height of its own
const LIE := -1.38               ## radians: asleep, crown to the right
const TURNED := -PI
const LYING := Vector3(1.6, 2.75, -1.0)
const HANGING := Vector3(0, 8.0, -1.0)
const STUCK := Vector3(0, 4.9, -1.0)     ## upside down, its hair in the hole
const UPRIGHT := Vector3(0, MID, -1.0)
const ROOT_END := 5.2            ## from the middle to the roots
const HOISTS := 6
const PULLS := 4
const BLOOMS := 8
const ALONE := 1.1               ## seconds without a press: then it goes by itself
const SLEEPERS := {1: ["frog", 1.5, Vector3(5.6, 0, 3.4)], 3: ["duckling", 1.4, Vector3(7.4, 0, 2.4)], 5: ["bee", 1.2, Vector3(3.4, 0, 4.6)]}
const GUESTS := [["hedgehog", 1.8, Vector3(-6.6, 0, 4.6)], ["sheep", 2.2, Vector3(-9.0, 0, 2.6)]]
const APPLES := 3                ## per pull
const LEAF: Array[Color] = [Color("4fae2f"), Color("7ccf3a"), Color("2f8f2b")]
const PETAL: Array[Color] = [Color("ffc1da"), Color("ff96c0"), Color("ffffff")]

class Crane:
	var visual: KartVisual
	var rig: CraneRig
	var at := Vector3.ZERO

class Apple:
	var node: Node3D
	var speed := Vector3.ZERO
	var spin := Vector3.ZERO

var part := Part.HOIST

var _time := 0.0
var _part_time := 0.0
var _since := 0.0
var _was: Array[bool] = [false, false]
var _tree: Node3D                ## its middle
var _roots: Node3D
var _leaves: Node3D
var _blossom: Node3D
var _lids: Node3D
var _pupils: Node3D
var _turn := LIE                 ## where the tree is and how it hangs ...
var _at := LYING
var _turn_goal := LIE            ## ... and where it should be
var _at_goal := LYING
var _count := 0
var _swing := 0.0
var _swing_speed := 0.0
var _stretch := 0.0
var _open := 0.0                 ## the eyes
var _bloomed := 0.0
var _bloom_goal := 0.0
var _snore := 0.6
var _cranes: Array[Crane] = []
var _apples: Array[Apple] = []
var _friends: Array[RescueActor] = []
var _caller: RescueActor
var _rng := RandomNumberGenerator.new()
var _petals := 0.0

func build() -> void:
	super()
	_rng.seed = 21
	# No grass in the hole, once the lawn has read its picture.
	get_tree().create_timer(0.1, false).timeout.connect(func() -> void:
		var hole := to_global(Vector3(0, 0, -1.0))
		get_tree().call_group(&"turf", &"clear", Vector2(hole.x, hole.z), 3.6))
	_make_hole()
	_tree = Node3D.new()
	add_child(_tree)
	var wood := model("bigtree", 1.0, Vector3(0, -MID, 0), _tree)
	_roots = wood.find_child("trunk", true, false) as Node3D
	_leaves = wood.find_child("leaves", true, false) as Node3D
	_blossom = wood.find_child("blossom", true, false) as Node3D
	_lids = wood.find_child("lids", true, false) as Node3D
	_pupils = wood.find_child("pupils", true, false) as Node3D
	_blossom.hide()
	_pupils.hide()
	_caller = actor(mission.caller, mission.caller_height, Vector3(-4.0, 0, 5.4), 0.5)
	for spec: Array in GUESTS:
		_friends.append(actor(spec[0], spec[1], spec[2] as Vector3, 0.7))
	_draw_tree(0.0)

## Loose soil round the hole.
func _make_hole() -> void:
	var parts := ToyParts.new(0.8)
	var soil := Surf.of(Color("5a3a20"), Surf.PAINTED)
	parts.ball(Vector3(0, 0.02, -1.0), Vector3(3.3, 0.14, 3.1), Surf.of(Color("2c1a0e"), Surf.PAINTED))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 46:
		var a := TAU * k / 46.0 + rng.randf_range(-0.05, 0.05)
		var s := rng.randf_range(0.5, 1.05)
		var far := rng.randf_range(2.9, 3.7)
		parts.ball(Vector3(cos(a) * far, s * 0.12, -1.0 + sin(a) * far * 0.95), Vector3(s * 1.15, s * 0.55, s), soil, Basis(Vector3.UP, a))
	add_child(parts.build())

func picture() -> Array[Vector3]:
	return [Vector3(-2.0, 5.4, 13.0), Vector3(0.4, 2.4, -0.6)]

func parking(index: int, _count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, -side * 0.5), Vector3(side * 10.4, 0, 5.2 if side < 0.0 else 6.4))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var crane := Crane.new()
		crane.visual = double(i, BIG)
		crane.visual.transform = parking(i, explorers.size()) * Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3.ZERO)
		crane.rig = CraneRig.new(self, crane.visual)
		crane.at = Vector3(-7.0 if i == 0 else 7.0, 10.0, 1.0)
		_cranes.append(crane)
	stage.open(to_scene(Vector3(-7, 9.0, 27)), to_scene(Vector3(0, 4.0, 0)), 46.0)
	stage.move(to_scene(Vector3(0, 8.6, 27.0)), to_scene(Vector3(0.4, 6.0, 0)), 46.0, 1.8)

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	_since += delta
	var pressed := press(_was)
	var go := (pressed and _since > 0.2) or _since > ALONE
	# He swings it with left and right.
	var push := 0.0
	for i in steer.size():
		push += hand(i, delta)
	_swing_speed += push * 1.9 * delta * (1.0 if part in [Part.HOIST, Part.OVER] else 0.35)
	match part:
		Part.HOIST:
			if _part_time > 1.6 and go:
				_hoist()
		Part.OVER:
			if _part_time > 0.9:
				_at_goal = STUCK
			if _part_time > 1.75:
				_plant_wrong()
		Part.WRONG:
			if _part_time > 2.7:
				_go(Part.PULL)
		Part.PULL:
			if go:
				_since = 0.0
				_count += 1
				_stretch = 1.0
				say("squelch", -5.0, 0.7 + 0.1 * _count)
				say("rock", -11.0, 0.9)
				burst(Vector3(_rng.randf_range(-1.5, 1.5), 0.3, 1.4), Color("5a3a20"), 10, 0.2, 5.0, 0.7)
				if _count >= PULLS:
					_flip()
		Part.FLIP:
			_tick_flip()
		Part.WAKE:
			_open = move_toward(_open, 1.0 if _part_time < 1.5 else 0.25, delta * 2.4)
			if _part_time > 2.1:
				_sneeze()
		Part.SNEEZE:
			if _part_time > 2.5:
				_go(Part.BLOOM)
				_blossom.show()
				_bloomed = 0.02
		Part.BLOOM:
			if go and _count < BLOOMS:
				_since = 0.0
				_count += 1
				_bloom_goal = float(_count) / BLOOMS
				say("star", -5.0, 0.8 + 0.09 * _count)
				say("pop", -9.0, 0.9 + 0.07 * _count)
				for k in 3:
					_puff(_crown_point(), PETAL[k], 5, 4.0, 2.2)
			if _count >= BLOOMS and _since > 0.7:
				_party()
		Part.PARTY:
			if pressed:
				_swing_speed += 0.5 * (1.0 if randf() < 0.5 else -1.0)
				say("boing", -7.0, 0.6)
				_puff(_crown_point(), PETAL[randi() % 3], 12, 4.0, 2.4)
			if _part_time > 7.0:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0
	_since = 0.0
	_count = 0

func _hoist() -> void:
	_since = 0.0
	_count += 1
	var s := float(_count) / HOISTS
	_turn_goal = lerpf(LIE, TURNED, s)
	_at_goal = LYING.lerp(HANGING, s) + Vector3(0, sin(s * PI) * 0.6, 0)
	_swing_speed += 0.55 * (1.0 if _count % 2 == 0 else -1.0)
	say("click", -5.0, 0.7 + 0.06 * _count)
	say("sleepy" if _count % 2 == 1 else "rumble", -11.0, 1.1)
	for k in APPLES:
		_drop_apple()
	_puff(_crown_point(), LEAF[_count % 3], 9, 3.0, 1.8)
	if SLEEPERS.has(_count):
		_tumble(SLEEPERS[_count])
	if _count >= HOISTS:
		_go(Part.OVER)

## Someone slept in the crown: out he falls, rubs his eyes, hops aside.
func _tumble(spec: Array) -> void:
	var to: Vector3 = spec[2]
	var toy := actor(spec[0], spec[1], _tree.position + _tree.basis * Vector3(0, 3.4, 1.0), 0.0)
	_friends.append(toy)
	toy.hop_to(to, 2.2, 0.85, false)
	var roll := toy.create_tween()
	roll.tween_method(func(s: float) -> void: toy.body.rotation.x = s * TAU, 0.0, 1.0, 0.85)
	roll.tween_callback(func() -> void:
		toy.body.rotation = Vector3.ZERO
		toy.wiggle(0.8)
		say("quack" if spec[0] == "duckling" else "boing", -5.0, 1.25))

func _plant_wrong() -> void:
	_go(Part.WRONG)
	say("rock", 0.0, 0.55)
	say("boing", -6.0, 0.6)
	_ring(Color("5a3a20"), 22, 6.0)
	stage.move(to_scene(Vector3(0, 7.0, 24.0)), to_scene(Vector3(0, 5.0, 0)), 46.0, 0.9)
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void:
		say("giggle", -2.0)
		say("friend_happy", -9.0, 0.7)
		for toy: RescueActor in _friends + [_caller]:
			toy.wiggle(1.4))

## Out like a carrot, a somersault, and down on its feet.
func _flip() -> void:
	_go(Part.FLIP)
	say("pop", 3.0, 0.45)
	say("whistle", -6.0, 0.8)
	_ring(Color("5a3a20"), 30, 8.0)

const FLIP := 1.35

func _tick_flip() -> void:
	var s := clampf(_part_time / FLIP, 0.0, 1.0)
	_turn = lerpf(TURNED, -TAU, smoothstep(0.08, 0.92, s))
	_at = STUCK.lerp(UPRIGHT, s) + Vector3(0, sin(s * PI) * 7.4, 0)
	_turn_goal = _turn
	_at_goal = _at
	if s >= 1.0:
		_turn = 0.0
		_turn_goal = 0.0
		_at = UPRIGHT
		_at_goal = UPRIGHT
		_go(Part.WAKE)
		_stretch = -1.0
		_pupils.show()
		say("rock", 3.0, 0.45)
		say("boing", -2.0, 0.5)
		_ring(Color("5a3a20"), 34, 7.0)
		stage.move(to_scene(Vector3(0, 6.2, 20.0)), to_scene(Vector3(0, 5.2, 0)), 46.0, 1.0)
		for toy: RescueActor in _friends + [_caller]:
			toy.hop_to(toy.position, 1.3, 0.55, false)
		for apple in _apples:
			apple.speed.y = 5.0

func _sneeze() -> void:
	_go(Part.SNEEZE)
	_open = 0.0
	say("rumble", -4.0, 1.4)
	say("pop", 2.0, 0.6)
	say("fizz", 0.0, 0.7)
	_leaves.hide()
	for k in 9:
		_puff(_crown_point(), LEAF[k % 3], 26, 11.0, 2.4)
	_stretch = 1.4
	_swing_speed -= 0.9
	for toy: RescueActor in _friends + [_caller]:
		var out := toy.position + Vector3(signf(toy.position.x) * 1.1, 0, 0.8)
		toy.hop_to(out, 1.5, 0.6, false)
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
		say("giggle", -3.0, 1.1)
		_open = 1.0)

func _party() -> void:
	_go(Part.PARTY)
	UiKit.play(self, "fanfare", -3.0)
	rain_confetti(self, 90)
	for k in _apples.size():
		if k % 3 == 0:
			_apples[k].speed.y = 6.0
	for toy: RescueActor in _friends + [_caller]:
		toy.dancing = true
	for crane in _cranes:
		if crane.visual.driver:
			crane.visual.driver.set_cheering(true)
	for e in explorers:
		e.kart.honk()

# --- Leaves, petals, apples ------------------------------------------------------------------

func _crown_point() -> Vector3:
	var a := _rng.randf() * TAU
	return _tree.position + _tree.basis * Vector3(cos(a) * 2.6, 3.6 + _rng.randf_range(-1.2, 2.4), sin(a) * 1.2 + 1.6)

## Flat leaves that sail down slowly.
func _puff(at: Vector3, color: Color, count: int, speed: float, seconds: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.emitting = false
	bits.amount = count
	bits.lifetime = seconds
	bits.explosiveness = 0.95
	bits.direction = Vector3(0, 0.6, 1)
	bits.spread = 80.0
	bits.initial_velocity_min = speed * 0.4
	bits.initial_velocity_max = speed
	bits.gravity = Vector3(0, -4.0, 0)
	bits.damping_min = 2.0
	bits.damping_max = 4.0
	bits.particle_flag_rotate_y = true
	bits.angle_min = -180.0
	bits.angle_max = 180.0
	bits.angular_velocity_min = -260.0
	bits.angular_velocity_max = 260.0
	bits.scale_amount_min = 0.7
	bits.scale_amount_max = 1.5
	# A leaf stands askew and turns, so it flashes in the light.
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.07
	ball.radial_segments = 8
	ball.rings = 3
	var st := SurfaceTool.new()
	st.append_from(ball, 0, Transform3D(Basis(Vector3.RIGHT, _rng.randf_range(0.6, 1.3)) * Basis.from_scale(Vector3(0.7, 1, 1.25)), Vector3.ZERO))
	var leaf := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	leaf.surface_set_material(0, mat)
	bits.mesh = leaf
	add_child(bits)
	bits.position = at
	bits.emitting = true
	get_tree().create_timer(seconds + 0.3, false).timeout.connect(bits.queue_free)

## Soil flies up all round the hole.
func _ring(color: Color, count: int, speed: float) -> void:
	for k in 4:
		var a := TAU * k / 4.0 + 0.6
		burst(Vector3(cos(a) * 2.6, 0.2, -1.0 + sin(a) * 2.4), color, int(count / 3.0), 0.24, speed, 0.9)

func _drop_apple() -> void:
	var apple := Apple.new()
	apple.node = model("apple", 1.0)
	apple.node.position = _crown_point() + Vector3(0, -1.0, 0)
	apple.speed = Vector3(_rng.randf_range(-3.0, 3.0), _rng.randf_range(0.0, 3.0), _rng.randf_range(1.0, 3.6))
	apple.spin = Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6))
	_apples.append(apple)

func _roll_apples(delta: float) -> void:
	for apple in _apples:
		var rests := apple.node.position.y <= 0.01 and absf(apple.speed.y) < 0.7
		if rests and apple.speed.length() < 0.25:
			continue
		apple.speed.y -= 16.0 * delta
		apple.node.position += apple.speed * delta
		apple.node.rotation += apple.spin * delta
		if apple.node.position.y < 0.0:
			apple.node.position.y = 0.0
			apple.speed.y = -apple.speed.y * 0.42 if apple.speed.y < -1.2 else 0.0
			apple.speed.x *= 0.72
			apple.speed.z *= 0.72
			apple.spin *= 0.7

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_draw_tree(delta)
	_roll_apples(delta)
	if part <= Part.OVER or part == Part.WRONG and _part_time < 1.0:
		_snore -= delta
		if _snore <= 0.0:
			_snore = 1.7
			_zzz()
	if part == Part.PARTY:
		_petals -= delta
		if _petals <= 0.0:
			_petals = 0.22
			_puff(_crown_point(), PETAL[_rng.randi() % 3], 4, 2.0, 3.0)
	for i in _cranes.size():
		_draw_crane(i, _cranes[i], delta)

func _draw_tree(delta: float) -> void:
	if part != Part.FLIP:
		_turn = lerpf(_turn, _turn_goal, 1.0 - exp(-6.0 * delta))
		_at = _at.lerp(_at_goal, 1.0 - exp(-6.0 * delta))
	_swing_speed += (-_swing * 11.0 - _swing_speed * 1.5) * delta
	_swing = clampf(_swing + _swing_speed * delta, -0.32, 0.32)
	_stretch = move_toward(_stretch, 0.0, delta * 2.6)
	var pull := sin(clampf(_stretch, 0.0, 1.0) * PI) * (0.5 if part == Part.PULL else 0.0)
	var free := 1.0 if part in [Part.HOIST, Part.OVER] else 0.35
	var tilt := _turn + _swing * free * 0.8
	var breath := 1.0 + 0.012 * sin(_time * 1.9)
	var s := 1.0 + (0.10 * sin(_stretch * PI * 1.5) if part != Part.PULL else 0.06 * pull)
	_tree.transform = Transform3D(Basis(Vector3(0, 0, 1), tilt).scaled_local(Vector3(breath / sqrt(s), s, breath / sqrt(s))),
		_at + Vector3(_swing * 3.0 * free if part <= Part.OVER else 0.0, pull + 0.05 * sin(_time * 1.9) * free, 0))
	# Its feet are where the swing turns it, once it stands.
	if part >= Part.WAKE:
		_tree.position = UPRIGHT + Vector3(0, -MID, 0) + _tree.basis * Vector3(0, MID, 0)
	# The eyes: asleep, a peep while it stands on its head, wide awake.
	var open := _open
	if part in [Part.WRONG, Part.PULL]:
		_pupils.show()
		open = 1.0 if _part_time > 1.0 or part == Part.PULL else 0.0
	elif part == Part.FLIP:
		open = 1.0
	if part >= Part.BLOOM:
		_open = 1.0 if fmod(_time, 3.1) > 0.16 else 0.0
	_lids.scale = Vector3(1, lerpf(_lids.scale.y, lerpf(1.0, 0.06, open), 1.0 - exp(-22.0 * delta)), 1)
	_bloomed = lerpf(_bloomed, _bloom_goal, 1.0 - exp(-7.0 * delta))
	_blossom.scale = Vector3.ONE * maxf(0.02, _bloomed)

func _draw_crane(i: int, crane: Crane, delta: float) -> void:
	if crane.visual.driver:
		crane.visual.driver.animate(delta, 0.0, 0.0, 0.0)
	var goal := Vector3(-6.4 if i == 0 else 6.4, 10.5, 1.5)
	if part <= Part.PULL:
		# At the roots, wherever they are.
		goal = _tree.position + _tree.basis * Vector3(0, -ROOT_END, 0) + Vector3(0, 0.9, 0.35 if i == 0 else -0.35)
	crane.at = crane.at.lerp(goal, 1.0 - exp((-5.0 if part == Part.HOIST and _part_time < 1.6 else -18.0 if part <= Part.PULL else -2.5) * delta))
	crane.rig.draw(crane.at, 16.4)

func _zzz() -> void:
	if DisplayServer.get_name() == "headless":
		return
	say("sleepy", -17.0, 0.55)
	var z := Label3D.new()
	z.text = "Z"
	z.font_size = 220
	z.pixel_size = 0.008
	z.modulate = Color("ffffff")
	z.outline_size = 30
	z.outline_modulate = Color("4b6cb7")
	z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(z)
	var from := _tree.position + _tree.basis * Vector3(0, -1.4, 1.6)
	z.position = from
	z.scale = Vector3.ONE * 0.3
	var tween := z.create_tween()
	tween.tween_property(z, "scale", Vector3.ONE, 0.9)
	tween.parallel().tween_property(z, "position", from + Vector3(-1.4, 3.4, 0.4), 2.2)
	tween.tween_property(z, "scale", Vector3.ONE * 0.01, 0.2)
	tween.tween_callback(z.queue_free)

func leave() -> void:
	super()
	sweep_confetti()
	for crane in _cranes:
		crane.rig.remove()
	_cranes.clear()
	for toy: RescueActor in _friends + [_caller]:
		toy.stop_dancing()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
