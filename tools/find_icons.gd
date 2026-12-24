extends SceneTree
## Draws the pictures of the lost things (assets/icons/find_<id>.png, for the Fundkiste and the
## friends' bubbles) from their models in assets/models/finds. Needs a window:
##
##   godot --path . --script res://tools/find_icons.gd -- kite boot shovel ...
##
## Without names: every model that has no picture yet.

const SIZE := 256

var _ids: PackedStringArray
var _view: SubViewport
var _camera: Camera3D
var _model: Node3D
var _tick := 0

func _initialize() -> void:
	_ids = OS.get_cmdline_user_args()
	if _ids.is_empty():
		for file in DirAccess.get_files_at("res://assets/models/finds"):
			if file.ends_with(".glb") and not FileAccess.file_exists("res://assets/icons/find_%s.png" % file.get_basename()):
				_ids.append(file.get_basename())
	_view = SubViewport.new()
	_view.size = Vector2i(SIZE, SIZE) * 2
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.75
	var holder := WorldEnvironment.new()
	holder.environment = environment
	_view.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.1
	_view.add_child(sun)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_camera)

func _process(_delta: float) -> bool:
	var k := _tick / 6
	if k >= _ids.size():
		return true
	if _tick % 6 == 0:
		if _model:
			_model.free()
		_model = (load("res://assets/models/finds/%s.glb" % _ids[k]) as PackedScene).instantiate() as Node3D
		_view.add_child(_model)
		_aim()
	elif _tick % 6 == 5:
		var image := _view.get_texture().get_image()
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		_outline(image)
		image.save_png("res://assets/icons/find_%s.png" % _ids[k])
		print("picture: ", _ids[k])
	_tick += 1
	return false

## Looks from the front right, a little from above, and fits the model into the picture.
func _aim() -> void:
	var look := Basis.from_euler(Vector3(deg_to_rad(-20), deg_to_rad(28), 0))
	var low := Vector3.INF
	var high := -Vector3.INF
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		for v in part.mesh.get_faces():
			var p := look.inverse() * (part.global_transform * v)
			low = low.min(p)
			high = high.max(p)
	var middle := (low + high) * 0.5
	_camera.transform = Transform3D(look, look * Vector3(middle.x, middle.y, high.z + 5.0))
	_camera.size = maxf(high.x - low.x, high.y - low.y) * 1.12

## A dark line round the picture, so it reads on every background.
func _outline(image: Image) -> void:
	var source := image.duplicate() as Image
	var around: Array[Vector2i] = []
	for y in range(-5, 6):
		for x in range(-5, 6):
			if x * x + y * y <= 26:
				around.append(Vector2i(x, y))
	for y in SIZE:
		for x in SIZE:
			var here := source.get_pixel(x, y)
			if here.a > 0.98:
				continue
			var near := 0.0
			for d in around:
				var p := Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < SIZE and p.y < SIZE:
					near = maxf(near, source.get_pixelv(p).a)
			var line := Color("1d2b53", near)
			image.set_pixel(x, y, line.blend(here))
