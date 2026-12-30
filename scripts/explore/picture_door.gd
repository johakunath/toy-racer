class_name PictureDoor extends Node3D
## The way from one open world into another (Entdecken): a big wooden toy rainbow, and in its opening
## a rippling picture of the world behind it. Whoever drives into the picture takes everybody along;
## they come out of the door that leads back. Where the doors stand: WorldDef.doors.
## What was found stays found for the whole trip; a start from the menu begins a new one.
## The gentle pull never leads through a door. Its front is +z.

const INNER := 4.1             ## radius of the opening's round top (metres)
const LEGS := 2.6              ## height of the straight part below it
const BAND := 0.74             ## one wooden arch of the rainbow ...
const DEEP := 1.7              ## ... and how deep it is
const COLORS: Array[Color] = [Color("ffc21e"), Color("ff7a2f"), Color("e3342f"), Color("2f8bff")]  ## from inside out
const NEAR := 26.0             ## a kart this close: the other world is loaded in the background
const AWAY := 30.0             ## the door they came out of sleeps until all are this far away ...
const NAP_SECONDS := 15.0      ## ... or for this long, so nobody who turns round is back at once
const REACH := 2.4             ## the kart's middle this close to the picture: he is in it
const OUT := 8.5               ## they arrive this far in front of the door
const BESIDE := 2.6            ## ... and this far left and right of its middle

## The trip: world id -> ids of the things found there.
static var found := {}
static var carried := {}       ## world -> {thing: number of the player who had it on his kart}
static var trips := 0          ## for the checks: doors taken so far
static var _from := ""         ## the world they have just left ("" = they start from the menu)
static var _room: PackedScene  ## held, so the loaded world stays loaded

var target: WorldDef

var _picture: ShaderMaterial
var _light: OmniLight3D
var _asked := false
var _nap := 0.0                ## seconds left to sleep

## Which world did they come from? "" at a start from the menu: then a new trip begins.
static func arrive() -> String:
	var from := _from
	_from = ""
	if from == "":
		found.clear()
		carried.clear()
		trips = 0
	return from

func _init(p_target: WorldDef) -> void:
	target = p_target
	name = "Door_%s" % target.id

func _ready() -> void:
	_build_rainbow()
	_build_picture()
	_light = OmniLight3D.new()
	_light.light_color = Color("ffe9b0")
	_light.light_energy = 1.4
	_light.omni_range = 11.0
	_light.position = Vector3(0, 3.4, 2.6)
	add_child(_light)

## A load that nobody waits for any more must finish, or Godot complains when the game ends.
func _exit_tree() -> void:
	if not is_loaded():
		ResourceLoader.load_threaded_get(target.scene_path)

# --- Driving through ---------------------------------------------------------------------------

## Every tick, for every kart: 0..1 how close it is; loads the other world when it comes near.
func watch(karts: Array[Kart]) -> void:
	if _nap > 0.0:
		_nap -= get_physics_process_delta_time()
		if _nap <= 0.0 or karts.all(func(kart: Kart) -> bool: return kart.ground_position().distance_to(global_position) > AWAY):
			_wake_up()
		return
	var nearest := 1000.0
	var spot := Vector2(0, -0.4)
	for kart in karts:
		var p := to_local(kart.ground_position())
		if p.z > -1.0 and absf(p.y) < 3.0 and p.length() < nearest:
			nearest = p.length()
			spot.x = clampf(p.x, -INNER, INNER)
	if nearest < NEAR and not _asked:
		_asked = true
		ResourceLoader.load_threaded_request(target.scene_path)
	_picture.set_shader_parameter("close_by", smoothstep(14.0, 4.0, nearest))
	_picture.set_shader_parameter("toward", spot)

## The door they have just come out of: shut eyes on a blue curtain.
func sleep() -> void:
	_nap = NAP_SECONDS
	_picture.set_shader_parameter("awake", 0.0)
	_light.light_energy = 0.4

func _wake_up() -> void:
	_nap = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_method(func(u: float) -> void: _picture.set_shader_parameter("awake", u), 0.0, 1.0, 0.8)
	tween.tween_property(_light, "light_energy", 1.4, 0.8)

## Is this kart on its way through the opening? Then nothing steers it away from the wall behind.
func aimed_at(kart: Kart) -> bool:
	if _nap > 0.0:
		return false
	var p := to_local(kart.ground_position())
	var way := global_basis.inverse() * kart.forward()
	if p.z < 0.0 or p.z > 11.0 or absf(p.y) > 3.0 or way.z > -0.5:
		return false
	return absf(p.x - way.x / way.z * p.z) < INNER + 0.4

func takes(kart: Kart) -> bool:
	if _nap > 0.0:
		return false
	var p := to_local(kart.ground_position())
	return absf(p.x) < INNER - 0.3 and p.z < REACH and p.z > -1.5 and absf(p.y) < 3.0 and (global_basis.inverse() * kart.forward()).z < -0.2

## Where kart `i` of `count` comes out.
func way_out(i: int, count: int) -> Transform3D:
	var side := 0.0 if count < 2 else (BESIDE if i % 2 else -BESIDE)
	return Transform3D(global_basis, to_global(Vector3(side, 0, OUT)))

