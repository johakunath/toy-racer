class_name GardenWorld extends Node3D
## What lives in "Garten entdecken" (the still garden comes from tools/build_garden.gd): the oak's
## crown, flowers that bend away from the karts, washing in the wind, frogs that hop over the
## bridge, a hedgehog that curls up, leaves that fly when a kart drives through the pile, bees,
## butterflies, a rainbow over the sprinkler. At bedtime the lamps and fairy lights come on and
## fireflies rise. Nothing here has collision, and the headless checks do without it.

## The oak's limbs: where each one ends (from the foot of the tree) and how big its leaves grow.
const LIMBS := [
	[Vector3(12.5, 29, -5), 19.0], [Vector3(6, 32, 11), 18.0], [Vector3(-8, 30, 12), 19.0],
	[Vector3(-14, 28, -2), 18.0], [Vector3(-5, 31, -13), 19.0], [Vector3(1, 38, 0), 22.0],
]
const MOUND := 7.5               ## radius of the pile of leaves
const BEND_REACH := 3.4          ## metres round a kart in which flowers bend aside
const LEAF_COLORS: Array[Color] = [Color("e8641e"), Color("f2a01e"), Color("d9421c"), Color("ffc83a"), Color("a8541e"), Color("c9b02e")]
const WING_COLORS: Array[Color] = [Color("ff8a1e"), Color("4fb0ff"), Color("ffe04a"), Color("ff7ab8"), Color("ffffff"), Color("b07aff")]
const BULB_COLORS: Array[Color] = [Color("ff5a4a"), Color("ffd23c"), Color("4fc46a"), Color("4f9cff"), Color("ff7ac0")]

@export var tree := Vector3.ZERO
@export var hut := Vector3.ZERO           ## middle of the hut's floor
@export var leaves := Vector3.ZERO
@export var pond := Vector3.ZERO
@export var pond_radius := 14.0
@export var sprinkler := Vector3.ZERO
@export var washing := PackedVector3Array()   ## the two ends of the line
@export var windows := PackedVector4Array()  ## the house: x, y, width, height of each window ...
@export var house_z := 0.0                ## ... and where their glass is
@export var tunnel := Rect2()               ## the bean tunnel on the ground (x, z)
@export var beds := PackedVector3Array()

var _time := 0.0
var _asleep := false
var _lit := false                ## the evening lights are on
var _karts: Array[Node3D] = []
var _scan_wait := 0.0
var _flowers: Array[Node3D] = []
var _stands: Array[Transform3D] = []
var _bend: Array[Vector2] = []
var _frogs: Array[Dictionary] = []
var _hedgehog: Node3D
var _walk := 0.0
var _curl := 0.0
var _swirls: Array[GPUParticles3D] = []
var _fliers: Array[Dictionary] = []
var _bulbs: Array[StandardMaterial3D] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group(&"bedtime")
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_rng.seed = 5
	_grow_crown()
	_grow_beans()
	_hang_washing()
	_heap_leaves()
	_seat_frogs()
	_hedgehog = _model("hedgehog", 1.15)
	_send_fliers()
	_hang_lights()
	_rainbow()
	var flowers := get_parent().get_node_or_null("Flowers")
	if flowers:
		for node in flowers.get_children():
			_flowers.append(node as Node3D)
			_stands.append((node as Node3D).transform)
			_bend.append(Vector2.ZERO)

func _process(delta: float) -> void:
	_time += delta
	_scan_wait -= delta
	if _scan_wait <= 0.0:
		_scan_wait = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	var spots: Array[Vector3] = []
	for kart in _karts:
		if is_instance_valid(kart):
			spots.append(kart.call("ground_position"))
	_bend_flowers(spots, delta)
	_hop_frogs(spots, delta)
	_walk_hedgehog(spots, delta)
	_stir_leaves(spots)
	_fly()

