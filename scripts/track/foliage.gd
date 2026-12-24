class_name Foliage extends RefCounted
## Trees and bushes with real crowns: a bark trunk with a few limbs and hundreds of small leaf
## pictures (assets/surfaces/leaves, needles) round soft balls, all built when a track loads.
## Crown leaves always turn toward the camera and are lit like the ball they sit on, so a crown
## looks thick and round from everywhere; they sway in the wind (foliage.gdshader). A tree is
## 1 m tall and scaled by its placement. Scatter uses this in place of the simple tree models.

enum Kind { OAK, LINDEN, BIRCH, BLOSSOM, FIR, SPRUCE, BUSH }

const CHUNK := 26.0              ## trees are drawn in squares of this size, so unseen ones cost nothing
const NEAR_END := 46.0           ## metres: closer trees have small leaves, farther ones bigger, fewer
const FADE := 5.0
const VARIANTS := 2

## Leaf colours of a look: dark, bright, and an odd one some trees turn toward.
const PALETTES := {
	"summer": {
		Kind.OAK: [Color("1d5a22"), Color("6fae2c"), Color("9ac238")],
		Kind.LINDEN: [Color("2a6d25"), Color("8cc63a"), Color("c0d84a")],
		Kind.BIRCH: [Color("3f7d2a"), Color("a9cf48"), Color("dede5a")],
		Kind.BLOSSOM: [Color("c75c86"), Color("ffc3d8"), Color("fff0f4")],
		Kind.FIR: [Color("103f2c"), Color("3f8a4a"), Color("5fa05a")],
		Kind.SPRUCE: [Color("17492f"), Color("4d9650"), Color("7db35a")],
		Kind.BUSH: [Color("1f5f26"), Color("7cb83a"), Color("a8cc48")],
	},
	# Woods behind a sunny beach: greyer greens, dark pines.
	"beach": {
		Kind.OAK: [Color("2c5a2a"), Color("7fa848"), Color("b0b850")],
		Kind.LINDEN: [Color("3a6a30"), Color("9cbc52"), Color("c8cc60")],
		Kind.BIRCH: [Color("4a7a34"), Color("b0c858"), Color("dcd868")],
		Kind.BLOSSOM: [Color("b03a78"), Color("ff7ab8"), Color("ffc0e0")],
		Kind.FIR: [Color("14402e"), Color("468a4c"), Color("6a9c58")],
		Kind.SPRUCE: [Color("1c4a32"), Color("549452"), Color("86ae58")],
		Kind.BUSH: [Color("3a5f2a"), Color("8cae48"), Color("b8c058")],
	},
	# Dinosaur country: deep, wet greens; the odd tree in flower.
	"jungle": {
		Kind.OAK: [Color("0f4a26"), Color("4f9c2c"), Color("86b83a")],
		Kind.LINDEN: [Color("1a5a22"), Color("74b834"), Color("a8d048")],
		Kind.BIRCH: [Color("2c6a28"), Color("90c040"), Color("cfd850")],
		Kind.BLOSSOM: [Color("b02a2a"), Color("ff6a3a"), Color("ffb040")],
		Kind.FIR: [Color("0c3c2a"), Color("35824a"), Color("569a52")],
		Kind.SPRUCE: [Color("124630"), Color("428e4a"), Color("6cac50")],
		Kind.BUSH: [Color("12501f"), Color("5fae30"), Color("9aca40")],
	},
	# High mountains: dark firs, golden larches; "snowy" firs carry snow on every bough.
	"alpine": {
		Kind.OAK: [Color("1f5a24"), Color("78ac34"), Color("a4bc40")],
		Kind.LINDEN: [Color("2c6a26"), Color("8cbc3c"), Color("c0cc4c")],
		Kind.BIRCH: [Color("8a7a1c"), Color("e8c83c"), Color("ffe070")],
		Kind.BLOSSOM: [Color("c75c86"), Color("ffc3d8"), Color("fff0f4")],
		Kind.FIR: [Color("0c3a2c"), Color("2f7a48"), Color("4d9450")],
		Kind.SPRUCE: [Color("124432"), Color("3d8a4c"), Color("6aa650")],
		Kind.BUSH: [Color("1f5f26"), Color("74ae38"), Color("a0c044")],
	},
	"snowy": {
		Kind.FIR: [Color("0e3a34"), Color("2c6c50"), Color("4a8460")],
		Kind.SPRUCE: [Color("123f38"), Color("357a58"), Color("5a9066")],
	},
	"house": {
		Kind.BUSH: [Color("14502a"), Color("4fae4a"), Color("7cc95a")],
		Kind.FIR: [Color("0b3a22"), Color("2f8a45"), Color("4ba35a")],
	},
	"autumn": {
		Kind.OAK: [Color("8a3a12"), Color("f0901e"), Color("ffc23a")],
		Kind.LINDEN: [Color("9a5a10"), Color("ffc02e"), Color("ffe06a")],
		Kind.BIRCH: [Color("a87414"), Color("ffd23c"), Color("fff08a")],
		Kind.BLOSSOM: [Color("7d1f14"), Color("e84a22"), Color("ff8a3a")],
		Kind.FIR: [Color("123c2c"), Color("3d7f48"), Color("6a9a50")],
		Kind.SPRUCE: [Color("1a4430"), Color("4a8a4a"), Color("8aa850")],
		Kind.BUSH: [Color("6a3a14"), Color("d8782a"), Color("f0b040")],
	},
}

