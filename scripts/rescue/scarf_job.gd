class_name ScarfJob extends RescueJob
## The ambulance's job: the brachiosaurus has a cold, and a very long neck. The ambulance drives
## round and round him with the end of a knitted scarf; each round is one more turn round the neck.
## Left or right is full speed (and swerves a little), without a key it goes round by itself, slower.
## Then his nose tickles: ha ... ha ... HATSCHI! Everybody is blown over and out flies the bee that
## was sitting in his nose all the time. He bends down and says thank you with a kiss.

enum Part { WRAP, TICKLE, SNEEZE, KISS, DONE }

const SIZE := 0.56               ## of the brachiosaurus (27 m)
const PIVOT := Vector3(0, 13.6, 8.8)            ## where the neck turns, in the model's metres
const NOSE := Vector3(0, 24.95, 16.95)
const SPINE := [Vector3(0, 14.6, 9.3), Vector3(0, 17.0, 10.9), Vector3(0, 21.0, 12.2), Vector3(0, 23.6, 12.75)]
const GIRTH := [2.62, 1.98, 1.56, 1.5]          ## how thick the neck is there, with a little air
const TURNS := 5
const BIG := 2.4
const ROUND := Vector2(9.2, 11.6)               ## half the way round: to the side, to the front
const MID := Vector3(0, 0, -0.6)
const FAST := 0.23                              ## rounds a second with a key
const SLOW := 0.12                              ## and without

var part := Part.WRAP

var _time := 0.0
var _part_time := 0.0
var _dino: Node3D
var _neck: Node3D
var _neck_rest: Transform3D
var _tail: Node3D
var _red: MeshInstance3D
var _bee: RescueActor
var _friends: Array[RescueActor] = []
var _scarf: MeshInstance3D
var _knit: ShaderMaterial
var _line: PackedVector3Array              ## the scarf's middle, in the model's metres
var _ribbon := MeshInstance3D.new()
var _wound := 0.0                          ## rounds driven, both ambulances together
var _angles: Array[float] = []
var _speeds: Array[float] = []
var _aside: Array[float] = []
var _vans: Array[KartVisual] = []
var _blown := 0.0
var _sniff := 2.5
var _said := 0
var _nod := 0.0
var _bend := 0.0
var _swell := 0.0
var _boom := false

func build() -> void:
	super()
	_dino = (load("res://assets/models/dinos/%s.glb" % mission.caller) as PackedScene).instantiate() as Node3D
	_dino.scale = Vector3.ONE * SIZE
	add_child(_dino)
	ToyLook.apply(_dino, ToyLook.Kind.DRIVER)
	_neck = _dino.find_child("neck", true, false) as Node3D
	_tail = _dino.find_child("tail", true, false) as Node3D
	_neck_rest = _neck.transform
	# A cold makes a red nose.
	_red = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.62
	ball.height = 1.15
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("f2342b")
	paint.roughness = 0.18
	ball.material = paint
	_red.mesh = ball
	_red.position = NOSE + Vector3(0, 0.45, -0.1) - PIVOT
	_neck.add_child(_red)
	_make_scarf()
	_friends.append(actor("duplojunge", 3.0, Vector3(12.2, 0, 7.2), -0.7))
	_friends.append(actor("hase", 2.8, Vector3(-11.6, 0, 7.8), 0.7))
	_bee = actor("bee", 1.5, Vector3.ZERO)
	_bee.visible = false

## The scarf is wound already; the shader shows as much of it as there is.
func _make_scarf() -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.1
	for k in SPINE.size():
		var before: Vector3 = SPINE[maxi(0, k - 1)]
		var after: Vector3 = SPINE[mini(SPINE.size() - 1, k + 1)]
		curve.add_point(SPINE[k], (before - after) / 6.0, (after - before) / 6.0)
	var long := curve.get_baked_length()
	var around := 14
	var steps := TURNS * 36
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := long / TURNS * 0.56
	for k in steps + 1:
		var u := float(k) / steps
		var at := curve.sample_baked(u * long)
		var up := (curve.sample_baked(minf(u * long + 0.15, long)) - curve.sample_baked(maxf(u * long - 0.15, 0.0))).normalized()
		var right := Vector3.RIGHT
		var front := right.cross(up).normalized()
		var a := u * TURNS * TAU
		var out := front * cos(a) + right * sin(a)
		var s := u * (GIRTH.size() - 1)
		var n := mini(int(s), GIRTH.size() - 2)
		var girth := lerpf(GIRTH[n], GIRTH[n + 1], s - n) + 0.12
		var mid := at + out * girth
		_line.append(mid)
		for j in around + 1:
			var b := TAU * j / around
			# Flat and soft: high along the neck, thin outwards.
			var off := up * cos(b) * half + out * sin(b) * 0.42
			var p := mid + off - PIVOT
			st.set_normal((up * cos(b) * 0.42 + out * sin(b) * half).normalized())
			st.set_uv(Vector2(float(j) / around, u))
			st.add_vertex(p)
	for k in steps:
		for j in around:
			var i := k * (around + 1) + j
			for id: int in [i, i + 1, i + around + 1, i + 1, i + around + 2, i + around + 1]:
				st.add_index(id)
	_scarf = MeshInstance3D.new()
	_scarf.mesh = st.commit()
	_knit = ShaderMaterial.new()
	_knit.shader = preload("res://assets/shaders/scarf.gdshader")
	_scarf.material_override = _knit
	_neck.add_child(_scarf)
	_scarf.visible = false
	_ribbon.material_override = _knit.duplicate()
	(_ribbon.material_override as ShaderMaterial).set_shader_parameter("grown", 2.0)
	(_ribbon.material_override as ShaderMaterial).set_shader_parameter("rows", 18.0)
	add_child(_ribbon)

