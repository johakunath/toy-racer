class_name XmasLife extends Node3D
## What moves and burns in the Christmas room of the Weihnachtsrunde (the still things come from
## tools/track_xmas_room.gd): Santa's sleigh flies round the room, his toys skate on the pond, snow
## whirls in the globe, the rocking horse rocks, fire and candles flicker, the Christmas pyramid
## turns, a machine wraps toys as presents, nutcrackers and snowmen look after the karts.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var figures := 0                     ## children of the track named Figure0, Figure1 ...
@export var pond := Vector3.INF
@export var globe := Vector3.INF
@export var globe_r := 8.9
@export var horse := Vector3.INF
@export var hearth := Vector3.INF
@export var wreath := Vector3.INF
@export var pyramid := Vector3.INF
@export var machine := Transform3D()         ## x along its belt, the way the presents go
@export var flames := PackedVector4Array()   ## foot x, y, z and height

const TOY := "res://assets/models/toys/%s.glb"
const FLOORS: Array[Vector2] = [Vector2(6.6, 2.0), Vector2(5.0, 8.2), Vector2(3.6, 13.0), Vector2(2.3, 16.8)]   ## the pyramid's: radius, height
const PAPERS: Array[Color] = [Color("e3202c"), Color("2a7de1"), Color("2fae5a"), Color("ffbf1f"), Color("8a4fd8"), Color("ff7fb0")]
const RIDERS: Array[String] = ["hase", "loewe", "elch", "dino", "katze", "baer", "schnecke"]
const BELT := 1.7                 ## metres per second
const BELT_GAP := 3.4             ## metres from one toy to the next
const SEES := 34.0                ## metres from which a figure follows a kart
const FLIGHT := Vector3(-4, 15.5, -40)       ## middle of the sleigh's round
const FLIGHT_SIZE := Vector2(37, 27)
const SKATERS: Array[String] = ["robbe", "hase", "baer", "katze"]

var _time := 0.0
var _heads: Array[Node3D] = []
var _turns := PackedFloat32Array()
var _dancers: Array[Node3D] = []             ## gingerbread men sway
var _sleigh: Node3D
var _deer: Array[Node3D] = []
var _skaters: Array[Node3D] = []
var _horse: Node3D
var _discs: Array[Node3D] = []
var _wings: Node3D
var _goods: Array[Node3D] = []
var _parcels: Array[Node3D] = []
var _fire: OmniLight3D
var _candles: OmniLight3D
var _karts: Array[Node3D] = []
var _scan := 0.0

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	for k in figures:
		var figure := get_parent().get_node_or_null("Figure%d" % k) as Node3D
		if figure == null:
			continue
		var head := figure.find_child("head", true, false) as Node3D
		if head:
			_heads.append(head)
		else:
			_dancers.append(figure)
	_turns.resize(_heads.size())
	_make_sleigh()
	_make_skaters()
	_make_globe()
	_make_horse()
	_make_flames()
	_make_pyramid()
	_load_machine()
	set_process(true)

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_karts.clear()
		for kart in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(kart as Node3D)
	_look_round(delta)
	for k in _dancers.size():
		var t := _time * 3.1 + k * 1.9
		_dancers[k].rotation.z = 0.11 * sin(t)
		_dancers[k].scale.y = _dancers[k].scale.x * (1.0 + 0.05 * absf(sin(t)))
	_fly()
	for k in _skaters.size():
		# Long eights over the ice, each a little behind the other.
		var a := _time * 0.62 + k * TAU / _skaters.size()
		var at := Vector3(sin(a) * 4.1, 0.0, sin(a * 2.0) * 2.5)
		var way := Vector3(cos(a) * 4.1, 0.0, cos(a * 2.0) * 5.0)
		_skaters[k].position = pond + at
		_skaters[k].rotation = Vector3(0.12, atan2(way.x, way.z), 0.2 * sin(_time * 2.6 + k))
	if _horse:
		var rock := 0.17 * sin(_time * 2.0)
		_horse.transform = Transform3D(Basis(Vector3.UP, 1.1) * Basis(Vector3.RIGHT, rock), horse + Vector3(0, 0.12, 0) + Basis(Vector3.UP, 1.1) * Vector3(0, 0, rock * 4.0))
	for k in _discs.size():
		_discs[k].rotation.y = _time * (0.42 if k % 2 == 0 else -0.5)
	if _wings:
		_wings.rotation.y = _time * 1.1
	_wrap()
	if _fire:
		_fire.light_energy = 7.0 + 1.0 * sin(_time * 9.0) + 0.8 * sin(_time * 23.0 + 1.0)
	if _candles:
		_candles.light_energy = 2.6 + 0.25 * sin(_time * 7.0) + 0.2 * sin(_time * 17.0)

