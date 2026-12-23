class_name SpaceLife extends Node3D
## What the Sternenbahn gets when it loads (the still things come from tools/track_space.gd): planets
## that look after the karts, Saturn's ring, a rocket that takes off and comes back, waving aliens,
## teddy astronauts, flying saucers, smiling stars, rocks, shooting stars.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var moon := Vector4()           ## middle and size (1 = as modelled)
@export var mars := Vector4()
@export var saturn := Vector4()
@export var rocket := Vector3.ZERO      ## its place on the landing pad
@export var gate := Transform3D()       ## middle of the star gate
@export var islands: Array[Transform3D] = []
@export var who := PackedStringArray()  ## which alien stands on each island
@export var stars := PackedVector4Array()

const MODEL := "res://assets/models/space/%s.glb"
const WAVE_NEAR := 26.0
const LAUNCH_NEAR := 26.0
const FLIGHT := 26.0                    ## seconds from lift-off to landing
const RING_TILT := 0.27
const RING := Vector2(17.5, 27.0)

class Toy:
	var root: Node3D
	var parts := {}
	var rest := {}
	var phase := 0.0
	var place := Transform3D()
	var near := 0.0
	var turn := 0.0

var _time := 0.0
var _karts: Array[Node3D] = []
var _scan := 0.0
var _aliens: Array[Toy] = []
var _stars: Array[Toy] = []
var _teddies: Array[Toy] = []
var _planets: Array[Toy] = []
var _saucers: Array[Toy] = []
var _earth: Toy
var _rocket: Toy
var _flight := -1.0
var _wait := 4.0
var _flame: MeshInstance3D
var _flame_mat: ShaderMaterial
var _smoke: GPUParticles3D
var _launch: AudioStreamPlayer3D
var _belt: Node3D
var _ring_rocks: Node3D
var _comet: MeshInstance3D
var _comet_left := 0.0
var _comet_from := Vector3.ZERO
var _comet_to := Vector3.ZERO
var _pips: Array[Node3D] = []           ## aliens standing on Mars

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_make_planets()
	_make_ring()
	_make_rocket()
	for k in islands.size():
		_aliens.append(_make(who[k], islands[k], k * 1.37))
	for k in stars.size():
		var at := stars[k]
		var star := _make("star", Transform3D(Basis.from_scale(Vector3.ONE * at.w), Vector3(at.x, at.y, at.z)), k * 0.9)
		_light_up(star, 0.55)
		_stars.append(star)
	_make_teddies()
	_make_saucers()
	_make_whirl()
	_make_rocks()
	_make_twinkle()
	_make_comet()
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	for p in _planets:
		_watch(p, delta)
	for a in _aliens:
		_wave(a, delta)
	for s in _stars:
		_swing(s)
	for t in _teddies:
		_drift(t)
	for k in _saucers.size():
		_hover(_saucers[k], k)
	_fly_rocket(delta)
	_fly_comet(delta)
	_belt.rotate_y(delta * 0.006)
	_ring_rocks.rotate_object_local(Vector3.UP, delta * 0.035)
	_earth.root.rotate_y(sin(_time * 0.2) * delta * 0.02)

# --- Making --------------------------------------------------------------------------------

func _make(kind: String, at: Transform3D, phase := 0.0, parent: Node3D = null) -> Toy:
	var t := Toy.new()
	t.phase = phase
	t.place = at
	t.root = (load(MODEL % kind) as PackedScene).instantiate() as Node3D
	t.root.transform = at
	(parent if parent else self).add_child(t.root)
	t.root.name = "%s_%d" % [kind.to_pascal_case(), t.root.get_index()]
	for node in t.root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		t.parts[String(part.name)] = part
		t.rest[String(part.name)] = part.transform
		var mat := part.mesh.surface_get_material(0) as BaseMaterial3D
		if mat:
			mat.roughness = 0.48
			mat.rim_enabled = true
			mat.rim = 0.35
			mat.rim_tint = 0.6
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.2
			mat.clearcoat_roughness = 0.35
	return t

