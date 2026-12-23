class_name BevelBox extends RefCounted
## A box with rounded edges, so toys catch the light like real ones instead of ending in a hard
## line. Same size and middle as a BoxMesh. `puff` > 0 swells the faces like a cushion.

static var _cache := {}

## How round the edges of a box of this size are when nobody says otherwise.
static func radius_for(size: Vector3) -> float:
	return clampf(minf(size.x, minf(size.y, size.z)) * 0.12, 0.012, 0.3)

static func mesh(size: Vector3, radius := -1.0, steps := 1, puff := 0.0) -> ArrayMesh:
	var key := "%s/%.3f/%d/%.2f" % [size, radius, steps, puff]
	if not _cache.has(key):
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays(size, radius, steps, puff))
		_cache[key] = made
	return _cache[key]

static func arrays(size: Vector3, radius := -1.0, steps := 1, puff := 0.0) -> Array:
	var half := size * 0.5
	var r := minf(radius if radius >= 0.0 else radius_for(size), minf(half.x, minf(half.y, half.z)) * 0.98)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var middle := 6 if puff > 0.0 else 1
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var us := _stops(half[u], r, steps, middle)
		var vs := _stops(half[v], r, steps, middle)
		for side: float in [1.0, -1.0]:
			var first := verts.size()
			for j in vs.size():
				for i in us.size():
					var p := Vector3.ZERO
					p[axis] = half[axis] * side
					p[u] = us[i]
					p[v] = vs[j]
					var inner := p.clamp(-(half - Vector3.ONE * r), half - Vector3.ONE * r)
					var n := (p - inner).normalized()
					var at := inner + n * r
					if puff > 0.0:
						# Fuller in the middle of each face, pinched at the seams.
						var q := at / half
						var swell := Vector3(cos(q.y * 1.45) * cos(q.z * 1.45), cos(q.x * 1.45) * cos(q.z * 1.45), cos(q.x * 1.45) * cos(q.y * 1.45))
						at += Vector3(signf(at.x), signf(at.y), signf(at.z)) * swell * Vector3(absf(n.x), absf(n.y), absf(n.z)) * puff
						n = (n + Vector3(q.x, q.y, q.z) * 1.3 * puff / maxf(half[half.min_axis_index()], 0.01)).normalized()
					verts.append(at)
					normals.append(n)
					uvs.append(Vector2(p[u], p[v]))
			var w := us.size()
			for j in vs.size() - 1:
				for i in w - 1:
					var a := first + j * w + i
					if side > 0.0:
						indices.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
					else:
						indices.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_INDEX] = indices
	return out

## Places along one side: close together in the rounded corners.
static func _stops(half: float, r: float, steps: int, middle: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in steps + 1:
		out.append(-(half - r) - r * tan(PI * 0.25 * (1.0 - float(k) / steps)))
	for k in range(1, middle):
		out.append(lerpf(-(half - r), half - r, float(k) / middle))
	for k in steps + 1:
		out.append(half - r + r * tan(PI * 0.25 * float(k) / steps))
	return out

## A cylinder or cone with rounded rims. Same size and middle as a CylinderMesh.
static func cylinder(top: float, bottom: float, height: float, sides: int) -> ArrayMesh:
	var key := "cyl%.3f/%.3f/%.3f/%d" % [top, bottom, height, sides]
	if not _cache.has(key):
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cylinder_arrays(top, bottom, height, sides))
		_cache[key] = made
	return _cache[key]

static func cylinder_arrays(top: float, bottom: float, height: float, sides: int) -> Array:
	var h := height * 0.5
	var bevel := func(r: float) -> float: return clampf(minf(r, height) * 0.14, 0.0, 0.25)
	var slope := Vector2(height, bottom - top).normalized()   # outward, up
	var profile: Array[Vector4] = []                           # radius, y, normal out, normal up
	if top > 0.001:
		var b: float = bevel.call(top)
		profile.append_array([Vector4(0, h, 0, 1), Vector4(top - b, h, 0, 1), Vector4(top - b * 0.3, h - b * 0.3, 0.7071, 0.7071)])
		profile.append(Vector4(top, h - b, slope.x, slope.y))
	else:
		profile.append(Vector4(0.0, h, slope.x, slope.y))
	if bottom > 0.001:
		var b: float = bevel.call(bottom)
		profile.append_array([Vector4(bottom, b - h, slope.x, slope.y), Vector4(bottom - b * 0.3, b * 0.3 - h, 0.7071, -0.7071)])
		profile.append_array([Vector4(bottom - b, -h, 0, -1), Vector4(0, -h, 0, -1)])
	else:
		profile.append(Vector4(0.0, -h, slope.x, slope.y))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for q in profile:
		for s in sides + 1:
			var a := TAU * s / sides
			verts.append(Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
			normals.append(Vector3(cos(a) * q.z, q.w, sin(a) * q.z).normalized())
	for r in profile.size() - 1:
		for s in sides:
			var i := r * (sides + 1) + s
			var j := i + sides + 1
			if profile[r].x > 0.0:
				indices.append_array([i, j, i + 1])
			if profile[r + 1].x > 0.0:
				indices.append_array([i + 1, j, j + 1])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_INDEX] = indices
	return out
