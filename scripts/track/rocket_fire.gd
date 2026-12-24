class_name RocketFire extends MeshInstance3D
## The flame under a toy rocket (assets/models/space/rocket.glb) with its glow. Hang it on the rocket;
## `power` 0 .. 1 is its length. smoke() makes the big soft puffs that roll away over the pad.

var power := 1.0:
	set(value):
		power = value
		_mat.set_shader_parameter("power", value)

var _mat := ShaderMaterial.new()

func _init() -> void:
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
	mesh = st.commit()
	_mat.shader = preload("res://assets/shaders/jet.gdshader")
	_mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.9, 0))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.light_energy = 6.0
	glow.omni_range = 26.0
	glow.position = Vector3(0, -3, 0)
	add_child(glow)

static func smoke() -> GPUParticles3D:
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
	var puffs := GPUParticles3D.new()
	puffs.process_material = way
	puffs.draw_pass_1 = quad
	puffs.amount = 60
	puffs.lifetime = 3.2
	puffs.emitting = false
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puffs