## The toy shines a little in its own colours (a night light).
func _light_up(t: Toy, how_much: float) -> void:
	for part: MeshInstance3D in t.parts.values():
		var mat := part.mesh.surface_get_material(0) as BaseMaterial3D
		if mat and mat.albedo_texture:
			mat.emission_enabled = true
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color.WHITE
			mat.emission_energy_multiplier = how_much

func _make_planets() -> void:
	var kinds := ["moon", "mars", "saturn"]
	var glow: Array[Color] = [Color(0.8, 0.85, 1.0), Color(1.0, 0.5, 0.3), Color(1.0, 0.75, 0.4)]
	for k in 3:
		var v: Vector4 = [moon, mars, saturn][k]
		var ball := _make(kinds[k], Transform3D(Basis.from_scale(Vector3.ONE * v.w), Vector3(v.x, v.y, v.z)), k * 2.0)
		_light_up(ball, 0.16)
		for part: MeshInstance3D in ball.parts.values():
			var mat := part.mesh.surface_get_material(0) as BaseMaterial3D
			mat.roughness = 0.85
			mat.clearcoat_enabled = false
			mat.rim = 0.4
			mat.rim_tint = 0.5
		_planets.append(ball)
		var halo := OmniLight3D.new()
		halo.light_color = glow[k]
		halo.light_energy = 0.9
		halo.omni_range = 52.0
		halo.light_specular = 0.0
		halo.position = Vector3(v.x, v.y + 30.0, v.z)
		add_child(halo)
	# Two of the little green ones live on Mars.
	for spot: Array in [["alien_green", Vector3(0.62, 0.62, 0.48)], ["alien_blue", Vector3(-0.7, 0.5, 0.5)], ["alien_purple", Vector3(0.1, 0.8, -0.6)], ["alien_green", Vector3(-0.35, 0.72, -0.6)]]:
		var up := (spot[1] as Vector3).normalized()
		var x := up.cross(Vector3.BACK).normalized()
		if x.length() < 0.5:
			x = Vector3.RIGHT
		var frame := Basis(x, up, x.cross(up))
		if frame.z.dot(Vector3.BACK) < 0.0 and spot[1].z > 0.0:
			frame = Basis(-x, up, (-x).cross(up))
		var pip := _make(spot[0], Transform3D(frame.scaled_local(Vector3.ONE * 1.1), up * 14.7), _pips.size() * 2.1, _planets[1].root)
		_pips.append(pip.root)
		_aliens.append(pip)
	_earth = _make("earth", Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * 4.2), Vector3(-150, 34, -190)))
	_light_up(_earth, 0.2)
	for part: MeshInstance3D in _earth.parts.values():
		(part.mesh.surface_get_material(0) as BaseMaterial3D).rim = 1.0

func _make_ring() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 128
	for k in n + 1:
		var a := TAU * k / n
		for u: float in [0.0, 1.0]:
			var r := lerpf(RING.x, RING.y, u)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(u, float(k) / n))
			st.add_vertex(Vector3(cos(a) * r, 0, sin(a) * r))
	for k in n:
		for id: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(k * 2 + id)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/saturn_ring.gdshader")
	mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	# Low on the west side, where the karts jump over it, high on the other.
	var frame := Transform3D(Basis(Vector3.BACK, RING_TILT), Vector3(saturn.x, saturn.y, saturn.z))
	var ring := MeshInstance3D.new()
	ring.mesh = st.commit()
	ring.material_override = mat
	ring.transform = frame
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	_ring_rocks = Node3D.new()
	_ring_rocks.transform = frame
	add_child(_ring_rocks)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var spots: Array[Transform3D] = []
	var tones: Array[Color] = []
	for k in 260:
		var a := rng.randf() * TAU
		var r := lerpf(RING.x + 0.6, RING.y - 0.4, rng.randf())
		spots.append(Transform3D(_any_turn(rng).scaled(Vector3(rng.randf_range(0.8, 1.3), rng.randf_range(0.7, 1.1), 1.0) * rng.randf_range(0.1, 0.42)), Vector3(cos(a) * r, rng.randf_range(-0.3, 0.3), sin(a) * r)))
		tones.append(Color("e9b472").lerp(Color("c98aa0"), rng.randf()))
	_ring_rocks.add_child(_many(_rock(2), spots, tones, _rock_material()))

