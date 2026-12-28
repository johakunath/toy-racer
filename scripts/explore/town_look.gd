class_name TownLook extends RefCounted
## Spielzeugstadt drawn like the race tracks: a real lawn with turf and flowers, asphalt streets,
## sandy banks, wooden bridges, and trees and hedges with leaves in place of green balls. All of it
## is worked out from the town's two finished meshes when the world loads (SurfaceLook), so
## tools/build_town.gd and the houses stay as they are, whoever changes them.

const TURF_CELL := 0.5
## Colours of tools/build_town.gd on the ground: what they are made of.
const GROUND := {
	"d8cdb8": Surf.COBBLE, "cdc3af": Surf.COBBLE,  # pavements, places
	"dcbf8c": Surf.SAND, "6b4428": Surf.SOIL, "82573a": Surf.SOIL,  # the garden (tools/build_garden.gd)
	"5a5d6b": Surf.STREET, "f4f6fb": Surf.STREET, "646874": Surf.STREET, "c9ced8": Surf.PLASTER, "b8bcc8": Surf.PLASTER,
	"e8d39a": Surf.SOIL, "b89a6a": Surf.SOIL, "b5793f": Surf.WOOD_X, "7a4a26": Surf.WOOD_X, "613b1e": Surf.WOOD_X,
	"9f6a37": Surf.WOOD_X, "a3a8b6": Surf.COBBLE, "7d8392": Surf.COBBLE, "8f93a0": Surf.COBBLE,
}
## The same for the things standing on it (houses keep their plain toy colours).
const THINGS := {"b5793f": Surf.WOOD_X, "7a4a26": Surf.WOOD_X, "bc8652": Surf.WOOD_X, "7d8392": Surf.COBBLE, "a3a8b6": Surf.COBBLE}
const LEAF_COLORS := ["3fb44a", "2a8a36"]
const TRUNK_COLOR := "7a4a26"

var _root: Node3D
var _lo := Vector2.ZERO
var _size := Vector2i.ZERO
var _grows := PackedByteArray()      ## per pixel: 255 = grass
var _height := PackedFloat32Array()

static func fits(root: Node) -> bool:
	return root.has_node("GroundMesh") and root.has_node("TownMesh") and root.has_meta("room_lo")

static func dress(root: Node3D) -> void:
	var look := TownLook.new()
	look._root = root
	look._lo = (root.get_meta("room_lo") as Vector2) - Vector2.ONE * 6.0
	look._size = Vector2i(((root.get_meta("room_hi") as Vector2) + Vector2.ONE * 6.0 - look._lo) / TURF_CELL)
	look._grows.resize(look._size.x * look._size.y)
	look._grows.fill(255)
	look._height.resize(look._grows.size())
	look._ground(root.get_node("GroundMesh") as MeshInstance3D)
	look._town(root.get_node("TownMesh") as MeshInstance3D)
	look._water()
	look._plant()

# --- Ground ------------------------------------------------------------------------------------

func _ground(node: MeshInstance3D) -> void:
	var arrays := node.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kinds := {}
	for v in colors.size():
		var c := colors[v]
		var key := c.to_rgba32()
		if not kinds.has(key):
			var kind: int = -1 if c.g > c.r + 0.12 and c.g > c.b + 0.12 else GROUND.get(c.to_html(false), Surf.PLASTIC)
			kinds[key] = Color.TRANSPARENT if kind < 0 else Surf.of(c, kind)
		colors[v] = kinds[key]
	var lawn := PackedInt32Array()
	var rest := PackedInt32Array()
	for t in range(0, order.size(), 3):
		var a := order[t]
		(lawn if colors[a].a == 0.0 else rest).append_array([a, order[t + 1], order[t + 2]])
	for t in range(0, lawn.size(), 3):
		if verts[lawn[t]].y > 0.02 or verts[lawn[t + 1]].y > 0.02 or verts[lawn[t + 2]].y > 0.02:
			_fill(verts[lawn[t]], verts[lawn[t + 1]], verts[lawn[t + 2]], true)
	for t in range(0, rest.size(), 3):
		_fill(verts[rest[t]], verts[rest[t + 1]], verts[rest[t + 2]], false)
	var mesh := ArrayMesh.new()
	for part: PackedInt32Array in [lawn, rest]:
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = verts
		out[Mesh.ARRAY_NORMAL] = normals
		if part == rest:
			out[Mesh.ARRAY_COLOR] = colors
		out[Mesh.ARRAY_INDEX] = part
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	mesh.surface_set_material(0, SurfaceLook.lawn())
	mesh.surface_set_material(1, node.mesh.surface_get_material(0))
	node.mesh = mesh

