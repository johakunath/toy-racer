class_name BathLife extends Node3D
## What moves in the bathroom of the track Piratenbad (the still things come from tools/track_bath.gd):
## shark, whale, octopus and ducks in the tub, the captain's parrot, bubbles that pop when a kart drives
## into them, cannons that shoot bubbles, the turning drum with its washing, the tap and the shower,
## flags, and hats for the crew. Only to look at: nothing here has a collider, and nothing is built in
## the headless checks.

@export var water := Vector4.ZERO              ## x = height of the water
@export var hats := PackedVector4Array()       ## index in BathToys, height of the toy, 1 = captain
@export var cannons := PackedVector3Array()    ## muzzles
@export var flags := PackedVector3Array()      ## mast heads
@export var captain_ship := Vector4.ZERO       ## x, deck height, z, half length
@export var door := Transform3D.IDENTITY       ## the washing machine's glass
@export var drum := Transform3D.IDENTITY       ## middle of the drum, its axle along z
@export var watch := PackedVector4Array()      ## ducks on the rim: x, y, z, yaw
@export var palms := PackedVector4Array()      ## x, ground, z, height
@export var tap := Vector3.INF                 ## where the water leaves the tap
@export var boats := PackedVector4Array()      ## toy sailing boats: x, y, z, yaw
@export var rain := Vector3.INF                ## under the shower head

const MODEL := "res://assets/models/bath/%s.glb"
const DRUM_R := 8.2
const DRUM_HALF := 11.6
const BUBBLES := 54
const DUCKS := 6
const SPOUT := 16

class Toy:
	var root: Node3D
	var parts := {}
	var rest := {}

class Bubble:
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var size := 0.5
	var age := 0.0
	var life := 10.0
	var pop := -1.0
	var phase := 0.0

var _time := 0.0
var _scan := 0.0
var _karts: Array[Node3D] = []
var _shark: Toy
var _whale: Toy
var _octopus: Toy
var _parrot: Toy
var _ducks: Array[Toy] = []
var _sentries: Array[Toy] = []
var _boats: Array[Node3D] = []
var _bubbles: Array[Bubble] = []
var _bubble_mesh: MultiMesh
var _drum: Node3D
var _spout: Array[MeshInstance3D] = []
var _splash: Array[MeshInstance3D] = []
var _next_shot := 2.0
var _gun := 0
var _pop: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_rng.seed = 5
	_shark = _make("shark", 1.0)
	_whale = _make("whale", 1.05)
	_octopus = _make("octopus", 1.35)
	_octopus.root.transform = Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 1.35), Vector3(90, water.x - 0.3, -64))
	_parrot = _make("parrot", 1.3)
	for k in DUCKS:
		_ducks.append(_make("duck", 1.15 if k == 0 else 0.62))
	for w in watch:
		var duck := _make("duck", 1.2)
		duck.root.position = Vector3(w.x, w.y, w.z)
		duck.root.rotation.y = w.w
		_hat(duck.root, 2.95, 0.72, true)
		_sentries.append(duck)
	_hat(_ducks[0].root, 2.95, 0.72, true)
	_hat(_octopus.root, 4.55, 1.35, true)
	_dress_crew()
	_make_flags()
	_make_drum()
	_make_bubbles()
	_make_water()
	_plant_palms()
	for b in boats:
		_boats.append(_boat(Vector3(b.x, b.y, b.z), b.w, 1.5))
	for spot: Vector4 in [Vector4(21.5, 0, -64, 0.8), Vector4(50, 0, -58, 2.2)]:
		_boats.append(_boat(Vector3(spot.x, water.x - 0.25, spot.z), spot.w, 0.75))
	_pop = AudioStreamPlayer3D.new()
	_pop.stream = load("res://assets/sfx/pop.wav")
	_pop.bus = &"Effects"
	_pop.unit_size = 7.0
	_pop.volume_db = -8.0
	_pop.max_distance = 45.0
	_pop.max_polyphony = 3
	add_child(_pop)
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	_swim(delta)
	_fly_parrot()
	_float_bubbles(delta)
	_fire(delta)
	_drum.rotate_object_local(Vector3.BACK, delta * (1.1 + 0.8 * sin(_time * 0.35)))
	for k in _spout.size():
		var u := fposmod(_time * 0.9 + float(k) / SPOUT, 1.0)
		var on := smoothstep(0.1, 0.5, sin(_time * 0.8))
		var a := k * 2.4
		var top := _whale.root.transform * Vector3(0, 2.8, 0.3)
		_spout[k].position = top + Vector3(cos(a) * u * 1.5, 7.0 * u * (1.35 - u) * (0.6 + 0.4 * on), sin(a) * u * 1.5)
		_spout[k].scale = Vector3.ONE * (0.2 + 0.4 * u) * on * smoothstep(1.0, 0.8, u)
	for k in _splash.size():
		var u := fposmod(_time * 1.1 + k * 0.618, 1.0)
		var a := k * 2.4
		_splash[k].position = Vector3(tap.x + cos(a) * (0.7 + u * 1.9), water.x + 0.9 * sin(u * PI), tap.z + sin(a) * (0.7 + u * 1.9))
		_splash[k].scale = Vector3.ONE * (0.55 - 0.4 * u)

