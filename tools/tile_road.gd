class_name TileRoad extends RefCounted
## The look of the tile track (Waldkurs, tools/build_track.gd): a forest track of trodden earth with
## red-white kerbs and logs along both sides, on the same line and as wide as the Kenney tiles whose
## walls the karts touch (those tiles stay in the scene, unseen). Round it: lawn, turf, flowers,
## ponds (TrackNature), autumn trees, tents and camp fires, stumps, log piles and toadstools, and
## the animals' village (TrackForest).
## Named like the fields of tools/build_round_track.gd, so TrackNature can work with both.

const HALF_WIDTH := 3.375     ## centre line to the wall face of the tiles
const EARTH := 2.8            ## centre line to where the kerb starts
const ROAD_Y := -0.15
const STEP := 0.375
const SKIRT_SLOPE := 1.5
const TREE_CLEARANCE := 6.4
const MAT_KERB := 11
const MAT_PLAIN_LINE := 10
const MAT_LOG := 18
const MAT_EARTH := 19
## Log beside the road: [metres outward from the wall face, metres above the road]. In the tight
## corners the inner log shrinks to a point (the corner's middle is 3.75 m from the line); a stump
## stands there.
const BARRIER: Array[Vector2] = [
	Vector2(0.03, -0.05), Vector2(0.0, 0.12), Vector2(0.03, 0.28), Vector2(0.11, 0.4), Vector2(0.19, 0.43),
	Vector2(0.27, 0.4), Vector2(0.345, 0.28), Vector2(0.37, 0.12), Vector2(0.345, -0.05),
]
const C_EARTH := Color("a9764a")
const C_LOG := Color("9a6a42")
const C_RED := Color("e3241b")
const C_WHITE := Color("f3f4f8")
const C_BLACK := Color("2a2b33")

var _pos := PackedVector3Array()
var _right := PackedVector3Array()
var _bank := PackedFloat32Array()
var _deck := PackedByteArray()
var _fork := {}
var _fork_side := 0.0
var _count := 0
var _step := STEP
var _problems := 0
var _id := ""
var _corners := PackedVector3Array()     ## middles of the tight corners
var _parts: ToyParts
var _pond := Vector3.ZERO                ## x, z, radius
var _leaves: Node3D
var _kept: Array[Vector3] = []           ## props: x, z, radius; no trees there

func _init(id: String, curve: Curve3D, corners: PackedVector3Array) -> void:
	_id = id
	_corners = corners
	var length := curve.get_baked_length()
	_count = int(round(length / STEP / 8.0)) * 8   # whole kerb blocks round the lap
	_step = length / _count
	for i in _count:
		_pos.append(curve.sample_baked(length * i / _count, true))
	for i in _count:
		var dir := _pos[(i + 1) % _count] - _pos[(i - 1 + _count) % _count]
		dir.y = 0.0
		_right.append(dir.normalized().cross(Vector3.UP).normalized())
	_bank.resize(_count)
	_deck.resize(_count)

func _at(i: int, d: float, h: float) -> Vector3:
	var k := posmod(i, _count)
	return _pos[k] + _right[k] * d + Vector3(0, ROAD_Y + h, 0)

func _distance_to_line(p: Vector3) -> float:
	var best := INF
	for q in _pos:
		best = minf(best, Vector2(p.x - q.x, p.z - q.z).length_squared())
	return sqrt(best)

func _is_clear(p: Vector3, r: float) -> bool:
	return _distance_to_line(p) > HALF_WIDTH + 1.0 + r

func build(root: Node3D, moment_at: Vector3) -> void:
	_kept.append(Vector3(moment_at.x, moment_at.z, 11.0))
	_kept.append_array(TrackForest.spots())
	_add_road(root)
	_add_lawn(root)
	var pond := _find_pond()
	_pond = pond
	TrackNature.add(root, self, {"id": _id, "grass": true, "water": [[Vector2(pond.x, pond.y), pond.z]] if pond.z > 0.0 else []})
	if pond.z > 0.0:
		_kept.append(Vector3(pond.x, pond.y, pond.z * 1.16 + 2.0))
		_kept.append(Vector3(pond.x, pond.y - pond.z - 7.0, 13.0))   # the waterfall's rocks
	TrackForest.add(root, self, {})
	_add_props(root)
	_add_trees(root)
	_add_gate(root)

# --- Road --------------------------------------------------------------------------------------