func _model(model: String, size: float) -> Node3D:
	var node := (load("res://assets/models/garden/%s.glb" % model) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * size
	add_child(node)
	return node

static func _nearest(spots: Array[Vector3], to: Vector3) -> float:
	var best := INF
	for p in spots:
		best = minf(best, p.distance_to(to))
	return best

# --- The oak --------------------------------------------------------------------------------------

func _grow_crown() -> void:
	var clumps: Array[Transform3D] = []
	for limb: Array in LIMBS:
		var tip: Vector3 = limb[0]
		var size: float = limb[1]
		clumps.append(Transform3D(Basis(Vector3.UP, tip.x).scaled(Vector3(size * 1.25, size * 0.9, size * 1.25)), tree + tip - Vector3(0, size * 0.42, 0)))
	for k in 7:
		var a := TAU * k / 7.0 + 0.4
		clumps.append(Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3(15, 11, 15)), tree + Vector3(cos(a) * 17.0, 21.0 + 2.5 * sin(k * 2.3), sin(a) * 17.0)))
	Foliage.plant(self, clumps, [Foliage.Kind.BUSH], "summer", false, true)

## Leaves all over the arches of the bean tunnel; small gaps let the sun in.
func _grow_beans() -> void:
	var clumps: Array[Transform3D] = []
	var mid := tunnel.get_center()
	var half := tunnel.size.x * 0.5
	var rows := int(tunnel.size.y / 1.5)
	for j in rows:
		for k in 11:
			if (j * 5 + k * 3) % 13 == 0:
				continue
			var u := (k + 0.5 * (j % 2)) / 10.5
			var a := clampf((u - 0.2) / 0.6, 0.0, 1.0) * PI
			var out := Vector3(cos(a), sin(a), 0)
			var at := Vector3(mid.x + cos(a) * half, 3.0 + sin(a) * 4.4, tunnel.position.y + 0.4 + j * 1.5)
			if u < 0.2:
				at.y = 3.0 * u / 0.2
			elif u > 0.8:
				at.y = 3.0 * (1.0 - u) / 0.2
			var size := _rng.randf_range(1.7, 2.3)
			var y := (out + Vector3(0, 0.25, 0)).normalized()
			var x := y.cross(Vector3.FORWARD).normalized()
			clumps.append(Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * size), at - out * 0.1))
	Foliage.plant(self, clumps, [Foliage.Kind.BUSH], "summer", false, true)

# --- Flowers bend aside -----------------------------------------------------------------------------

func _bend_flowers(spots: Array[Vector3], delta: float) -> void:
	for k in _flowers.size():
		var at := _stands[k].origin
		var want := Vector2.ZERO
		for p in spots:
			if absf(p.y - at.y) > 2.0:
				continue
			var away := Vector2(at.x - p.x, at.z - p.z)
			var d := away.length()
			if d < BEND_REACH:
				want += away.normalized() * (1.0 - d / BEND_REACH) * 1.5
		if want == Vector2.ZERO and _bend[k].length_squared() < 0.0004:
			if _bend[k] != Vector2.ZERO:
				_bend[k] = Vector2.ZERO
				_flowers[k].transform = _stands[k]
			continue
		_bend[k] = _bend[k].lerp(want.limit_length(1.2), 1.0 - exp(-delta * (14.0 if want != Vector2.ZERO else 3.5)))
		var axis := Vector3(_bend[k].y, 0, -_bend[k].x)
		if axis.length() > 0.001:
			_flowers[k].transform = Transform3D(Basis(axis.normalized(), axis.length()) * _stands[k].basis, at)

# --- Washing ----------------------------------------------------------------------------------------