static var _meshes := {}
static var _materials := {}

## Draws trees at `places` (transforms whose scale is the tree's height) under `parent`.
## `mix` lists the kinds they are drawn from.
## `far_only`: scenery nobody drives to, always with the simple crowns and without shadows.
## `always_near`: a tree everybody looks at, always with its fine crown.
static func plant(parent: Node3D, places: Array[Transform3D], mix: Array, palette: String, far_only := false, always_near := false) -> void:
	var groups := {}  # Vector4i(chunk x, chunk z, kind, variant) -> PackedInt32Array
	for i in places.size():
		var p := places[i].origin
		var pick := hash(Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0)))
		var kind: int = mix[absi(pick) % mix.size()]
		var chunk := CHUNK * 4.0 if far_only else CHUNK
		var key := Vector4i(floori(p.x / chunk), floori(p.z / chunk), kind, absi(pick >> 8) % VARIANTS)
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(i)
	for key: Vector4i in groups:
		var ids: Array = groups[key]
		for level in ([1] if far_only else ([0] if always_near else [0, 1])):
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.use_custom_data = true
			multi.mesh = _mesh(key.z, key.w, level, palette)
			multi.instance_count = ids.size()
			for j in ids.size():
				var i: int = ids[j]
				multi.set_instance_transform(j, places[i])
				multi.set_instance_custom_data(j, Color(fmod(i * 0.618, 1.0), fmod(i * 0.755 + 0.3, 1.0), fmod(i * 0.382, 1.0), 0.0))
			var node := MultiMeshInstance3D.new()
			node.name = "Tree_%d_%d_%d_%d_%d" % [key.x, key.y, key.z, key.w, level]
			node.multimesh = multi
			node.extra_cull_margin = 1.5
			if far_only:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif always_near:
				pass
			elif level == 0:
				node.visibility_range_end = NEAR_END + CHUNK * 0.5
				node.visibility_range_end_margin = FADE
			else:
				node.visibility_range_begin = NEAR_END + CHUNK * 0.5
				node.visibility_range_begin_margin = FADE
			parent.add_child(node)

# --- Materials -----------------------------------------------------------------------------

