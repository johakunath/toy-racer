class_name BrickJar extends Node3D
## The family's jar in the middle of the Sandkasten: a glass as tall as a house that fills with
## the bricks everybody collects.

const RADIUS := 3.5
const TALL := 8.6
const FOOT := 1.5                ## metres of wooden stand under the glass
const FULL := 420                ## bricks that fit in; more only count
const BRICK := 2.1
const LAYER := 0.62
const DROP_SECONDS := 0.35

var count := 0

var _bricks := MultiMesh.new()
var _seats: Array[Transform3D] = []
var _dropping := {}              ## brick index -> seconds since it fell in
var _glass: MeshInstance3D
var _wobble := 0.0

func _init() -> void:
	name = "Jar"

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var layer := 0
	while _seats.size() < FULL:
		# Rings of bricks, each layer turned a bit: looks poured in, never pokes through the glass.
		for ring in 4:
			var r := [0.0, 0.95, 1.85, 2.72][ring] as float
			var n := [1, 5, 9, 14][ring] as int
			for k in n:
				var a := TAU * k / n + layer * 0.7 + rng.randf() * 0.25
				var at := Vector3(cos(a) * r, FOOT + 0.35 + layer * LAYER + rng.randf_range(-0.08, 0.08), sin(a) * r)
				var turn := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))
				_seats.append(Transform3D(turn.scaled(Vector3.ONE * BRICK), at))
		layer += 1
	_seats.resize(FULL)
	_bricks.transform_format = MultiMesh.TRANSFORM_3D
	_bricks.use_colors = true
	_bricks.mesh = white_brick()
	_bricks.instance_count = FULL
	_bricks.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _bricks
	node.custom_aabb = AABB(Vector3(-RADIUS, 0, -RADIUS), Vector3(RADIUS * 2, TALL + 8.0, RADIUS * 2))
	add_child(node)
	if DisplayServer.get_name() != "headless":
		_build_glass()

## A brick that takes its colour from the MultiMesh.
static func white_brick() -> ArrayMesh:
	var mesh := Brick.mesh_of(0).duplicate() as ArrayMesh
	mesh.surface_set_material(0, tinted())
	return mesh

static func tinted() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.3
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.6
	mat.rim_enabled = true
	mat.rim = 0.25
	return mat

## Where flying bricks go in.
func mouth() -> Vector3:
	return global_position + Vector3(0, FOOT + TALL + 0.6, 0)

func add(color: Color) -> void:
	if count < FULL:
		_bricks.set_instance_color(count, color)
		_bricks.set_instance_transform(count, _seats[count])
		_dropping[count] = 0.0
		_bricks.visible_instance_count = count + 1
	count += 1
	_wobble = 1.0

## For the building at the end: only `part` (0..1) of the bricks is still in the jar.
func show_part(part: float) -> void:
	_dropping.clear()
	_bricks.visible_instance_count = roundi(mini(count, FULL) * clampf(part, 0.0, 1.0))

func _process(delta: float) -> void:
	for k: int in _dropping.keys():
		var t: float = _dropping[k] + delta
		var u := minf(t / DROP_SECONDS, 1.0)
		var seat := _seats[k]
		_bricks.set_instance_transform(k, Transform3D(seat.basis, seat.origin.lerp(Vector3(0, FOOT + TALL, 0), 1.0 - u * u)))
		if u >= 1.0:
			_dropping.erase(k)
		else:
			_dropping[k] = t
	_wobble = maxf(_wobble - delta * 4.0, 0.0)
	if _glass:
		_glass.scale = Vector3(1.0 + 0.02 * _wobble, 1.0 - 0.02 * _wobble, 1.0 + 0.02 * _wobble)

func _build_glass() -> void:
	# The outline of a preserving jar, turned round: belly, shoulder, thick lip.
	var outline := PackedVector2Array([Vector2(0.0, 0.0), Vector2(3.2, 0.0), Vector2(3.55, 0.35), Vector2(3.6, 1.2), Vector2(3.6, 6.6),
		Vector2(3.4, 7.3), Vector2(3.0, 7.8), Vector2(2.9, 8.2), Vector2(3.15, 8.35), Vector2(3.15, 8.6), Vector2(2.85, 8.65)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 48
	for i in outline.size():
		for k in sides + 1:
			var a := TAU * k / sides
			st.set_uv(Vector2(float(k) / sides, float(i) / outline.size()))
			st.add_vertex(Vector3(cos(a) * outline[i].x, FOOT + outline[i].y, sin(a) * outline[i].x))
	for i in outline.size() - 1:
		for k in sides:
			var p := i * (sides + 1) + k
			for id: int in [p, p + sides + 1, p + 1, p + 1, p + sides + 1, p + sides + 2]:
				st.add_index(id)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/jar.gdshader")
	_glass = MeshInstance3D.new()
	_glass.mesh = st.commit()
	_glass.material_override = mat
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass)
