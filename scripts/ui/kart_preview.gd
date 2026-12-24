class_name KartPreview extends SubViewportContainer
## A small live 3D picture of a kart with its driver, slowly turning.
## Used on the selection screen and on the finish screen. It has its own little 3D world.

var cheering := false
## Stickers to show on the kart (players' karts: Game.sticker_ids(); none for the computer's).
var stickers: Array[String] = []
var spin_speed := 0.7
var base_yaw := 0.45   ## the middle of the swing
var shown_kart: KartDef
var shown_driver: DriverDef
var shown_paint := Color(0, 0, 0, 0)

var _viewport: SubViewport
var _visual: KartVisual
var _camera: Camera3D
var _table: Node3D
var _time := 0.0

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)

	# Studio light: a bright "soft box" sky that mirrors in the paint, a warm key light with a
	# shadow, a cool light from behind that draws the edges.
	var studio := ProceduralSkyMaterial.new()
	studio.sky_top_color = Color(0.95, 0.97, 1.0)
	studio.sky_horizon_color = Color(0.5, 0.62, 0.82)
	studio.ground_horizon_color = Color(0.45, 0.5, 0.6)
	studio.ground_bottom_color = Color(0.3, 0.3, 0.34)
	studio.sky_curve = 0.35
	studio.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = studio
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast = 1.5
	env.tonemap_exposure = 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.4
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.9
	sun.light_angular_distance = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 8.0
	_viewport.add_child(sun)
	var edge := DirectionalLight3D.new()
	edge.rotation_degrees = Vector3(-25, 200, 0)
	edge.light_color = Color(0.7, 0.85, 1.0)
	edge.light_energy = 0.9
	edge.light_specular = 0.15
	_viewport.add_child(edge)

	# The turntable: turns with the kart.
	_table = Node3D.new()
	_viewport.add_child(_table)
	for part: Array in [[1.36, 0.1, -0.06, Color("48506a")], [1.44, 0.06, -0.1, Color("ffc81e")]]:
		var disc := CylinderMesh.new()
		disc.top_radius = part[0]
		disc.bottom_radius = part[0]
		disc.height = part[1]
		disc.radial_segments = 64
		var paint := StandardMaterial3D.new()
		paint.albedo_color = part[3]
		paint.roughness = 0.6
		disc.material = paint
		var node := MeshInstance3D.new()
		node.mesh = disc
		node.position.y = part[2]
		_table.add_child(node)

	_camera = Camera3D.new()
	_camera.fov = 30.0
	_viewport.add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 1.7, 3.6), Vector3(0, 0.72, 0), Vector3.UP)
	_camera.current = true

	_visual = KartVisual.new()
	_visual.rotation.y = 0.6
	_viewport.add_child(_visual)

## Smaller angle = the kart fills more of a flat, wide preview.
func set_view_angle(degrees: float, aim_height := 0.72) -> void:
	_camera.fov = degrees
	_camera.look_at_from_position(Vector3(0, 1.7, 3.6), Vector3(0, aim_height, 0), Vector3.UP)

## `paint`: the body colour of a paintable kart (KartDef.paint_key); alpha 0 keeps the model's own.
func show_kart(kart_def: KartDef, driver_def: DriverDef, paint := Color(0, 0, 0, 0)) -> void:
	shown_kart = kart_def
	shown_driver = driver_def
	shown_paint = paint
	_visual.build(kart_def, driver_def, paint)
	_visual.add_stickers(stickers)
	if _visual.driver:
		_visual.driver.set_cheering(cheering)

func _process(delta: float) -> void:
	_time += delta
	# Swing left and right instead of spinning, so a paper driver always shows its front.
	_visual.rotation.y = base_yaw + sin(_time * spin_speed) * 0.75
	if _visual.driver:
		_visual.driver.animate(delta, sin(_time * 1.3) * 0.6, 0.7, 0.0)