static func leaf_material(kind: int, palette: String) -> ShaderMaterial:
	var key := "%s/%d" % [palette, kind]
	if _materials.has(key):
		return _materials[key]
	var colors: Array = (PALETTES[palette] as Dictionary)[kind]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/foliage.gdshader")
	var needles := kind == Kind.FIR or kind == Kind.SPRUCE
	mat.set_shader_parameter("leaves", SurfaceLook.texture("needles" if needles else "leaves"))
	mat.set_shader_parameter("color_deep", colors[0])
	mat.set_shader_parameter("color_bright", colors[1])
	mat.set_shader_parameter("color_odd", colors[2])
	if palette == "snowy":
		mat.set_shader_parameter("snow", 1.0)
	_materials[key] = mat
	return mat

static func bark_material(kind: int) -> StandardMaterial3D:
	var key := "bark%d" % kind
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = SurfaceLook.texture("bark_grey")
	mat.albedo_color = {Kind.BIRCH: Color("e9e4da"), Kind.FIR: Color("7a5136"), Kind.SPRUCE: Color("86593a")}.get(kind, Color("94694a"))
	mat.normal_enabled = true
	mat.normal_texture = SurfaceLook.texture("bark_normal")
	mat.normal_scale = 1.3
	mat.roughness = 0.9
	_materials[key] = mat
	return mat

# --- Meshes --------------------------------------------------------------------------------

static func _mesh(kind: int, variant: int, level: int, palette: String) -> ArrayMesh:
	var key := "%d/%d/%d/%s" % [kind, variant, level, palette]
	if _meshes.has(key):
		return _meshes[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + kind * 10 + variant
	var mesh := ArrayMesh.new()
	if kind == Kind.FIR or kind == Kind.SPRUCE:
		_conifer(mesh, rng, kind, level)
	else:
		_broadleaf(mesh, rng, kind, level)
	mesh.surface_set_material(0, bark_material(kind))
	mesh.surface_set_material(1, leaf_material(kind, palette))
	_meshes[key] = mesh
	return mesh

## Leaf cards being collected: the shader puts the corners round each card's middle.
class Cards extends RefCounted:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()   # r = shade, g = random, b = height in the crown, a = 1 turns to the camera
	var uvs := PackedVector2Array()
	var corners := PackedVector2Array()
	var indices := PackedInt32Array()

	func add(at: Array[Vector3], normal: Vector3, color: Color, uv_rect: Rect2, corner: Array[Vector2]) -> void:
		var first := verts.size()
		for k in 4:
			verts.append(at[k])
			normals.append(normal)
			colors.append(color)
			uvs.append(uv_rect.position + uv_rect.size * Vector2(1.0 if k == 1 or k == 2 else 0.0, 1.0 if k < 2 else 0.0))
			corners.append(corner[k])
		indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])

	func commit(mesh: ArrayMesh) -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = corners
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