func _hang_washing() -> void:
	if washing.size() < 2:
		return
	var a := washing[0]
	var b := washing[1]
	var along := (b - a).normalized()
	var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var sag := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, 4.0 * u * (1.0 - u) * 1.3, 0)
	var parts := ToyParts.new(0.8)
	for side: float in [-2.0, 0.0, 2.0]:
		var shift := along.cross(Vector3.UP) * side
		for k in 14:
			var p: Vector3 = sag.call(k / 14.0)
			var q: Vector3 = sag.call((k + 1) / 14.0)
			var y := (q - p).normalized()
			var x := y.cross(Vector3.UP).normalized()
			parts.cylinder((p + q) * 0.5 + shift, 0.05, 0.05, p.distance_to(q) + 0.02, Color("f4f6fb"), Basis(x, y, x.cross(y)), 6)
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://assets/shaders/cloth.gdshader")
	# [place on the line, which string, pieces: [x, y from the top, width, height, colours in stripes]]
	var red := Color("e8382e")
	var white := Color("fbf8f0")
	var blue := Color("3b8beb")
	var yellow := Color("ffcf3a")
	var green := Color("49b85a")
	var pink := Color("ff8fbe")
	var things := [
		[0.13, 0.0, [[-2.6, 0.0, 5.2, 7.2, [red, white]]]],
		[0.33, -2.0, [[-1.6, 0.0, 3.2, 4.4, [yellow]], [-2.9, 0.0, 1.35, 1.9, [blue]], [1.55, 0.0, 1.35, 1.9, [blue]]]],
		[0.36, 2.0, [[-2.4, 0.0, 4.8, 6.6, [blue, white, green, white]]]],
		[0.52, 0.0, [[-1.5, 0.0, 3.0, 1.2, [green]], [-1.5, 1.2, 1.35, 4.2, [green]], [0.15, 1.2, 1.35, 4.2, [green]]]],
		[0.64, -2.0, [[-0.45, 0.0, 0.9, 2.4, [red, white]], [-0.45, 2.4, 1.7, 0.9, [red]]]],
		[0.7, -2.0, [[-0.45, 0.0, 0.9, 2.4, [red, white]], [-0.45, 2.4, 1.7, 0.9, [red]]]],
		[0.84, 0.0, [[-2.6, 0.0, 5.2, 7.0, [pink, white, yellow, white]]]],
		[0.62, 2.0, [[-1.5, 0.0, 3.0, 4.2, [pink]], [-2.7, 0.0, 1.25, 1.8, [white]], [1.45, 0.0, 1.25, 1.8, [white]]]],
	]
	for thing: Array in things:
		var node := MeshInstance3D.new()
		node.mesh = _cloth(thing[2])
		node.material_override = cloth
		var at: Vector3 = sag.call(thing[0])
		node.transform = Transform3D(turn, at + turn.z * float(thing[1]))
		node.extra_cull_margin = 2.0
		add_child(node)
		for x: float in [-0.8, 0.8]:
			parts.box(node.transform * Vector3(x, 0.05, 0), Vector3(0.16, 0.6, 0.2), BULB_COLORS[absi(int(at.z) + int(x)) % BULB_COLORS.size()], turn)
	add_child(parts.build())

