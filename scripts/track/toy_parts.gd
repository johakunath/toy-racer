class_name ToyParts extends RefCounted
## Builds a small toy figure (teddy, owl, hedgehog ...) at runtime from primitive shapes: every
## shape is merged into one mesh with one surface per colour, so a whole figure costs a few
## draw calls. Balls can be squashed into eggs; their normals stay correct.
##
##   var parts := ToyParts.new(0.8)
##   parts.ball(Vector3(0, 1, 0), Vector3(1.0, 1.3, 0.9), Color("e8731e"))
##   add_child(parts.build())

var _rough := 0.6
var _coat := 0.0
var _parts := {}                  ## Color -> SurfaceTool
static var _materials := {}       ## "color/rough/coat" -> StandardMaterial3D
static var _arrays := {}          ## mesh key -> mesh arrays
var thrifty := false              ## for scenery beside the road: small balls get fewer corners, big ones more
var triangles := 0                ## added so far (track builders print it)

func _init(rough := 0.6, coat := 0.0) -> void:
	_rough = rough
	_coat = coat

## A ball (or an egg, with three radii) around `at`, turned by `basis`. `detail` 0: a pebble.
func ball(at: Vector3, radii: Vector3, color: Color, basis := Basis.IDENTITY, detail := 1) -> void:
	var sides := 20 * detail
	if thrifty:
		var r := radii[radii.max_axis_index()]
		sides = 12 if r < 0.55 else (16 if r < 1.1 else (20 if r < 4.0 else 40))
	if detail == 0:
		sides = 8
	var key := "ball%d" % sides
	if not _arrays.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = sides
		mesh.rings = sides / 2 - (1 if thrifty and sides < 20 else 0)
		_arrays[key] = mesh.get_mesh_arrays()
	add(_arrays[key], Transform3D(basis * Basis.from_scale(radii), at), color)

## A cylinder or cone (top radius 0) standing along the basis' y axis, centred on `at`.
func cylinder(at: Vector3, top: float, bottom: float, height: float, color: Color, basis := Basis.IDENTITY, sides := 12) -> void:
	var key := "cyl%.3f/%.3f/%d" % [top / maxf(bottom, 0.001), height / maxf(bottom, 0.001), sides]
	var scale := maxf(bottom, 0.001)
	if not _arrays.has(key):
		_arrays[key] = BevelBox.cylinder_arrays(top / scale, 1.0, height / scale, sides)
	add(_arrays[key], Transform3D(basis * Basis.from_scale(Vector3.ONE * scale), at), color)

## A box with rounded edges, centred on `at`.
func box(at: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	add(BevelBox.arrays(size), Transform3D(basis, at), Surf.of(color, Surf.along(Surf.kind_of(color), size)))

## Four corners in a row with one normal each.
func patch(corners: Array[Vector3], normals: Array[Vector3], color: Color, both_sides := false) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(corners)
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array(normals)
	var turned := (corners[2] - corners[0]).cross(corners[1] - corners[0]).dot(normals[0]) + (corners[3] - corners[0]).cross(corners[2] - corners[0]).dot(normals[0]) < 0.0
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3])
	add(arrays, Transform3D.IDENTITY, color)
	if both_sides:
		patch(corners, [-normals[0], -normals[1], -normals[2], -normals[3]] as Array[Vector3], color)