func picture() -> Array[Vector3]:
	return [Vector3(-6.5, 11.5, 21.0), Vector3(0.6, 10.4, 5.0)]

func parking(index: int, count: int) -> Transform3D:
	var angle := 0.35 if count == 1 else (0.6 if index == 0 else 0.6 + PI)
	var spot := _round(angle, 0.0)
	return Transform3D(Basis(Vector3.UP, _heading(angle)), spot)

## A place on the way round him (0 = in front), `aside` metres farther out.
func _round(angle: float, aside: float) -> Vector3:
	return MID + Vector3(sin(angle) * (ROUND.x + aside), 0, cos(angle) * (ROUND.y + aside))

func _heading(angle: float) -> float:
	return atan2(cos(angle) * ROUND.x, -sin(angle) * ROUND.y)

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var van := double(i, BIG)
		_vans.append(van)
		_angles.append(0.35 if explorers.size() == 1 else (0.6 if i == 0 else 0.6 + PI))
		_speeds.append(0.0)
		_aside.append(0.0)
	_scarf.visible = true
	stage.open(to_scene(Vector3(-9, 13.5, 33)), to_scene(Vector3(0, 7.6, 1)), 44.0)
	stage.move(to_scene(Vector3(-7, 12.0, 29.5)), to_scene(Vector3(0, 7.0, 1.4)), 44.0, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.WRAP:
			if _part_time > 1.4:
				_tick_wrap(delta)
		Part.TICKLE:
			_tick_tickle()
		Part.SNEEZE:
			if _part_time > 4.6:
				_go(Part.KISS)
				_blown = 0.0
				stage.move(to_scene(Vector3(-8.5, 5.0, 23.5)), to_scene(Vector3(0, 4.4, 5)), 42.0, 1.6)
		Part.KISS:
			if _part_time > 2.6 and _said < 4:
				_said = 4
				say("pop", 0.0, 1.5)
				say("giggle", -4.0)
				_hearts()
			if _part_time > 3.4 and _said < 5:
				_said = 5
				UiKit.play(self, "fanfare", -4.0)
				rain_confetti(self)
				for friend in _friends:
					friend.dancing = true
				for e in explorers:
					e.kart.honk()
			if _part_time > 7.6:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _tick_wrap(delta: float) -> void:
	var before := int(_wound * 2.0)
	for i in _vans.size():
		var held: float = steer[i] if i < steer.size() else 0.0
		var want := lerpf(SLOW, FAST, clampf(absf(held) * 1.3, 0.0, 1.0))
		_speeds[i] = lerpf(_speeds[i], want, 1.0 - exp(-2.5 * delta))
		_aside[i] = lerpf(_aside[i], hand(i, delta) * 1.5, 1.0 - exp(-3.0 * delta))
		_angles[i] += _speeds[i] * TAU * delta
		_wound += _speeds[i] * delta / _vans.size()
	# Two ambulances drive on opposite sides.
	if _vans.size() == 2:
		var gap := wrapf(_angles[1] - _angles[0] - PI, -PI, PI)
		_angles[0] += gap * 0.6 * delta
		_angles[1] -= gap * 0.6 * delta
	if int(_wound * 2.0) > before:
		say("star", -9.0, 0.8 + _wound * 0.12)
	_sniff -= delta
	if _sniff < 0.0:
		_sniff = randf_range(3.2, 4.6)
		say("squelch", -14.0, 1.9)
		_nod = 1.0
	if _wound >= TURNS:
		_wound = TURNS
		_go(Part.TICKLE)
		say("found", -4.0)
		stage.move(to_scene(Vector3(-7.5, 9.0, 27.0)), to_scene(Vector3(0, 8.2, 4)), 42.0, 1.6)

func _tick_tickle() -> void:
	# Ha ... haa ... haaa ...
	for k in 3:
		if _said == k and _part_time > 1.3 + k * 0.95:
			_said += 1
			say("dino", -8.0 + k * 2.0, 1.25 + k * 0.22)
			for friend in _friends:
				friend.wiggle(0.4)
	if _part_time > 4.5:
		_go(Part.SNEEZE)
		_boom = false

func _sneeze() -> void:
	_boom = true
	say("steam", 2.0, 1.4)
	say("splash", -2.0, 1.2)
	say("dino", 2.0, 1.7)
	var nose := _nose()
	for k in 5:
		burst(nose + Vector3(0, -1.0 - k * 1.2, 1.5 + k * 2.2), Color("e8f6ff"), 18, 0.34, 15.0, 1.1, -3.0)
	_blown = 1.0
	for k in _friends.size():
		var friend := _friends[k]
		var away := Vector3(friend.position.x * 0.35, 0, 4.5)
		var home := friend.position
		friend.hop_to(home + away, 2.6, 0.8, false)
		var roll_over := create_tween()
		roll_over.tween_method(func(s: float) -> void: friend.body.rotation.x = s * TAU, 0.0, 1.0, 0.8)
		roll_over.tween_interval(1.4)
		roll_over.tween_callback(func() -> void:
			friend.body.rotation = Vector3.ZERO
			friend.hop_to(home, 1.4, 0.7, false)
			say("giggle", -3.0, 0.9 + k * 0.2))
	_bee.visible = true
	_bee.breath = 3.0

func _hearts() -> void:
	for k in 7:
		var heart := MeshInstance3D.new()
		heart.mesh = _heart_mesh()
		heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(heart)
		var from := Vector3(randf_range(-1.6, 1.6), 3.4, 13.0)
		var to := from + Vector3(randf_range(-3.5, 3.5), randf_range(4.5, 8.0), 0)
		var tween := create_tween()
		tween.tween_interval(k * 0.12)
		tween.tween_method(func(s: float) -> void:
			heart.transform = Transform3D(Basis(Vector3.UP, sin(s * 9.0 + k) * 0.5).scaled(Vector3.ONE * maxf(0.01, sin(minf(s * 1.4, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.75, 1.0, s)))), from.lerp(to, s)), 0.0, 1.0, 2.2)
		tween.tween_callback(heart.queue_free)

static var _heart: ArrayMesh

static func _heart_mesh() -> ArrayMesh:
	if _heart:
		return _heart
	var parts := ToyParts.new(0.3)
	var red := Color("ff4b6b")
	for s: float in [-1.0, 1.0]:
		parts.ball(Vector3(s * 0.26, 0.2, 0), Vector3(0.36, 0.36, 0.2), red)
		parts.ball(Vector3(s * 0.15, -0.12, 0), Vector3(0.24, 0.5, 0.17), red, Basis(Vector3.BACK, s * -0.7))
	_heart = parts.build().mesh
	return _heart

# --- Every frame -----------------------------------------------------------------------------

func _nose() -> Vector3:
	return _dino.transform * (_neck.transform * (NOSE - PIVOT))

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	if part == Part.SNEEZE and _part_time > 0.28 and not _boom:
		_sneeze()
	_move_neck(delta)
	_knit.set_shader_parameter("grown", _wound / TURNS)
	_red.scale = Vector3.ONE * ((1.0 + 0.08 * sin(_time * 5.0)) if part < Part.SNEEZE else maxf(0.001, _red.scale.x - delta * 0.9))
	for i in _vans.size():
		_move_van(i, delta)
	_draw_ribbon()
	_fly_bee(delta)

## How he holds his neck: a soft sway, a sniffle, the big breath, the sneeze, the bow.
func _move_neck(delta: float) -> void:
	_nod = maxf(0.0, _nod - delta * 1.8)
	var back := 0.03 * sin(_time * 0.9) + 0.09 * sin(_nod * PI * 3.0) * _nod
	var fill := 0.0
	var bow := 0.0
	match part:
		Part.TICKLE:
			for k in 3:
				back -= 0.13 * smoothstep(1.3 + k * 0.95, 1.75 + k * 0.95, _part_time)
				fill += 0.05 * smoothstep(1.3 + k * 0.95, 1.75 + k * 0.95, _part_time)
		Part.SNEEZE:
			var hit := smoothstep(0.12, 0.34, _part_time)
			back = lerpf(-0.42, 0.62, hit) * (1.0 - smoothstep(0.9, 2.2, _part_time)) + 0.03 * sin(_time * 0.9)
			fill = 0.15 * (1.0 - hit)
		Part.KISS:
			bow = smoothstep(0.4, 2.4, _part_time) * (1.0 - smoothstep(5.2, 7.4, _part_time))
	_bend = lerpf(_bend, back + bow * 1.32, 1.0 - exp(-14.0 * delta))
	_swell = lerpf(_swell, fill, 1.0 - exp(-10.0 * delta))
	_neck.transform = _neck_rest * Transform3D(Basis.from_euler(Vector3(_bend, 0.05 * sin(_time * 0.7), 0)), Vector3.ZERO)
	_dino.scale = Vector3(1.0 + _swell, 1.0 + _swell * 0.35, 1.0 + _swell * 0.4) * SIZE
	if _tail:
		_tail.rotation.y = 0.12 * sin(_time * 1.3) + (0.5 * sin(_time * 9.0) if part == Part.KISS else 0.0)

func _move_van(i: int, delta: float) -> void:
	var van := _vans[i]
	var angle := _angles[i]
	var spot := _round(angle, _aside[i])
	var yaw := _heading(angle)
	var tilt := 0.0
	var high := 0.0
	if part == Part.TICKLE:
		# They stop in front and wait to see what comes.
		var goal := 0.45 if _vans.size() == 1 or i == 1 else -0.45
		_angles[i] = angle + wrapf(goal - angle, -PI, PI) * (1.0 - exp(-2.2 * delta))
	if part >= Part.SNEEZE:
		var s := clampf(_part_time - 0.3, 0.0, 9.0) if part == Part.SNEEZE else 9.0
		var push := 1.0 - pow(1.0 - clampf(s / 0.9, 0.0, 1.0), 3.0)
		var back := smoothstep(2.4, 3.8, s)
		spot += Vector3(signf(spot.x) * 2.2, 0, 5.5) * push * (1.0 - back)
		yaw += push * TAU * (1.0 if i == 0 else -1.0)
		tilt = sin(clampf(s / 0.9, 0.0, 1.0) * PI) * 0.45
		high = sin(clampf(s / 0.9, 0.0, 1.0) * PI) * 1.5
	var before := van.position
	van.transform = Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)).scaled(Vector3.ONE * BIG), spot + Vector3(0, high, 0))
	if part == Part.WRAP:
		van.rotate_object_local(Vector3.BACK, 0.06 + _speeds[i] * 0.25)
	roll(van, Vector2(van.position.x - before.x, van.position.z - before.z).length())
	if van.driver:
		van.driver.animate(delta, 0.3 if part == Part.WRAP else 0.0, _speeds[i] * 3.0 if part == Part.WRAP else 0.0, 0.0)

