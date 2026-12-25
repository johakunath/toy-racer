class_name RoomLife extends Node3D
## What moves or glows in the living room of the track Wohnzimmer (the still things come from
## tools/track_room.gd): the wooden train, the cartoon on the television, a robot vacuum cleaner
## with a passenger, a jack-in-the-box, fairy lights and steam over the cocoa.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var rail_mid := Vector3.INF        ## the railway's middle, on top of its wood
@export var rail_half := Vector2(20, 8)
@export var screen := Transform3D()        ## the television's glass, looking along +z
@export var robot := Vector3.INF           ## middle of its rounds
@export var jack := Vector3.INF            ## foot of the jack-in-the-box
@export var jack_near := 24.0              ## a kart closer than this makes the lid fly open
@export var bulbs := PackedVector3Array()
@export var steam := PackedVector3Array()

const TOY := "res://assets/models/toys/%s.glb"
const SCREEN := Vector2(43.6, 24.6)
const BULBS: Array[Color] = [Color("ffd23a"), Color("ff5c8a"), Color("3ee0ff"), Color("7dff5a"), Color("ff8a1e")]
const TRAIN_SPEED := 7.0
const TRAIN_SCALE := 1.35
const ROBOT_ROUND := 7.0
const COILS := 15

var _time := 0.0
var _cars: Array[Node3D] = []
var _car_back := PackedFloat32Array()   ## metres behind the train's nose
var _rail_length := 1.0
var _robot: Node3D
var _box: Node3D
var _lid: Node3D
var _clown: Node3D
var _coils: Array[Node3D] = []
var _up := 0.0
var _up_speed := 0.0
var _karts: Array[Node3D] = []
var _scan_wait := 0.0
var _puffs: Array[MeshInstance3D] = []
var _boing: AudioStreamPlayer3D
var _called := 0.0

## A point of the rounded oval, u = 0..1 once round.
static func rail_point(half: Vector2, u: float) -> Vector2:
	var r := half.y
	var straight := (half.x - r) * 2.0
	var bend := PI * r
	var s := fposmod(u, 1.0) * (straight + bend) * 2.0
	if s < straight:
		return Vector2(-straight * 0.5 + s, half.y)
	s -= straight
	if s < bend:
		return Vector2(straight * 0.5 + sin(s / r) * r, cos(s / r) * r)
	s -= bend
	if s < straight:
		return Vector2(straight * 0.5 - s, -half.y)
	s -= straight
	return Vector2(-straight * 0.5 - sin(s / r) * r, -cos(s / r) * r)

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_make_train()
	_make_screen()
	_make_robot()
	_make_jack()
	_hang_bulbs()
	_make_steam()
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	for k in _cars.size():
		var s := _time * TRAIN_SPEED - _car_back[k]
		var a := rail_point(rail_half, (s - 1.4) / _rail_length)
		var b := rail_point(rail_half, (s + 1.4) / _rail_length)
		var mid := (a + b) * 0.5
		var dir := (b - a).normalized()
		_cars[k].transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)).scaled(Vector3.ONE * TRAIN_SCALE), rail_mid + Vector3(mid.x, 0, mid.y))
	if _robot:
		# Round and round, now and then a turn on the spot.
		var a := _time * 0.32 + 0.4 * sin(_time * 0.21)
		_robot.position = robot + Vector3(cos(a) * ROBOT_ROUND, 0, sin(a) * ROBOT_ROUND * 0.8)
		_robot.rotation.y = -a + 0.5 * sin(_time * 0.9)
	_bounce_jack(delta)
	for k in _puffs.size():
		var u := fposmod(_time * 0.22 + k * 0.29, 1.0)
		var at := steam[k % steam.size()]
		_puffs[k].position = at + Vector3(sin(_time * 1.3 + k * 2.0) * 0.5 * u, u * 5.0, cos(_time + k) * 0.3 * u)
		_puffs[k].scale = Vector3.ONE * (0.35 + 1.1 * u) * smoothstep(1.0, 0.6, u) * smoothstep(0.0, 0.15, u)