static func _any_turn(rng: RandomNumberGenerator) -> Basis:
	return Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)

func _many(mesh: Mesh, spots: Array[Transform3D], tones: Array[Color], mat: Material, custom := false) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = custom
	multi.mesh = mesh
	multi.instance_count = spots.size()
	for k in spots.size():
		multi.set_instance_transform(k, spots[k])
		multi.set_instance_color(k, tones[k])
		if custom:
			multi.set_instance_custom_data(k, Color(fposmod(k * 0.6180339, 1.0), 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = mat
	node.add_to_group(SurfaceLook.KEEP_GROUP)
	return node

func _rock_material() -> Material:
	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.albedo_color = Surf.of(Color.WHITE, Surf.ROCK)
	return SurfaceLook.toy(plain)

static func _rock(seed_value: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.55
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 18
	ball.rings = 10
	var arrays := ball.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k in verts.size():
		var p := verts[k]
		verts[k] = p * (1.0 + 0.55 * noise.get_noise_3dv(p * 1.6))
	arrays[Mesh.ARRAY_VERTEX] = verts
	var rough := ArrayMesh.new()
	rough.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(rough, 0)
	st.generate_normals()
	return st.commit()

## Rocks of all sizes in a wide belt round the track, most of them a little below the road.
func _make_rocks() -> void:
	_belt = Node3D.new()
	add_child(_belt)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for kind in 3:
		var spots: Array[Transform3D] = []
		var tones: Array[Color] = []
		for k in 70:
			var a := rng.randf() * TAU
			var r := rng.randf_range(108.0, 210.0)
			var size := rng.randf_range(0.8, 3.0) * (1.8 if rng.randf() < 0.14 else 1.0) * r / 130.0
			spots.append(Transform3D(_any_turn(rng).scaled_local(Vector3(1.0, rng.randf_range(0.65, 1.0), rng.randf_range(0.8, 1.2)) * size), Vector3(cos(a) * r, rng.randf_range(-34.0, 16.0), sin(a) * r - 16.0)))
			tones.append([Color("8a7fc0"), Color("b088b8"), Color("6f86c0")][rng.randi() % 3])
		_belt.add_child(_many(_rock(kind + 5), spots, tones, _rock_material()))
	# A few deep below the road, so the space under it has depth.
	var low: Array[Transform3D] = []
	var low_tones: Array[Color] = []
	for k in 46:
		low.append(Transform3D(_any_turn(rng).scaled(Vector3.ONE * rng.randf_range(0.7, 3.2)), Vector3(rng.randf_range(-100, 100), rng.randf_range(-70.0, -18.0), rng.randf_range(-115, 85))))
		low_tones.append([Color("8a7fc0"), Color("7f93d0"), Color("c08ab0")][k % 3])
	add_child(_many(_rock(9), low, low_tones, _rock_material()))

func _make_twinkle() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var card := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/twinkle.gdshader")
	var spots: Array[Transform3D] = []
	var tones: Array[Color] = []
	for k in 240:
		var d := Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized()
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(5.0, 15.0) * (1.8 if k % 12 == 0 else 1.0)), d * 620.0))
		tones.append([Color(1.0, 0.95, 0.8), Color(0.7, 0.85, 1.0), Color(1.0, 0.75, 0.9), Color(0.75, 1.0, 0.95)][k % 4])
	var node := _many(card, spots, tones, mat, true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _make_teddies() -> void:
	for spot: Array in [[Vector3(24, 9.5, -14), 1.5], [Vector3(-30, 11.0, -92), 1.7], [Vector3(-27, 9.0, 40), 1.4], [Vector3(66, 11.0, -92), 1.6], [Vector3(-92, 10.5, -42), 1.5]]:
		_teddies.append(_make("astronaut", Transform3D(Basis.from_scale(Vector3.ONE * float(spot[1])), spot[0]), _teddies.size() * 1.9))

func _make_saucers() -> void:
	for k in 3:
		var saucer := _make("ufo", Transform3D(Basis.IDENTITY, Vector3(0, 20, 0)), k * 2.1)
		var pilot := _make(["alien_purple", "alien_green", "alien_blue"][k], Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3(0, 1.32, 0)), k, saucer.root)
		saucer.parts["pilot"] = pilot.root
		var dome := SphereMesh.new()
		dome.radius = 1.62
		dome.height = 3.6
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.6, 0.92, 1.0, 0.16)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.03
		glass.metallic_specular = 0.9
		glass.rim_enabled = true
		glass.rim = 1.0
		glass.rim_tint = 0.2
		var cover := MeshInstance3D.new()
		cover.mesh = dome
		cover.material_override = glass
		cover.position = Vector3(0, 1.5, 0)
		cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		saucer.root.add_child(cover)
		var beam := MeshInstance3D.new()
		beam.mesh = _funnel(0.9, 3.4, 11.0)
		beam.material_override = _light_material(1, [Color("7dffb0"), Color("ff9ae0"), Color("8fd8ff")][k], Color.WHITE, 1.2)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		saucer.root.add_child(beam)
		_saucers.append(saucer)