func _ribbon(st: SurfaceTool, a: Vector2, na: Vector2, b: Vector2, nb: Vector2, mat: int, u: Vector2, color_at: Callable) -> void:
	for i in _count:
		var color: Color = color_at.call(i)
		if color.a < 0.5:
			continue
		var v: Array[Vector3] = [_at(i, a.x, a.y), _at(i, b.x, b.y), _at(i + 1, b.x, b.y), _at(i + 1, a.x, a.y)]
		var normals: Array[Vector3] = []
		for k: Array in [[i, na], [i, nb], [i + 1, nb], [i + 1, na]]:
			normals.append((_right[posmod(k[0], _count)] * (k[1] as Vector2).x + Vector3.UP * (k[1] as Vector2).y).normalized())
		var uvs: Array[Vector2] = [Vector2(u.x, i * STEP), Vector2(u.y, i * STEP), Vector2(u.y, (i + 1) * STEP), Vector2(u.x, (i + 1) * STEP)]
		var order := [0, 1, 2, 0, 2, 3]
		# From the straight's shape, not this slice's: the inner side of a corner is nearly a point.
		var flat_a := _right[i] * a.x + Vector3.UP * a.y
		var flat_b := _right[i] * b.x + Vector3.UP * b.y
		var ahead := Vector3.UP.cross(_right[i])
		if ahead.cross(flat_b - flat_a).dot(normals[0] + normals[1]) < 0.0:
			order = [0, 2, 1, 0, 3, 2]
		for k: int in order:
			st.set_color(color)
			st.set_normal(normals[k])
			st.set_uv(uvs[k])
			st.set_uv2(Vector2(mat, 0.0))
			st.add_vertex(v[k])

func _add_road(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector2(0, 1)
	var bands := 4   # a slightly domed track
	for k in bands * 2:
		var d0 := EARTH * (float(k) / bands - 1.0)
		var d1 := EARTH * (float(k + 1) / bands - 1.0)
		_ribbon(st, Vector2(d0, 0.0), up, Vector2(d1, 0.0), up, MAT_EARTH, Vector2(d0, d1), func(_i: int) -> Color: return C_EARTH)
	var kerb := func(i: int) -> Color: return C_RED if (i >> 2) % 2 == 0 else C_WHITE
	for side: float in [-1.0, 1.0]:
		_ribbon(st, Vector2(side * EARTH, 0.01), up, Vector2(side * (HALF_WIDTH + 0.05), 0.06), up, MAT_KERB,
			Vector2(side * 3.0, side * 3.6), kerb)
		var normals: Array[Vector2] = []
		for k in BARRIER.size():
			var d := BARRIER[mini(k + 1, BARRIER.size() - 1)] - BARRIER[maxi(k - 1, 0)]
			normals.append(Vector2(-d.y, d.x).normalized())
		for k in BARRIER.size() - 1:
			var p := BARRIER[k]
			var q := BARRIER[k + 1]
			_ribbon(st, Vector2(side * (HALF_WIDTH + p.x), p.y), Vector2(side * normals[k].x, normals[k].y),
				Vector2(side * (HALF_WIDTH + q.x), q.y), Vector2(side * normals[k + 1].x, normals[k + 1].y),
				MAT_LOG, Vector2(k, k + 1) / (BARRIER.size() - 1.0), func(_i: int) -> Color: return C_LOG)
	# Chequered start line.
	var squares := 8
	var wide := EARTH * 2.0 / squares
	for row in 2:
		for col in squares:
			var d := -EARTH + (col + 0.5) * wide
			var c := _pos[0] + _right[0] * d + Vector3(0, ROAD_Y + 0.016, 0)
			var ahead := Vector3.UP.cross(_right[0]) * wide * 0.5
			c += ahead * (row * 2.0 - 1.0)
			var over := _right[0] * wide * 0.5
			for p: Vector3 in [c - over - ahead, c + over + ahead, c + over - ahead, c - over - ahead, c - over + ahead, c + over + ahead]:
				st.set_color(C_WHITE if (row + col) % 2 == 0 else C_BLACK)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(d, row))
				st.set_uv2(Vector2(MAT_PLAIN_LINE, 0.0))
				st.add_vertex(p)
	st.index()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.9
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	var path := "res://scenes/tracks/%s_road.res" % _id
	ResourceSaver.save(st.commit(), path)
	_node(root, "Road", load(path))