static func _cloth(pieces: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var full := 0.0
	for piece: Array in pieces:
		full = maxf(full, float(piece[1]) + float(piece[3]))
	for piece: Array in pieces:
		var colors: Array = piece[4]
		var nx := maxi(3, int(float(piece[2]) / 0.4))
		var ny := maxi(3, int(float(piece[3]) / 0.4))
		for j in ny:
			for i in nx:
				for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var x := float(piece[0]) + float(piece[2]) * (i + corner.x) / nx
					var y := float(piece[1]) + float(piece[3]) * (j + corner.y) / ny
					st.set_color(colors[(j / 2) % colors.size()])
					st.set_uv2(Vector2(0, y / full))
					st.set_normal(Vector3.BACK)
					st.add_vertex(Vector3(x, -y, 0))
	st.index()
	return st.commit()

# --- The pile of leaves ----------------------------------------------------------------------------

static func _leaf_mesh(size: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector2] = [Vector2(0, -1), Vector2(0.34, -0.55), Vector2(0.62, -0.3), Vector2(0.45, 0.05), Vector2(0.6, 0.35), Vector2(0.28, 0.6), Vector2(0, 1),
		Vector2(-0.28, 0.6), Vector2(-0.6, 0.35), Vector2(-0.45, 0.05), Vector2(-0.62, -0.3), Vector2(-0.34, -0.55)]
	for k in rim.size():
		var p := rim[k]
		var q := rim[(k + 1) % rim.size()]
		for v: Vector2 in [Vector2.ZERO, p, q]:
			st.set_normal(Vector3(v.x * 0.5, 1, v.y * 0.3).normalized())
			st.add_vertex(Vector3(v.x, absf(v.x) * 0.35, v.y) * size)
	return st.commit()

static func _leaf_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	mat.metallic_specular = 0.12
	return mat

func _heap_leaves() -> void:
	var core := ToyParts.new(1.0)
	core.ball(leaves + Vector3(0, -0.6, 0), Vector3(MOUND - 1.4, 1.65, MOUND - 1.4), Color("b8621e"), Basis.IDENTITY, 2)
	add_child(core.build(false))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = _leaf_mesh(0.55)
	multi.instance_count = 2100
	for k in multi.instance_count:
		var r := MOUND * 1.35 * sqrt(_rng.randf())
		var a := _rng.randf() * TAU
		var flat := Vector2(cos(a), sin(a)) * r
		var y := 1.32 * sqrt(maxf(0.0, 1.0 - pow(r / (MOUND - 1.2), 2.0))) - 0.05 if r < MOUND - 1.2 else 0.03
		var tilt := Basis(Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized(), _rng.randf_range(0.0, 0.7))
		multi.set_instance_transform(k, Transform3D(tilt * Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.35)),
			leaves + Vector3(flat.x, maxf(y, 0.03) + _rng.randf_range(0.0, 0.25), flat.y)))
		multi.set_instance_color(k, LEAF_COLORS[_rng.randi() % LEAF_COLORS.size()])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = _leaf_material()
	add_child(node)
	# One swirl of flying leaves for each of two karts.
	for k in 2:
		var swirl := GPUParticles3D.new()
		swirl.amount = 70
		swirl.lifetime = 1.6
		swirl.emitting = false
		swirl.local_coords = false
		swirl.visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 25, 40))
		var process := ParticleProcessMaterial.new()
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		process.emission_sphere_radius = 1.4
		process.direction = Vector3.UP
		process.spread = 60.0
		process.initial_velocity_min = 4.0
		process.initial_velocity_max = 9.0
		process.gravity = Vector3(0, -7.0, 0)
		process.angular_velocity_min = -300.0
		process.angular_velocity_max = 300.0
		process.particle_flag_rotate_y = true
		process.damping_min = 1.0
		process.damping_max = 2.5
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
		ramp.colors = PackedColorArray(LEAF_COLORS)
		var texture := GradientTexture1D.new()
		texture.gradient = ramp
		process.color_initial_ramp = texture
		swirl.process_material = process
		swirl.draw_pass_1 = _leaf_mesh(0.4)
		swirl.material_override = _leaf_material()
		add_child(swirl)
		_swirls.append(swirl)

func _stir_leaves(spots: Array[Vector3]) -> void:
	for k in _swirls.size():
		var inside := k < spots.size() and Vector2(spots[k].x - leaves.x, spots[k].z - leaves.z).length() < MOUND
		if inside:
			_swirls[k].global_position = spots[k] + Vector3(0, 0.8, 0)
		_swirls[k].emitting = inside and (_karts[k] as Kart).speed() > 2.0 if k < _karts.size() and is_instance_valid(_karts[k]) else false

# --- Animals ----------------------------------------------------------------------------------------