func _light_material(kind: int, a: Color, b: Color, strength: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/glow_disc.gdshader")
	mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("tint", a)
	mat.set_shader_parameter("tint2", b)
	mat.set_shader_parameter("strength", strength)
	return mat

## An open cone hanging down: UV.x = 0 at the top, 1 at the bottom.
static func _funnel(top: float, bottom: float, long: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 33:
		var a := TAU * k / 32.0
		for u: float in [0.0, 1.0]:
			st.set_normal(Vector3(cos(a), 0.2, sin(a)).normalized())
			st.set_uv(Vector2(u, k / 32.0))
			st.add_vertex(Vector3(cos(a) * lerpf(top, bottom, u), -long * u, sin(a) * lerpf(top, bottom, u)))
	for k in 32:
		for id: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(k * 2 + id)
	return st.commit()

func _make_whirl() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 9:
		for k in 65:
			var a := TAU * k / 64.0
			var d := 6.4 * r / 8.0
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(1.0 - r / 8.0, k / 64.0))
			st.add_vertex(Vector3(cos(a) * d, sin(a) * d, 0))
	for r in 8:
		for k in 64:
			var a := r * 65 + k
			for id: int in [a, a + 65, a + 1, a + 1, a + 65, a + 66]:
				st.add_index(id)
	var whirl := MeshInstance3D.new()
	whirl.mesh = st.commit()
	whirl.material_override = _light_material(0, Color("4fc8ff"), Color("ff6ad0"), 1.3)
	whirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	whirl.transform = gate
	add_child(whirl)

func _make_rocket() -> void:
	_rocket = _make("rocket", Transform3D(Basis(Vector3.UP, 0.5), rocket))
	_flame = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 13:
		var u := r / 12.0
		for k in 25:
			var a := TAU * k / 24.0
			var w := lerpf(0.95, 0.12, pow(u, 0.8)) + 0.5 * sin(u * PI) * (1.0 - u)
			st.set_normal(Vector3(cos(a), sin(a), 0.2).normalized())
			st.set_uv(Vector2(k / 24.0, u))
			st.add_vertex(Vector3(cos(a) * w, sin(a) * w, 9.0 * u))
	for r in 12:
		for k in 24:
			var a := r * 25 + k
			for id: int in [a, a + 25, a + 1, a + 1, a + 25, a + 26]:
				st.add_index(id)
	_flame.mesh = st.commit()
	_flame_mat = ShaderMaterial.new()
	_flame_mat.shader = preload("res://assets/shaders/jet.gdshader")
	_flame_mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	_flame.material_override = _flame_mat
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.9, 0))
	_flame.hide()
	_rocket.root.add_child(_flame)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.light_energy = 6.0
	glow.omni_range = 26.0
	glow.position = Vector3(0, -3, 0)
	_flame.add_child(glow)
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3.UP
	way.spread = 88.0
	way.flatness = 0.8
	way.initial_velocity_min = 4.0
	way.initial_velocity_max = 9.0
	way.damping_min = 3.0
	way.damping_max = 5.0
	way.gravity = Vector3(0, 0.7, 0)
	way.scale_min = 2.2
	way.scale_max = 4.6
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.anim_offset_max = 1.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.8, 0.5, 0.0), Color(1.0, 0.9, 0.85, 0.8), Color(0.85, 0.85, 1.0, 0.5), Color(0.8, 0.8, 1.0, 0.0)])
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
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.material = look
	_smoke = GPUParticles3D.new()
	_smoke.process_material = way
	_smoke.draw_pass_1 = quad
	_smoke.amount = 60
	_smoke.lifetime = 3.2
	_smoke.emitting = false
	_smoke.position = rocket + Vector3(0, 0.6, 0)
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke)
	_launch = AudioStreamPlayer3D.new()
	_launch.stream = load("res://assets/sfx/rumble.wav")
	_launch.bus = &"Effects"
	_launch.unit_size = 12.0
	_launch.max_distance = 90.0
	_launch.pitch_scale = 1.35
	_launch.position = rocket
	add_child(_launch)

