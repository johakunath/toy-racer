class_name WaterJet extends Node3D
## One player's hose: the brass cannon, the jet of water that bends to where he aims, the splash
## there, a ring in his colour that shows the spot, and the rushing sound.

const SIZE := 1.9               ## of the cannon model
const NOZZLE := Vector3(0, 0.22, 0.58)

var target := Vector3.ZERO      ## where the water lands, in the parent's space
var open := false

var _pipe: Node3D
var _jet := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _splash := GPUParticles3D.new()
var _ring := MeshInstance3D.new()
var _sound := AudioStreamPlayer3D.new()
var _pressure := 0.0

func setup(cannon: Node3D, color: Color) -> void:
	add_child(cannon)
	cannon.scale = Vector3.ONE * SIZE
	_pipe = cannon.find_child("pipe", true, false) as Node3D
	_mat.shader = preload("res://assets/shaders/water_jet.gdshader")
	_jet.mesh = _tube()
	_jet.material_override = _mat
	_jet.top_level = true
	_jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jet.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 150, 1000))
	add_child(_jet)
	_build_splash()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.15
	torus.outer_radius = 1.4
	_ring.mesh = torus
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(color, 0.8)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = paint
	_ring.rotation.x = PI * 0.5
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(_ring)
	var stream := load("res://assets/sfx/hose.wav") as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_sound.stream = stream
	_sound.bus = &"Effects"
	_sound.volume_db = -14.0
	_sound.unit_size = 30.0
	add_child(_sound)

func set_open(on: bool) -> void:
	if on == open:
		return
	open = on
	_splash.emitting = on
	if on:
		_sound.play()
	else:
		_sound.stop()

func _process(delta: float) -> void:
	_pressure = move_toward(_pressure, 1.0 if open else 0.0, delta * 3.0)
	_jet.visible = _pressure > 0.0
	_ring.visible = open
	var there := (get_parent() as Node3D).global_transform * target
	var from := global_transform * (NOZZLE * SIZE)
	# The pipe looks up the jet's first bit: higher than the goal itself.
	var sag := 1.2 + from.distance_to(there) * 0.09
	var first := (there - from) + Vector3.UP * sag * 4.0
	if _pipe:
		_pipe.global_basis = Basis.looking_at(-first.normalized(), Vector3.UP).scaled(Vector3.ONE * SIZE)
		from = _pipe.global_transform * Vector3(0, 0, NOZZLE.z)
	_mat.set_shader_parameter("from", from)
	_mat.set_shader_parameter("to", there)
	_mat.set_shader_parameter("sag", sag)
	_mat.set_shader_parameter("pressure", _pressure)
	_splash.position = target
	_ring.position = target + Vector3(0, 0, 0.35)
	var beat := 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.008)
	_ring.scale = Vector3(beat, beat, beat)

func _build_splash() -> void:
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3(0, 0.6, 1)
	way.spread = 62.0
	way.initial_velocity_min = 3.0
	way.initial_velocity_max = 7.5
	way.gravity = Vector3(0, -13.0, 0)
	way.scale_min = 0.5
	way.scale_max = 1.3
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 0.4
	way.color = Color(0.75, 0.92, 1.0, 0.95)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = load("res://assets/fx/dot.png")
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	quad.material = look
	_splash.process_material = way
	_splash.draw_pass_1 = quad
	_splash.amount = 70
	_splash.lifetime = 0.7
	_splash.emitting = false
	_splash.visibility_aabb = AABB(Vector3(-8, -10, -8), Vector3(16, 20, 16))
	get_parent().add_child(_splash)

## A tube of unit radius: x, y round, z from 0 to 1 (the shader bends it).
static func _tube() -> ArrayMesh:
	const ROUND := 10
	const LONG := 28
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LONG + 1:
		for k in ROUND + 1:
			var a := TAU * k / ROUND
			st.set_uv(Vector2(float(k) / ROUND, float(i) / LONG))
			st.set_normal(Vector3(cos(a), sin(a), 0))
			st.add_vertex(Vector3(cos(a), sin(a), float(i) / LONG))
	for i in LONG:
		for k in ROUND:
			var a := i * (ROUND + 1) + k
			var b := a + ROUND + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(index)
	return st.commit()