func _look_round(delta: float) -> void:
	for k in _heads.size():
		var head := _heads[k]
		var stand := head.get_parent() as Node3D
		var near := SEES
		var want := 0.0
		for kart in _karts:
			var ball := kart.get("sphere") as Node3D if is_instance_valid(kart) else null
			if ball == null:
				continue
			var at := ball.global_position
			var far := at.distance_to(head.global_position)
			if far < near:
				near = far
				var to := stand.global_basis.inverse() * (at - head.global_position)
				want = clampf(atan2(to.x, to.z), -1.1, 1.1)
		_turns[k] = lerpf(_turns[k], want, 1.0 - exp(-delta * 6.0))
		head.basis = Basis(Vector3.UP, _turns[k]) * Basis(Vector3.BACK, 0.04 * sin(_time * 1.6 + k * 2.0))

func _toy(parent: Node3D, id: String, at: Vector3, height: float, yaw := 0.0) -> void:
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height / 0.7), at)
	parent.add_child(holder)
	holder.add_child((load(TOY % id) as PackedScene).instantiate())
	ToyLook.apply(holder, ToyLook.Kind.DRIVER)

func _model(parent: Node3D, path: String, at := Vector3.ZERO) -> Node3D:
	var node := (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate() as Node3D
	node.position = at
	parent.add_child(node)
	return node

# --- The sleigh ------------------------------------------------------------------------------

func _make_sleigh() -> void:
	_sleigh = Node3D.new()
	add_child(_sleigh)
	_model(_sleigh, "xmas/sleigh")
	_model(_sleigh, "xmas/santa", Vector3(0, 1.25, 0.35)).scale = Vector3.ONE * 0.85
	var parts := ToyParts.new(0.5, 0.35)
	# A sack full of presents behind him, reins to the reindeer.
	parts.ball(Vector3(0, 2.0, -1.1), Vector3(0.85, 1.05, 0.7), Surf.of(Color("9a5a2c"), Surf.LINEN))
	var colors: Array[Color] = [Color("3b8beb"), Color("ffc62e"), Color("3fbf5f"), Color("b04de0")]
	for k in 4:
		parts.box(Vector3(-0.45 + 0.3 * k, 3.0 + 0.25 * (k % 2), -1.15 + 0.2 * (k % 2)), Vector3.ONE * 0.62, Surf.of(colors[k], Surf.GIFT), Basis(Vector3(1, 1, 0.3).normalized(), k * 0.8))
	for s: float in [-1.0, 1.0]:
		for z in 2:
			var a := Vector3(s * 0.5, 2.3, 1.7) if z == 0 else Vector3(s * 0.85, 2.4, 5.5)
			var b := Vector3(s * 0.85, 2.4, 5.5) if z == 0 else Vector3(s * 0.85, 2.4, 9.3)
			var y := (b - a).normalized()
			var x := y.cross(Vector3.UP).normalized()
			parts.cylinder((a + b) * 0.5, 0.04, 0.04, a.distance_to(b), Surf.of(Color("e3202c"), Surf.SATIN), Basis(x, y, x.cross(y)), 6)
	_sleigh.add_child(parts.build())
	_toy(_sleigh, "elch", Vector3(-0.62, 1.55, -0.45), 1.3)
	for k in 4:
		var deer := _model(_sleigh, "xmas/reindeer", Vector3(-0.85 if k % 2 == 0 else 0.85, 0.2, 5.2 + (k / 2) * 3.9))
		_deer.append(deer)
	var trail := CPUParticles3D.new()
	trail.name = "StarDust"
	trail.amount = 90
	trail.lifetime = 3.0
	trail.local_coords = false
	trail.position = Vector3(0, 0.4, -2.6)
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	trail.emission_box_extents = Vector3(1.1, 0.2, 0.4)
	trail.gravity = Vector3(0, -0.7, 0)
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.9
	trail.spread = 180.0
	trail.scale_amount_min = 0.4
	trail.scale_amount_max = 1.4
	var dot := QuadMesh.new()
	dot.size = Vector2(0.24, 0.24)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.albedo_color = Color(2.6, 1.9, 0.7)
	dot.material = glow
	trail.mesh = dot
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.3))
	fade.add_point(Vector2(0.15, 1.0))
	fade.add_point(Vector2(1, 0.0))
	trail.scale_amount_curve = fade
	_sleigh.add_child(trail)

