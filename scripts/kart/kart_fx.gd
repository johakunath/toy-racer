class_name KartFx extends Node3D
## What a kart leaves behind and spits out: two jet flames with a warm light while it boosts, soft
## puffs of tyre smoke or dust, black skid lines while it drifts, a glow at the wheels while sparks
## charge. Only looks; it reads the kart and touches nothing (absent in headless runs).

const SKID_LIFE := 4.5         ## seconds until a skid line has faded
const SKID_STEP := 0.22        ## metres between its points
const SKID_POINTS := 70
const WHEEL := Vector3(0.36, 0.03, -0.42)

var kart: Kart
## Pictures only (tools/look_shot.gd): shows this effect on a standing kart. "" = read the kart.
var demo := ""

var _jets: Array[MeshInstance3D] = []
var _jet_material: ShaderMaterial
var _light: OmniLight3D
var _glow: OmniLight3D
var _power := 0.0
var _dust: Array[GPUParticles3D] = []
var _earthy := false
var _skid: MeshInstance3D
var _skid_mesh := ImmediateMesh.new()
var _lines: Array[Array] = [[], []]     ## per wheel: [left, right, age, strength] from old to new
static var _skid_material: StandardMaterial3D
static var _puff_quad: QuadMesh

static func attach(p_kart: Kart) -> KartFx:
	if Surf.unseen():
		return null
	var fx := KartFx.new()
	fx.kart = p_kart
	fx.name = "Fx"
	p_kart.container.add_child(fx)
	return fx

## A kart with two exhaust pipes blows its jets out of them.
func place_jets(pipes: Array[Vector3]) -> void:
	if pipes.size() != _jets.size():
		return
	for i in _jets.size():
		_jets[i].position = pipes[i]

func _ready() -> void:
	_build_jets()
	for trail in [kart.trail_left, kart.trail_right]:
		_soften(trail as GPUParticles3D)
	for side: float in [-1.0, 1.0]:
		var dust := GPUParticles3D.new()
		dust.amount = 26
		dust.position = Vector3(WHEEL.x * side, 0.05, WHEEL.z)
		dust.emitting = false
		_soften(dust)
		add_child(dust)
		_dust.append(dust)
	_skid = MeshInstance3D.new()
	_skid.name = "Skid"
	_skid.top_level = true
	_skid.mesh = _skid_mesh
	_skid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skid.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _skid_material == null:
		_skid_material = StandardMaterial3D.new()
		_skid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_skid_material.vertex_color_use_as_albedo = true
		_skid_material.albedo_color = Color(0.03, 0.03, 0.035)
		_skid_material.roughness = 0.7
		_skid_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_skid.material_override = _skid_material
	add_child(_skid)
	_look_around.call_deferred()

## Dust colour and whether the road is earth: from the world the kart drives in.
func _look_around() -> void:
	var air := get_tree().get_first_node_in_group(&"atmosphere") as Atmosphere
	var sandy := air != null and air.look == Atmosphere.Look.BEACH_DAY
	_earthy = sandy or (air != null and air.look in [Atmosphere.Look.GOLDEN_EVENING, Atmosphere.Look.JUNGLE])
	var smoke := Color(0.72, 0.5, 0.33, 0.55) if _earthy else Color(0.93, 0.94, 0.97, 0.5)
	if sandy:
		smoke = Color(0.95, 0.82, 0.58, 0.5)
	if Atmosphere.weather == Atmosphere.Weather.RAIN and air != null and air.falls() == WeatherFall.Kind.RAIN:
		_earthy = true   # the wheels throw up spray all the time
		smoke = Color(0.82, 0.9, 1.0, 0.4)
	for p: GPUParticles3D in [kart.trail_left, kart.trail_right] + _dust:
		(p.process_material as ParticleProcessMaterial).color = smoke

func _build_jets() -> void:
	_jet_material = ShaderMaterial.new()
	_jet_material.shader = preload("res://assets/shaders/jet.gdshader")
	_jet_material.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	for side: float in [-1.0, 1.0]:
		var jet := MeshInstance3D.new()
		jet.mesh = _jet_mesh()
		jet.material_override = _jet_material
		jet.position = Vector3(0.19 * side, 0.41, -0.52)
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jet.extra_cull_margin = 1.0
		jet.visible = false
		add_child(jet)
		_jets.append(jet)
	_light = _lamp(Color(1.0, 0.5, 0.16), Vector3(0, 0.45, -1.7), 4.0)
	_glow = _lamp(Color.WHITE, Vector3(0, 0.25, -0.75), 2.6)