# --- Models --------------------------------------------------------------------------------

func _make(kind: String, size: float) -> Toy:
	var t := Toy.new()
	t.root = (load(MODEL % kind) as PackedScene).instantiate() as Node3D
	t.root.scale = Vector3.ONE * size
	add_child(t.root)
	t.root.name = "%s_%d" % [kind.to_pascal_case(), t.root.get_index()]
	for node in t.root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		t.parts[String(part.name)] = part
		t.rest[String(part.name)] = part.transform
		var mat := part.mesh.surface_get_material(0) as BaseMaterial3D
		if mat:   # wet rubber
			mat.roughness = 0.3
			mat.rim_enabled = true
			mat.rim = 0.3
			mat.rim_tint = 0.6
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.5
			mat.clearcoat_roughness = 0.15
	return t

func _turn(t: Toy, part: String, by: Basis) -> void:
	var node := t.parts.get(part) as Node3D
	if node:
		node.transform = (t.rest[part] as Transform3D) * Transform3D(by, Vector3.ZERO)

## A three-cornered hat with a gold edge (captain) or a red bandana, r wide, standing at height y.
func _hat(on: Node3D, y: float, r: float, captain: bool) -> void:
	var parts := ToyParts.new(0.8)
	if captain:
		var black := Surf.of(Color("23242c"), Surf.LINEN)
		var gold := Surf.of(Color("ffc21e"), Surf.METAL)
		parts.ball(Vector3(0, r * 0.22, 0), Vector3(r * 0.82, r * 0.72, r * 0.82), black)
		for k in 3:
			var a := PI * 0.5 + PI + TAU * k / 3.0
			var d := Vector3(cos(a), 0, sin(a))
			var turn := Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -0.42)
			parts.ball(d * r * 0.72 + Vector3(0, r * 0.4, 0), Vector3(r * 1.12, r * 0.62, r * 0.14), black, turn)
			parts.ball(d * r * 0.82 + Vector3(0, r * 0.9, 0), Vector3(r * 0.8, r * 0.1, r * 0.1), gold, turn)
		var front := Vector3(0, r * 0.45, r * 0.95)
		parts.ball(front, Vector3(r * 0.26, r * 0.24, r * 0.08), Color("fffaf0"))
		parts.ball(front + Vector3(0, -r * 0.2, 0), Vector3(r * 0.16, r * 0.12, r * 0.08), Color("fffaf0"))
		for e: float in [-1.0, 1.0]:
			parts.ball(front + Vector3(e * r * 0.1, r * 0.02, r * 0.07), Vector3.ONE * r * 0.06, Color("23242c"))
	else:
		var red := Surf.of(Color("d92c22"), Surf.LINEN)
		parts.ball(Vector3(0, r * 0.05, -r * 0.05), Vector3(r * 1.02, r * 0.62, r * 1.02), red)
		for k in 8:
			var a := TAU * k / 8.0
			parts.ball(Vector3(cos(a) * r * 0.78, r * 0.4, sin(a) * r * 0.78 - r * 0.05), Vector3.ONE * r * 0.12, Color("fffaf0"))
		parts.ball(Vector3(r * 0.95, -r * 0.05, -r * 0.55), Vector3(r * 0.3, r * 0.2, r * 0.2), red)
		parts.ball(Vector3(r * 1.2, -r * 0.35, -r * 0.7), Vector3(r * 0.14, r * 0.36, r * 0.1), red)
	var holder := Node3D.new()
	holder.position.y = y
	holder.add_child(parts.build())
	on.add_child(holder)
	SurfaceLook.dress_things(holder)

