class_name SofaCinema extends Node3D
## Film evening in the open living room: when the first kart is up on the sofa, a screen rolls down
## the west wall, counts 3, 2, 1 like an old film, and then shows the karts themselves, live. The
## film goes on wherever they drive; at bedtime the moon on it falls asleep.
## In "Verstecken" it shows a cartoon (group "cinema", only_cartoon), or it would give them away.
## Only to look at: no colliders, nothing in the headless checks.

@export var seat := AABB()             ## where karts are up on the sofa
@export var screen := Transform3D()    ## the middle of the picture, looking along +z
@export var stand := Transform3D()     ## where the toy projector stands, looking along +z
@export var ceiling := 0.0             ## the screen hangs from it on two cords
@export var tub := Vector3.INF         ## popcorn hops over this

const PICTURE := Vector2(20.0, 11.25)
const LENS := Vector3(0, 1.9, 2.7)     ## on the stand
const PIXELS := Vector2i(704, 396)
const ROLL := 2.4                      ## seconds the screen takes to come down
const LEAD := 3.0
const SHOT := 8.0                      ## seconds between two cuts
const HIDDEN_LAYER := 1 << 14          ## the picture is not in its own film

enum Shot { FACE, SIDE, SCREEN }

var _on := false
var _time := 0.0                       ## since the start
var _live := true
var _karts: Array[Node3D] = []
var _wait := 0.0
var _roll: Node3D                      ## hangs from the case; its height is what has come down
var _bar: Node3D
var _film: ShaderMaterial
var _view: SubViewport
var _camera: Camera3D
var _number: Label3D
var _counted := 4
var _glow: OmniLight3D
var _beam: MeshInstance3D
var _reels: Array[Node3D] = []
var _popcorn: GPUParticles3D
var _shot := Shot.FACE
var _star := 0                         ## which kart is in the picture
var _shot_left := 0.0
var _side := 1.0
var _eye := Vector3.ZERO
var _frame_wait := 0.0
var _asleep := false
var _moon := 0.0

func _ready() -> void:
	set_process(not Surf.unseen())
	if Surf.unseen():
		return
	add_to_group(&"bedtime")
	add_to_group(&"cinema")
	_make_projector()
	_hang_screen()
	_make_popcorn()

func only_cartoon() -> void:
	_live = false

func go_to_bed() -> void:
	_asleep = true

# --- Building ------------------------------------------------------------------------------------

## A toy film projector: a red box with a lens and two yellow reels that turn while the film runs.
func _make_projector() -> void:
	var holder := Node3D.new()
	holder.transform = stand
	add_child(holder)
	var red := Surf.of(Color("e8483f"), Surf.PLASTIC)
	var dark := Surf.of(Color("2a2b33"), Surf.PLASTIC)
	var body := ToyParts.new(0.5, 0.2)
	body.box(Vector3(0, 1.9, 0), Vector3(2.2, 2.6, 3.4), red)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.2, 1.2]:
			body.cylinder(Vector3(side * 0.8, 0.3, z), 0.28, 0.36, 0.6, dark)
	body.cylinder(Vector3(0, LENS.y, 2.1), 0.75, 0.85, 1.0, dark, Basis(Vector3.RIGHT, PI * 0.5), 24)
	body.cylinder(Vector3(0, LENS.y, 2.55), 0.5, 0.5, 0.25, Surf.of(Color("bfe8ff"), Surf.PLASTIC), Basis(Vector3.RIGHT, PI * 0.5), 24)
	holder.add_child(body.build())
	for spot: Vector3 in [Vector3(0, 4.4, 1.35), Vector3(0, 4.1, -1.75)]:
		var reel := Node3D.new()
		reel.position = spot
		holder.add_child(reel)
		var disc := ToyParts.new(0.5, 0.2)
		var across := Basis(Vector3.BACK, PI * 0.5)
		disc.cylinder(Vector3.ZERO, 1.45, 1.45, 0.5, Surf.of(Color("ffc21e"), Surf.PLASTIC), across, 32)
		disc.cylinder(Vector3.ZERO, 0.3, 0.3, 0.8, dark, across, 16)
		for k in 3:
			var a := TAU * k / 3.0
			disc.cylinder(Vector3(0, cos(a) * 0.82, sin(a) * 0.82), 0.4, 0.4, 0.56, dark, across, 20)
		reel.add_child(disc.build())
		_reels.append(reel)