func _flight(a: float) -> Vector3:
	return FLIGHT + Vector3(cos(a) * FLIGHT_SIZE.x, 2.6 * sin(a * 2.0 + 0.6), sin(a) * FLIGHT_SIZE.y)

func _fly() -> void:
	var a := -_time * 0.27
	var at := _flight(a)
	var way := (_flight(a - 0.05) - at).normalized()
	var x := Vector3.UP.cross(way).normalized()
	var lean := Basis(way, -0.2)
	_sleigh.transform = Transform3D(lean * Basis(x, way.cross(x), way), at)
	for k in _deer.size():
		var t := _time * 7.0 + k * 1.4
		_deer[k].position.y = 0.2 + 0.2 * sin(t)
		_deer[k].rotation.x = 0.13 * cos(t)

# --- Skaters, globe, rocking horse -------------------------------------------------------------

func _make_skaters() -> void:
	if pond == Vector3.INF:
		return
	for id in SKATERS:
		var skater := Node3D.new()
		add_child(skater)
		_toy(skater, id, Vector3.ZERO, 1.7)
		_skaters.append(skater)

func _make_globe() -> void:
	if globe == Vector3.INF:
		return
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.72, 0.9, 1.0, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.03
	glass.metallic_specular = 0.9
	glass.rim_enabled = true
	glass.rim = 1.0
	glass.rim_tint = 0.2
	var ball := SphereMesh.new()
	ball.radius = globe_r
	ball.height = globe_r * 2.0
	ball.radial_segments = 48
	ball.rings = 24
	var shell := MeshInstance3D.new()
	shell.name = "Glass"
	shell.mesh = ball
	shell.material_override = glass
	shell.position = globe
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)
	var snow := CPUParticles3D.new()
	snow.name = "Snow"
	snow.amount = 110
	snow.lifetime = 6.0
	snow.preprocess = 6.0
	snow.position = globe + Vector3(0, 2.4, 0)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	snow.emission_sphere_radius = globe_r * 0.62
	snow.gravity = Vector3(0, -0.12, 0)
	snow.initial_velocity_min = 0.1
	snow.initial_velocity_max = 0.35
	snow.spread = 180.0
	snow.orbit_velocity_min = 0.0
	snow.tangential_accel_min = 0.05
	snow.tangential_accel_max = 0.12
	snow.scale_amount_min = 0.6
	snow.scale_amount_max = 1.5
	var dot := SphereMesh.new()
	dot.radius = 0.09
	dot.height = 0.18
	dot.radial_segments = 6
	dot.rings = 3
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(1.1, 1.15, 1.25)
	dot.material = white
	snow.mesh = dot
	add_child(snow)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.75, 0.88, 1.0)
	lamp.light_energy = 2.2
	lamp.omni_range = 13.0
	lamp.position = globe + Vector3(2.0, 5.0, 2.0)
	add_child(lamp)

func _make_horse() -> void:
	if horse == Vector3.INF:
		return
	_horse = Node3D.new()
	add_child(_horse)
	_model(_horse, "fair/horse_caramel", Vector3(0, -0.4, 0) * 2.6).scale = Vector3.ONE * 2.6
	var parts := ToyParts.new(0.5, 0.35)
	var wood := Surf.of(Color("d8202a"), Surf.PAINTED)
	for s: float in [-1.0, 1.0]:
		var last := Vector3.INF
		for k in 15:
			var a := lerpf(-0.62, 0.62, k / 14.0)
			var p := Vector3(s * 1.0, 8.2 * (1.0 - cos(a)), 8.2 * sin(a))
			if last != Vector3.INF:
				var y := (p - last).normalized()
				parts.cylinder((p + last) * 0.5, 0.27, 0.27, p.distance_to(last) + 0.06, wood, Basis(Vector3.RIGHT, y, Vector3.RIGHT.cross(y)), 12)
			last = p
	for z: float in [-2.2, 2.2]:
		parts.box(Vector3(0, 0.45, z), Vector3(2.4, 0.3, 0.6), Surf.of(Color("ffc62e"), Surf.PAINTED))
	_horse.add_child(parts.build())
	_toy(_horse, "loewe", Vector3(0, 3.7, -0.3), 3.2)