func _dress_crew() -> void:
	var toys := get_parent().get_node_or_null("BathToys")
	if toys == null:
		return
	for h in hats:
		var toy := toys.get_child(int(h.x)) as Node3D
		if toy:
			_hat(toy, 0.655, 0.165, h.z > 0.5)

# --- In the tub ----------------------------------------------------------------------------

func _swim(_delta: float) -> void:
	var y := water.x
	# The shark goes round the treasure island, only its back and fin above the water.
	var a := _time * 0.3
	var middle := Vector3(75, y - 0.55, -88)
	var pos := middle + Vector3(cos(a) * 14.0, 0.25 * sin(_time * 0.9), sin(a) * 19.0)
	var ahead := Vector3(-sin(a) * 14.0, 0, cos(a) * 19.0)
	_shark.root.position = pos
	_shark.root.rotation = Vector3(0.05 * sin(_time * 0.9), atan2(ahead.x, ahead.z) + 0.1 * sin(_time * 3.2), 0.08 * sin(_time * 1.6))
	_turn(_shark, "tail", Basis(Vector3.UP, 0.42 * sin(_time * 3.2 - 0.8)))
	# The whale sways beside the ship and slaps its tail.
	_whale.root.position = Vector3(48.4, y - 0.7 + 0.35 * sin(_time * 0.7), -82 + 7.0 * sin(_time * 0.16))
	_whale.root.rotation = Vector3(0.08 * sin(_time * 0.7 + 1.0), PI * 0.5 + 1.1 + 0.4 * sin(_time * 0.16), 0.06 * sin(_time * 0.9))
	_turn(_whale, "tail", Basis(Vector3.RIGHT, 0.35 * sin(_time * 1.6)))
	# The octopus waves with every arm.
	_octopus.root.position.y = y - 0.3 + 0.3 * sin(_time * 1.1)
	for k in 6:
		_turn(_octopus, "arm%d" % k, Basis(Vector3.UP, 0.18 * sin(_time * 1.3 + k)) * Basis(Vector3(cos(k * 1.05), 0, -sin(k * 1.05)), 0.24 * sin(_time * 2.0 + k * 1.7)))
	# Mother duck and her five.
	for k in DUCKS:
		var d := _time * 0.12 + PI - (0.0 if k == 0 else 0.13 + k * 0.095)
		var p := Vector3(75.0 + cos(d) * 19.8, y, -88.0 + sin(d) * 24.6)
		var way := Vector3(-sin(d) * 19.8, 0, cos(d) * 24.6)
		var rock := sin(_time * 2.4 + k * 1.1)
		_ducks[k].root.position = p + Vector3(0, 0.1 * rock - 0.1, 0)
		_ducks[k].root.rotation = Vector3(0.05 * rock, atan2(way.x, way.z) + 0.12 * sin(_time * 1.3 + k), 0.09 * sin(_time * 1.9 + k))
	for k in _sentries.size():
		var near := _nearest(_sentries[k].root.position, 20.0)
		var hop := absf(sin(_time * 5.0 + k)) * 0.7 if near else 0.0
		_sentries[k].root.position.y = watch[k].y + hop
		_sentries[k].root.rotation.z = 0.07 * sin(_time * 1.4 + k)
	for k in _boats.size():
		if k < boats.size():
			continue
		_boats[k].position.y = y - 0.25 + 0.12 * sin(_time * 1.2 + k)
		_boats[k].rotation.z = 0.1 * sin(_time * 1.05 + k * 2.0)