# --- Train and television ------------------------------------------------------------------

func _make_train() -> void:
	if rail_mid == Vector3.INF:
		return
	_rail_length = ((rail_half.x - rail_half.y) * 2.0 + PI * rail_half.y) * 2.0
	var maker := ToyTrain.new()
	var back := 0.0
	for k in 5:
		var car: Node3D = maker._make_loco() if k == 0 else maker._make_wagon((k - 1) % 3 + 1)
		car.visible = true
		add_child(car)
		_cars.append(car)
		_car_back.append(back * TRAIN_SCALE)
		back += 3.75 if k == 0 else 3.25
	maker.free()

func _make_screen() -> void:
	if screen == Transform3D():
		return
	var quad := QuadMesh.new()
	quad.size = SCREEN
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/cartoon.gdshader")
	var glass := MeshInstance3D.new()
	glass.name = "Screen"
	glass.mesh = quad
	glass.material_override = mat
	glass.transform = screen
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	var shine := OmniLight3D.new()
	shine.light_color = Color(0.6, 0.82, 1.0)
	shine.light_energy = 3.0
	shine.omni_range = 34.0
	shine.position = screen * Vector3(0, -4.0, 9.0)
	shine.light_specular = 0.2
	add_child(shine)

# --- Robot vacuum cleaner, jack-in-the-box -------------------------------------------------

func _make_robot() -> void:
	if robot == Vector3.INF:
		return
	_robot = Node3D.new()
	add_child(_robot)
	var parts := ToyParts.new(0.35, 0.6)
	parts.cylinder(Vector3(0, 0.75, 0), 3.0, 3.1, 1.1, Color("2a2d36"), Basis.IDENTITY, 48)
	parts.cylinder(Vector3(0, 1.38, 0), 2.7, 2.85, 0.24, Color("eef1f6"), Basis.IDENTITY, 48)
	parts.cylinder(Vector3(0, 1.58, -1.5), 0.62, 0.7, 0.4, Color("2a2d36"), Basis.IDENTITY, 28)
	for side: float in [-1.0, 1.0]:
		parts.ball(Vector3(side * 0.85, 1.1, 2.75), Vector3(0.42, 0.42, 0.2), Color("3ee0ff"))
		for k in 3:
			parts.box(Vector3(side * 2.3, 0.16, 2.2) + Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0)) * 0.6, Vector3(1.2, 0.05, 0.12), Color("ffb400"), Basis(Vector3.UP, -k * TAU / 3.0))
	_robot.add_child(parts.build())
	var rider := (load(TOY % "hase") as PackedScene).instantiate() as Node3D
	rider.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 3.4 / 0.7), Vector3(0, 1.5, 0.2))
	_robot.add_child(rider)
	ToyLook.apply(rider, ToyLook.Kind.DRIVER)