# --- Fire ---------------------------------------------------------------------------------------

func _make_flames() -> void:
	for k in flames.size():
		var f := flames[k]
		var quad := QuadMesh.new()
		quad.size = Vector2(f.w * (0.66 if f.w > 4.0 else 0.4), f.w)
		quad.center_offset = Vector3(0, f.w * 0.48, 0)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/flame.gdshader")
		mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
		mat.set_shader_parameter("phase", k * 1.73)
		var flame := MeshInstance3D.new()
		flame.name = "Flame"
		flame.mesh = quad
		flame.material_override = mat
		flame.position = Vector3(f.x, f.y, f.z)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
	if hearth != Vector3.INF:
		_fire = _light(hearth, Color(1.0, 0.52, 0.18), 46.0)
	if wreath != Vector3.INF:
		_candles = _light(wreath, Color(1.0, 0.7, 0.36), 24.0)

func _light(at: Vector3, color: Color, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.omni_range = reach
	light.omni_attenuation = 1.2
	add_child(light)
	return light

# --- Christmas pyramid, present machine --------------------------------------------------------------

## A present with a ribbon both ways and a bow, standing on `at`.
static func gift(parts: ToyParts, at: Vector3, size: Vector3, turn: Basis, k: int) -> void:
	var paper := Surf.of(PAPERS[k % PAPERS.size()], Surf.SATIN)
	var band := Surf.of(Color("fff4d8") if k % 2 else Color("ffc81e"), Surf.SATIN)
	parts.box(at + turn * Vector3(0, size.y * 0.5, 0), size, paper, turn)
	parts.box(at + turn * Vector3(0, size.y * 0.5, 0), Vector3(size.x * 0.18, size.y + 0.04, size.z + 0.04), band, turn)
	parts.box(at + turn * Vector3(0, size.y * 0.5, 0), Vector3(size.x + 0.04, size.y + 0.04, size.z * 0.18), band, turn)
	var bow := size.x * 0.2
	for s: float in [-1.0, 1.0]:
		parts.ball(at + turn * Vector3(s * bow, size.y + bow * 0.5, 0), Vector3(bow, bow * 0.55, bow * 0.45), band, turn * Basis(Vector3.BACK, s * 0.45))
	parts.ball(at + turn * Vector3(0, size.y + bow * 0.4, 0), Vector3.ONE * bow * 0.42, band)

func _make_pyramid() -> void:
	if pyramid == Vector3.INF:
		return
	var wood := Surf.of(Color("a8683a"), Surf.VENEER_X)
	for k in FLOORS.size():
		var disc := Node3D.new()
		disc.position = pyramid + Vector3(0, FLOORS[k].y, 0)
		add_child(disc)
		var parts := ToyParts.new(0.5, 0.35)
		parts.cylinder(Vector3(0, -0.12, 0), FLOORS[k].x, FLOORS[k].x, 0.25, wood, Basis.IDENTITY, 48)
		parts.cylinder(Vector3(0, 2.0, 0), 0.28, 0.28, 4.4, Surf.of(Color("fbf4e6"), Surf.PAINTED), Basis.IDENTITY, 14)
		if k == 3:       # up there a ring of bells
			for q in 5:
				var a := TAU * q / 5.0
				var at := Vector3(cos(a) * 1.5, 1.1, sin(a) * 1.5)
				parts.turned(at - Vector3(0, 0.5, 0), PackedVector2Array([Vector2(0.6, 0.0), Vector2(0.42, 0.35), Vector2(0.34, 0.8), Vector2(0.05, 1.0)]), [Surf.of(Color("ffc81e"), Surf.BAUBLE)] as Array[Color], 12, true)
				parts.ball(at - Vector3(0, 0.55, 0), Vector3.ONE * 0.16, Surf.of(Color("e3202c"), Surf.BAUBLE))
		disc.add_child(parts.build())
		var n: int = [6, 5, 5, 0][k]
		for q in n:
			var a := TAU * q / n
			var at: Vector3 = Vector3(cos(a), 0, sin(a)) * (FLOORS[k].x - float([1.7, 1.2, 1.0, 0.0][k]))
			var yaw := -a if k % 2 == 0 else PI - a      # they walk the way they turn
			match k:
				0:
					_toy(disc, RIDERS[q], at, 3.0, yaw + PI)
				1:
					_statue(disc, "nutcracker" if q % 2 == 0 else "gingerbread_man", at, 2.9, yaw + PI)
				2:
					_statue(disc, "snowman_small" if q % 2 == 0 else "reindeer", at, 2.1, yaw + PI)
		_discs.append(disc)
	_wings = Node3D.new()
	_wings.position = pyramid + Vector3(0, FLOORS[3].y + 4.9, 0)
	add_child(_wings)
	var fan := ToyParts.new(0.5, 0.3)
	fan.cylinder(Vector3(0, 0.3, 0), 0.7, 0.9, 0.8, wood, Basis.IDENTITY, 20)
	fan.ball(Vector3(0, 1.0, 0), Vector3.ONE * 0.6, Surf.of(Color("ffc81e"), Surf.BAUBLE), Basis.IDENTITY, 2)
	for k in 12:
		var turn := Basis(Vector3.UP, TAU * k / 12.0)
		fan.box(turn * Vector3(4.1, 0.3, 0), Vector3(6.4, 0.1, 1.7), Surf.of(Color("fbf4e6") if k % 2 else Color("e3202c"), Surf.PAINTED), turn * Basis(Vector3.RIGHT, 0.6))
	_wings.add_child(fan.build())

## A figure of the Christmas set, `tall` metres high whatever its model's size.
func _statue(parent: Node3D, id: String, at: Vector3, tall: float, yaw: float) -> void:
	var node := (load("res://assets/models/xmas/%s.glb" % id) as PackedScene).instantiate() as Node3D
	var high := 0.1
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.get_aabb()
		var lift := 0.0
		var up: Node3D = mesh
		while up and up != node:
			lift += up.position.y
			up = up.get_parent() as Node3D
		high = maxf(high, lift + box.end.y)
	node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * tall / high), at)
	parent.add_child(node)