func _nearest(at: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var d := (kart.get("sphere") as Node3D).global_position.distance_to(at)
		if d < reach:
			reach = d
			best = kart
	return best

func _fly_parrot() -> void:
	var a := -_time * 0.45
	var middle := Vector3(captain_ship.x, captain_ship.y + 13.0, captain_ship.z)
	_parrot.root.position = middle + Vector3(cos(a) * 11.0, sin(_time * 0.7) * 1.6, sin(a) * 17.0)
	var way := Vector3(sin(a) * 11.0, 0, -cos(a) * 17.0)
	_parrot.root.rotation = Vector3(0.0, atan2(way.x, way.z), -0.3)
	var flap := sin(_time * 9.0) * smoothstep(-0.7, 0.1, sin(_time * 0.9))
	_turn(_parrot, "wing_l", Basis(Vector3.BACK, 0.15 + 0.6 * flap))
	_turn(_parrot, "wing_r", Basis(Vector3.BACK, -0.15 - 0.6 * flap))

func _boat(at: Vector3, yaw: float, k: float) -> Node3D:
	var parts := ToyParts.new(0.4, 0.4)
	var red := Surf.of(Color("e3241b"), Surf.PAINTED)
	var wood := Surf.of(Color("d9a55c"), Surf.WOOD_X)
	parts.ball(Vector3(0, 0.55, 0), Vector3(1.35, 1.0, 3.3), red)
	parts.box(Vector3(0, 1.12, -0.1), Vector3(2.1, 0.5, 4.6), wood)
	parts.cylinder(Vector3(0, 4.4, 0.3), 0.1, 0.14, 6.6, wood)
	var white := Surf.of(Color("fffaf0"), Surf.LINEN)
	var tri := func(p: Vector3, q: Vector3, r: Vector3, color: Color) -> void:
		var n := (q - p).cross(r - p).normalized()
		parts.patch([p, q, r, r] as Array[Vector3], [n, n, n, n] as Array[Vector3], color, true)
	tri.call(Vector3(0.05, 1.9, 0.1), Vector3(0.7, 2.0, -3.0), Vector3(0.05, 7.4, 0.2), white)
	tri.call(Vector3(-0.05, 1.9, 0.6), Vector3(-0.5, 1.9, 2.9), Vector3(-0.05, 6.4, 0.5), Surf.of(Color("2f8be8"), Surf.LINEN))
	var node := parts.build()
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k), at)
	holder.add_child(node)
	add_child(holder)
	SurfaceLook.dress_things(holder)
	return holder

func _plant_palms() -> void:
	for k in palms.size():
		var p := palms[k]
		var node := MeshInstance3D.new()
		node.mesh = BeachLife._palm(3 + k * 5)
		node.transform = Transform3D(Basis(Vector3.UP, k * 2.4).scaled(Vector3.ONE * p.w), Vector3(p.x, p.y, p.z))
		add_child(node)

func _make_flags() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	for k in n + 1:
		var u := float(k) / n
		for v: float in [0.0, 1.0]:
			st.set_uv(Vector2(u, v * 0.4))
			st.set_normal(Vector3.BACK)
			st.set_color(Color("23242c"))
			st.add_vertex(Vector3(u * 3.4, (v - 0.5) * 1.9 * (1.0 - u * 0.35), 0))
	for k in n:
		for id: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(k * 2 + id)
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/flag.gdshader")
	for k in flags.size():
		var flag := MeshInstance3D.new()
		flag.mesh = mesh
		flag.material_override = mat
		flag.position = flags[k] + Vector3(0.1, -0.4, 0)
		flag.rotation.y = 0.5
		add_child(flag)
		var ball := ToyParts.new(0.3, 0.6)
		ball.ball(Vector3.ZERO, Vector3.ONE * 0.34, Surf.of(Color("ffc21e"), Surf.METAL))
		var knob := ball.build()
		knob.position = flags[k] + Vector3(0, 0.7, 0)
		add_child(knob)

# --- Washing machine -----------------------------------------------------------------------