func _make_jack() -> void:
	if jack == Vector3.INF:
		return
	_box = Node3D.new()
	_box.position = jack
	_box.rotation.y = 0.5
	add_child(_box)
	var parts := ToyParts.new(0.4, 0.5)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(0, 2.0, side * 1.9), Vector3(4.0, 4.0, 0.25), Color("e3241b"))
		parts.box(Vector3(side * 1.9, 2.0, 0), Vector3(0.25, 4.0, 4.0), Color("2f7fe8"))
		for corner: float in [-1.0, 1.0]:
			parts.box(Vector3(side * 1.95, 2.0, corner * 1.95), Vector3(0.45, 4.2, 0.45), Color("ffc400"))
		parts.ball(Vector3(0, 2.0, side * 2.05), Vector3(1.1, 1.1, 0.12), Color("ffc400"))
		parts.ball(Vector3(side * 2.05, 2.0, 0), Vector3(0.12, 1.1, 1.1), Color("ffc400"))
	_box.add_child(parts.build())
	_lid = Node3D.new()
	_lid.position = Vector3(0, 4.05, -1.95)
	_box.add_child(_lid)
	var lid := ToyParts.new(0.4, 0.5)
	lid.box(Vector3(0, 0.12, 1.95), Vector3(4.2, 0.28, 4.2), Color("2fb84a"))
	_lid.add_child(lid.build())
	for k in COILS:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.75
		torus.outer_radius = 1.0
		torus.rings = 24
		torus.ring_segments = 8
		ring.mesh = torus
		ring.material_override = ToyParts.material(Color("dfe3ea") if k % 4 > 1 else Color("ff7412"), 0.3, 0.5)
		_box.add_child(ring)
		_coils.append(ring)
	_clown = Node3D.new()
	_box.add_child(_clown)
	var head := (load(TOY % "dino") as PackedScene).instantiate() as Node3D
	head.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 3.2 / 0.7), Vector3.ZERO)
	_clown.add_child(head)
	ToyLook.apply(head, ToyLook.Kind.DRIVER)
	_boing = AudioStreamPlayer3D.new()
	_boing.stream = load("res://assets/sfx/pop.wav")
	_boing.bus = &"Effects"
	_boing.unit_size = 10.0
	_boing.max_distance = 60.0
	_boing.pitch_scale = 0.6
	_boing.position = Vector3(0, 4, 0)
	_box.add_child(_boing)

## The jack jumps out and stays up for some seconds (the last domino falls against its box).
func pop_jack(seconds: float) -> void:
	_called = seconds

func _bounce_jack(delta: float) -> void:
	if _box == null:
		return
	_scan_wait -= delta
	if _karts.is_empty() and _scan_wait <= 0.0:
		_scan_wait = 1.0
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	_called -= delta
	var near := _called > 0.0
	for kart in _karts:
		if is_instance_valid(kart) and (kart.get("sphere") as Node3D).global_position.distance_squared_to(jack) < jack_near * jack_near:
			near = true
	var want := 1.0 if near else 0.0
	if near and _up < 0.05 and _up_speed < 0.1:
		_boing.play()
	# A soft spring: shoots up, swings a few times, sinks back slowly.
	var stiff := 60.0 if near else 9.0
	_up_speed += ((want - _up) * stiff - _up_speed * (3.2 if near else 6.0)) * minf(delta, 0.04)
	_up = clampf(_up + _up_speed * minf(delta, 0.04), 0.0, 1.6)
	_lid.rotation.x = -2.1 * smoothstep(0.0, 0.35, _up)
	var top := lerpf(0.6, 6.4, _up)
	var sway := sin(_time * 5.0) * 0.35 * _up
	for k in _coils.size():
		var u := float(k) / COILS
		_coils[k].position = Vector3(sway * u * u, 0.4 + top * u, 0)
		_coils[k].scale = Vector3.ONE * 1.1
	_clown.position = Vector3(sway, 0.4 + top, 0)
	_clown.rotation.z = -sway * 0.3
	_clown.visible = _up > 0.03

# --- Lights and steam ----------------------------------------------------------------------

func _hang_bulbs() -> void:
	if bulbs.is_empty():
		return
	var ball := SphereMesh.new()
	ball.radius = 0.2
	ball.height = 0.46
	ball.radial_segments = 10
	ball.rings = 6
	for c in BULBS.size():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = ball
		multi.instance_count = int((bulbs.size() + BULBS.size() - 1 - c) / float(BULBS.size()))
		for k in multi.instance_count:
			multi.set_instance_transform(k, Transform3D(Basis.IDENTITY, bulbs[k * BULBS.size() + c]))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = BULBS[c]
		mat.emission_enabled = true
		mat.emission = BULBS[c]
		mat.emission_energy_multiplier = 3.2
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

func _make_steam() -> void:
	if steam.is_empty():
		return
	var ball := SphereMesh.new()
	ball.radius = 0.7
	ball.height = 1.4
	ball.radial_segments = 14
	ball.rings = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 0.8
	for k in 7:
		var puff := MeshInstance3D.new()
		puff.mesh = ball
		puff.material_override = mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		_puffs.append(puff)
