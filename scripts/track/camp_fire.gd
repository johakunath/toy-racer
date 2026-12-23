class_name CampFire extends Node3D
## A little camp fire in the woods: flames (assets/shaders/flame.gdshader), sparks and a warm,
## flickering light. The stones and logs belong to the track's mesh.

var _light: OmniLight3D
var _phase := 0.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_phase = position.x * 1.7 + position.z
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.5)
	quad.center_offset = Vector3(0, 0.72, 0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/flame.gdshader")
	mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	mat.set_shader_parameter("phase", _phase)
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	flame.mesh = quad
	flame.material_override = mat
	flame.position.y = 0.12
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flame)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.56, 0.2)
	_light.omni_range = 9.0
	_light.omni_attenuation = 1.3
	_light.position.y = 1.1
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 45.0
	_light.distance_fade_length = 15.0
	add_child(_light)
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = 10
	sparks.lifetime = 1.8
	sparks.position.y = 0.6
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.22
	sparks.direction = Vector3.UP
	sparks.spread = 18.0
	sparks.gravity = Vector3(0.3, 0.5, 0.0)
	sparks.initial_velocity_min = 0.7
	sparks.initial_velocity_max = 1.5
	var dot := QuadMesh.new()
	dot.size = Vector2(0.05, 0.05)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_color = Color(3.0, 1.3, 0.35)
	dot.material = glow
	sparks.mesh = dot
	sparks.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	add_child(sparks)

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + _phase
	_light.light_energy = 2.6 + 0.5 * sin(t * 9.0) + 0.35 * sin(t * 23.0 + 1.0)
