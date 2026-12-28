class_name WeatherFall extends Node3D
## What falls from the sky round one camera (Atmosphere.make_camera_weather): rain with splashes on
## the road, snow in the mountains, soap bubbles or glittering snow indoors, shooting stars in space.
## It stays in the world while the camera moves on. Under a roof (tunnel, pillow fort) the rain stops.

enum Kind { RAIN, SNOW, BUBBLES, SHOOTING_STARS }

const ROOF_CHECK := 0.15       ## seconds between two looks up
const RAIN_SPEED := 21.0
const CEILING := 9.0           ## metres above the camera where the rain starts

var _kind := Kind.RAIN
var _fall: GPUParticles3D
var _splashes: GPUParticles3D
var _wait := 0.0

func _init(kind: Kind) -> void:
	name = "Fall"
	_kind = kind

func _ready() -> void:
	match _kind:
		Kind.RAIN:
			_fall = _emitter(1800, 0.75, Vector3(15, 1.5, 15), _streak(0.014, 0.6, Color(0.86, 0.93, 1.0, 0.42)))
			_fall.position = Vector3(0, CEILING, -9.0)
			var drops := _fall.process_material as ParticleProcessMaterial
			drops.direction = Vector3(0.1, -1.0, 0.05)
			drops.spread = 1.5
			drops.initial_velocity_min = RAIN_SPEED * 0.85
			drops.initial_velocity_max = RAIN_SPEED * 1.15
			drops.scale_min = 0.7
			drops.scale_max = 1.3
			_fall.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
			# Crowns that jump up where the drops land.
			_splashes = _emitter(170, 0.24, Vector3(9, 0.0, 9), _dot(Color(0.86, 0.94, 1.0, 0.7)))
			var up := _splashes.process_material as ParticleProcessMaterial
			up.direction = Vector3.UP
			up.spread = 42.0
			up.initial_velocity_min = 0.7
			up.initial_velocity_max = 1.9
			up.gravity = Vector3(0, -11.0, 0)
			up.scale_min = 0.035
			up.scale_max = 0.09
			_splashes.top_level = true
		Kind.SNOW:
			_fall = _emitter(2600, 5.0, Vector3(16, 6.0, 16), _dot(Color(1.0, 1.0, 1.0, 0.95)))
			_fall.position = Vector3(0, 3.5, -10.0)
			var flakes := _fall.process_material as ParticleProcessMaterial
			flakes.direction = Vector3(0.5, -1.0, 0.2)
			flakes.spread = 18.0
			flakes.initial_velocity_min = 1.2
			flakes.initial_velocity_max = 2.4
			flakes.scale_min = 0.07
			flakes.scale_max = 0.2
			flakes.turbulence_enabled = true
			flakes.turbulence_noise_strength = 0.9
			flakes.turbulence_noise_scale = 3.0
		Kind.BUBBLES:
			_fall = _emitter(260, 7.0, Vector3(12, 5.0, 12), _bubble())
			_fall.position = Vector3(0, 3.0, -11.0)
			var soap := _fall.process_material as ParticleProcessMaterial
			soap.direction = Vector3(0.4, -1.0, 0.2)
			soap.spread = 50.0
			soap.initial_velocity_min = 0.25
			soap.initial_velocity_max = 0.8
			soap.scale_min = 0.12
			soap.scale_max = 0.5
			soap.turbulence_enabled = true
			soap.turbulence_noise_strength = 0.6
			soap.turbulence_noise_scale = 2.0
		Kind.SHOOTING_STARS:
			_fall = _emitter(16, 1.5, Vector3(75, 14.0, 60), _streak(0.5, 13.0, Color(1.0, 0.93, 0.62, 1.0), true))
			_fall.position = Vector3(20, 42.0, -95.0)
			var tails := _fall.process_material as ParticleProcessMaterial
			tails.direction = Vector3(-1.0, -0.42, 0.15)
			tails.spread = 5.0
			tails.initial_velocity_min = 48.0
			tails.initial_velocity_max = 78.0
			_fall.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
			_fall.randomness = 1.0
			_fall.visibility_aabb = AABB(Vector3(-250, -160, -250), Vector3(500, 320, 500))

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _kind != Kind.RAIN or _wait > 0.0:
		return
	_wait = ROOF_CHECK
	var space := get_world_3d().direct_space_state
	var eye := global_position
	var look := -global_basis.z
	var ahead := eye + Vector3(look.x, 0.0, look.z).normalized() * 7.0
	var dry := _hit(space, ahead, ahead + Vector3(0, 12, 0)) != Vector3.INF
	_fall.emitting = not dry
	var ground := _hit(space, ahead + Vector3(0, 0.5, 0), ahead + Vector3(0, -14, 0))
	_splashes.emitting = not dry and ground != Vector3.INF
	if ground != Vector3.INF:
		_splashes.global_position = ground + Vector3(0, 0.04, 0)

func _hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	var found := space.intersect_ray(ray)
	return found["position"] if not found.is_empty() else Vector3.INF

func _emitter(amount: int, life: float, box: Vector3, mesh: Mesh) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = box
	process.gravity = Vector3.ZERO
	if life > 1.0:
		process.alpha_curve = _fade()
	var out := GPUParticles3D.new()
	out.amount = amount
	out.lifetime = life
	out.preprocess = life
	out.local_coords = false
	out.process_material = process
	out.draw_pass_1 = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	add_child(out)
	return out

func _fade() -> CurveTexture:
	var curve := Curve.new()
	for point: Vector2 in [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.8, 1), Vector2(1, 0)]:
		curve.add_point(point)
	var out := CurveTexture.new()
	out.curve = curve
	return out

func _plain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_color = color
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

## A thin line along Y: two crossed strips, so it is seen from every side; a shooting star is one
## strip, thin at the tail.
func _streak(wide: float, high: float, color: Color, star := false) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turned: float in ([0.0] if star else [0.0, PI * 0.5]):
		var side := Vector3(cos(turned), 0, sin(turned)) * wide * 0.5
		var tail := -Vector3(0, high * 0.5, 0)
		var head := Vector3(0, high * 0.5, 0)
		var thin := side * (0.05 if star else 1.0)
		for corner: Array in [[tail - thin, 0.0], [head - side, 1.0], [head + side, 1.0], [tail - thin, 0.0], [head + side, 1.0], [tail + thin, 0.0]]:
			st.set_color(Color(1, 1, 1, corner[1]))
			st.set_normal(Vector3.BACK)
			st.add_vertex(corner[0])
	var material := _plain(color)
	if star:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.disable_fog = true
	st.set_material(material)
	return st.commit()

func _dot(color: Color) -> Mesh:
	var material := _plain(color)
	material.albedo_texture = load("res://assets/fx/dot.png")
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.material = material
	return quad

func _bubble() -> Mesh:
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/bubble.gdshader")
	material.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 16
	ball.rings = 8
	ball.material = material
	return ball
