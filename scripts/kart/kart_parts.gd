class_name KartParts extends RefCounted
## Builds what every kart carries with it and Kart switches on and off: the boost's flames, the drift's
## sparks, the shield's bubble and the superstar's light. (What a kart leaves behind: KartFx.)

const FLAMES_AT := Vector3(0, 0.35, -0.55)  ## for models without exhaust markers

## Orange-blue flames out of the back while boosting: the boost must be seen, not only felt.
static func flames() -> GPUParticles3D:
	var out := GPUParticles3D.new()
	out.name = "BoostFlames"
	out.amount = 30  # embers round the jets (KartFx)
	out.lifetime = 0.35
	out.fixed_fps = 60
	out.emitting = false
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position = FLAMES_AT
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0, 0.15, -1)
	process.spread = 16.0
	process.initial_velocity_min = 3.0
	process.initial_velocity_max = 5.0
	process.gravity = Vector3.ZERO
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.12
	process.scale_min = 0.25
	process.scale_max = 0.55
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.15))
	var shrink_tex := CurveTexture.new()
	shrink_tex.curve = shrink
	process.scale_curve = shrink_tex
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.7, 0.12, 0.7))
	ramp.add_point(0.35, Color(1.0, 0.4, 0.05, 0.95))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.3, 0.5, 1.0, 0.0))
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	process.color_ramp = ramp_tex
	out.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = load("res://assets/fx/sparkle.png")
	quad.material = mat
	out.draw_pass_1 = quad
	return out

## Blue, orange and purple sparks from a back wheel while a drift charges.
static func sparks(side: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Sparks%s" % ("L" if side < 0.0 else "R")
	p.amount = 24
	p.lifetime = 0.25
	p.fixed_fps = 60
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0.38 * side, 0.12, -0.5)
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.6 * side, 0.9, -0.6)
	process.spread = 35.0
	process.initial_velocity_min = 2.0
	process.initial_velocity_max = 4.0
	process.gravity = Vector3(0, -9.0, 0)
	process.scale_min = 0.25
	process.scale_max = 0.5
	process.color = Kart.SPARK_COLORS[0]
	p.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.4, 0.4)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = load("res://assets/fx/sparkle.png")
	quad.material = mat
	p.draw_pass_1 = quad
	return p

## A see-through bubble around the kart, while it has a shield.
static func shield() -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = "Shield"
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 1.1
	sphere_mesh.height = 2.0
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/bubble.gdshader")
	mat.set_shader_parameter("noise_tex", preload("res://assets/surfaces/noise.webp"))
	sphere_mesh.material = mat
	out.mesh = sphere_mesh
	out.position = Vector3(0, 0.6, 0)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visible = false
	return out

## A warm light for the superstar.
static func star_light() -> OmniLight3D:
	var out := OmniLight3D.new()
	out.name = "StarLight"
	out.light_color = Color(1.0, 0.8, 0.3)
	out.light_energy = 3.0
	out.omni_range = 3.5
	out.position = Vector3(0, 1.2, 0)
	out.visible = false
	return out