func _load_machine() -> void:
	if machine == Transform3D():
		return
	for k in RIDERS.size():
		var stand := Node3D.new()
		add_child(stand)
		_toy(stand, RIDERS[k], Vector3.ZERO, 1.9, PI * 0.5)
		_goods.append(stand)
		var parts := ToyParts.new(0.5, 0.35)
		gift(parts, Vector3.ZERO, Vector3(1.7, 1.5, 1.6), Basis.IDENTITY, k)
		var parcel := parts.build()
		add_child(parcel)
		_parcels.append(parcel)

## In as a toy, out as a present; at the end of the belt it hops onto the heap.
func _wrap() -> void:
	var round := BELT_GAP * RIDERS.size()
	for k in _goods.size():
		var s := fposmod(_time * BELT + k * BELT_GAP, round) - 9.4
		var toy := s < 0.0
		_goods[k].visible = toy and s > -9.3
		_parcels[k].visible = not toy and s < 11.8
		var up := 1.82
		var x := s
		if s > 9.4:
			var u := (s - 9.4) / 2.4
			up = 1.82 + 1.4 * u * (2.0 - u) * 2.0 - 0.6 * u
			x = 9.4 + 3.0 * u
		var wobble := 0.06 * sin(_time * 8.0 + k)
		_goods[k].transform = machine * Transform3D(Basis(Vector3.BACK, wobble), Vector3(x, up + 0.08 * absf(sin(_time * 8.0 + k)), 0))
		var grow := 1.0 + 0.25 * exp(-maxf(s - 2.9, 0.0) * 2.5) * sin(maxf(s - 2.9, 0.0) * 9.0)
		_parcels[k].transform = machine * Transform3D(Basis(Vector3.BACK, -maxf(s - 9.4, 0.0) * 0.5).scaled(Vector3(1.0 / grow, grow, 1.0 / grow)), Vector3(x, up, 0))