func _make_drum() -> void:
	_drum = Node3D.new()
	_drum.transform = drum
	add_child(_drum)
	var parts := ToyParts.new(0.35, 0.2)
	var steel := Surf.of(Color("b9c4d0"), Surf.METAL)
	var dark := Surf.of(Color("4a5564"), Surf.METAL)
	var sides := 48
	for k in sides:
		var a := TAU * k / sides
		var b := TAU * (k + 1) / sides
		var da := Vector3(cos(a), sin(a), 0)
		var db := Vector3(cos(b), sin(b), 0)
		var z := Vector3(0, 0, DRUM_HALF)
		parts.patch([da * DRUM_R - z, db * DRUM_R - z, db * DRUM_R + z, da * DRUM_R + z] as Array[Vector3], [-da, -db, -db, -da] as Array[Vector3], steel)
		if k % 2 == 0:
			var c := (da + db).normalized()
			for q in 7:   # the holes
				parts.ball(c * (DRUM_R - 0.02) + Vector3(0, 0, (q - 3) * 3.1), Vector3(0.05, 0.3, 0.3), dark, Basis(Vector3.BACK, (a + b) * 0.5), 0)
	for k in 3:
		var a := TAU * k / 3.0
		parts.box(Vector3(cos(a), sin(a), 0) * (DRUM_R - 0.45), Vector3(1.3, 1.1, DRUM_HALF * 1.9), Surf.of(Color("38b8e0"), Surf.PLASTIC), Basis(Vector3.BACK, a))
	# The washing: socks, shirts, trousers. High enough that it never hides the road.
	var tones: Array[Color] = [Color("ff5a4a"), Color("ffc21e"), Color("4ab86a"), Color("4a8fe8"), Color("ff8fc0"), Color("ffffff"), Color("9a6ae8"), Color("ff9a3c"), Color("3fc4c4")]
	for k in 12:
		var a := TAU * k / 12.0 + 0.25
		var turn := Basis(Vector3.BACK, a) * Basis(Vector3.UP, k * 1.3) * Basis(Vector3.RIGHT, 0.4 * sin(k * 2.0))
		var at := Vector3(cos(a), sin(a), 0) * (DRUM_R - 1.15) + Vector3(0, 0, -9.0 + fposmod(k * 7.3, 18.0))
		var tone := Surf.of(tones[k % 9], Surf.WOOL)
		var other := Surf.of(tones[(k + 4) % 9], Surf.WOOL)
		if k % 3 == 0:   # a sock
			parts.ball(at, Vector3(0.45, 1.1, 0.45), tone, turn)
			parts.ball(at + turn * Vector3(0, -0.9, 0.45), Vector3(0.45, 0.42, 0.9), tone, turn)
			parts.ball(at + turn * Vector3(0, 0.85, 0), Vector3(0.5, 0.25, 0.5), other, turn)
		elif k % 3 == 1:   # a shirt
			parts.ball(at, Vector3(0.35, 1.1, 0.95), tone, turn)
			for e: float in [-1.0, 1.0]:
				parts.ball(at + turn * Vector3(0, 0.7, e * 1.0), Vector3(0.3, 0.4, 0.62), other, turn * Basis(Vector3.RIGHT, e * 0.5))
		else:   # trousers
			parts.ball(at + turn * Vector3(0, 0.7, 0), Vector3(0.38, 0.5, 0.8), tone, turn)
			for e: float in [-1.0, 1.0]:
				parts.ball(at + turn * Vector3(0, -0.3, e * 0.45), Vector3(0.32, 1.05, 0.38), tone, turn)
	_drum.add_child(parts.build(false))
	SurfaceLook.dress_things(_drum)
	# The glass in the open door.
	var bowl := SphereMesh.new()
	bowl.radius = 6.4
	bowl.height = 12.8
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.92, 1.0, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	glass.rim_enabled = true
	glass.rim = 0.8
	var pane := MeshInstance3D.new()
	pane.mesh = bowl
	pane.material_override = glass
	pane.transform = door * Transform3D(Basis.from_scale(Vector3(1, 1, 0.35)), Vector3.ZERO)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)

# --- Water and bubbles ---------------------------------------------------------------------

func _white_ball() -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 10
	ball.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.93, 0.98, 1.0)
	mat.roughness = 0.4
	mat.rim_enabled = true
	mat.rim = 0.6
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _make_water() -> void:
	for k in SPOUT:
		_spout.append(_white_ball())
	if tap != Vector3.INF:
		for k in 14:
			_splash.append(_white_ball())
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.95
		pipe.bottom_radius = 0.8
		pipe.height = tap.y - water.x + 0.2
		pipe.radial_segments = 24
		pipe.rings = 6
		pipe.cap_top = false
		pipe.cap_bottom = false
		var pour := ShaderMaterial.new()
		pour.shader = preload("res://assets/shaders/pour.gdshader")
		pour.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
		var stream := MeshInstance3D.new()
		stream.mesh = pipe
		stream.material_override = pour
		stream.position = Vector3(tap.x, (tap.y + water.x) * 0.5, tap.z)
		add_child(stream)
	if rain != Vector3.INF:
		var drop := CylinderMesh.new()
		drop.top_radius = 0.02
		drop.bottom_radius = 0.06
		drop.height = 1.1
		drop.radial_segments = 5
		drop.rings = 1
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_custom_data = true
		multi.mesh = drop
		multi.instance_count = 170
		var fall := rain.y - 6.2
		for k in multi.instance_count:
			var a := k * 2.39996
			var r := sqrt((k + 0.5) / multi.instance_count) * 5.0
			multi.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(cos(a) * r, 0, sin(a) * r)))
			multi.set_instance_custom_data(k, Color(_rng.randf(), 0.8 + 0.4 * _rng.randf(), 0, 0))
		multi.custom_aabb = AABB(Vector3(-9, -fall, -9), Vector3(18, fall + 2.0, 18))
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/shower.gdshader")
		mat.set_shader_parameter("fall", fall)
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = mat
		node.position = rain
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

