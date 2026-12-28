class_name DinoLife extends Node3D
## What the Dino-Vulkan gets when it loads (the still things come from tools/track_dino.gd): the
## lava lake with its smoking cone that erupts now and then, the river's water, palms, ferns and
## trees, and the dinosaurs: they breathe, look around, chew, roar, fly and hatch.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var crater := Vector3.ZERO              ## middle of the lava lake, at its surface
@export var pool := Vector3.ZERO                ## where the stream of lava ends
@export var names := PackedStringArray()        ## which dinosaur stands at each of `places`
@export var places: Array[Transform3D] = []
@export var baby_names := PackedStringArray()
@export var babies: Array[Transform3D] = []     ## hatchlings in their eggs
@export var skull := Transform3D()
@export var palms := PackedVector4Array()       ## x, ground, z, height
@export var trees := PackedVector4Array()
@export var ferns := PackedVector4Array()       ## x, ground, z, size
@export var big_leaves := PackedVector4Array()

const MODEL := "res://assets/models/dinos/%s.glb"
const LAKE_R := 18.2
const CONE_H := 19.0            ## metres of the spatter cone over the lava
const CONE_R := 10.5
const CONE_TOP := 2.5
const CHUNK := 26.0
const EVERY := 13.0             ## seconds between two eruptions
const FLYERS := 4
const NOTICE := 26.0            ## metres: a dinosaur looks at a kart this near

## One dinosaur: its parts and what it is doing.
class Dino:
	var kind := ""
	var root: Node3D
	var parts := {}             ## name -> Node3D
	var rest := {}              ## name -> Transform3D
	var phase := 0.0
	var look := 0.0             ## how far its head is turned (radians)
	var excited := 0.0          ## 0..1: a kart is near

var _time := 0.0
var _dinos: Array[Dino] = []
var _babies: Array[Dino] = []
var _flyers: Array[Dino] = []
var _fountain: GPUParticles3D
var _burst: GPUParticles3D
var _glow: OmniLight3D
var _rumble: AudioStreamPlayer3D
var _roar: AudioStreamPlayer3D
var _karts: Array[Node3D] = []
var _scan := 0.0
var _next_eruption := 6.0
var _erupting := 0.0
var _roar_wait := 0.0

func _ready() -> void:
	set_process(false)
	if Surf.unseen():
		return
	_dress_land()
	_make_lava()
	_make_smoke()
	_plant()
	_wake_dinosaurs()
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	_erupt(delta)
	for d in _dinos:
		_live(d, delta)
	for d in _babies:
		_hatch(d, delta)
	for k in _flyers.size():
		_fly(_flyers[k], k)

# --- Ground, water, lava -------------------------------------------------------------------