## Marks a triangle on the turf map: grass at its height, or no grass.
func _fill(a: Vector3, b: Vector3, c: Vector3, grass: bool) -> void:
	var pa := (Vector2(a.x, a.z) - _lo) / TURF_CELL
	var pb := (Vector2(b.x, b.z) - _lo) / TURF_CELL
	var pc := (Vector2(c.x, c.z) - _lo) / TURF_CELL
	var low := pa.min(pb).min(pc) - Vector2.ONE * 0.5
	var high := pa.max(pb).max(pc) + Vector2.ONE * 0.5
	var area := (pb - pa).cross(pc - pa)
	var tiny := absf(area) < 0.0001
	for y in range(maxi(floori(low.y), 0), mini(ceili(high.y), _size.y)):
		for x in range(maxi(floori(low.x), 0), mini(ceili(high.x), _size.x)):
			var at := y * _size.x + x
			var p := Vector2(x + 0.5, y + 0.5)
			if tiny:
				if not grass and Geometry2D.get_closest_point_to_segment(p, low + Vector2.ONE * 0.5, high - Vector2.ONE * 0.5).distance_to(p) < 0.9:
					_grows[at] = 0
				continue
			var u := (pb - p).cross(pc - p) / area
			var v := (pc - p).cross(pa - p) / area
			var w := 1.0 - u - v
			var slack := -0.02 if grass else -0.7 / maxf(sqrt(absf(area)), 1.0)
			if u < slack or v < slack or w < slack:
				continue
			if grass:
				_height[at] = a.y * u + b.y * v + c.y * w + 0.03
			else:
				_grows[at] = 0

func _water() -> void:
	var river := _root.get_node_or_null("RiverWater") as MeshInstance3D
	if river:
		var faces := river.mesh.get_faces()
		for t in range(0, faces.size(), 3):
			_fill(faces[t], faces[t + 1], faces[t + 2], false)
	for node in _root.find_children("*", "Pond", true, false):
		var pond := node as Pond
		var reach := pond.radius * 1.16 + Pond.SHORE
		for k in 24:
			var a := TAU * k / 24.0
			var b := TAU * (k + 1) / 24.0
			_fill(pond.position, pond.position + Vector3(cos(a), 0, sin(a)) * reach, pond.position + Vector3(cos(b), 0, sin(b)) * reach, false)

# --- Trees and hedges ----------------------------------------------------------------------------

func _town(node: MeshInstance3D) -> void:
	var source := node.mesh
	var balls: Array[Array] = []       # [centre, radii]
	var trunks: Array[AABB] = []
	var kept := {}                     # surface -> indices that stay
	var tall_parts: Array[Array] = []  # possible trunks: [surface, bounds, indices]
	for k in source.get_surface_count():
		var plain := source.surface_get_material(k) as StandardMaterial3D
		if plain == null:
			continue
		var html := plain.albedo_color.to_html(false)
		if not html in LEAF_COLORS and html != TRUNK_COLOR:
			continue
		var arrays := source.surface_get_arrays(k)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var stay := PackedInt32Array()
		for part: PackedInt32Array in _parts(arrays[Mesh.ARRAY_INDEX], verts.size()):
			var box := AABB(verts[part[0]], Vector3.ZERO)
			for v in part:
				box = box.expand(verts[v])
			if html == TRUNK_COLOR:
				if box.size.x < 1.4 and box.size.z < 1.4 and box.size.y > 2.2 and box.size.y < 6.0:
					tall_parts.append([k, box, part])
				else:
					stay.append_array(part)
			elif _is_ball(verts, part, box):
				balls.append([box.get_center(), box.size * 0.5])
			else:
				stay.append_array(part)
		kept[k] = stay
	# A trunk is an upright post with a ball of leaves over it.
	for part in tall_parts:
		var box: AABB = part[1]
		var mid := box.get_center()
		var is_trunk := false
		for ball in balls:
			var c: Vector3 = ball[0]
			if Vector2(c.x - mid.x, c.z - mid.z).length() < 0.5 and c.y > mid.y:
				is_trunk = true
		if is_trunk:
			trunks.append(box)
		else:
			var stay: PackedInt32Array = kept[part[0]]
			stay.append_array(part[2])
			kept[part[0]] = stay
	var mesh := ArrayMesh.new()
	for k in source.get_surface_count():
		var arrays := source.surface_get_arrays(k)
		if kept.has(k):
			arrays[Mesh.ARRAY_INDEX] = kept[k]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if order.is_empty():
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for t in range(0, order.size(), 3):
			if minf(verts[order[t]].y, minf(verts[order[t + 1]].y, verts[order[t + 2]].y)) < 0.35:
				_fill(verts[order[t]], verts[order[t + 1]], verts[order[t + 2]], false)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var plain := source.surface_get_material(k)
		if plain is StandardMaterial3D:
			var html := (plain as StandardMaterial3D).albedo_color.to_html(false)
			if THINGS.has(html):
				plain = plain.duplicate()
				(plain as StandardMaterial3D).albedo_color = Surf.of(Color(html), THINGS[html])
		mesh.surface_set_material(mesh.get_surface_count() - 1, plain)
	node.mesh = mesh
	_grow(balls, trunks)