func _node(root: Node3D, title: String, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	root.add_child(node)
	node.owner = root
	return node

func _add_lawn(root: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000.0, 4000.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("6aa83e")
	material.roughness = 0.95
	plane.material = material
	var bounds := _bounds()
	_node(root, "Grass", plane).position = Vector3(bounds.get_center().x, ROAD_Y - 0.03, bounds.get_center().y)

func _bounds() -> Rect2:
	var rect := Rect2(_pos[0].x, _pos[0].z, 0, 0)
	for p in _pos:
		rect = rect.expand(Vector2(p.x, p.z))
	return rect

## The best place for a pond: as near to the road as the banks allow, for as much of it as possible.
func _find_pond() -> Vector3:
	var best := Vector3.ZERO
	var best_near := 0
	var area := _bounds().grow(16.0)
	for r: float in [8.0, 6.5, 5.0]:
		var x := area.position.x
		while x < area.end.x:
			var z := area.position.y
			while z < area.end.y:
				var p := Vector3(x, 0, z)
				var gap := _distance_to_line(p) - (r * 1.16 + Pond.SHORE) - HALF_WIDTH - 0.4
				if gap > 1.3 and gap < 5.0 and Vector2(x - _kept[0].x, z - _kept[0].y).length() > r + 12.0:
					var near := 0
					for i in range(0, _count, 4):
						if p.distance_squared_to(Vector3(_pos[i].x, 0, _pos[i].z)) < 24.0 * 24.0:
							near += 1
					if near > best_near:
						best_near = near
						best = Vector3(x, z, r)
				z += 2.0
			x += 2.0
		if best.z > 0.0:
			break
	return best

# --- Things in the woods ------------------------------------------------------------------------

func _free(x: float, z: float, r: float, from_road: float) -> bool:
	if _distance_to_line(Vector3(x, 0, z)) < HALF_WIDTH + from_road + r:
		return false
	for k in _kept:
		if Vector2(x - k.x, z - k.y).length() < k.z + r:
			return false
	return true

func _add_props(root: Node3D) -> void:
	_parts = ToyParts.new(0.7, 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var ground := ROAD_Y - 0.03
	for c in _corners:
		_stump(Vector3(c.x, ground, c.z), 0.47, 0.78, rng.randf() * TAU)
	# Camps: two tents and a fire, where there is room beside the road.
	var tent_colors: Array[Color] = [Color("e8731e"), Color("2f7fe8"), Color("ffc81e"), Color("d8433a"), Color("3fb44a"), Color("8a4fd0")]
	var camps := 0
	var fires := Node3D.new()
	fires.name = "CampFires"
	root.add_child(fires)
	fires.owner = root
	for attempt in 400:
		if camps >= 5:
			break
		var i := rng.randi() % _count
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var c := _at(i, side * rng.randf_range(9.0, 12.0), 0.0)
		if not _free(c.x, c.z, 4.2, 1.0) or i < 20:
			continue
		_kept.append(Vector3(c.x, c.z, 5.0))
		var road := (-_right[i] * side)
		var along := Vector3.UP.cross(road)
		c.y = ground
		_tent(c + along * 2.4 - road * 1.0, atan2(road.x, road.z) + 0.45, tent_colors[camps * 2 % 6])
		_tent(c - along * 2.4 - road * 1.0, atan2(road.x, road.z) - 0.45, tent_colors[(camps * 2 + 1) % 6])
		_fire(fires, c + road * 1.9, camps)
		camps += 1
	# Log piles, stumps and toadstools along the way.
	for i in range(12, _count, 17):
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var c := _at(i, side * rng.randf_range(5.2, 7.5), 0.0)
		if not _free(c.x, c.z, 1.3, 0.5):
			continue
		c.y = ground
		var pick := rng.randf()
		if pick < 0.25:
			_kept.append(Vector3(c.x, c.z, 1.8))
			_log_pile(c, atan2(_right[i].x, _right[i].z) + rng.randf_range(-0.3, 0.3))
		elif pick < 0.5:
			_kept.append(Vector3(c.x, c.z, 1.0))
			_stump(c, rng.randf_range(0.5, 0.8), rng.randf_range(0.5, 0.9), rng.randf() * TAU)
		else:
			for k in rng.randi_range(2, 5):
				var a := rng.randf() * TAU
				_toadstool(c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.2, 1.1), rng.randf_range(0.5, 1.2))
	var path := "res://scenes/tracks/%s_woods.res" % _id
	ResourceSaver.save(_parts.build().mesh, path)
	_node(root, "WoodThings", load(path))
	print("%s: %d camps" % [_id, camps])

func _stump(foot: Vector3, r: float, h: float, turn: float) -> void:
	var bark := Surf.of(Color("7a5236"), Surf.BARK)
	_parts.cylinder(foot + Vector3(0, h * 0.5 - 0.1, 0), r * 0.92, r * 1.08, h + 0.2, bark, Basis.IDENTITY, 18)
	_parts.cylinder(foot + Vector3(0, h + 0.012, 0), r * 0.8, r * 0.84, 0.03, Surf.of(Color("e3b878"), Surf.WOOD_Y), Basis.IDENTITY, 18)
	_parts.cylinder(foot + Vector3(0, h + 0.03, 0), r * 0.42, r * 0.44, 0.012, Surf.of(Color("c08d50"), Surf.WOOD_Y), Basis.IDENTITY, 14)
	for k in 4:
		var a := turn + TAU * k / 4.0
		_parts.ball(foot + Vector3(cos(a) * r, 0.03, sin(a) * r), Vector3(r * 0.42, r * 0.34, r * 0.42), bark)

func _log_pile(foot: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var lie := turn * Basis(Vector3.RIGHT, PI * 0.5)
	var r := 0.3
	for row in 3:
		for k in 3 - row:
			var at := foot + turn * Vector3((k - (2 - row) * 0.5) * r * 2.02, r + row * r * 1.74, 0.0)
			_parts.cylinder(at, r, r, 2.3, Surf.of(Color("8a5c3a"), Surf.BARK), lie, 16)
			for end: float in [-1.0, 1.0]:
				_parts.cylinder(at + turn * Vector3(0, 0, end * 1.16), r * 0.86, r * 0.86, 0.03, Surf.of(Color("e8c084"), Surf.WOOD_X), lie, 16)

func _toadstool(foot: Vector3, s: float) -> void:
	_parts.cylinder(foot + Vector3(0, 0.28, 0) * s, 0.09 * s, 0.13 * s, 0.6 * s, Surf.of(Color("f3ead8"), Surf.PAINTED))
	var cap := foot + Vector3(0, 0.55, 0) * s
	_parts.ball(cap, Vector3(0.38, 0.27, 0.38) * s, Color("e3241b"))
	_parts.ball(cap - Vector3(0, 0.05, 0) * s, Vector3(0.34, 0.12, 0.34) * s, Surf.of(Color("f0e2c8"), Surf.PAINTED))
	for k in 6:
		var a := TAU * k / 6.0
		_parts.ball(cap + Vector3(cos(a) * 0.24, 0.19, sin(a) * 0.24) * s, Vector3(0.055, 0.035, 0.055) * s, Color("ffffff"))
	_parts.ball(cap + Vector3(0, 0.26, 0) * s, Vector3(0.07, 0.03, 0.07) * s, Color("ffffff"))

## A ridge tent of canvas, its open front along +z, turned by `yaw`.
func _tent(foot: Vector3, yaw: float, color: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var cloth := Surf.of(color, Surf.LINEN)
	var pale := Surf.of(color.lightened(0.45), Surf.LINEN)
	var w := 1.45
	var h := 2.1
	var l := 1.7
	for side: float in [-1.0, 1.0]:
		var down := Vector3(side * w, -h, 0)
		var steep := Basis(Vector3.BACK, side * atan2(w, h))   # its y axis runs up the cloth
		var mid := Vector3(side * w * 0.5, h * 0.5, 0)
		_parts.add(BevelBox.arrays(Vector3(0.06, down.length() + 0.1, l * 2.0), 0.025, 1), Transform3D(turn * steep, foot + turn * mid), cloth)
		# A pale stripe along the hem, and the front flap rolled to the side.
		_parts.add(BevelBox.arrays(Vector3(0.075, 0.28, l * 2.0 + 0.02), 0.025, 1),
			Transform3D(turn * steep, foot + turn * Vector3(side * w * 0.9, h * 0.1, 0)), pale)
		_parts.cylinder(foot + turn * Vector3(side * w * 0.62, h * 0.4, l), 0.07, 0.07, h * 0.75, pale, turn * steep, 10)
		for end: float in [-1.0, 1.0]:
			_parts.cylinder(foot + turn * Vector3(side * w * 0.5, h * 0.5 + 0.03, end * (l - 0.03)), 0.045, 0.045, down.length() + 0.35,
				Surf.of(Color("c89458"), Surf.WOOD_Y), turn * steep, 8)
	# Back wall and sleeping mat.
	var back := PackedVector3Array([Vector3(-w, 0, -l), Vector3(w, 0, -l), Vector3(0, h, -l)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([back[0], back[1], back[2], back[0], back[1], back[2]])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 3, 5, 4])
	_parts.add(arrays, Transform3D(turn, foot), cloth)
	_parts.box(foot + turn * Vector3(0, 0.06, 0), Vector3(1.7, 0.14, l * 1.9), pale, turn)
	_parts.cylinder(foot + turn * Vector3(0, h + 0.02, 0), 0.05, 0.05, l * 2.0 + 0.4, Surf.of(Color("c89458"), Surf.WOOD_Y), turn * Basis(Vector3.RIGHT, PI * 0.5), 8)

## Stones in a ring with crossed logs; the flames and their light come when the track loads.
func _fire(fires: Node3D, foot: Vector3, number: int) -> void:
	for k in 9:
		var a := TAU * k / 9.0
		_parts.ball(foot + Vector3(cos(a) * 0.62, 0.08, sin(a) * 0.62), Vector3(0.2, 0.16, 0.17), Surf.of(Color("9a98a0"), Surf.ROCK), Basis(Vector3.UP, -a))
	for k in 5:
		var a := TAU * k / 5.0
		var lean := Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.62)
		_parts.cylinder(foot + Vector3(-cos(a), 0, sin(a)) * -0.22 + Vector3(0, 0.34, 0), 0.055, 0.075, 0.85, Surf.of(Color("6b4423"), Surf.BARK), lean, 8)
	for k in 2:   # logs to sit on
		var a := PI * 0.5 + k * PI + 0.3
		_parts.cylinder(foot + Vector3(cos(a) * 1.7, 0.2, sin(a) * 1.7), 0.22, 0.22, 1.3, Surf.of(Color("8a5c3a"), Surf.BARK),
			Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5), 12)
	var fire := CampFire.new()
	fire.name = "Fire%d" % number
	fire.position = foot
	fires.add_child(fire)
	fire.owner = fires.owner

# --- Trees and gate ------------------------------------------------------------------------------

func _add_trees(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261122
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.03
	var area := _bounds().grow(52.0)
	var spots: Array[Vector3] = []
	var lists: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	for attempt in 14000:
		if spots.size() >= 620:
			break
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var dist := _distance_to_line(Vector3(x, 0, z))
		if dist < TREE_CLEARANCE or not _free(x, z, 0.8, 0.0):
			continue
		if rng.randf() > (0.35 + 0.65 * (noise.get_noise_2d(x, z) * 0.5 + 0.5)) * (0.3 + minf(dist / 40.0, 0.7)):
			continue
		var gap := 2.6 if dist < 12.0 else 3.6
		var crowded := false
		for q in spots:
			if Vector2(x - q.x, z - q.z).length_squared() < gap * gap:
				crowded = true
				break
		if crowded:
			continue
		spots.append(Vector3(x, 0, z))
		var leafy := noise.get_noise_2d(z * 1.7 + 300.0, x * 1.7) > -0.05
		# Small ones by the road, so the camera sees past them; tall woods behind.
		var s := rng.randf_range(4.6, 6.4) + smoothstep(8.0, 24.0, dist) * rng.randf_range(1.0, 4.0) + (0.0 if leafy else 1.2)
		(lists[0 if leafy else 1] as Array[Transform3D]).append(Transform3D(
			Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), Vector3(x, ROAD_Y - 0.02, z)))
	for k in 2:
		var node := Scatter.new()
		node.name = "Trees" if k == 0 else "Pines"
		node.source_scene = load("res://assets/kenney_toy_car_kit/%s.glb" % ("tree" if k == 0 else "tree-pine"))
		node.placements = lists[k]
		root.add_child(node)
		node.owner = root
	print("%s: %d trees" % [_id, spots.size()])

func _add_gate(root: Node3D) -> void:
	var gate := (load("res://assets/kenney_toy_car_kit/gate-finish.glb") as PackedScene).instantiate() as Node3D
	gate.name = "Gate"
	var forward := (_pos[1] - _pos[_count - 1]).normalized()
	gate.transform = Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)).scaled(Vector3.ONE * 6.2), Vector3(_pos[0].x, ROAD_Y, _pos[0].z))
	root.add_child(gate)
	gate.owner = root