## The loose end between the neck and the first ambulance's roof.
func _draw_ribbon() -> void:
	_ribbon.visible = part == Part.WRAP and not _vans.is_empty()
	if not _ribbon.visible:
		return
	var n := clampf(_wound / TURNS, 0.0, 1.0) * (_line.size() - 1)
	var k := mini(int(n), _line.size() - 2)
	var start_at := _dino.transform * (_neck.transform * (_line[k].lerp(_line[k + 1], n - k) - PIVOT))
	var van := _vans[0]
	var end := van.position + Vector3(0, 1.05 * BIG, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 24
	var side := (end - start_at).cross(Vector3.UP).normalized()
	for j in steps + 1:
		var u := float(j) / steps
		var p := start_at.lerp(end, u) + Vector3(0, -sin(u * PI) * 1.5, 0) + side * sin(u * 9.0 - _time * 6.0) * 0.22 * sin(u * PI)
		var wide := 0.5
		for s: float in [-1.0, 1.0]:
			st.set_normal((Vector3.UP * 0.4 + side).normalized())
			st.set_uv(Vector2(0.5 + s * 0.5, u * 0.42))
			st.add_vertex(p + Vector3(0, s * wide, 0))
	for j in steps:
		var i := j * 2
		for id: int in [i, i + 1, i + 2, i + 1, i + 3, i + 2]:
			st.add_index(id)
	_ribbon.mesh = st.commit()

func _fly_bee(delta: float) -> void:
	if not _bee.visible:
		return
	var s := _part_time if part == Part.SNEEZE else _part_time + 4.6
	var from := Vector3(0, 10.5, 13.0)
	var a := s * 1.7
	var ring := Vector3(sin(a) * 6.5, 8.0 + sin(s * 3.1) * 1.4, 8.0 + cos(a) * 4.5)
	var at := from.lerp(ring, smoothstep(0.3, 2.0, s))
	var way := at - _bee.position
	_bee.position = at
	if way.length() > 0.01:
		_bee.rotation.y = lerp_angle(_bee.rotation.y, atan2(way.x, way.z), 1.0 - exp(-6.0 * delta))
	_bee.body.rotation.z = sin(_time * 34.0) * 0.09

func leave() -> void:
	super()
	sweep_confetti()
	_vans.clear()
	_ribbon.visible = false
	_bee.visible = false

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