func _seat_frogs() -> void:
	for k in 4:
		var x: float = pond.x + [-8.0, -2.8, 3.2, 8.4][k]
		var reach := sqrt(maxf(pond_radius * pond_radius - pow(x - pond.x, 2.0), 0.0)) * 0.62
		var frog := _model("frog", [1.0, 0.75, 1.15, 0.8][k])
		_frogs.append({"node": frog, "from": Vector3(x, 0.12, pond.z - reach), "to": Vector3(x, 0.12, pond.z + reach), "u": 1.0,
			"wait": 2.0 + k * 1.7, "size": frog.scale.x})

## A frog sits, then jumps in a high bow over the bridge to the other side.
func _hop_frogs(spots: Array[Vector3], delta: float) -> void:
	for frog in _frogs:
		var node: Node3D = frog["node"]
		var size: float = frog["size"]
		if float(frog["u"]) >= 1.0:
			var here: Vector3 = frog["to"]
			node.position = here + Vector3(0, 0.05 * sin(_time * 2.0 + here.x), 0)
			var breath := 1.0 + 0.03 * sin(_time * 5.0 + here.x)
			node.basis = Basis(Vector3.UP, 0.0 if here.z < pond.z else PI).scaled(Vector3(size, size * breath, size))
			if _asleep:
				continue
			frog["wait"] = float(frog["wait"]) - delta * (2.5 if _nearest(spots, pond) < pond_radius + 14.0 else 1.0)
			if float(frog["wait"]) <= 0.0:
				frog["to"] = frog["from"]
				frog["from"] = here
				frog["u"] = 0.0
		else:
			var u := minf(float(frog["u"]) + delta / 1.25, 1.0)
			frog["u"] = u
			var from: Vector3 = frog["from"]
			var to: Vector3 = frog["to"]
			node.position = from.lerp(to, u) + Vector3(0, 4.0 * u * (1.0 - u) * 6.5, 0)
			var stretch := 1.0 + 0.25 * sin(PI * u)
			node.basis = Basis(Vector3.UP, 0.0 if to.z > from.z else PI) * Basis(Vector3.RIGHT, lerpf(-0.8, 0.8, u)) * Basis.from_scale(Vector3(size, size / stretch, size * stretch))
			if u >= 1.0:
				frog["wait"] = _rng.randf_range(3.0, 8.0)

## The hedgehog trots round his pile of leaves; when a kart comes close he rolls into a ball.
func _walk_hedgehog(spots: Array[Vector3], delta: float) -> void:
	var r := MOUND + 2.6
	var at := leaves + Vector3(cos(_walk) * r, 0, sin(_walk) * r)
	var scared := _asleep or _nearest(spots, at) < 7.5
	_curl = move_toward(_curl, 1.0 if scared else 0.0, delta * (5.0 if scared else 1.5))
	if _curl < 0.05:
		_walk = fposmod(_walk + delta * 1.7 / r, TAU)
	var trot := absf(sin(_time * 7.0)) * 0.1 * (1.0 - _curl)
	var tuck := smoothstep(0.0, 1.0, _curl)
	_hedgehog.position = at + Vector3(0, trot + 0.15 * tuck, 0)
	_hedgehog.basis = Basis(Vector3.UP, -_walk) * Basis(Vector3.RIGHT, 0.95 * tuck) * Basis.from_scale(Vector3(1.15, 1.15 * (1.0 + 0.12 * tuck), 1.15 * (1.0 - 0.3 * tuck)))

func _send_fliers() -> void:
	for k in beds.size():
		for j in 2:
			var bee := _model("bee", 0.55)
			_fliers.append({"node": bee, "l": bee.find_child("wing_l", true, false), "r": bee.find_child("wing_r", true, false), "home": beds[k],
				"phase": k * 2.1 + j * 3.3, "speed": 0.9 + 0.13 * j, "high": 4.6 + j, "reach": 5.0 + 2.0 * j, "bee": true})
		for j in 3:
			var fly := _butterfly(WING_COLORS[(k * 3 + j) % WING_COLORS.size()])
			_fliers.append({"node": fly, "l": fly.get_child(1), "r": fly.get_child(2), "home": beds[k], "phase": k * 1.3 + j * 2.2,
				"speed": 0.42 + 0.07 * j, "high": 5.6 + 0.8 * j, "reach": 7.0 + 2.5 * j, "bee": false})