func is_loaded() -> bool:
	return not _asked or ResourceLoader.load_threaded_get_status(target.scene_path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS

## The picture has closed over the screen: on to the other world.
func go_through(from: WorldDef, things: Array[String], on_karts: Dictionary) -> void:
	if _asked and ResourceLoader.load_threaded_get_status(target.scene_path) == ResourceLoader.THREAD_LOAD_LOADED:
		_room = ResourceLoader.load_threaded_get(target.scene_path) as PackedScene
	found[from.id] = things
	carried[from.id] = on_karts
	_from = from.id
	trips += 1
	Game.world = target
	get_tree().change_scene_to_file(Modes.PLAYS[0]["scene"])

# --- Building ----------------------------------------------------------------------------------

func _build_rainbow() -> void:
	var parts := ToyParts.new(0.5, 0.3)
	for k in COLORS.size():
		_arch(parts, INNER + k * BAND + 0.02, INNER + (k + 1) * BAND - 0.02, DEEP * (1.0 - k * 0.06), Surf.of(COLORS[k], Surf.WOOD_X))
	var wide := INNER + COLORS.size() * BAND
	# Two feet, so that it stands.
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(side * (INNER + wide) * 0.5, 0.16, 0), Vector3(wide - INNER + 0.7, 0.42, DEEP + 1.0), Surf.of(Color("f2d6a0"), Surf.WOOD_X))
	var body := parts.build()
	body.name = "Rainbow"
	add_child(body)
	SurfaceLook.dress(body)
	# Karts bump into the legs, not into the picture.
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	for side: float in [-1.0, 1.0]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(wide - INNER, 6.0, DEEP)
		shape.shape = box
		shape.position = Vector3(side * (INNER + wide) * 0.5, 3.0, 0)
		solid.add_child(shape)
	add_child(solid)

## One arch with rounded edges: up a leg, round, and down again.
func _arch(parts: ToyParts, r0: float, r1: float, deep: float, color: Color) -> void:
	const SOFT := 0.13
	var line: Array[Transform2D] = [Transform2D(0.0, Vector2(0, 0.3))]  # x = outward, origin = foot of the leg on its radius
	for k in 33:
		line.append(Transform2D(PI * k / 32.0, Vector2(0, LEGS)))
	line.append(Transform2D(PI, Vector2(0, 0.3)))
	# The cross-section: (radius, depth, normal), a rectangle with cut and smoothed corners.
	var h := deep * 0.5
	var ring: Array[Vector2] = []
	var soft: Array[Vector2] = []
	for corner: Array in [[Vector2(r1 - SOFT, h - SOFT), 0.0], [Vector2(r0 + SOFT, h - SOFT), PI * 0.5], [Vector2(r0 + SOFT, SOFT - h), PI], [Vector2(r1 - SOFT, SOFT - h), PI * 1.5]]:
		for k in 4:
			var n := Vector2.from_angle(float(corner[1]) + PI * 0.5 * k / 3.0)
			ring.append((corner[0] as Vector2) + n * SOFT)
			soft.append(n)
	for i in line.size() - 1:
		for j in ring.size():
			var next := (j + 1) % ring.size()
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for pick: Array in [[i, j], [i + 1, j], [i + 1, next], [i, next]]:
				var turn := line[pick[0]]
				var out := turn.x
				var p := turn.origin + out * ring[pick[1]].x
				corners.append(Vector3(p.x, p.y, ring[pick[1]].y))
				normals.append(Vector3(out.x * soft[pick[1]].x, out.y * soft[pick[1]].x, soft[pick[1]].y))
			parts.patch(corners, normals, color)

func _build_picture() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := LEGS + INNER
	var edge := PackedVector2Array([Vector2(INNER, -LEGS + 0.05)])
	for k in 33:
		edge.append(Vector2.from_angle(PI * k / 32.0) * INNER)
	edge.append(Vector2(-INNER, -LEGS + 0.05))
	var put := func(p: Vector2, rim: float) -> void:
		st.set_color(Color(rim, 0, 0))
		st.set_uv(Vector2(0.5 + p.x / (2.0 * INNER), (INNER - p.y) / high))
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3(p.x, p.y, 0))
	var middle := Vector2(0, 0.6 - LEGS * 0.5)
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i + 1) % edge.size()]
		var a1 := a.lerp(middle, 0.16)
		var b1 := b.lerp(middle, 0.16)
		for tri: Array in [[a, 1.0, b1, 0.0, b, 1.0], [a, 1.0, a1, 0.0, b1, 0.0], [a1, 0.0, middle, 0.0, b1, 0.0]]:
			for k in 3:
				put.call(tri[k * 2], tri[k * 2 + 1])
	var pane := MeshInstance3D.new()
	pane.name = "Picture"
	pane.mesh = st.commit()
	pane.position = Vector3(0, LEGS, 0)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_picture = ShaderMaterial.new()
	_picture.shader = preload("res://assets/shaders/picture_door.gdshader")
	_picture.set_shader_parameter("picture", target.picture)
	_picture.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	if target.picture:
		var shape := target.picture.get_size()
		_picture.set_shader_parameter("crop", Vector2(2.0 * INNER / high * shape.y / shape.x, 1.0))
	pane.material_override = _picture
	add_child(pane)