func _lamp(color: Color, at: Vector3, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.position = at
	lamp.light_specular = 0.4
	lamp.visible = false
	add_child(lamp)
	return lamp

## An open cone along -Z: UV.y runs from the nozzle (0) to the tip (1).
static func _jet_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var sides := 14
	for r in rings:
		for s in sides:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var v := float(r + c.x) / rings
				var a := TAU * (s + c.y) / sides
				var wide := 0.12 * (1.0 + 0.7 * sin(v * 2.6)) * (1.0 - pow(v, 1.5))
				st.set_uv(Vector2(float(s + c.y) / sides, v))
				st.set_normal(Vector3(cos(a), sin(a), 0.0))
				st.add_vertex(Vector3(cos(a) * wide, sin(a) * wide, -v * 1.6))
	st.index()
	return st.commit()

## Round soft puffs that grow and fade in place of the small dots.
func _soften(p: GPUParticles3D) -> void:
	if _puff_quad == null:
		_puff_quad = QuadMesh.new()
		_puff_quad.size = Vector2(0.75, 0.75)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		mat.particles_anim_h_frames = 2
		mat.particles_anim_v_frames = 2
		mat.particles_anim_loop = false
		mat.albedo_texture = load("res://assets/fx/puffs.png")
		mat.proximity_fade_enabled = true
		mat.proximity_fade_distance = 0.35
		_puff_quad.material = mat
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0, 0.8, -0.6)
	process.spread = 32.0
	process.initial_velocity_min = 0.5
	process.initial_velocity_max = 1.4
	process.gravity = Vector3(0, 0.7, 0)
	process.damping_min = 0.6
	process.damping_max = 1.4
	process.angle_min = -180.0
	process.angle_max = 180.0
	process.angular_velocity_min = -50.0
	process.angular_velocity_max = 50.0
	process.anim_offset_min = 0.0
	process.anim_offset_max = 1.0
	process.scale_min = 0.6
	process.scale_max = 1.15
	process.scale_curve = _curve([Vector2(0, 0.3), Vector2(0.35, 0.8), Vector2(1, 1.25)])
	process.alpha_curve = _curve([Vector2(0, 0.0), Vector2(0.12, 1.0), Vector2(1, 0.0)])
	p.process_material = process
	p.draw_pass_1 = _puff_quad
	p.material_override = null
	p.lifetime = 0.8
	p.fixed_fps = 60
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _curve(points: Array[Vector2]) -> CurveTexture:
	var curve := Curve.new()
	curve.max_value = 1.5
	for p in points:
		curve.add_point(p)
	var tex := CurveTexture.new()
	tex.curve = curve
	return tex

func _process(delta: float) -> void:
	var boosting := kart.is_boosting() or demo == "boost"
	_power = move_toward(_power, 1.0 if boosting else 0.0, delta * (9.0 if boosting else 3.5))
	for jet in _jets:
		jet.visible = _power > 0.02
	_light.visible = _power > 0.02
	if _power > 0.02:
		_jet_material.set_shader_parameter("power", _power)
		_light.light_energy = _power * (1.7 + 0.4 * sin(Time.get_ticks_msec() * 0.045))
	var tier := kart.spark_tier if demo == "" else (3 if demo == "drift" else 0)
	_glow.visible = tier > 0
	if tier > 0:
		_glow.light_color = Kart.SPARK_COLORS[tier - 1]
		_glow.light_energy = 1.4 + 0.5 * tier
	var fast := kart.colliding and not kart.frozen and kart.speed() > 6.0
	for dust in _dust:
		dust.emitting = (_earthy and fast) or (kart.colliding and _power > 0.6 and not kart.frozen) or demo == "boost"
	_draw_skids(delta, (kart.drifting and kart.colliding and kart.speed() > 3.0))

func _draw_skids(delta: float, on: bool) -> void:
	var xform := kart.container.global_transform
	var changed := false
	for w in 2:
		var line := _lines[w]
		for point: Array in line:
			point[2] += delta
		while not line.is_empty() and float(line[0][2]) > SKID_LIFE:
			line.pop_front()
			changed = true
		if on:
			var mid := xform * Vector3(WHEEL.x * (w * 2.0 - 1.0), 0.0, WHEEL.z)
			mid += xform.basis.y * 0.025
			var side := xform.basis.x * 0.075
			var fresh := line.is_empty() or float(line[-1][2]) > 0.3
			if fresh or ((line[-1][0] as Vector3) + (line[-1][1] as Vector3)).distance_to(mid * 2.0) > SKID_STEP * 2.0:
				line.append([mid - side, mid + side, 0.0, 0.0 if fresh else 1.0])
				if line.size() > SKID_POINTS:
					line.pop_front()
				changed = true
	if not changed and (_lines[0] as Array).is_empty() and (_lines[1] as Array).is_empty():
		return
	_skid_mesh.clear_surfaces()
	for line in _lines:
		if line.size() < 2:
			continue
		_skid_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in line.size():
			var point: Array = line[k]
			var fade := 1.0 - smoothstep(SKID_LIFE * 0.4, SKID_LIFE, float(point[2]))
			var color := Color(1, 1, 1, 0.62 * float(point[3]) * fade)
			if k > 0 and float(point[3]) == 0.0:
				# A new drift: two corners used twice cut the strip, so no line joins it to the last one.
				_skid_corner(line[k - 1][1], Color.TRANSPARENT)
				_skid_corner(point[0], Color.TRANSPARENT)
			_skid_corner(point[0], color)
			_skid_corner(point[1], color)
		_skid_mesh.surface_end()

func _skid_corner(at: Vector3, color: Color) -> void:
	_skid_mesh.surface_set_color(color)
	_skid_mesh.surface_set_normal(Vector3.UP)
	_skid_mesh.surface_add_vertex(at)