func _hang_screen() -> void:
	var holder := Node3D.new()
	holder.transform = screen
	add_child(holder)
	var top := PICTURE.y * 0.5 + 1.1
	var white := Surf.of(Color("f2efe6"), Surf.PLASTIC)
	var case := ToyParts.new(0.5, 0.2)
	case.box(Vector3(0, top + 0.6, 0), Vector3(PICTURE.x + 3.4, 1.7, 1.7), white)
	for side: float in [-1.0, 1.0]:
		case.cylinder(Vector3(side * (PICTURE.x * 0.5 + 1.75), top + 0.6, 0), 1.0, 1.0, 0.3, Surf.of(Color("e8483f"), Surf.PLASTIC), Basis(Vector3.BACK, PI * 0.5), 24)
	var cord := ceiling - screen.origin.y - top - 1.4
	if cord > 0.0:
		for side: float in [-1.0, 1.0]:
			case.cylinder(Vector3(side * PICTURE.x * 0.42, top + 1.4 + cord * 0.5, 0), 0.12, 0.12, cord, Surf.of(Color("e8483f"), Surf.LINEN))
	holder.add_child(case.build())
	_roll = Node3D.new()
	_roll.position = Vector3(0, top, 0)
	_roll.scale = Vector3(1, 0.001, 1)
	holder.add_child(_roll)
	var high := PICTURE.y + 2.2
	var cloth := ToyParts.new(0.8, 0.0)
	cloth.box(Vector3(0, -high * 0.5, 0), Vector3(PICTURE.x + 1.6, high, 0.08), Surf.of(Color("26272e"), Surf.LINEN))
	cloth.box(Vector3(0, -high * 0.5, 0.06), Vector3(PICTURE.x + 0.1, PICTURE.y + 0.1, 0.05), Surf.of(Color("dcdcd8"), Surf.LINEN))
	_roll.add_child(cloth.build())
	var quad := QuadMesh.new()
	quad.size = PICTURE
	_film = ShaderMaterial.new()
	_film.shader = preload("res://assets/shaders/film_screen.gdshader")
	var glass := MeshInstance3D.new()
	glass.mesh = quad
	glass.material_override = _film
	glass.position = Vector3(0, -high * 0.5, 0.14)
	glass.layers = HIDDEN_LAYER
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_roll.add_child(glass)
	_bar = Node3D.new()
	holder.add_child(_bar)
	var rod := ToyParts.new(0.5, 0.2)
	rod.cylinder(Vector3.ZERO, 0.32, 0.32, PICTURE.x + 2.2, white, Basis(Vector3.BACK, PI * 0.5), 12)
	rod.ball(Vector3(0, -0.8, 0), Vector3.ONE * 0.5, Surf.of(Color("ffc21e"), Surf.PLASTIC))
	_bar.add_child(rod.build())
	_bar.position = Vector3(0, top - 0.3, 0)
	_number = Label3D.new()
	_number.font_size = 260
	_number.pixel_size = 0.03
	_number.modulate = Color("241b12")
	_number.outline_size = 0
	_number.position = Vector3(0, 0, 0.3)
	_number.layers = HIDDEN_LAYER
	_number.visible = false
	holder.add_child(_number)
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0, -3.0, 9.0)
	_glow.light_color = Color(0.78, 0.88, 1.0)
	_glow.light_energy = 0.0
	_glow.light_specular = 0.2
	_glow.omni_range = 34.0
	_glow.visible = false
	holder.add_child(_glow)
	_make_beam()

## The light on its way through the room: four thin walls of the pyramid from the lens.
func _make_beam() -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var corners: Array[Vector3] = []
	var lens := stand * LENS
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(screen * Vector3(c.x * PICTURE.x * 0.5, c.y * PICTURE.y * 0.5, 0.2))
	for k in 4:
		points.append_array([lens, corners[k], corners[(k + 1) % 4]])
		colors.append_array([Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.012), Color(1, 1, 1, 0.012)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.75, 0.86, 1.0)
	_beam = MeshInstance3D.new()
	_beam.mesh = mesh
	_beam.material_override = mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)

func _make_popcorn() -> void:
	if tub == Vector3.INF:
		return
	var move := ParticleProcessMaterial.new()
	move.direction = Vector3.UP
	move.spread = 24.0
	move.initial_velocity_min = 5.5
	move.initial_velocity_max = 8.5
	move.gravity = Vector3(0, -13.0, 0)
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.8
	move.angular_velocity_min = -300.0
	move.angular_velocity_max = 300.0
	move.scale_min = 0.7
	move.scale_max = 1.3
	var corn := ToyParts.new(0.8, 0.0)
	for k in 4:
		var a := TAU * k / 4.0
		corn.ball(Vector3(cos(a) * 0.13, 0.05 * float(k % 2), sin(a) * 0.13), Vector3.ONE * 0.17, Color("fff3cf"))
	_popcorn = GPUParticles3D.new()
	_popcorn.draw_pass_1 = corn.build().mesh
	_popcorn.process_material = move
	_popcorn.amount = 12
	_popcorn.lifetime = 1.2
	_popcorn.emitting = false
	_popcorn.position = tub
	_popcorn.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 12, 12))
	add_child(_popcorn)