func _butterfly(color: Color) -> Node3D:
	var node := Node3D.new()
	var body := ToyParts.new(0.6)
	body.ball(Vector3.ZERO, Vector3(0.09, 0.09, 0.5), Color("2a2430"))
	node.add_child(body.build(false))
	for s: float in [1.0, -1.0]:
		var wing := ToyParts.new(0.6)
		wing.ball(Vector3(s * 0.55, 0, 0.28), Vector3(0.56, 0.02, 0.44), color)
		wing.ball(Vector3(s * 0.42, 0, -0.3), Vector3(0.42, 0.02, 0.36), color.lightened(0.25))
		wing.ball(Vector3(s * 0.72, 0.012, 0.34), Vector3(0.17, 0.02, 0.17), Color("fff6d8"))
		node.add_child(wing.build(false))
	add_child(node)
	return node

func _fly() -> void:
	for flier in _fliers:
		var node: Node3D = flier["node"]
		var is_bee: bool = flier["bee"]
		if _asleep:
			node.visible = false
			continue
		var place := func(t: float) -> Vector3:
			var a: float = t * float(flier["speed"]) + float(flier["phase"])
			return (flier["home"] as Vector3) + Vector3(sin(a) * float(flier["reach"]), float(flier["high"]) + sin(a * 2.7) * 0.8, sin(a * 1.7 + 0.8) * float(flier["reach"]) * 0.6)
		var at: Vector3 = place.call(_time)
		var way: Vector3 = place.call(_time + 0.1) - at
		way.y *= 0.4
		node.position = at
		var size := 0.55 if is_bee else 1.25
		node.basis = Basis.looking_at(-way.normalized() if way.length() > 0.001 else Vector3.BACK).scaled(Vector3.ONE * size)
		var flap := sin(_time * (55.0 if is_bee else 11.0) + float(flier["phase"])) * (0.5 if is_bee else 0.95) + 0.25
		(flier["l"] as Node3D).rotation.z = flap
		(flier["r"] as Node3D).rotation.z = -flap

# --- Light --------------------------------------------------------------------------------------------

func _rainbow() -> void:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(26, 13)
	quad.center_offset = Vector3(0, 6.5, 0)
	node.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/rainbow.gdshader")
	mat.set_shader_parameter("strength", 0.3)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = sprinkler
	node.name = "Rainbow"
	add_child(node)