func _dress_land() -> void:
	var land := get_parent().get_node_or_null("Land") as MeshInstance3D
	if land:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/jungle.gdshader")
		mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
		for tex: String in ["grass_detail", "grass_normal", "rock_detail", "rock_normal", "soil_detail"]:
			mat.set_shader_parameter(tex, SurfaceLook.texture(tex))
		mat.set_shader_parameter("crater", Vector2(crater.x, crater.z))
		mat.set_shader_parameter("lawn_stripes", 0.0)
		land.material_override = mat
	var river := get_parent().get_node_or_null("River") as MeshInstance3D
	if river:
		var water := ShaderMaterial.new()
		water.shader = preload("res://assets/shaders/toon_water.gdshader")
		water.set_shader_parameter("flow", Vector2(-0.15, 1.5))
		water.set_shader_parameter("shallow_color", Color(0.2, 0.68, 0.62))
		water.set_shader_parameter("deep_color", Color(0.02, 0.25, 0.32))
		water.set_shader_parameter("bed_color", Color(0.6, 0.5, 0.32))
		river.material_override = water
		river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _lava_material(path: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(path)
	mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	return mat

## A round sheet: UV.x = 0 at the rim, 1 in the middle.
static func _disc(radius: float, rings: int, spokes: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings + 1:
		for s in spokes:
			var a := TAU * s / spokes
			var d := radius * r / rings
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(1.0 - float(r) / rings, float(s) / spokes))
			st.add_vertex(Vector3(cos(a) * d, 0, sin(a) * d))
	for r in rings:
		for s in spokes:
			var a := r * spokes + s
			var b := r * spokes + (s + 1) % spokes
			for id: int in [a, a + spokes, b, b, a + spokes, b + spokes]:
				st.add_index(id)
	return st.commit()

func _still(mesh: Mesh, mat: Material, at: Vector3, shadow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _make_lava() -> void:
	var lava := _lava_material("res://assets/shaders/lava.gdshader")
	_still(_disc(LAKE_R, 34, 72), lava, crater).name = "LavaLake"
	_still(_disc(CONE_TOP * 1.15, 4, 20), lava, crater + Vector3(0, CONE_H - 1.0, 0)).name = "Vent"
	var cone := _still(_cone(), _cone_material(), crater, true)
	cone.name = "Cone"
	for spot: Array in [[crater + Vector3(0, 6.0, 0), 46.0, 5.0], [pool + Vector3(0, 2.2, 0), 17.0, 2.6]]:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.42, 0.12)
		light.omni_range = spot[1]
		light.light_energy = spot[2]
		light.omni_attenuation = 1.1
		light.light_specular = 0.3
		light.position = spot[0]
		add_child(light)
		if _glow == null:
			_glow = light
	_rumble = AudioStreamPlayer3D.new()
	_rumble.stream = LoopSound.of("rumble")
	_rumble.bus = &"Effects"
	_rumble.unit_size = 24.0
	_rumble.max_distance = 170.0
	_rumble.position = crater + Vector3(0, CONE_H, 0)
	add_child(_rumble)

func _cone_material() -> ShaderMaterial:
	var mat := _lava_material("res://assets/shaders/jungle.gdshader")
	for tex: String in ["grass_detail", "grass_normal", "rock_detail", "rock_normal", "soil_detail"]:
		mat.set_shader_parameter(tex, SurfaceLook.texture(tex))
	mat.set_shader_parameter("crater", Vector2(crater.x, crater.z))
	return mat

## The spatter cone: lumpy, with streams of lava down its sides (COLOR as in jungle.gdshader).
static func _cone() -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.16
	var rows := 30
	var around := 84
	var streams: Array[Vector2] = [Vector2(0.4, 0.34), Vector2(1.9, 0.26), Vector2(3.1, 0.36), Vector2(4.4, 0.28), Vector2(5.5, 0.3)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows + 1:
		var u := float(r) / rows
		for s in around + 1:
			var a := TAU * (s % around) / around
			var dir := Vector3(cos(a), 0, sin(a))
			var y := -1.2 + (CONE_H + 1.2) * u
			var d := lerpf(CONE_R, CONE_TOP, pow(u, 0.62))
			d += noise.get_noise_3d(dir.x * 6.0, y, dir.z * 6.0) * 1.9 * (1.0 - u * 0.65)
			var hot := 0.0
			for flow in streams:
				var off := absf(angle_difference(a, flow.x + 0.24 * sin(y * 0.55 + flow.x * 5.0)))
				hot = maxf(hot, 1.0 - smoothstep(flow.y * 0.25, flow.y, off * lerpf(1.6, 0.7, u)))
			if u > 0.93:
				hot = maxf(hot, 0.7)
			st.set_color(Color(1.0, 0.0, hot, 1.0))
			st.add_vertex(dir * (d - 0.35 * hot) + Vector3(0, y, 0))
	# Over the lip and down into the vent.
	for s in around + 1:
		var a := TAU * (s % around) / around
		st.set_color(Color(1, 0, 1, 1))
		st.add_vertex(Vector3(cos(a), 0, sin(a)) * CONE_TOP * 0.8 + Vector3(0, CONE_H - 1.6, 0))
	for r in rows + 1:
		for s in around:
			var a := r * (around + 1) + s
			for id: int in [a, a + 1, a + around + 1, a + 1, a + around + 2, a + around + 1]:
				st.add_index(id)
	st.generate_normals()
	return st.commit()

# --- Smoke and sparks ----------------------------------------------------------------------

func _curve(points: Array) -> CurveTexture:
	var curve := Curve.new()
	curve.max_value = 4.0
	for p: Vector2 in points:
		curve.add_point(p)
	var tex := CurveTexture.new()
	tex.curve = curve
	return tex

func _make_smoke() -> void:
	var top := crater + Vector3(0, CONE_H + 0.5, 0)
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3(0.22, 1.0, 0.1)
	way.spread = 9.0
	way.initial_velocity_min = 3.2
	way.initial_velocity_max = 4.6
	way.gravity = Vector3(0.32, 0.1, 0.12)
	way.damping_min = 0.12
	way.damping_max = 0.22
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.angular_velocity_min = -9.0
	way.angular_velocity_max = 9.0
	way.scale_min = 4.6
	way.scale_max = 6.8
	way.scale_curve = _curve([Vector2(0.0, 0.45), Vector2(0.35, 1.5), Vector2(1.0, 3.6)])
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 1.0
	way.anim_offset_max = 1.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.05, 0.16, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.5, 0.2, 0.0), Color(1.0, 0.5, 0.22, 0.95), Color(0.4, 0.33, 0.33, 0.95), Color(0.58, 0.54, 0.55, 0.7), Color(0.8, 0.77, 0.76, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	way.color_ramp = ramp
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = load("res://assets/fx/puffs.png")
	look.particles_anim_h_frames = 2
	look.particles_anim_v_frames = 2
	look.particles_anim_loop = false
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	var smoke := _particles(way, look, 60, 15.0, top)
	smoke.name = "Smoke"
	smoke.preprocess = 15.0
	smoke.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(110, 90, 100))
	_fountain = _sparks(26, 0.0, top)
	_burst = _sparks(150, 0.35, top)
	_burst.one_shot = true
	_burst.emitting = false

func _particles(way: ParticleProcessMaterial, look: Material, amount: int, life: float, at: Vector3) -> GPUParticles3D:
	var quad := QuadMesh.new()
	quad.material = look
	var node := GPUParticles3D.new()
	node.process_material = way
	node.draw_pass_1 = quad
	node.amount = amount
	node.lifetime = life
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

## Blobs of lava thrown out of the vent.
func _sparks(amount: int, bang: float, at: Vector3) -> GPUParticles3D:
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3.UP
	way.spread = 17.0 if bang == 0.0 else 27.0
	way.initial_velocity_min = 5.0 if bang == 0.0 else 9.0
	way.initial_velocity_max = 9.0 if bang == 0.0 else 17.0
	way.gravity = Vector3(0, -9.8, 0)
	way.scale_min = 0.25
	way.scale_max = 0.62 if bang == 0.0 else 0.95
	way.scale_curve = _curve([Vector2(0, 1), Vector2(0.7, 0.8), Vector2(1, 0.0)])
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 0.8
	var cool := Gradient.new()
	cool.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	cool.colors = PackedColorArray([Color(4.0, 2.4, 0.7), Color(3.2, 0.9, 0.12), Color(0.9, 0.1, 0.02)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = cool
	ramp.use_hdr = true
	way.color_ramp = ramp
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = look
	var node := _particles(way, look, amount, 2.4 if bang == 0.0 else 3.4, at)
	node.draw_pass_1 = ball
	node.explosiveness = bang if bang == 0.0 else 0.72
	node.visibility_aabb = AABB(Vector3(-28, -18, -28), Vector3(56, 44, 56))
	return node

## A rumble, a fountain of lava, brighter light. Nothing of it reaches the road.
func _erupt(delta: float) -> void:
	_next_eruption -= delta
	if _next_eruption <= 0.0:
		_next_eruption = EVERY + 3.0 * sin(_time)
		_erupting = 1.0
		_burst.restart()
		_rumble.pitch_scale = 0.75
		_rumble.play()
	_erupting = maxf(_erupting - delta * 0.35, 0.0)
	# It dies down with the lava, or the whole track would rumble all race long.
	_rumble.volume_db = linear_to_db(maxf(sqrt(_erupting), 0.001))
	if _erupting <= 0.0 and _rumble.playing:
		_rumble.stop()
	_glow.light_energy = 4.6 + 0.5 * sin(_time * 5.3) + 0.4 * sin(_time * 8.1) + 6.0 * _erupting

# --- Plants --------------------------------------------------------------------------------

func _plant() -> void:
	var green := ShaderMaterial.new()
	green.shader = preload("res://assets/shaders/palm.gdshader")
	var palm_meshes: Array[ArrayMesh] = [BeachLife._palm(3), BeachLife._palm(8), BeachLife._palm(14)]
	_sow(palms, palm_meshes, null, 0.0, true, "Palms")
	_sow(ferns, [_fern(1, green), _fern(2, green)], null, 62.0, false, "Ferns")
	_sow(big_leaves, [_big_plant(1, green, false), _big_plant(2, green, true)], null, 80.0, true, "BigLeaves")
	var spots: Array[Transform3D] = []
	for t in trees:
		spots.append(Transform3D(Basis(Vector3.UP, t.x * 1.7 + t.z).scaled(Vector3(1.12, 1.0, 1.12) * t.w), Vector3(t.x, t.y, t.z)))
	var holder := Node3D.new()
	holder.name = "Trees"
	add_child(holder)
	Foliage.plant(holder, spots, [Foliage.Kind.OAK, Foliage.Kind.LINDEN, Foliage.Kind.OAK, Foliage.Kind.LINDEN, Foliage.Kind.BLOSSOM], "jungle")

## Many copies of a few plants, in squares, so squares out of sight cost nothing.
func _sow(list: PackedVector4Array, meshes: Array[ArrayMesh], mat: Material, seen: float, shadow: bool, title: String) -> void:
	var chunks := {}
	for k in list.size():
		var p := list[k]
		var key := Vector3i(floori(p.x / CHUNK), floori(p.z / CHUNK), k % meshes.size())
		if not chunks.has(key):
			chunks[key] = []
		(chunks[key] as Array).append(p)
	for key: Vector3i in chunks:
		var here: Array = chunks[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = meshes[key.z]
		multi.instance_count = here.size()
		for k in here.size():
			var p: Vector4 = here[k]
			multi.set_instance_transform(k, Transform3D(Basis(Vector3.UP, p.x * 2.3 + p.z * 1.1).scaled(Vector3.ONE * p.w), Vector3(p.x, p.y, p.z)))
		var node := MultiMeshInstance3D.new()
		node.name = "%s_%d_%d_%d" % [title, key.x, key.y, key.z]
		node.multimesh = multi
		node.material_override = mat
		node.extra_cull_margin = 0.5
		if not shadow:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if seen > 0.0:
			node.visibility_range_end = seen + CHUNK * 0.7
		add_child(node)

static func _leaf_tri(st: SurfaceTool, points: Array, colors: Array, n: Vector3, sway: float, phase: float) -> void:
	for k in 3:
		st.set_color(colors[k])
		st.set_uv(Vector2(phase, sway))
		st.set_normal(n)
		st.add_vertex(points[k])

## A fern about 1 m wide: arching fronds with leaflets that get shorter toward the tip.
static func _fern(seed_value: int, mat: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in 10:
		var a := TAU * f / 10.0 * 3.0 + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var long := rng.randf_range(0.65, 0.95)
		var rise := rng.randf_range(0.75, 1.15)
		var rib := func(u: float) -> Vector3: return out * long * (0.25 * u + 0.75 * u * u) + Vector3(0, long * (rise * 1.5 * u - rise * 1.05 * u * u), 0)
		var tone := rng.randf_range(0.85, 1.15)
		var dark := Color(0.05 * tone, 0.27 * tone, 0.09 * tone)
		var light := Color(0.36 * tone, 0.66 * tone, 0.17 * tone)
		for k in 12:
			var u := 0.12 + 0.88 * k / 12.0
			var p0: Vector3 = rib.call(u)
			var p1: Vector3 = rib.call(minf(u + 0.09, 1.0))
			var along := (p1 - p0).normalized()
			var up := side.cross(along).normalized()
			if up.y < 0.0:
				up = -up
			var reach := long * 0.3 * pow(sin((0.16 + 0.84 * u) * PI), 0.8) + 0.02
			for e: float in [-1.0, 1.0]:
				var tip := p0 + side * e * reach + along * reach * 0.45 - up * reach * 0.25
				_leaf_tri(st, [p0 - along * long * 0.03, p0 + along * long * 0.055, tip], [dark, dark.lerp(light, 0.45), light], (up + side * e * 0.3).normalized(), u * u, f * 0.31)
		for k in 6:   # the rib
			var p0: Vector3 = rib.call(k / 6.0)
			var p1: Vector3 = rib.call((k + 1) / 6.0)
			_leaf_tri(st, [p0 - side * 0.011, p0 + side * 0.011, p1], [Color(0.3, 0.4, 0.14), Color(0.3, 0.4, 0.14), light], Vector3.UP, k / 6.0 * k / 6.0, f * 0.31)
	st.set_material(mat)
	return st.commit()

## A plant 1 m tall with broad, folded leaves; some carry a red and yellow flower.
static func _big_plant(seed_value: int, mat: Material, flower: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in 9:
		var a := TAU * f / 9.0 * 2.0 + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var inner := f >= 5
		var long := rng.randf_range(0.8, 1.0) * (0.85 if inner else 1.0)
		var steep := 1.5 if inner else rng.randf_range(0.75, 1.05)
		var rib := func(u: float) -> Vector3: return out * long * (0.35 * u + 0.5 * u * u) * (0.55 if inner else 1.0) + Vector3(0, long * (steep * 1.25 * u - (0.55 + steep * 0.35) * u * u), 0)
		var tone := rng.randf_range(0.85, 1.12)
		var dark := Color(0.03 * tone, 0.3 * tone, 0.13 * tone)
		var light := Color(0.25 * tone, 0.62 * tone, 0.2 * tone)
		var pale := Color(0.62 * tone, 0.8 * tone, 0.36 * tone)
		var steps := 9
		var width := func(u: float) -> float: return 0.012 if u < 0.22 else 0.012 + long * 0.21 * pow(sin(clampf((u - 0.22) / 0.78, 0.0, 1.0) * PI * 0.97 + 0.03), 0.7)
		for k in steps:
			var u0 := float(k) / steps
			var u1 := float(k + 1) / steps
			var p0: Vector3 = rib.call(u0)
			var p1: Vector3 = rib.call(u1)
			var along := (p1 - p0).normalized()
			var up := side.cross(along).normalized()
			if up.y < 0.0:
				up = -up
			var w0: float = width.call(u0)
			var w1: float = width.call(u1)
			for e: float in [-1.0, 1.0]:
				var q0 := p0 + side * e * w0 + up * w0 * 0.42
				var q1 := p1 + side * e * w1 + up * w1 * 0.42
				var n := (up - side * e * 0.42).normalized()
				var edge := light if k % 2 == 0 else light.lerp(dark, 0.3)
				_leaf_tri(st, [p0, q0, q1], [pale if u0 > 0.2 else dark, edge, edge], n, u0 * u0, f * 0.29)
				_leaf_tri(st, [p0, q1, p1], [pale if u0 > 0.2 else dark, edge, pale], n, u1 * u1, f * 0.29)
	if flower:
		for k in 9:
			var a := k * 2.4
			var y := 0.72 + k * 0.045
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var c := Color(0.95, 0.22, 0.12) if k % 3 != 2 else Color(1.0, 0.72, 0.1)
			var root := Vector3(0, y, 0)
			_leaf_tri(st, [root - side * 0.05, root + side * 0.05, root + out * 0.19 + Vector3(0, 0.12, 0)], [c * 0.7, c * 0.7, c], (Vector3.UP + out * 0.5).normalized(), 0.4, 0.5)
			_leaf_tri(st, [Vector3(0, 0, 0) - side * 0.012, Vector3(0, 0, 0) + side * 0.012, root], [Color(0.2, 0.4, 0.15), Color(0.2, 0.4, 0.15), Color(0.4, 0.5, 0.2)], out, 0.1, 0.5)
	st.set_material(mat)
	return st.commit()

# --- Dinosaurs -----------------------------------------------------------------------------

func _make(kind: String, at: Transform3D, phase: float) -> Dino:
	var d := Dino.new()
	d.kind = kind
	d.phase = phase
	d.root = (load(MODEL % kind) as PackedScene).instantiate() as Node3D
	d.root.name = "%s_%d" % [kind.capitalize(), get_child_count()]
	d.root.transform = at
	add_child(d.root)
	for node in d.root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		d.parts[String(part.name)] = part
		d.rest[String(part.name)] = part.transform
		var mat := part.mesh.surface_get_material(0) as BaseMaterial3D
		if mat:   # soft vinyl, like a big toy
			mat.roughness = 0.52
			mat.metallic_specular = 0.45
			mat.rim_enabled = true
			mat.rim = 0.22
			mat.rim_tint = 0.7
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.18
			mat.clearcoat_roughness = 0.35
	return d

func _wake_dinosaurs() -> void:
	for k in places.size():
		_dinos.append(_make(names[k], places[k], k * 1.9))
	for k in babies.size():
		_babies.append(_make(baby_names[k], babies[k], k * 0.7))
	for k in FLYERS:
		var flyer := _make("ptera", Transform3D(Basis.from_scale(Vector3.ONE * (0.8 + 0.12 * k)), crater), k * 2.0)
		_flyers.append(flyer)
	_make("skull", skull, 0.0)
	_roar = AudioStreamPlayer3D.new()
	_roar.bus = &"Effects"
	if ResourceLoader.exists("res://assets/sfx/dino.wav"):
		_roar.stream = load("res://assets/sfx/dino.wav")
	_roar.unit_size = 14.0
	_roar.max_distance = 70.0
	add_child(_roar)

## The kart nearest to a place, or null.
func _nearest(at: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var ball := kart.get("sphere") as Node3D
		var d := (ball if ball else kart).global_position.distance_to(at)
		if d < reach:
			reach = d
			best = ball if ball else kart
	return best

func _turn(d: Dino, part: String, turn: Basis) -> void:
	if d.parts.has(part):
		var rest: Transform3D = d.rest[part]
		(d.parts[part] as Node3D).transform = Transform3D(rest.basis * turn, rest.origin)

func _live(d: Dino, delta: float) -> void:
	var t := _time + d.phase
	var size := d.root.scale.x
	# Everybody looks round slowly, and at a kart that comes near.
	var want := 0.35 * sin(t * 0.31) * smoothstep(0.1, 0.6, absf(sin(t * 0.17)))
	var kart := _nearest(d.root.global_position, NOTICE * maxf(size, 0.8))
	var near := 0.0
	if kart:
		var to := d.root.global_transform.affine_inverse() * kart.global_position
		if to.z > 1.0:
			want = clampf(atan2(to.x, to.z), -0.6, 0.6)
			near = 1.0
	d.look = lerpf(d.look, want, 1.0 - exp(-delta * 2.2))
	d.excited = move_toward(d.excited, near, delta * (1.6 if near > 0.0 else 0.5))
	var breath := 1.0 + 0.012 * sin(t * 1.5)
	_turn(d, "body", Basis.from_scale(Vector3(breath, 1.0 + 0.008 * sin(t * 1.5 + 0.4), 1.0)))
	match d.kind:
		"brachio":
			_turn(d, "neck", Basis(Vector3.UP, d.look * 0.7) * Basis(Vector3.RIGHT, 0.05 + 0.05 * sin(t * 0.6) + 0.2 * d.excited))
			_turn(d, "tail", Basis(Vector3.UP, 0.16 * sin(t * 0.7)) * Basis(Vector3.RIGHT, 0.04 * sin(t * 0.9)))
		"trex":
			var roar := d.excited * smoothstep(-0.15, 0.5, sin(t * 2.0))
			_turn(d, "head", Basis(Vector3.UP, d.look * 0.8) * Basis(Vector3.RIGHT, -0.16 * roar + 0.03 * sin(t * 1.5)))
			_turn(d, "jaw", Basis(Vector3.RIGHT, 0.06 + 0.42 * roar + 0.05 * absf(sin(t * 1.1))))
			for e: Array in [["arm_l", 1.0], ["arm_r", -1.0]]:
				_turn(d, e[0], Basis(Vector3.RIGHT, 0.2 * sin(t * 3.1 + float(e[1])) - 0.5 * roar) * Basis(Vector3.UP, 0.12 * float(e[1]) * sin(t * 2.3)))
			_roar_wait -= delta
			if d.excited > 0.9 and roar > 0.5 and _roar_wait <= 0.0 and _roar.stream:
				_roar_wait = 9.0
				_roar.global_position = d.root.global_position + Vector3(0, 9.0 * size, 0)
				_roar.pitch_scale = randf_range(0.92, 1.05)
				_roar.play()
		_:
			# Triceratops and stegosaurus: heads down to the grass and up again, a nod for karts.
			var graze := smoothstep(-0.2, 0.5, sin(t * 0.45)) * (1.0 - d.excited)
			_turn(d, "head", Basis(Vector3.UP, d.look * 0.65) * Basis(Vector3.RIGHT, 0.2 * graze - 0.1 * d.excited + (0.03 + 0.05 * d.excited) * sin(t * (2.0 + 3.0 * d.excited))))

## A hatchling hides under half an eggshell, and pops up when somebody comes.
func _hatch(d: Dino, delta: float) -> void:
	var t := _time + d.phase * 2.7
	var kart := _nearest(d.root.global_position, 24.0)
	var peek := 1.0 if kart else smoothstep(-0.2, 0.25, sin(t * 0.55))
	d.excited = move_toward(d.excited, peek, delta * 1.9)
	var up := d.excited * d.excited * (3.0 - 2.0 * d.excited)
	var hop := absf(sin(t * 5.0)) * 0.12 * up if kart else 0.0
	var body: Transform3D = d.rest["body"]
	(d.parts["body"] as Node3D).transform = Transform3D(body.basis * Basis(Vector3.BACK, 0.09 * sin(t * 3.0) * up), body.origin + Vector3(0, hop - 0.82 * (1.0 - up), 0))
	var cap: Transform3D = d.rest["cap"]
	(d.parts["cap"] as Node3D).transform = Transform3D(cap.basis * Basis(Vector3.BACK, 0.16 * up + 0.07 * sin(t * 3.0 + 0.5) * up), cap.origin + Vector3(0, hop + 0.06 * up - 0.95 * (1.0 - up), 0))
	# A closed egg wobbles a little.
	d.root.basis = babies[_babies.find(d)].basis * Basis(Vector3.BACK, 0.05 * sin(t * 7.0) * (1.0 - up) * smoothstep(0.4, 1.0, sin(t * 0.9)))

func _fly(d: Dino, k: int) -> void:
	var middle: Vector3 = [crater, Vector3(-8, 0, -98), Vector3(20, 0, -20), crater][k]
	var r: float = [30.0, 24.0, 38.0, 44.0][k]
	var high: float = [23.0, 21.0, 19.0, 30.0][k]
	var way := 1.0 if k % 2 == 0 else -1.0
	var a := _time * 8.5 / r * way + d.phase
	var at := Vector3(middle.x, high + 2.0 * sin(_time * 0.37 + k), middle.z) + Vector3(cos(a), 0, sin(a)) * r
	var head := Vector3(-sin(a), 0.1 * sin(_time * 0.5 + k), cos(a)) * way
	var size := 0.95 + 0.14 * k
	d.root.transform = Transform3D((Basis.looking_at(head, Vector3.UP, true) * Basis(Vector3.BACK, -0.35 * way)).scaled_local(Vector3.ONE * size), at)
	# A few strong beats, then a long glide.
	var beat := smoothstep(-0.1, 0.6, sin(_time * 0.6 + k * 1.7))
	var flap := 0.14 + (0.5 * sin(_time * 5.2 + k)) * beat
	_turn(d, "wing_l", Basis(Vector3.BACK, flap))
	_turn(d, "wing_r", Basis(Vector3.BACK, -flap))