static func _broadleaf(mesh: ArrayMesh, rng: RandomNumberGenerator, kind: int, level: int) -> void:
	var blobs: Array[Vector4] = []  # middle and radius
	var trunk_r := 0.034
	var trunk_top := 0.55
	match kind:
		Kind.OAK, Kind.BLOSSOM:
			blobs.append(Vector4(0, 0.63, 0, 0.23))
			blobs.append(Vector4(rng.randf_range(-0.05, 0.05), 0.82, rng.randf_range(-0.05, 0.05), 0.16))
			var n := 6
			for i in n:
				var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
				var r := rng.randf_range(0.2, 0.27)
				blobs.append(Vector4(cos(a) * r, rng.randf_range(0.47, 0.68), sin(a) * r, rng.randf_range(0.13, 0.18)))
			trunk_r = 0.045
		Kind.LINDEN:
			for i in 7:
				var f := i / 6.0
				var a := i * 2.4 + rng.randf()
				var r := 0.13 * sin(PI * (0.2 + 0.75 * f))
				blobs.append(Vector4(cos(a) * r, lerpf(0.38, 0.86, f), sin(a) * r, lerpf(0.19, 0.12, f)))
			blobs.append(Vector4(0, 0.6, 0, 0.21))
		Kind.BIRCH:
			for i in 9:
				var f := i / 8.0
				var a := i * 2.4 + rng.randf()
				var r := lerpf(0.15, 0.03, f)
				blobs.append(Vector4(cos(a) * r, lerpf(0.4, 0.93, f), sin(a) * r, lerpf(0.125, 0.07, f)))
			trunk_r = 0.022
			trunk_top = 0.85
		Kind.BUSH:
			blobs.append(Vector4(0, 0.42, 0, 0.42))
			for i in 5:
				var a := TAU * i / 5 + rng.randf_range(-0.4, 0.4)
				blobs.append(Vector4(cos(a) * 0.42, rng.randf_range(0.24, 0.36), sin(a) * 0.42, rng.randf_range(0.24, 0.34)))
			trunk_top = 0.2
			trunk_r = 0.03
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bend := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
	_limb(wood, Vector3.ZERO, Vector3(bend.x, trunk_top, bend.z), trunk_r, trunk_r * 0.5, 9 if level == 0 else 5, true)
	if level == 0 and kind != Kind.BUSH:
		for i in range(1, blobs.size()):
			var b := blobs[i]
			var from := Vector3(bend.x, 1, bend.z) * lerpf(0.55, 0.8, rng.randf()) * Vector3(1, minf(trunk_top, b.y - 0.02), 1)
			_limb(wood, from, Vector3(b.x, b.y, b.z) * Vector3(0.8, 1, 0.8), trunk_r * 0.42, trunk_r * 0.12, 5, false)
	wood.generate_tangents()
	wood.commit(mesh)
	# Leaves on every ball, not inside its neighbours.
	var cards := Cards.new()
	var card := (0.092 if level == 0 else 0.17) * (2.3 if kind == Kind.BUSH else 1.0) * (0.85 if kind == Kind.BIRCH else 1.0)
	var middle := Vector3.ZERO
	var low := INF
	var high := -INF
	for b in blobs:
		middle += Vector3(b.x, b.y, b.z) / blobs.size()
		low = minf(low, b.y - b.w)
		high = maxf(high, b.y + b.w)
	for b in blobs:
		var c := Vector3(b.x, b.y, b.z)
		var count := int(4.0 * PI * b.w * b.w / (card * card) * 0.95) + 4
		for i in count:
			var y := 1.0 - 2.0 * (i + 0.5) / count
			var a := i * 2.39996 + rng.randf_range(-0.3, 0.3)
			var dir := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var p := c + dir * b.w * rng.randf_range(0.72, 1.05)
			var buried := false
			for other in blobs:
				if other != b and p.distance_to(Vector3(other.x, other.y, other.z)) < other.w * 0.66:
					buried = true
			if buried:
				continue
			var normal := (dir * 0.75 + (p - middle).normalized() * 0.5 + Vector3(0, 0.2, 0)).normalized()
			var height := clampf((p.y - low) / (high - low), 0.0, 1.0)
			# Darker low in the crown and where a leaf lies deep between two balls.
			var shade := lerpf(0.42, 1.0, smoothstep(0.0, 0.75, height)) * lerpf(0.7, 1.0, clampf(dir.dot((p - middle).normalized()) * 0.5 + 0.5, 0.0, 1.0))
			var size := card * rng.randf_range(0.85, 1.35)
			var spin := rng.randf() * TAU
			var sx := Vector2(cos(spin), sin(spin)) * size
			var sy := Vector2(-sin(spin), cos(spin)) * size
			var which := rng.randi() % 4
			cards.add([p, p, p, p], normal, Color(shade, rng.randf(), height, 1.0),
				Rect2((which % 2) * 0.5, (which / 2) * 0.5, 0.5, 0.5), [-sx - sy, sx - sy, sx + sy, -sx + sy])
	cards.commit(mesh)