func _hang_lights() -> void:
	# Explore turns these two up at bedtime (LampLight, BulbLight).
	for spec: Array in [["LampLight", Vector3(0, 15, 92), 42.0], ["BulbLight", hut + Vector3(0, 5.0, 0), 26.0]]:
		var lamp := OmniLight3D.new()
		lamp.name = spec[0]
		lamp.position = spec[1]
		lamp.omni_range = spec[2]
		lamp.light_color = Color("ffcf8a")
		lamp.light_energy = 0.0
		add_child(lamp)
	# Fairy lights from the hut's roof to the oak and round the platform.
	for color in BULB_COLORS:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.25
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.35
		_bulbs.append(mat)
	var ball := SphereMesh.new()
	ball.radius = 0.3
	ball.height = 0.72
	ball.radial_segments = 12
	ball.rings = 6
	var wire := ToyParts.new(0.9)
	var number := 0
	var roof := hut + Vector3(0, 6.2, 0)
	for ends: Array in [[tree + Vector3(3, 20.5, 1.5), roof + Vector3(-7.6, 0, 7.2)], [roof + Vector3(-7.6, 0, 7.2), roof + Vector3(7.6, 0, 7.2)],
			[roof + Vector3(7.6, 0, 7.2), hut + Vector3(8.6, 2.2, 16.0)], [tree + Vector3(2, 19, 3.5), hut + Vector3(-12.6, 2.2, 16.0)]]:
		var a: Vector3 = ends[0]
		var b: Vector3 = ends[1]
		var n := maxi(5, int(a.distance_to(b) / 1.7))
		var last := a
		for k in range(1, n + 1):
			var u := float(k) / n
			var p := a.lerp(b, u) - Vector3(0, 4.0 * u * (1.0 - u) * 1.5, 0)
			var y := (p - last).normalized()
			var x := y.cross(Vector3.FORWARD).normalized()
			wire.cylinder((p + last) * 0.5, 0.05, 0.05, p.distance_to(last) + 0.03, Color("2a5a34"), Basis(x, y, x.cross(y)), 5)
			if k < n:
				var bulb := MeshInstance3D.new()
				bulb.mesh = ball
				bulb.material_override = _bulbs[number % _bulbs.size()]
				bulb.position = p - Vector3(0, 0.4, 0)
				bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(bulb)
				number += 1
			last = p
	add_child(wire.build(false))

## Bedtime (called by Explore through the group "bedtime"): bees and butterflies are gone, the
## frogs sit still, the hedgehog sleeps, lights glow and fireflies rise from the lawn.
func go_to_bed() -> void:
	_asleep = true
	if DisplayServer.get_name() == "headless" or _lit:
		return
	# An orange evening sun.
	for sun in get_parent().find_children("*", "DirectionalLight3D", true, false):
		create_tween().tween_property(sun, "light_color", Color("ff9a5c"), 2.0)
	evening_falls()

## Fairy lights, warm windows, fireflies: at bedtime, or from the start when it is night.
func evening_falls() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_lit = true
	var tween := create_tween().set_parallel(true)
	for mat in _bulbs:
		tween.tween_property(mat, "emission_energy_multiplier", 4.0, 2.0)
	tween.tween_property((get_node("Rainbow") as MeshInstance3D).material_override, "shader_parameter/strength", 0.0, 2.0)
	# Warm light behind the windows of the house.
	var glow_glass := StandardMaterial3D.new()
	glow_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_glass.albedo_color = Color(1.0, 0.78, 0.42, 0.0)
	tween.tween_property(glow_glass, "albedo_color:a", 0.85, 2.5)
	for w in windows:
		var pane := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(w.z, w.w)
		pane.mesh = quad
		pane.material_override = glow_glass
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.position = Vector3(w.x, w.y, house_z)
		pane.rotation.y = PI
		add_child(pane)
	var flies := GPUParticles3D.new()
	flies.amount = 130
	flies.lifetime = 7.0
	flies.preprocess = 1.0
	flies.visibility_aabb = AABB(Vector3(-90, -5, -100), Vector3(180, 40, 200))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(45, 3, 35)
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = 0.3
	process.initial_velocity_max = 1.1
	process.spread = 180.0
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 1.2
	var curve := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.2, 1), Vector2(0.35, 0.3), Vector2(0.55, 1), Vector2(0.75, 0.3), Vector2(0.9, 0.9), Vector2(1, 0)]:
		curve.add_point(p)
	var texture := CurveTexture.new()
	texture.curve = curve
	process.scale_curve = texture
	flies.process_material = process
	var dot := SphereMesh.new()
	dot.radius = 0.16
	dot.height = 0.32
	dot.radial_segments = 8
	dot.rings = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("f4ff8a")
	glow.emission_enabled = true
	glow.emission = Color("eaff6a")
	glow.emission_energy_multiplier = 4.0
	dot.material = glow
	flies.draw_pass_1 = dot
	flies.position = Vector3(0, 4.5, 60)
	add_child(flies)