func _make_camera() -> void:
	if _view:
		return
	_view = SubViewport.new()
	_view.size = PIXELS
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_camera.cull_mask = 1
	_camera.near = 0.2
	_camera.far = 400.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_camera)
	_camera.current = true
	_film.set_shader_parameter("film", _view.get_texture())

# --- The show ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _on:
		_wait -= delta
		if _wait <= 0.0:
			_wait = 0.25
			_look_for_guests()
		return
	_time += delta
	var down := smoothstep(0.0, 1.0, _time / ROLL)
	_roll.scale.y = maxf(down, 0.001)
	_bar.position.y = _roll.position.y - 0.3 - (PICTURE.y + 2.2) * down
	var since := _time - ROLL - 0.3
	if since < 0.0:
		return
	var left := maxf(LEAD - since, 0.0)
	_film.set_shader_parameter("lead", left)
	_film.set_shader_parameter("light", 1.0)
	_beam.visible = true
	_glow.visible = true
	_glow.light_energy = 2.2 + 0.35 * sin(_time * 7.0) * sin(_time * 2.3)
	if left > 0.0:
		_count(ceili(left))
		return
	if _number.visible:
		_number.visible = false
		_sound("fanfare", -6.0)
		if not _live:
			_show_cartoon()
	if _popcorn:
		_popcorn.emitting = not _asleep
	if not _asleep:
		for reel in _reels:
			reel.rotate_x(delta * 3.4)
	if _asleep:
		_moon = minf(1.0, _moon + delta * 0.7)
		_film.set_shader_parameter("moon", _moon)
		return
	if _live:
		_direct(delta)

func _look_for_guests() -> void:
	if _karts.is_empty():
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
			(node.get("marker") as MeshInstance3D).layers = HIDDEN_LAYER  # the arrow over a kart is not in the film
	for kart in _karts:
		if is_instance_valid(kart) and seat.has_point((kart.get("sphere") as Node3D).global_position):
			_on = true
			_star = _karts.find(kart)
			_make_camera()
			_number.font = (load("res://scripts/ui/ui_kit.gd") as Script).call("bold_font") as Font
			_sound("garage_door", -10.0, 1.7)
			return

func _count(number: int) -> void:
	if number == _counted:
		return
	_counted = number
	_number.visible = true
	_number.text = str(number)
	_sound("beep_low", -4.0)

func _sound(title: String, db: float, pitch := 1.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://assets/sfx/%s.wav" % title)
	player.volume_db = db
	player.pitch_scale = pitch
	player.unit_size = 45.0
	player.max_distance = 160.0
	player.position = screen.origin
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _show_cartoon() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/cartoon.gdshader")
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = PICTURE
	glass.mesh = quad
	glass.material_override = mat
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.transform = screen * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.2))
	add_child(glass)

## Who is in the picture, and from where. The faces are what is fun, so they come most often.
func _direct(delta: float) -> void:
	_shot_left -= delta
	var cut := _shot_left <= 0.0
	if cut:
		_shot_left = SHOT
		_star = (_star + 1) % _karts.size()
		_side = -_side
		var up := seat.has_point((_karts[_star].get("sphere") as Node3D).global_position)
		_shot = Shot.SCREEN if up and randf() < 0.4 else Shot.SIDE if randf() < 0.3 else Shot.FACE
	var kart := _karts[_star]
	if not is_instance_valid(kart):
		return
	var at := (kart.get("container") as Node3D).get_global_transform_interpolated()
	var forward := at.basis.z.normalized()
	var across := at.basis.x.normalized()
	var face := at.origin + Vector3(0, 1.25, 0)
	var want := face + forward * 5.2 + across * 1.5 * _side + Vector3(0, 0.75, 0)
	_camera.fov = 48.0
	match _shot:
		Shot.SIDE:
			want = face + across * 5.6 * _side + forward * 2.2 + Vector3(0, 0.4, 0)
		Shot.SCREEN:
			want = screen * Vector3(0, PICTURE.y * 0.5, 3.0)
			_camera.fov = clampf(rad_to_deg(2.0 * atan(3.4 / want.distance_to(face))), 4.0, 60.0)
	# Not through walls and table legs.
	var ray := PhysicsRayQueryParameters3D.create(face, want, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		want = face.lerp(hit["position"], 0.88)
		_camera.fov = 62.0
	_eye = want if cut else _eye.lerp(want, 1.0 - exp(-7.0 * delta))
	_camera.look_at_from_position(_eye, face + forward * 0.3)
	_frame_wait -= delta
	if _frame_wait <= 0.0:
		_frame_wait = 0.04 if Engine.get_frames_per_second() > 50.0 else 0.12
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