static func _conifer(mesh: ArrayMesh, rng: RandomNumberGenerator, kind: int, level: int) -> void:
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(wood, Vector3.ZERO, Vector3(0, 0.95, 0), 0.03, 0.004, 8 if level == 0 else 5, true)
	wood.generate_tangents()
	wood.commit(mesh)
	var cards := Cards.new()
	var wide := 0.29 if kind == Kind.FIR else 0.23
	# A dark core behind the boughs, so no sky shows through the middle.
	for i in (26 if level == 0 else 12):
		var f := (i + 0.5) / (26.0 if level == 0 else 12.0)
		var p := Vector3(0, lerpf(0.16, 0.9, f), 0)
		var size := lerpf(wide * 0.62, 0.03, f)
		var a := i * 2.4
		p += Vector3(cos(a), 0, sin(a)) * size * 0.35
		var up := Vector2(0, size * 1.1)
		var right := Vector2(size, 0)
		cards.add([p, p, p, p], (Vector3(cos(a), 0.4, sin(a))).normalized(), Color(0.12, rng.randf(), f * 0.4, 1.0),
			Rect2((i % 2) * 0.5, 0.25, 0.5, 0.7), [-right - up, right - up, right + up, -right + up])
	var tiers := 19 if level == 0 else 10
	for t in tiers:
		var f := float(t) / (tiers - 1)
		var y := lerpf(0.13, 0.95, pow(f, 0.92))
		var reach := lerpf(wide, 0.045, pow(f, 0.88)) * rng.randf_range(0.9, 1.1)
		var count := maxi(5, int((15 if level == 0 else 9) * (1.0 - f * 0.6)))
		var droop := lerpf(0.5, -0.5, f)  # low branches hang, the top ones reach up
		for i in count:
			var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / count + t * 1.7
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var length := reach * rng.randf_range(0.82, 1.15)
			var foot := out * 0.01 + Vector3(0, y + 0.015, 0)
			var tip := foot + out * length - Vector3(0, droop * length, 0)
			var half := length * (0.4 if level == 0 else 0.6) + 0.014
			# Boughs roll to one side, some hang almost upright: thick from every direction.
			var roll := rng.randf_range(0.25, 1.15) * (1.0 if i % 2 == 0 else -1.0)
			var wing := (side * cos(roll) + Vector3.UP * sin(roll)) * half
			var normal := (out * 0.8 + Vector3(0, 0.65, 0)).normalized()
			var which := rng.randi() % 2
			cards.add([foot - wing, foot + wing, tip + wing, tip - wing],
				normal, Color(lerpf(0.55, 1.0, f) * rng.randf_range(0.85, 1.0), rng.randf(), f, 0.0), Rect2(which * 0.5, 0, 0.5, 1),
				[Vector2(0, 0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0)])
	cards.commit(mesh)

## A round tapered limb from a to b; the trunk (`flare`) widens toward the roots.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int, flare: bool) -> void:
	var dir := (b - a).normalized()
	var x := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.BACK).normalized()
	var z := dir.cross(x).normalized()
	var steps := 5 if flare else 1
	for i in steps:
		for j in sides:
			var quad: Array = []
			for corner: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var f := float(corner[0]) / steps
				f = f * f if flare else f
				var ang := TAU * float(corner[1]) / sides
				var r := lerpf(ra, rb, f)
				if flare:
					r *= 1.0 + 0.8 * pow(1.0 - minf(f * 5.0, 1.0), 2.0) * (1.0 + 0.25 * sin(ang * 3.0))
				var n := (x * cos(ang) + z * sin(ang)).normalized()
				quad.append([a.lerp(b, f) + n * r, n, Vector2(float(corner[1]) / sides * 2.0, f * (b - a).length() * 5.0)])
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(quad[k][1])
				st.set_uv(quad[k][2])
				st.add_vertex(quad[k][0])