## A round body in coloured stripes from bottom to top (balloon, tent, wall): `profile` = points
## (radius, height), `stripes` of them round it, colours taken in turn.
func turned(at: Vector3, profile: PackedVector2Array, colors: Array[Color], stripes: int, both_sides := false) -> void:
	var fine := maxi(1, ceili(48.0 / stripes))
	var slope := PackedVector2Array()
	for j in profile.size():
		var d := profile[mini(j + 1, profile.size() - 1)] - profile[maxi(j - 1, 0)]
		slope.append(Vector2(d.y, -d.x).normalized())
	for k in stripes * fine:
		var color := colors[(k / fine) % colors.size()]
		var a := Vector3(cos(TAU * k / (stripes * fine)), 0, sin(TAU * k / (stripes * fine)))
		var b := Vector3(cos(TAU * (k + 1) / (stripes * fine)), 0, sin(TAU * (k + 1) / (stripes * fine)))
		for j in profile.size() - 1:
			var p := profile[j]
			var q := profile[j + 1]
			var up := Vector3.UP
			patch([at + a * p.x + up * p.y, at + b * p.x + up * p.y, at + b * q.x + up * q.y, at + a * q.x + up * q.y] as Array[Vector3],
				[a * slope[j].x + up * slope[j].y, b * slope[j].x + up * slope[j].y, b * slope[j + 1].x + up * slope[j + 1].y, a * slope[j + 1].x + up * slope[j + 1].y] as Array[Vector3],
				color, both_sides)

## A striped tent roof: swoops up to a point, scallops hang from its edge, a golden ball on top.
func tent_roof(at: Vector3, r: float, height: float, colors: Array[Color], stripes := 16, drop := 0.8) -> void:
	var line := PackedVector2Array()
	for j in 9:
		var u := j / 8.0
		line.append(Vector2(lerpf(r, 0.02, u), height * pow(u, 1.35)))
	turned(at, line, colors, stripes, true)
	for k in stripes * 2:
		var color := colors[(k / 2 + 1) % colors.size()]
		var mid := TAU * (k + 0.5) / (stripes * 2)
		var half := TAU * 0.5 / (stripes * 2)
		var last := Vector2(-1.0, 0.0)
		for j in range(1, 7):
			var x := -1.0 + j / 3.0
			var next := Vector2(x, sqrt(maxf(1.0 - x * x, 0.0)))
			var a := Vector3(cos(mid + half * last.x), 0, sin(mid + half * last.x))
			var b := Vector3(cos(mid + half * next.x), 0, sin(mid + half * next.x))
			patch([at + a * r + Vector3(0, 0.05, 0), at + b * r + Vector3(0, 0.05, 0), at + b * r - Vector3(0, drop * (0.35 + 0.65 * next.y), 0), at + a * r - Vector3(0, drop * (0.35 + 0.65 * last.y), 0)] as Array[Vector3],
				[a, b, b, a] as Array[Vector3], color, true)
			last = next
	ball(at + Vector3(0, height + 0.1, 0), Vector3.ONE * minf(0.5, r * 0.09), Color("ffc21e"))

## Adds mesh arrays moved by `xform` (no mirroring). Normals use the inverse transpose, so
## squashed balls still shade like eggs.
func add(arrays: Array, xform: Transform3D, color: Color) -> void:
	if not _parts.has(color):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[color] = st
	var st := _parts[color] as SurfaceTool
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uvs := PackedVector2Array()
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		uvs = arrays[Mesh.ARRAY_TEX_UV]
	triangles += indices.size() / 3
	var nb := xform.basis.inverse().transposed()
	for k in indices:
		st.set_uv(uvs[k] if k < uvs.size() else Vector2.ZERO)
		st.set_normal((nb * normals[k]).normalized())
		st.add_vertex(xform * verts[k])

## The finished figure as one MeshInstance3D (empty parts are fine).
func build(shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Only the mesh, for things that stand about many times.
func mesh() -> ArrayMesh:
	var made := ArrayMesh.new()
	for color: Color in _parts:
		var st := _parts[color] as SurfaceTool
		st.index()
		st.commit(made)
		made.surface_set_material(made.get_surface_count() - 1, material(color, _rough, _coat))
	_parts.clear()
	return made

static func material(color: Color, rough := 0.6, coat := 0.0) -> StandardMaterial3D:
	var key := "%s/%.2f/%.2f" % [color.to_html(), rough, coat]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	if coat > 0.0:
		mat.clearcoat_enabled = true
		mat.clearcoat = coat
		mat.clearcoat_roughness = 0.3
	mat.rim_enabled = true
	mat.rim = 0.25
	mat.rim_tint = 0.85
	_materials[key] = mat
	return mat