func _make_bubbles() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 12
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/bubble.gdshader")
	mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	ball.material = mat
	_bubble_mesh = MultiMesh.new()
	_bubble_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_bubble_mesh.mesh = ball
	_bubble_mesh.instance_count = BUBBLES
	_bubble_mesh.custom_aabb = AABB(Vector3(-110, 0, -140), Vector3(230, 45, 180))
	for k in BUBBLES:
		var b := Bubble.new()
		_new_bubble(b)
		b.age = _rng.randf() * b.life
		b.at += b.speed * b.age
		_bubbles.append(b)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _bubble_mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## Bubbles rise from the tub, from the washing machine and from the wet tiles beside the road.
func _new_bubble(b: Bubble) -> void:
	b.age = 0.0
	b.pop = -1.0
	b.phase = _rng.randf() * TAU
	b.size = _rng.randf_range(0.28, 0.95)
	b.life = _rng.randf_range(9.0, 17.0)
	b.speed = Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.25, 0.7), _rng.randf_range(-0.5, 0.5))
	var pick := _rng.randf()
	if pick < 0.45:
		b.at = Vector3(_rng.randf_range(18, 97), water.x + 0.4, _rng.randf_range(-116, -56))
	elif pick < 0.7:
		b.at = drum.origin + Vector3(_rng.randf_range(-7, 7), _rng.randf_range(-2.0, 3.0), 14.0 * (1.0 if _rng.randf() < 0.5 else -1.0))
	else:
		b.at = Vector3(_rng.randf_range(-70, 95), 0.8, _rng.randf_range(-20, 6))
		b.speed.y *= 0.35

func _float_bubbles(delta: float) -> void:
	for k in BUBBLES:
		var b := _bubbles[k]
		b.age += delta
		if b.pop >= 0.0:
			b.pop += delta * 7.0
			if b.pop >= 1.0:
				_new_bubble(b)
		elif b.age > b.life:
			b.pop = 0.0
		else:
			b.speed.x = move_toward(b.speed.x, 0.4 * sin(_time * 0.3 + b.phase), delta * 2.0)
			b.speed.z = move_toward(b.speed.z, 0.4 * cos(_time * 0.27 + b.phase), delta * 2.0)
			b.at += (b.speed + Vector3(0.3 * sin(_time * 1.7 + b.phase), 0.15 * cos(_time * 2.1 + b.phase), 0)) * delta
			for kart in _karts:
				if is_instance_valid(kart) and (kart.get("sphere") as Node3D).global_position.distance_squared_to(b.at) < pow(b.size + 1.1, 2.0):
					b.pop = 0.0
					_pop.position = b.at
					_pop.pitch_scale = 1.9 - b.size
					_pop.play()
					break
		var size := b.size * smoothstep(0.0, 0.6, b.age)
		if b.pop >= 0.0:
			size = b.size * (1.0 + 0.5 * b.pop) if b.pop < 0.45 else 0.0
		_bubble_mesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), b.at))

## Now and then a cannon goes off: a fat bubble flies out over the water.
func _fire(delta: float) -> void:
	_next_shot -= delta
	if _next_shot > 0.0 or cannons.is_empty():
		return
	_next_shot = 1.3 + _rng.randf() * 1.4
	_gun = (_gun + 3) % cannons.size()
	var from := cannons[_gun]
	var b := _bubbles[_rng.randi() % BUBBLES]
	_new_bubble(b)
	b.at = from
	b.size = 1.15
	b.life = 7.0
	b.age = 0.4
	b.speed = Vector3(signf(from.x - captain_ship.x) * 6.5, 1.1, 0)