func _make_comet() -> void:
	_comet = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in 2:
		var side := Vector3.UP if turn == 0 else Vector3.RIGHT
		for p: Array in [[side * 1.3, 1.0], [-side * 1.3, 1.0], [Vector3(0, 0, 46), 0.0]]:
			st.set_color(Color(0.8, 0.95, 1.0, p[1]))
			st.add_vertex(p[0])
	_comet.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	_comet.material_override = mat
	_comet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_comet.hide()
	add_child(_comet)

# --- Moving --------------------------------------------------------------------------------

func _nearest(at: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var ball := kart.get("sphere") as Node3D
		var node := ball if ball else kart
		var d := node.global_position.distance_to(at)
		if d < reach:
			reach = d
			best = node
	return best

## A planet slowly turns its face after the nearest kart and rocks a little.
func _watch(p: Toy, delta: float) -> void:
	var kart := _nearest(p.place.origin, 62.0)
	var want := p.turn
	if kart:
		var to := kart.global_position - p.place.origin
		want = atan2(to.x, to.z)
	p.turn = lerp_angle(p.turn, want, 1.0 - exp(-delta * 0.9))
	var size := p.place.basis.get_scale().x
	var bob := 0.35 * sin(_time * 0.5 + p.phase)
	p.root.transform = Transform3D((Basis(Vector3.UP, p.turn) * Basis(Vector3.RIGHT, 0.06 * sin(_time * 0.43 + p.phase)) * Basis(Vector3.BACK, 0.07 * sin(_time * 0.6 + p.phase))).scaled(Vector3.ONE * size), p.place.origin + Vector3(0, bob, 0))

## An alien turns to the karts, hops and waves with both arms.
func _wave(a: Toy, delta: float) -> void:
	var t := _time + a.phase
	var on_mars := a.root in _pips
	var kart := _nearest(a.root.global_position, WAVE_NEAR)
	a.near = move_toward(a.near, 1.0 if kart else 0.0, delta * 1.8)
	if kart and not on_mars:
		var to := kart.global_position - a.place.origin
		a.turn = lerp_angle(a.turn, angle_difference(a.place.basis.get_euler().y, atan2(to.x, to.z)), 1.0 - exp(-delta * 5.0))
	var hop := absf(sin(t * 5.2)) * 0.55 * a.near
	var breath := 1.0 + 0.02 * sin(t * 2.4)
	var squash := Vector3(2.0 - breath, breath, 2.0 - breath)
	var base := a.place.basis * Basis(Vector3.UP, a.turn)
	a.root.transform = Transform3D(base * Basis(Vector3.BACK, 0.07 * sin(t * 2.1)) * Basis.from_scale(squash), a.place.origin + base.y * hop)
	for e: Array in [["arm_l", 1.0], ["arm_r", -1.0]]:
		if a.parts.has(e[0]):
			var rest: Transform3D = a.rest[e[0]]
			var s: float = e[1]
			var lift := lerpf(-0.45 + 0.1 * sin(t * 1.7 + s), 0.75 + 0.45 * sin(t * 9.0 + s), a.near)
			(a.parts[e[0]] as Node3D).transform = Transform3D(rest.basis * Basis(Vector3.BACK, s * lift), rest.origin)

func _swing(s: Toy) -> void:
	var t := _time + s.phase
	var cam := get_viewport().get_camera_3d()
	var yaw := 0.0
	if cam:
		var to := cam.global_position - s.place.origin
		yaw = atan2(to.x, to.z)
	var hop := 1.0 + 0.06 * sin(t * 3.0)
	s.root.transform = Transform3D((Basis(Vector3.UP, yaw + 0.25 * sin(t * 0.8)) * Basis(Vector3.BACK, 0.22 * sin(t * 1.3))).scaled(s.place.basis.get_scale() * hop), s.place.origin + Vector3(0, 0.35 * sin(t * 1.1), 0))

func _drift(t: Toy) -> void:
	var u := _time * 0.35 + t.phase
	var at := t.place.origin + Vector3(1.2 * sin(u * 0.7), 0.8 * sin(u * 1.3), 1.2 * cos(u * 0.6))
	t.root.transform = Transform3D((Basis(Vector3.UP, u * 0.6) * Basis(Vector3.RIGHT, 0.45 * sin(u * 0.9)) * Basis(Vector3.BACK, 0.4 * sin(u * 0.7 + 1.0))).scaled(t.place.basis.get_scale()), at)
	for e: Array in [["arm_l", 1.0], ["arm_r", -1.0]]:
		var rest: Transform3D = t.rest[e[0]]
		var s: float = e[1]
		(t.parts[e[0]] as Node3D).transform = Transform3D(rest.basis * Basis(Vector3.BACK, s * (0.35 + 0.4 * sin(_time * 2.6 + t.phase + s))), rest.origin)

func _hover(u: Toy, k: int) -> void:
	var t := _time * 0.16 + k * 2.3
	var way: Vector3 = [Vector3(86.0 * sin(t), 0, 62.0 * sin(t * 2.0) - 20.0), Vector3(48.0 * sin(t * 1.3), 0, 40.0 * cos(t * 0.9) - 62.0), Vector3(70.0 * cos(t * 1.1), 0, 44.0 * sin(t * 1.7) + 8.0)][k]
	var at := way + Vector3(0, 21.0 + k * 3.5 + 1.2 * sin(_time * 1.4 + k), 0)
	# Over a planet it flies higher.
	for ball: Array in [[moon, 17.0], [mars, 15.0], [saturn, 14.0]]:
		var d := Vector2(at.x - ball[0].x, at.z - ball[0].z).length()
		at.y += (float(ball[0].y) + float(ball[1]) + 4.0 - 18.0) * 1.0 * (1.0 - smoothstep(float(ball[1]), float(ball[1]) + 14.0, d))
	var tilt := (at - u.root.position) if _time > 0.5 else Vector3.ZERO
	u.root.transform = Transform3D(Basis(Vector3.RIGHT, clampf(tilt.z * 0.9, -0.3, 0.3)) * Basis(Vector3.BACK, clampf(-tilt.x * 0.9, -0.3, 0.3)) * Basis(Vector3.UP, _time * 0.9), at)
	(u.parts["pilot"] as Node3D).rotation.y = -_time * 0.9 + sin(_time * 0.7) * 0.8

## The rocket stands until a kart drives by, takes off, flies one round over the track and lands.
func _fly_rocket(delta: float) -> void:
	if _flight < 0.0:
		_wait -= delta
		if _wait <= 0.0:
			for kart in _karts:
				if is_instance_valid(kart) and kart.get("sphere") is RigidBody3D:
					var ball := kart.get("sphere") as RigidBody3D
					if ball.linear_velocity.length() > 4.0 and ball.global_position.distance_to(rocket) < LAUNCH_NEAR + 14.0:
						_flight = 0.0
						_launch.play()
						break
		return
	_flight += delta
	var warm := 1.6
	var shake := Vector3.ZERO
	_flame.show()
	_smoke.emitting = _flight < 3.4 or _flight > FLIGHT - 2.4
	var u := clampf((_flight - warm) / (FLIGHT - warm), 0.0, 1.0)
	if _flight < warm:
		shake = Vector3(sin(_time * 61.0), 0, cos(_time * 53.0)) * 0.05
		_flame_mat.set_shader_parameter("power", 0.25 + 0.35 * _flight / warm)
		_rocket.root.transform = Transform3D(_rocket.place.basis, rocket + shake)
	else:
		var at := _rocket_way(u)
		var ahead := _rocket_way(minf(u + 0.004, 1.0)) - _rocket_way(maxf(u - 0.004, 0.0))
		# Nose up at both ends (it lands standing), nose forward between.
		var fly := smoothstep(0.1, 0.22, u) * (1.0 - smoothstep(0.72, 0.86, u))
		var nose := Vector3.UP.slerp(ahead.normalized(), fly) if ahead.length() > 0.001 and ahead.normalized().dot(Vector3.UP) > -0.98 else Vector3.UP
		var x := nose.cross(_rocket.place.basis.z).normalized()
		_rocket.root.transform = Transform3D(Basis(x, nose, x.cross(nose)), at)
		_flame_mat.set_shader_parameter("power", 1.0 if u < 0.85 else 0.6)
	if _flight >= FLIGHT:
		_flight = -1.0
		_wait = 9.0
		_flame.hide()
		_smoke.emitting = false
		_rocket.root.transform = _rocket.place

## Straight up, once round over the planets, and straight down again.
func _rocket_way(u: float) -> Vector3:
	var rise := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.7, 1.0, u))
	var climb := pow(rise, 1.4) * 46.0
	var out := smoothstep(0.12, 0.4, u) * (1.0 - smoothstep(0.6, 0.86, u))
	var a := TAU * smoothstep(0.1, 0.9, u) * 1.0
	return rocket + Vector3(sin(a) * 62.0 * out, climb + 5.0 * sin(a * 2.0) * out, (cos(a) - 1.0) * 24.0 * out - 6.0 * out)

func _fly_comet(delta: float) -> void:
	_comet_left -= delta
	if _comet_left <= -4.0:
		_comet_left = 1.5
		var a := fposmod(_time * 1.7, TAU)
		_comet_from = Vector3(cos(a) * 330.0, 150.0, sin(a) * 330.0)
		_comet_to = Vector3(cos(a + 1.1) * 330.0, 62.0, sin(a + 1.1) * 330.0)
		_comet.show()
	if _comet_left > 0.0:
		var u := 1.0 - _comet_left / 1.5
		_comet.look_at_from_position(_comet_from.lerp(_comet_to, u), _comet_to + (_comet_to - _comet_from))
		_comet.scale = Vector3.ONE * (0.2 + sin(u * PI))
	else:
		_comet.hide()
