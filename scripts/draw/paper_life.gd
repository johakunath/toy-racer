class_name PaperLife extends Node3D
## What moves in the paper world: the sun, clouds, birds and a rainbow of card that hang from the sky
## on strings, paper planes that fly their rounds, and the air of the karts, which makes the painted
## pictures beside the road lean over. Nothing here touches the karts.

const SKY := [["sonne", 24.0], ["wolke", 30.0], ["vogel", 11.0], ["wolke", 24.0], ["regenbogen", 52.0], ["vogel", 9.0],
	["wolke", 34.0], ["vogel", 12.0], ["wolke", 26.0], ["vogel", 10.0]]
const MAX_KARTS := 6

@export var middle := Vector3.ZERO
@export var reach := 90.0            ## half the size of the place, in metres
## Shares of the way round where the paper planes fly.
@export var planes := 2

var _karts: Array[Kart] = []
var _hung: Array[Node3D] = []
var _planes: Array[Node3D] = []
var _scan := 0.0
var _time := 0.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for k in SKY.size():
		_hang(SKY[k][0], SKY[k][1], TAU * k / SKY.size() + 0.35, k)
	for k in planes:
		var plane := PaperWorld.plane_mesh(PaperWorld.WAX[k * 3 % PaperWorld.WAX.size()])
		add_child(plane)
		_planes.append(plane)
	SurfaceLook.dress_things(self)

## A card on two strings, far out over the hills, facing the middle.
func _hang(kind: String, size: float, angle: float, number: int) -> void:
	var holder := Node3D.new()
	var out := Vector3(sin(angle), 0, cos(angle))
	var ground := kind == "regenbogen"
	var high := 0.0 if ground else 34.0 + 9.0 * (number % 3)
	holder.position = middle + out * (reach + 46.0 + 12.0 * (number % 2)) + Vector3(0, high + size, 0)
	holder.basis = Basis(Vector3.UP, atan2(-out.x, -out.z))
	add_child(holder)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(Drawing.PICTURE % kind)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.55 if kind == "sonne" else 0.28
	quad.material = mat
	var card := MeshInstance3D.new()
	card.mesh = quad
	card.position.y = -size * 0.5
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.add_to_group(SurfaceLook.KEEP_GROUP)
	holder.add_child(card)
	if not ground:
		for side: float in [-0.25, 0.25]:
			var string := MeshInstance3D.new()
			var thread := BoxMesh.new()
			thread.size = Vector3(0.12, 90.0, 0.12)
			var grey := StandardMaterial3D.new()
			grey.albedo_color = Color("8f9bb0")
			grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			thread.material = grey
			string.mesh = thread
			string.position = Vector3(side * size, 45.0 - size * 0.22, -0.1)
			string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			string.add_to_group(SurfaceLook.KEEP_GROUP)
			holder.add_child(string)
	_hung.append(holder)

func _process(delta: float) -> void:
	_time += minf(delta, 0.1)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Kart)
	for k in _hung.size():
		var base := _hung[k].rotation
		if SKY[k][0] != "regenbogen":
			_hung[k].rotation = Vector3(0.03 * sin(_time * 0.7 + k), base.y, 0.06 * sin(_time * 0.55 + k * 1.9))
	for k in _planes.size():
		_fly(_planes[k], _time * (0.17 - 0.03 * k) + k * 2.6, k)
	var places := PackedVector4Array()
	for k in mini(_karts.size(), MAX_KARTS):
		var kart := _karts[k]
		if is_instance_valid(kart):
			var at := kart.ground_position()
			places.append(Vector4(at.x, at.y, at.z, absf(kart.speed())))
	places.resize(MAX_KARTS)
	for mat: ShaderMaterial in PaperWorld.all_card_materials():
		mat.set_shader_parameter("karts", places)

## A wide eight over the track, banking into the turns.
func _fly(plane: Node3D, u: float, number: int) -> void:
	var at := func(t: float) -> Vector3:
		return middle + Vector3(sin(t) * reach * 0.8, 15.0 + 4.0 * number + sin(t * 3.0) * 3.5, sin(t * 2.0 + number) * reach * 0.5)
	var here: Vector3 = at.call(u)
	var ahead: Vector3 = at.call(u + 0.02)
	var after: Vector3 = at.call(u + 0.05)
	var way := (ahead - here).normalized()
	var bend := way.cross((after - ahead).normalized()).y
	plane.transform = Transform3D(Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, clampf(bend * 9.0, -0.9, 0.9)), here).scaled_local(Vector3.ONE * 1.5)
