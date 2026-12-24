class_name FigurePicture extends SubViewport
## A little photo of a BrickFigure for the screen, taken once at the start of a round.

func _init(kind: String) -> void:
	size = Vector2i(256, 256)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var figure := BrickFigure.new(kind)
	add_child(figure)
	var tall := figure.height()
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 0.9
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	var camera := Camera3D.new()
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(tall * 1.12, {"feuerwehr": 14.0, "elefant": 11.5}.get(kind, 8.6))
	add_child(camera)
	var mid := Vector3(0, tall * 0.5, 0)
	camera.look_at_from_position(mid + Vector3(14, 8, 22), mid, Vector3.UP)
