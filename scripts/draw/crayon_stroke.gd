class_name CrayonStroke extends Node3D
## A crayon line on the sheet that grows while a kart drives: points on the ground in, a flat band of
## wax out (assets/shaders/crayon_line.gdshader). Built in pieces, so a long line stays cheap.

const PIECE := 40                ## points per piece; only the last piece is built again
const STEP := 0.55               ## metres between two points

var length := 0.0
var points := PackedVector2Array()

var _half := 0.9
var _y := 0.03
var _material: ShaderMaterial
var _pieces: Array[MeshInstance3D] = []
var _along := PackedFloat32Array()

func _init(color: Color, half_width := 0.9, y := 0.03) -> void:
	_half = half_width
	_y = y
	if DisplayServer.get_name() != "headless":
		_material = ShaderMaterial.new()
		_material.shader = load("res://assets/shaders/crayon_line.gdshader")
		_material.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
		_material.set_shader_parameter("color", color)
		_material.set_shader_parameter("half_width", half_width)

func set_look(key: StringName, value: float) -> void:
	if _material:
		_material.set_shader_parameter(key, value)

## The kart is here now. True when the line has grown.
func reach(p: Vector2) -> bool:
	if not points.is_empty():
		var step := points[points.size() - 1].distance_to(p)
		if step < STEP:
			return false
		length += step
	points.append(p)
	_along.append(length)
	if _material and points.size() > 1:
		_build_last()
	return true

## All at once (the ring round the flag).
func draw(line: PackedVector2Array) -> void:
	for p in line:
		reach(p)

## The same line, bent into another shape (as many points as before).
func bend(line: PackedVector2Array) -> void:
	points = line
	for k in range(1, points.size()):
		_along[k] = _along[k - 1] + points[k - 1].distance_to(points[k])
	for piece in _pieces.size():
		_build(piece, mini((piece + 1) * PIECE + 1, points.size()))

func _build_last() -> void:
	_build((points.size() - 2) / PIECE, points.size())

func _build(piece: int, end: int) -> void:
	var n := points.size()
	if piece >= _pieces.size():
		var node := MeshInstance3D.new()
		node.material_override = _material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_to_group(SurfaceLook.KEEP_GROUP)
		add_child(node)
		_pieces.append(node)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for k in range(piece * PIECE, end):
		var way := (points[mini(k + 1, n - 1)] - points[maxi(k - 1, 0)]).normalized()
		var side := Vector2(-way.y, way.x) * _half
		for s: float in [1.0, -1.0]:
			# A hair higher every piece: where the line crosses itself, the newer wax lies on top.
			verts.append(Vector3(points[k].x + side.x * s, _y + 0.002 * piece, points[k].y + side.y * s))
			normals.append(Vector3.UP)
			uvs.append(Vector2(_half * s, _along[k]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	_pieces[piece].mesh = mesh
