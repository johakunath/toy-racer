class_name WayTrail extends Node3D
## The glowing trail: golden arrows on the ground that run ahead of a player's vehicle along the way
## to where he is needed (the floor map's way, round houses and over bridges). Only he sees his.

const COUNT := 15
const GAP := 3.6             ## metres between two arrows
const FIRST := 5.0           ## the first one this far ahead of the vehicle
const RUN := 6.0             ## metres a second the arrows run
const REFRESH := 0.12

var _map: OpenMap
var _field := PackedInt32Array()
var _kart: Kart
var _mesh := MultiMeshInstance3D.new()
var _line: Array[Vector3] = []
var _wait := 0.0
var _time := 0.0

func _init(player_index: int, color: Color) -> void:
	name = "WayTrail%d" % player_index
	top_level = true
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = _arrow()
	multi.instance_count = COUNT
	_mesh.multimesh = multi
	_mesh.layers = XRay.layer(player_index)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 100, 1000))
	_mesh.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.82, 0.2).lerp(color, 0.12) * 1.5
	_mesh.material_override = mat
	add_child(_mesh)
	visible = false

func follow(kart: Kart, map: OpenMap, field: PackedInt32Array) -> void:
	_kart = kart
	_map = map
	_field = field
	_line.clear()
	_wait = 0.0
	visible = true

func stop() -> void:
	visible = false

func _process(delta: float) -> void:
	if not visible or _kart == null or not is_instance_valid(_kart) or not _map.is_ready():
		return
	_time += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = REFRESH
		_trace()
	_draw_arrows()

## Walks down the field from the vehicle and smooths the steps into a line.
func _trace() -> void:
	var raw: Array[Vector3] = [_kart.ground_position()]
	var p := raw[0]
	for k in 34:
		var d := _map.direction(_field, p, 4)
		if d == Vector3.ZERO:
			break
		p += d * 2.0
		var cell := _map.cell_at(p)
		if cell >= 0 and _map.height[cell] > -900.0 and absf(_map.height[cell] - p.y) < 3.0:
			p.y = _map.height[cell]
		raw.append(p)
	_line = raw
	for _pass in 3:
		var soft: Array[Vector3] = _line.duplicate()
		for i in range(1, _line.size() - 1):
			soft[i] = (_line[i - 1] + _line[i] * 2.0 + _line[i + 1]) * 0.25
		_line = soft

func _draw_arrows() -> void:
	var multi := _mesh.multimesh
	var shift := fposmod(_time * RUN, GAP)
	for i in COUNT:
		var s := FIRST + i * GAP + shift
		var at := _at(s)
		if at.is_empty():
			multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		var dir: Vector3 = at[1]
		var far := (i + shift / GAP) / COUNT
		var size := lerpf(1.25, 0.9, far)
		var basis := Basis.looking_at(-dir, Vector3.UP).scaled(Vector3.ONE * size)
		multi.set_instance_transform(i, Transform3D(basis, (at[0] as Vector3) + Vector3.UP * 0.28))
		var fade := clampf(minf(i + shift / GAP, (1.0 - far) * 5.0), 0.0, 1.0)
		multi.set_instance_color(i, Color(1, 1, 1, 0.95 * fade * (0.75 + 0.25 * sin(_time * 5.0 - i * 0.8))))

## [point, direction] `s` metres along the line; [] past its end.
func _at(s: float) -> Array:
	for i in range(1, _line.size()):
		var step := _line[i] - _line[i - 1]
		var long := step.length()
		if s <= long and long > 0.01:
			return [_line[i - 1] + step * (s / long), step / long]
		s -= long
	return []

## A plump chevron lying on the ground, pointing to +z.
static func _arrow() -> ArrayMesh:
	var outline := PackedVector2Array([Vector2(0, 1.15), Vector2(1.15, -0.1), Vector2(1.15, -0.85), Vector2(0, 0.3), Vector2(-1.15, -0.85), Vector2(-1.15, -0.1)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri: Array in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 5]]:
		for k: int in tri:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(outline[k].x, 0, outline[k].y))
	return st.commit()