## The separate pieces of a merged surface, each as its triangles' indices.
static func _parts(order: PackedInt32Array, count: int) -> Array[PackedInt32Array]:
	var parent := PackedInt32Array()
	parent.resize(count)
	for v in count:
		parent[v] = v
	for t in range(0, order.size(), 3):
		var a := order[t]
		while parent[a] != a:
			parent[a] = parent[parent[a]]
			a = parent[a]
		for k in [1, 2]:
			var b := order[t + k]
			while parent[b] != b:
				parent[b] = parent[parent[b]]
				b = parent[b]
			parent[b] = a
	var groups := {}
	for t in range(0, order.size(), 3):
		var a := order[t]
		while parent[a] != a:
			a = parent[a]
		if not groups.has(a):
			groups[a] = []
		(groups[a] as Array).append_array([order[t], order[t + 1], order[t + 2]])
	var out: Array[PackedInt32Array] = []
	for group: Array in groups.values():
		out.append(PackedInt32Array(group))
	return out

static func _is_ball(verts: PackedVector3Array, part: PackedInt32Array, box: AABB) -> bool:
	var r := box.size * 0.5
	if part.size() < 200 or r.x < 1.0 or r.y < 1.0 or r.z < 1.0:
		return false
	var c := box.get_center()
	for k in range(0, part.size(), 5):
		if absf(((verts[part[k]] - c) / r).length() - 1.0) > 0.08:
			return false
	return true

func _grow(balls: Array[Array], trunks: Array[AABB]) -> void:
	var holder := Node3D.new()
	holder.name = "TownTrees"
	_root.add_child(holder)
	var tops: Array[float] = []
	for box in trunks:
		tops.append(0.0)
	var bushes: Array[Transform3D] = []
	for ball in balls:
		var c: Vector3 = ball[0]
		var r: Vector3 = ball[1]
		var mine := -1
		for t in trunks.size():
			var mid := trunks[t].get_center()
			if Vector2(c.x - mid.x, c.z - mid.z).length() < 1.8:
				mine = t
		if mine >= 0:
			tops[mine] = maxf(tops[mine], c.y + r.y)
			continue
		var turn := Basis(Vector3.UP, c.x * 1.7 + c.z)
		bushes.append(Transform3D(turn.scaled(Vector3(r.x * 1.45, r.y * 2.35, r.z * 1.45)), c - Vector3(0, r.y * 1.05, 0)))
	var trees: Array[Transform3D] = []
	for t in trunks.size():
		var box := trunks[t]
		var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
		var tall := (tops[t] - foot.y) * 1.2
		trees.append(Transform3D(Basis(Vector3.UP, foot.x + foot.z * 0.7).scaled(Vector3.ONE * tall), foot))
	Foliage.plant(holder, trees, Scatter.TREES["tree.glb"], "summer")
	Foliage.plant(holder, bushes, [Foliage.Kind.BUSH], "summer")

# --- Turf and flowers ----------------------------------------------------------------------------

func _plant() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = 0.035
	var data := PackedByteArray()
	data.resize(_grows.size() * 3)
	for y in _size.y:
		for x in _size.x:
			var at := y * _size.x + x
			data[at * 3] = clampi(roundi(_height[at] / TurfField.HEIGHT_RANGE * 255.0), 0, 255)
			data[at * 3 + 1] = _grows[at] if _height[at] < TurfField.HEIGHT_RANGE else 0
			data[at * 3 + 2] = roundi(255.0 * smoothstep(0.2, 0.45, noise.get_noise_2d(x * TURF_CELL, y * TURF_CELL)))
	var turf := TurfField.new()
	turf.name = "Turf"
	turf.map = Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGB8, data)
	turf.origin = _lo
	turf.cell = TURF_CELL
	turf.ground_y = 0.0
	_root.add_child(turf)
	# Patches of flowers and tall tufts.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var field := GrassField.new()
	field.name = "GrassField"
	var spots := PackedVector4Array()
	var kinds := PackedByteArray()
	for patch in 420:
		var mid := Vector2(rng.randf() * _size.x, rng.randf() * _size.y)
		var color := rng.randi() % GrassField.FLOWER_COLORS.size()
		var flowers := rng.randf() < 0.55
		for k in rng.randi_range(5, 12):
			var p := mid + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 3.2
			var px := Vector2i(p)
			if px.x < 1 or px.y < 1 or px.x >= _size.x - 1 or px.y >= _size.y - 1:
				continue
			var at := px.y * _size.x + px.x
			if _grows[at] == 0 or _grows[at + 1] == 0 or _grows[at - 1] == 0 or _grows[at + _size.x] == 0 or _grows[at - _size.x] == 0:
				continue
			spots.append(Vector4(_lo.x + p.x * TURF_CELL, _height[at], _lo.y + p.y * TURF_CELL, rng.randf_range(0.75, 1.25)))
			kinds.append(GrassField.FLOWER + color if flowers and rng.randf() < 0.75 else GrassField.GRASS)
	field.spots = spots
	field.kinds = kinds
	_root.add_child(field)
