class_name TrackBeach extends TrackPlay
## The beach of Sandburg-Strand, called by tools/build_round_track.gd when a track's config has
## "beach": the sand with its dunes, moat and shore (<id>_sand.res), the moat's water, the giant
## sandcastle whose wall carries the road (<id>_beach.res), umbrella, lighthouse, beach huts and toys.
## The sea, palms, dune grass and everything that moves is a BeachLife node. No collision anywhere:
## the karts stay between the track's own walls.

const CELL := 1.25             ## metres between two points of the sand
const BEYOND := 66.0           ## metres of sand round the track (the Horizon starts inside that)
const MOAT_DEEP := 1.25
const FAR := 60.0
const FLOOR := -2.4            ## the castle's walls stand on the moat's bottom

static var C_WALL := Surf.of(Color("dcae66"), Surf.SAND)
static var C_WALL_LIGHT := Surf.of(Color("ecc583"), Surf.SAND)
static var C_WALL_DARK := Surf.of(Color("bd8b48"), Surf.SAND)
static var C_WINDOW := Surf.of(Color("6e4a24"), Surf.SAND)
static var C_PAINT := Surf.of(Color("f8f4ea"), Surf.PAINTED)
static var C_CORAL := Surf.of(Color("ff5a3c"), Surf.PAINTED)
static var C_SHELL := Surf.of(Color("ffe3cf"), Surf.CERAMIC)
static var C_SHELL_PINK := Surf.of(Color("ff9d8a"), Surf.CERAMIC)
static var C_CLOTH_WHITE := Surf.of(Color("fbf7ec"), Surf.LINEN)

var _beach: BeachLife
var _castle: Rect2
var _moat := 8.0
var _isle := Vector3.ZERO
var _flat: Array[Vector3] = []       ## x, z, radius (config "cove", tools/track_cove.gd)
var _lo := Vector2.ZERO
var _nx := 0
var _nz := 0
var _near := PackedFloat32Array()    ## metres to the road's middle line, per point of the sand
var _near_low := PackedFloat32Array() ## the same, only where the road lies on the sand
var _height := PackedFloat32Array()
var _dunes := FastNoiseLite.new()

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	var beach := TrackBeach.new()
	beach._setup(builder)
	beach._build(root, cfg)

func _build(root: Node3D, cfg: Dictionary) -> void:
	var b: Dictionary = cfg["beach"]
	var id: String = cfg["id"]
	_castle = b["castle"]
	_moat = b["moat"]
	_isle = b["island"]
	_flat.assign(b["cove"]["flat"])
	_dunes.seed = 31
	_dunes.frequency = 0.021
	_dunes.fractal_octaves = 3
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_toys = Node3D.new()
	_toys.name = "BeachToys"
	root.add_child(_toys)
	_toys.owner = root
	_beach = BeachLife.new()
	_beach.name = "BeachLife"
	_beach.island = _isle
	_measure()
	_sand(root, id)
	_moat_water(root, id)
	_castle_walls(b)
	_keeps(b)
	_drawbridges()
	_umbrella(b["umbrella"])
	_lighthouse()
	_huts()
	_beach_things()
	var cove := TrackCove.new()
	cove.sand = self
	cove.build_cove(root, _b, id, b["cove"])
	_plants()
	var crab: Array = b["crab"]
	_beach.crab = _on_sand(crab[0], crab[1])
	root.add_child(_beach)
	_beach.owner = root
	_store(root, "BeachThings", _parts.build().mesh, "res://scenes/tracks/%s_beach.res" % id)

func _store(root: Node3D, title: String, mesh: Mesh, path: String) -> MeshInstance3D:
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = load(path)
	root.add_child(node)
	node.owner = root
	return node

# --- The sand ------------------------------------------------------------------------------

## How far every point of the sand is from the road.
func _measure() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in _pos:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	_lo = lo - Vector2.ONE * BEYOND
	_nx = int((hi.x - lo.x + BEYOND * 2.0) / CELL) + 1
	_nz = int((hi.y - lo.y + BEYOND * 2.0) / CELL) + 1
	_near.resize(_nx * _nz)
	_near.fill(FAR)
	_near_low = _near.duplicate()
	var deck: PackedByteArray = _b.get("_deck")
	var reach := int(24.0 / CELL)
	for i in range(0, _count, 2):
		var c := Vector2(_pos[i].x, _pos[i].z)
		var gx := roundi((c.x - _lo.x) / CELL)
		var gz := roundi((c.y - _lo.y) / CELL)
		for z in range(maxi(gz - reach, 0), mini(gz + reach + 1, _nz)):
			for x in range(maxi(gx - reach, 0), mini(gx + reach + 1, _nx)):
				var d := (_lo + Vector2(x, z) * CELL).distance_to(c)
				var k := z * _nx + x
				if d < _near[k]:
					_near[k] = d
				if deck[i] == 0 and d < _near_low[k]:
					_near_low[k] = d
	_height.resize(_nx * _nz)
	for z in _nz:
		for x in _nx:
			var p := _lo + Vector2(x, z) * CELL
			_height[z * _nx + x] = _shape(p, _near[z * _nx + x], _near_low[z * _nx + x])

## Metres outside the castle's outer wall (negative inside).
func _outside_castle(p: Vector2) -> float:
	var q := (p - _castle.get_center()).abs() - _castle.size * 0.5
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)

## Height of the sand at p; `road` and `low` are the metres to the road and to road on the sand.
func _shape(p: Vector2, road: float, low: float) -> float:
	var inland := Shore.z_at(p.x) - p.y           # metres from the water
	var out := _outside_castle(p)
	var h := _ground
	# Flat again at the rim, where the Horizon takes over.
	var rim := minf(minf(p.x - _lo.x, _lo.x + _nx * CELL - p.x), minf(p.y - _lo.y, _lo.y + _nz * CELL - p.y))
	# Dunes: away from the road, the shore, the start and the castle; higher toward the back.
	var free := smoothstep(_edge + 1.8, _edge + 12.0, road) * smoothstep(22.0, 46.0, inland) * smoothstep(_moat + 1.5, _moat + 12.0, out) * smoothstep(1.0, 24.0, rim)
	var n := _dunes.get_noise_2d(p.x, p.y) * 0.5 + 0.5
	h += free * (0.2 + 5.6 * n * n + 1.6 * smoothstep(24.0, 50.0, road))
	# Small humps everywhere the eye comes close.
	h += 0.1 * smoothstep(_edge + 0.8, _edge + 5.0, road) * smoothstep(5.0, 12.0, inland) * (_dunes.get_noise_2d(p.x * 6.0, p.y * 6.0) + 0.3) * (1.0 if out > _moat + 0.5 else 0.3)
	# The moat, dug all round the castle, but not away from under a road that lies on the sand.
	var dig := 1.0 - smoothstep(0.42, 1.0, absf(out - _moat * 0.5) / (_moat * 0.5))
	h -= dig * MOAT_DEEP * smoothstep(_edge + 0.5, _edge + 2.4, low)
	# A rim of dug-out sand outside.
	h += 0.35 * exp(-pow((out - _moat - 1.3) / 0.9, 2.0)) * smoothstep(_edge + 1.0, _edge + 3.0, road)
	for spot in _flat:       # level sand under what stands in the dunes
		h = lerpf(_ground + 0.05, h, smoothstep(spot.z, spot.z + 7.0, p.distance_to(Vector2(spot.x, spot.y))))
	h = minf(h, Shore.bed(p.x, p.y))
	var from_isle := p.distance_to(Vector2(_isle.x, _isle.y))
	h = maxf(h, lerpf(1.1, -4.0, smoothstep(_isle.z * 0.55, _isle.z * 2.0, from_isle)))
	return h

func _h(p: Vector2) -> float:
	var g := (p - _lo) / CELL
	var x := clampi(int(g.x), 0, _nx - 2)
	var z := clampi(int(g.y), 0, _nz - 2)
	var u := clampf(g.x - x, 0.0, 1.0)
	var v := clampf(g.y - z, 0.0, 1.0)
	var k := z * _nx + x
	return lerpf(lerpf(_height[k], _height[k + 1], u), lerpf(_height[k + _nx], _height[k + _nx + 1], u), v)

func _road_at(p: Vector2) -> float:
	var g := (p - _lo) / CELL
	return _near[clampi(roundi(g.y), 0, _nz - 1) * _nx + clampi(roundi(g.x), 0, _nx - 1)]

## How much dune grass grows at p, 0..1.
func _scrub(p: Vector2) -> float:
	var high := smoothstep(0.12, 0.9, _h(p))
	return high * smoothstep(-0.3, 0.12, _dunes.get_noise_2d(p.x * 2.3 + 300.0, p.y * 2.3))

func _on_sand(p: Vector2, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, _h(p), p.y))

func _sand(root: Node3D, id: String) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var ids := PackedInt32Array()
	for z in _nz:
		for x in _nx:
			var k := z * _nx + x
			var p := _lo + Vector2(x, z) * CELL
			verts.append(Vector3(p.x, _height[k], p.y))
			var dx := _height[k + (1 if x < _nx - 1 else 0)] - _height[k - (1 if x > 0 else 0)]
			var dz := _height[k + (_nx if z < _nz - 1 else 0)] - _height[k - (_nx if z > 0 else 0)]
			normals.append(Vector3(-dx, 2.0 * CELL, -dz).normalized())
			colors.append(Color(0, _scrub(p), 0))
	for z in _nz - 1:
		for x in _nx - 1:
			var k := z * _nx + x
			# Nothing to see far under the sea.
			if _height[k] < -2.6 and _height[k + 1] < -2.6 and _height[k + _nx] < -2.6 and _height[k + _nx + 1] < -2.6:
				continue
			ids.append_array([k, k + 1, k + _nx, k + 1, k + _nx + 1, k + _nx])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color("e6c07c")
	plain.roughness = 0.95
	mesh.surface_set_material(0, plain)
	_store(root, "Sand", mesh, "res://scenes/tracks/%s_sand.res" % id)
	print("%s sand: %d x %d points" % [id, _nx, _nz])

## Still water in the moat; UV.x tells the shader how deep it is.
func _moat_water(root: Node3D, id: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in _nz - 1:
		for x in _nx - 1:
			var mid := _lo + (Vector2(x, z) + Vector2(0.5, 0.5)) * CELL
			var out := _outside_castle(mid)
			if out < -1.5 or out > _moat + 1.5:
				continue
			var ks: Array[Vector2i] = [Vector2i(x, z), Vector2i(x + 1, z), Vector2i(x, z + 1), Vector2i(x + 1, z), Vector2i(x + 1, z + 1), Vector2i(x, z + 1)]
			var wet := false
			for c in ks:
				wet = wet or _height[c.y * _nx + c.x] < Shore.SEA_Y + 0.02
			if not wet:
				continue
			for c in ks:
				var p := _lo + Vector2(c) * CELL
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(clampf((Shore.SEA_Y - _height[c.y * _nx + c.x]) / (MOAT_DEEP - 0.3), 0.0, 1.0), 0.0))
				st.add_vertex(Vector3(p.x, Shore.SEA_Y, p.y))
	st.index()
	_store(root, "Moat", st.commit(), "res://scenes/tracks/%s_moat.res" % id)

# --- The sandcastle ------------------------------------------------------------------------

## A wall along x (`along_z` false) or z, from a to b, its middle at `mid`, with a round-arched gate
## `gate` = [middle, half width, height of the arch's top] or none.
func _wall(along_z: bool, a: float, b: float, mid: float, thick: float, top: float, gate: Array = []) -> void:
	var at := func(u: float, y: float, side: float) -> Vector3:
		return Vector3(mid + side * thick * 0.5, y, u) if along_z else Vector3(u, y, mid + side * thick * 0.5)
	var facing := Vector3(1, 0, 0) if along_z else Vector3(0, 0, 1)
	var run := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
	var stops := PackedFloat32Array([a, b])
	var u := a + 2.0
	while u < b - 1.0:
		stops.append(u)
		u += 2.0
	var open := func(_x: float) -> float: return FLOOR
	if not gate.is_empty():
		var g: float = gate[0]
		var half: float = gate[1]
		var crown: float = gate[2]
		var spring := crown * 0.5
		for k in 25:
			stops.append(g - half * cos(PI * k / 24.0))
		open = func(x: float) -> float:
			var e := absf(x - g) / half
			return FLOOR if e > 1.0 else spring + (crown - spring) * sqrt(maxf(1.0 - e * e, 0.0))
		for side: float in [-1.0, 1.0]:   # the jambs
			var x := g + side * half
			_quad_into(_parts, at.call(x, FLOOR, -1.0), at.call(x, FLOOR, 1.0), at.call(x, spring, 1.0), at.call(x, spring, -1.0), run * -side, C_WALL_DARK)
	stops.sort()
	for k in stops.size() - 1:
		var x0 := stops[k]
		var x1 := stops[k + 1]
		if x1 - x0 < 0.001:
			continue
		var inside: bool = not gate.is_empty() and absf((x0 + x1) * 0.5 - float(gate[0])) < float(gate[1])
		var o0: float = open.call(clampf(x0, float(gate[0]) - float(gate[1]), float(gate[0]) + float(gate[1]))) if inside else FLOOR
		var o1: float = open.call(clampf(x1, float(gate[0]) - float(gate[1]), float(gate[0]) + float(gate[1]))) if inside else FLOOR
		for side: float in [-1.0, 1.0]:
			_quad_into(_parts, at.call(x0, o0, side), at.call(x1, o1, side), at.call(x1, top, side), at.call(x0, top, side), facing * side, C_WALL)
		_quad_into(_parts, at.call(x0, top, -1.0), at.call(x1, top, -1.0), at.call(x1, top, 1.0), at.call(x0, top, 1.0), Vector3.UP, C_WALL_LIGHT)
		if inside:
			_quad_into(_parts, at.call(x0, o0, -1.0), at.call(x1, o1, -1.0), at.call(x1, o1, 1.0), at.call(x0, o0, 1.0), Vector3.DOWN, C_WALL_DARK)
	for end: float in [a, b]:
		_quad_into(_parts, at.call(end, FLOOR, -1.0), at.call(end, FLOOR, 1.0), at.call(end, top, 1.0), at.call(end, top, -1.0), run * (-1.0 if end == a else 1.0), C_WALL)
	# A foot and a ledge, as if pressed from moulds, and shells round the gate.
	for side: float in [-1.0, 1.0]:
		for band: Array in [[-0.1, 0.7, 0.5], [top - 0.75, 0.4, 0.34]]:
			var from := a
			for piece in ([b] if gate.is_empty() else [float(gate[0]) - float(gate[1]) - 0.5, float(gate[0]) + float(gate[1]) + 0.5, b]):
				if not gate.is_empty() and is_equal_approx(piece, float(gate[0]) + float(gate[1]) + 0.5):
					from = piece
					continue
				var size := Vector3(float(piece) - from, band[1], band[2])
				var c: Vector3 = at.call((from + float(piece)) * 0.5, float(band[0]), side)
				_parts.box(c, Vector3(size.z, size.y, size.x) if along_z else size, C_WALL_LIGHT)
				from = piece
		if not gate.is_empty():
			for k in 15:
				var ang := PI * k / 14.0
				var spring := float(gate[2]) * 0.5
				var c: Vector3 = at.call(float(gate[0]) - cos(ang) * (float(gate[1]) + 0.45), spring + sin(ang) * (float(gate[2]) - spring + 0.45), side * 1.0)
				_shell(c, facing * side, 0.42, C_SHELL if k % 2 == 0 else C_SHELL_PINK)

## A scallop pressed into a wall that looks along `n`.
func _shell(at: Vector3, n: Vector3, r: float, color: Color) -> void:
	var turn := _along(n)
	_parts.ball(at, Vector3(r, r * 0.4, r), color, turn)
	for k in 5:
		var a := -0.9 + 0.45 * k
		var out := (Vector3.UP * cos(a) + n.cross(Vector3.UP) * sin(a)).normalized()
		_parts.ball(at + out * r * 0.42 + n * r * 0.22, Vector3(r * 0.13, r * 0.5, r * 0.18), color.lightened(0.2) if color.a > 0.99 else color, _along(out))

func _castle_walls(b: Dictionary) -> void:
	var c := _castle
	var wide := 10.8
	var top := _at(_slice(float(b["wall"][1]) - 20.0), 0.0, 0.0).y - 0.14
	var x0 := c.position.x
	var x1 := c.end.x
	var z0 := c.position.y
	var z1 := c.end.y
	var low := 3.5
	# The wall that carries the road: along the east and the north side, with a square corner.
	_wall(false, x0, x1 - 20.0, z0 + wide * 0.5, wide, top, [_gate_x(true), _edge + 0.45, top - 0.35])
	_wall(true, z0 + 20.0, z1, x1 - wide * 0.5, wide, top)
	_wall(false, x1 - 20.0, x1, z0 + 10.0, 20.0, top)
	# The low walls: west with the way out, south.
	_wall(true, z0 + wide, z1, x0 + 1.7, 3.4, low, [_gate_x(false), _edge + 0.45, low - 0.3])
	_wall(false, x0 + 3.4, x1 - wide, z1 - 1.7, 3.4, low)
	for k in int((z1 - z0 - wide) / 1.9):
		var z := z0 + wide + 1.0 + k * 1.9
		_merlon(Vector3(x0 + 0.55, low, z), Vector3(0.9, 0.95, 1.1))
		_merlon(Vector3(x0 + 2.85, low, z), Vector3(0.9, 0.95, 1.1))
	for k in int((x1 - x0 - wide - 4.0) / 1.9):
		var x := x0 + 4.4 + k * 1.9
		_merlon(Vector3(x, low, z1 - 0.55), Vector3(1.1, 0.95, 0.9))
		_merlon(Vector3(x, low, z1 - 2.85), Vector3(1.1, 0.95, 0.9))
	# Battlements along both edges of the wall road.
	var from := _slice(float(b["wall"][0]) + 1.5)
	var to := _slice(float(b["wall"][1]) - 0.8)
	var i := from
	while i < to:
		var fwd := _forward(i)
		var turn := Basis(_right[i], Vector3.UP, _right[i].cross(Vector3.UP).normalized())
		for side: float in [-1.0, 1.0]:
			var p := _at(i, side * (_edge + 0.62), 0.0)
			_parts.box(p + Vector3(0, 0.55, 0), Vector3(0.85, 1.15, 1.25), C_WALL_LIGHT, turn)
			var over_gate := absf(p.x - _gate_x(true)) < _edge + 1.6 and p.z < _castle.position.y + 11.5
			_parts.box(p + Vector3(0, 0.02 if over_gate else -0.35, 0) + fwd * 0.75, Vector3(0.85, 0.3 if over_gate else 1.0, 1.6), C_WALL, turn)
		i += 3
	# Windows with a shell above, on the outer faces.
	for k in 7:
		var x := x0 + 6.0 + k * 8.4
		if absf(x - _gate_x(true)) > 7.0:
			_window(Vector3(x, 1.9, z0), Vector3(0, 0, -1))
			if x < x1 - 22.0:
				_window(Vector3(x, 1.9, z0 + wide), Vector3(0, 0, 1))
		if x < x1 - wide - 2.0:
			_window(Vector3(x, 1.5, z1), Vector3(0, 0, 1))
	for k in 5:
		_window(Vector3(x1, 1.9, z0 + 6.0 + k * 9.0), Vector3(1, 0, 0))
	# Bucket towers: beside the jump, at the corners, at the gates.
	_big_tower(Vector2(x0 + 0.4, z0 - 1.3), 2.5, 7.6, C_RED)
	_big_tower(Vector2(x0 + 0.4, z0 + wide + 1.6), 2.5, 7.6, C_YELLOW)
	_big_tower(Vector2(x1 - 1.8, z0 + 1.8), 3.7, 9.4, C_BLUE)
	_big_tower(Vector2(x0 + 0.8, z1 - 0.8), 3.4, 6.6, C_GREEN)
	_big_tower(Vector2(x1 + 1.4, z1 - 0.6), 2.4, 7.4, C_ORANGE)
	_big_tower(Vector2(x1 - wide - 1.6, z1 - 0.6), 2.6, 7.4, C_PURPLE)
	for e: float in [-1.0, 1.0]:
		_big_tower(Vector2(_gate_x(true) + e * (_edge + 2.6), z0 - 0.7), 1.7, 6.4, C_YELLOW)
		_big_tower(Vector2(x0 - 0.3, _gate_x(false) + e * (_edge + 2.4)), 1.7, 5.4, C_RED)

## The middle of the north gate (x) or of the west gate (z): where the road runs through the wall.
func _gate_x(north: bool) -> float:
	var best := INF
	var found := 0.0
	for i in range(_slice(470.0), _slice(575.0)):
		var off := absf(_pos[i].z - _castle.position.y - 5.4) if north else absf(_pos[i].x - _castle.position.x - 1.7)
		if off < best:
			best = off
			found = _pos[i].x if north else _pos[i].z
	return found

func _merlon(at: Vector3, size: Vector3) -> void:
	_parts.box(at + Vector3(0, size.y * 0.4, 0), size, C_WALL_LIGHT)

func _window(at: Vector3, n: Vector3) -> void:
	var turn := Basis(n.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, n)
	_parts.box(at, Vector3(0.9, 1.3, 0.14), C_WINDOW, turn)
	_parts.ball(at + Vector3(0, 0.62, 0), Vector3(0.45, 0.45, 0.07), C_WINDOW, turn)
	_parts.box(at - Vector3(0, 0.75, 0), Vector3(1.3, 0.22, 0.4), C_WALL_LIGHT, turn)
	_shell(at + Vector3(0, 1.35, 0) + n * 0.05, n, 0.34, C_SHELL_PINK)

## A tower turned out of a bucket: rings, battlements, windows, a flag.
func _big_tower(p: Vector2, r: float, h: float, flag: Color, base := FLOOR) -> void:
	var foot := Vector3(p.x, base, p.y)
	var tall := h - base
	_parts.cylinder(foot + Vector3(0, tall * 0.5, 0), r * 0.86, r * 1.08, tall, C_WALL, Basis.IDENTITY, 36)
	for ring: Array in [[-base + 0.35, 1.13, 0.7], [h * 0.52 - base, 0.99, 0.28], [tall - 0.45, 0.97, 0.34], [tall + 0.12, 1.06, 0.5]]:
		_parts.cylinder(foot + Vector3(0, ring[0], 0), r * float(ring[1]), r * float(ring[1]) * 1.01, ring[2], C_WALL_LIGHT, Basis.IDENTITY, 36)
	var teeth := maxi(8, int(r * 4.0))
	for t in teeth:
		var a := TAU * t / teeth
		_parts.box(Vector3(p.x + cos(a) * r * 0.9, h + 0.68, p.y + sin(a) * r * 0.9), Vector3(0.38 * r / (teeth / 8.0) + 0.1, 0.75, 0.42 * r / (teeth / 8.0) + 0.12), C_WALL_LIGHT, Basis(Vector3.UP, -a))
	for t in 6:
		var a := TAU * t / 6.0 + 0.3
		var n := Vector3(cos(a), 0, sin(a))
		_window(Vector3(p.x, h * 0.74, p.y) + n * r * 0.9, n)
	var mast := Vector3(p.x, h, p.y)
	_rope(mast, mast + Vector3(0, 3.6, 0), 0.07, C_CREAM)
	_parts.ball(mast + Vector3(0, 3.65, 0), Vector3.ONE * 0.16, C_YELLOW)
	_beach.flags.append(Vector4(mast.x, mast.y + 2.9, mast.z, _beach.flags.size() * 0.7))
	_beach.flag_colors.append(flag)

func _keeps(b: Dictionary) -> void:
	# The keep: three buckets on top of each other, with a stair of sand winding round it.
	var k: Vector2 = b["keep"]
	_big_tower(k, 6.2, 6.0, C_YELLOW, -0.6)
	_big_tower(k, 4.4, 11.0, C_ORANGE, 5.0)
	_big_tower(k, 2.7, 15.5, C_RED, 10.0)
	for t in 22:
		var a := 2.2 + t * 0.2
		_parts.box(Vector3(k.x + cos(a) * 6.6, -0.3 + t * 0.14, k.y + sin(a) * 6.6), Vector3(1.6, 0.7 + t * 0.27, 1.4), C_WALL_LIGHT, Basis(Vector3.UP, -a))
	var s: Vector2 = b["small_keep"]
	_big_tower(s, 3.0, 5.4, C_GREEN, -0.6)
	_big_tower(s, 1.8, 8.6, C_BLUE, 4.6)
	# In the yard: a bucket somebody forgot, little cakes of sand, two guards.
	_bucket(Vector3(40.5, _ground, -62.5), 1.7, C_BLUE, 0.0)
	_spade(Vector3(45.5, _ground, -62.0), C_RED)
	for q: Vector2 in [Vector2(62, -88), Vector2(64.5, -86), Vector2(34, -91), Vector2(60, -60), Vector2(56.5, -61.5)]:
		_sand_tower(Vector3(q.x, _ground, q.y), 0.9, 1.4, [C_RED, C_BLUE, C_GREEN, C_YELLOW, C_ORANGE][int(q.x) % 5])
	_toy("loewe", Vector3(61.5, _ground, -82.0), 1.9, -1.2, ToyMotion.Kind.NOD, 0.06, 0.4)
	_toy("elch", Vector3(37.0, _ground, -79.6), 1.9, 0.5, ToyMotion.Kind.ROCK, 0.07, 0.35)

## Ropes from the gate towers down to the bridges over the moat.
func _drawbridges() -> void:
	var gate_n := _gate_x(true)
	var gate_w := _gate_x(false)
	for e: float in [-1.0, 1.0]:
		var d := e * (_edge + 0.55)
		for reach: float in [5.0, 8.2]:
			_sag(Vector3(gate_n + e * (_edge + 1.9), 4.9, _castle.position.y - 1.2), Vector3(gate_n + d, 0.55, _castle.position.y - reach), 0.08, 0.35, C_ROPE_TAN)
			_sag(Vector3(_castle.position.x - 1.2, 4.2, gate_w + e * (_edge + 1.9)), Vector3(_castle.position.x - reach, 0.55, gate_w + d), 0.08, 0.35, C_ROPE_TAN)

# --- Things on the beach -------------------------------------------------------------------

## The big beach umbrella with towels, a ball and picnic guests in its shade.
func _umbrella(p: Vector2) -> void:
	var ground := _h(p)
	var tilt := Basis(Vector3(0.6, 0, 1).normalized(), 0.13)
	var foot := Vector3(p.x, ground - 0.4, p.y)
	var hub := foot + tilt * Vector3(0, 11.0, 0)
	_pole(foot, hub + tilt * Vector3(0, 0.9, 0), 0.26, C_PAINT)
	_parts.ball(hub + tilt * Vector3(0, 1.1, 0), Vector3.ONE * 0.42, C_CORAL)
	_parts.ball(foot + Vector3(0, 0.3, 0), Vector3(1.8, 0.7, 1.8), C_WALL_LIGHT)
	var r := 8.8
	var ribs := 12
	for k in ribs:
		var a0 := TAU * k / ribs
		var a1 := TAU * (k + 1) / ribs
		var color := Surf.of(Color("f0382a"), Surf.LINEN) if k % 2 == 0 else C_CLOTH_WHITE
		var rows := 6
		for j in rows:
			for half in 2:
				var b0 := lerpf(a0, a1, half * 0.5)
				var b1 := lerpf(a0, a1, half * 0.5 + 0.5)
				var pt := func(a: float, u: float) -> Vector3:
					var belly := 1.0 - 0.07 * u * sin((a - a0) / (a1 - a0) * PI)   # cloth sags between the ribs
					return hub + tilt * Vector3(cos(a) * r * sin(u * 1.25) / sin(1.25) * belly, -5.2 * (1.0 - cos(u * 1.25)) / (1.0 - cos(1.25)) * 0.62, sin(a) * r * sin(u * 1.25) / sin(1.25) * belly)
				var u0 := float(j) / rows
				var u1 := float(j + 1) / rows
				var q: Array[Vector3] = [pt.call(b0, u0), pt.call(b1, u0), pt.call(b1, u1), pt.call(b0, u1)]
				var n := (q[2] - q[0]).cross(q[3] - q[1]).normalized()
				if n.y < 0.0:
					n = -n
				_quad_into(_parts, q[0], q[1], q[2], q[3], n, color)
				_quad_into(_parts, q[0], q[1], q[2], q[3], -n, color)
				if j == rows - 1:   # the fringe
					var drop := tilt * Vector3(0, -0.75, 0)
					var out := (q[2] + q[3]) * 0.5 - hub
					out.y = 0.0
					for face: float in [1.0, -1.0]:
						_quad_into(_parts, q[3], q[2], q[2] + drop, q[3] + drop, out.normalized() * face, color)
		_rope(hub, hub + tilt * Vector3(cos(a0) * r * 0.985, -5.2 * 0.62 - 0.06, sin(a0) * r * 0.985), 0.05, C_STEEL)
	_towel(p + Vector2(-3.6, 2.4), 0.5, Color("12a5b8"))
	_towel(p + Vector2(3.6, 2.8), -0.35, Color("ffb91c"))
	_towel(p + Vector2(0.4, -4.4), 1.5, Color("ff6fa3"))
	_ball(p + Vector2(6.6, -2.6), 1.25)
	_toy("baer", _on_sand(p + Vector2(-3.6, 2.4)).origin + Vector3(0, 0.1, 0), 1.9, 0.5, ToyMotion.Kind.ROCK, 0.05, 0.3)
	_toy("robbe", _on_sand(p + Vector2(3.6, 2.8)).origin + Vector3(0, 0.1, 0), 1.6, -0.35, ToyMotion.Kind.ROCK, 0.08, 0.4)
	_toy("katze", _on_sand(p + Vector2(0.4, -4.4)).origin + Vector3(0, 0.1, 0), 1.8, 2.6, ToyMotion.Kind.NOD, 0.05, 0.35)
	_cool_box(p + Vector2(-0.8, 3.6), 0.2)

func _towel(p: Vector2, yaw: float, color: Color) -> void:
	var x := _on_sand(p, yaw)
	for k in 9:
		_parts.box(x * Vector3(0, 0.06, (k - 4) * 0.55), Vector3(2.6, 0.12, 0.56), Surf.of(color, Surf.WOOL) if k % 2 == 0 else Surf.of(Color("fbf7ec"), Surf.WOOL), x.basis)

func _ball(p: Vector2, r: float) -> void:
	var at := _on_sand(p).origin + Vector3(0, r * 0.94, 0)
	var colors: Array[Color] = [C_RED, C_CREAM, C_BLUE, C_CREAM, C_YELLOW, C_CREAM]
	var tilt := Basis(Vector3(1, 0, 0.4).normalized(), 0.7)
	for k in 6:
		for j in 8:
			var pt := func(e: float, f: float) -> Vector3:
				return tilt * Vector3(sin(f) * cos(e), cos(f), sin(f) * sin(e))
			for m in 3:
				var e0 := TAU * (k + m / 3.0) / 6.0
				var e1 := TAU * (k + (m + 1) / 3.0) / 6.0
				var q: Array[Vector3] = [pt.call(e0, PI * j / 8.0), pt.call(e1, PI * j / 8.0), pt.call(e1, PI * (j + 1) / 8.0), pt.call(e0, PI * (j + 1) / 8.0)]
				_smooth_quad(at, r, q, colors[k])

func _smooth_quad(at: Vector3, r: float, q: Array[Vector3], color: Color) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([at + q[0] * r, at + q[1] * r, at + q[2] * r, at + q[3] * r])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array(q)
	var mid := (q[0] + q[2]) * 0.5
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3] if (q[2] - q[0]).cross(q[1] - q[0]).dot(mid) > 0.0 else [0, 2, 1, 0, 3, 2])
	_parts.add(arrays, Transform3D.IDENTITY, color)

func _cool_box(p: Vector2, yaw: float) -> void:
	var x := _on_sand(p, yaw)
	_parts.box(x * Vector3(0, 0.6, 0), Vector3(1.9, 1.2, 1.2), C_BLUE, x.basis)
	_parts.box(x * Vector3(0, 1.3, 0), Vector3(2.0, 0.3, 1.3), C_CREAM, x.basis)

## Red and white, on its little island inside the pier's bend.
func _lighthouse() -> void:
	var at := Vector3(_isle.x, 0.6, _isle.y)
	var rock := Surf.of(Color("9a9488"), Surf.ROCK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 18:
		var a := TAU * k / 18.0 + rng.randf() * 0.3
		var d := _isle.z * rng.randf_range(0.72, 1.12)
		var s := rng.randf_range(0.6, 1.7)
		_parts.ball(Vector3(at.x + cos(a) * d, -0.3, at.z + sin(a) * d), Vector3(s, s * 0.75, s * 0.9), rock, Basis(Vector3.UP, a * 3.0))
	var bands := 6
	var tall := 15.0
	for k in bands:
		var r0 := lerpf(2.7, 1.75, float(k) / bands)
		var r1 := lerpf(2.7, 1.75, float(k + 1) / bands)
		_parts.cylinder(at + Vector3(0, (k + 0.5) * tall / bands, 0), r1, r0, tall / bands, C_CORAL if k % 2 == 0 else C_PAINT, Basis.IDENTITY, 40)
	var up := at + Vector3(0, tall, 0)
	_parts.cylinder(up + Vector3(0, 0.15, 0), 2.7, 2.5, 0.35, C_PAINT, Basis.IDENTITY, 40)
	for k in 14:
		var a := TAU * k / 14.0
		var p := up + Vector3(cos(a) * 2.5, 0.3, sin(a) * 2.5)
		_rope(p, p + Vector3(0, 1.0, 0), 0.06, C_PAINT)
		var a1 := TAU * (k + 1) / 14.0
		_rope(p + Vector3(0, 1.0, 0), up + Vector3(cos(a1) * 2.5, 1.3, sin(a1) * 2.5), 0.07, C_CORAL)
	for k in 8:
		var a := TAU * k / 8.0
		_rope(up + Vector3(cos(a) * 1.35, 0.3, sin(a) * 1.35), up + Vector3(cos(a) * 1.35, 2.5, sin(a) * 1.35), 0.08, C_PAINT)
	_parts.cylinder(up + Vector3(0, 3.3, 0), 0.1, 2.0, 1.6, C_CORAL, Basis.IDENTITY, 40)
	_parts.ball(up + Vector3(0, 4.2, 0), Vector3.ONE * 0.28, C_YELLOW)
	_beach.lamp = up + Vector3(0, 1.4, 0)
	# The door toward the pier's straight, and round windows.
	_parts.box(at + Vector3(0, 1.3, -2.62), Vector3(1.3, 2.3, 0.3), Surf.of(Color("1f6fe0"), Surf.PAINTED))
	for k in 3:
		_parts.ball(at + Vector3(0, 5.0 + k * 3.6, -(2.45 - k * 0.22)), Vector3(0.55, 0.55, 0.18), Color("24364f"))
	_toy("robbe", Vector3(at.x - 4.4, 0.75, at.z - 2.2), 1.7, -1.0, ToyMotion.Kind.ROCK, 0.1, 0.45)

## Striped beach huts in a row, and covered beach chairs, on the land side of the start straight.
func _huts() -> void:
	var colors: Array[Color] = [Color("1fa3d8"), Color("ff5a3c"), Color("ffc21e"), Color("35b56a"), Color("ff6fa3"), Color("7a5bd6")]
	for k in 6:
		var x := _on_sand(Vector2(1.5 + k * 5.4, -12.2), 0.0)
		var y := x.basis
		var c := Surf.of(colors[k], Surf.PAINTED)
		for e: float in [-1.4, 1.4]:
			for f: float in [-1.3, 1.3]:
				_parts.box(x * Vector3(e, 0.3, f), Vector3(0.3, 0.9, 0.3), C_POST_DARK, y)
		_parts.box(x * Vector3(0, 0.75, 0.5), Vector3(3.7, 0.2, 4.4), C_POST, y)
		for s in 9:   # upright boards, coloured and white
			_parts.box(x * Vector3(-1.52 + s * 0.38, 2.25, 0), Vector3(0.38, 2.9, 3.1), c if s % 2 == 0 else C_PAINT, y)
		for s in 6:   # the gable
			_parts.box(x * Vector3(0, 3.85 + s * 0.25, 0), Vector3(3.42 - s * 0.6, 0.26, 3.1), c if s % 2 == 1 else C_PAINT, y)
		for e: float in [-1.0, 1.0]:
			_parts.box(x * Vector3(e * 1.0, 4.62, 0.12), Vector3(2.75, 0.2, 3.9), C_PAINT, y * Basis(Vector3.BACK, -e * 0.7))
		_parts.box(x * Vector3(0, 1.95, 1.6), Vector3(1.35, 2.3, 0.14), C_PAINT, y)
		_parts.box(x * Vector3(0, 1.9, 1.66), Vector3(1.1, 2.1, 0.14), c, y)
		_parts.ball(x * Vector3(0.38, 1.9, 1.8), Vector3.ONE * 0.1, C_YELLOW)
		_parts.ball(x * Vector3(0, 4.2, 1.6), Vector3(0.36, 0.36, 0.1), C_CORAL if k != 1 else C_YELLOW)
	for spot: Array in [[Vector2(-3.6, -10.8), 0.3, Color("1f6fe0")], [Vector2(-7.4, -11.6), 0.1, Color("e3241b")], [Vector2(36.5, -9.2), -0.35, Color("35b56a")]]:
		_beach_chair(spot[0], spot[1], spot[2])
	# Surfboards stuck in the sand.
	for k in 3:
		var x := _on_sand(Vector2(33.0 + k * 1.3, -13.4 + k * 0.3), 0.15 * k)
		var lean := x.basis * Basis(Vector3.RIGHT, -0.16)
		_parts.ball(x * Vector3(0, 2.1, 0), Vector3(0.62, 2.7, 0.12), [C_CORAL, C_YELLOW, C_PAINT][k], lean)
		_parts.ball(x * Vector3(0, 2.1, 0) + lean * Vector3(0, 0, 0.05), Vector3(0.16, 2.5, 0.11), [C_PAINT, Surf.of(Color("12a5b8"), Surf.PAINTED), C_CORAL][k], lean)

## A covered wicker beach chair, the kind that stands on our coast.
func _beach_chair(p: Vector2, yaw: float, color: Color) -> void:
	var x := _on_sand(p, yaw)
	var wicker := Surf.of(Color("e9dcc0"), Surf.LINEN)
	var cloth := Surf.of(color, Surf.LINEN)
	_parts.box(x * Vector3(0, 0.55, 0.1), Vector3(2.9, 1.0, 1.7), wicker, x.basis)
	for side: float in [-1.0, 1.0]:
		_parts.box(x * Vector3(side * 1.4, 1.5, -0.1), Vector3(0.22, 1.7, 1.9), wicker, x.basis)
		_parts.ball(x * Vector3(side * 1.4, 2.35, -0.1), Vector3(0.14, 0.85, 1.05), wicker, x.basis)
	var back := x.basis * Basis(Vector3.RIGHT, -0.25)
	for k in 7:
		var c := cloth if k % 2 == 0 else C_CLOTH_WHITE
		_parts.box(x * Vector3(-1.17 + k * 0.39, 1.75, -0.72), Vector3(0.39, 1.7, 0.2), c, back)
		_parts.box(x * Vector3(-1.17 + k * 0.39, 1.14, 0.15), Vector3(0.39, 0.22, 1.5), c, x.basis)
		_parts.box(x * Vector3(-1.17 + k * 0.39, 2.95, -0.15), Vector3(0.39, 0.16, 1.7), c, x.basis * Basis(Vector3.RIGHT, 0.32))
	_parts.box(x * Vector3(0, 2.2, -1.12), Vector3(2.95, 2.1, 0.16), wicker, back)

func _beach_things() -> void:
	# Inside the big loop: a giant bucket and spade, moulds, a boat, small castles, a towel party.
	_bucket(_on_sand(Vector2(22, -33)).origin - Vector3(0, 0.3, 0), 3.0, C_CORAL, 0.06)
	_spade(_on_sand(Vector2(28.5, -30)).origin, Color("1fa3d8"))
	_sand_castle(_on_sand(Vector2(12.0, -28)).origin, 0.8)
	_star_mould(_on_sand(Vector2(34.0, -24.0)).origin + Vector3(0, 0.35, 0), 2.2, C_CORAL)
	_fish_mould(_on_sand(Vector2(3.0, -36.0)).origin + Vector3(0, 0.4, 0), C_GREEN)
	_star_mould(_on_sand(Vector2(80.0, 1.5)).origin + Vector3(0, 0.3, 0), 1.7, C_ORANGE)
	_star_mould(_on_sand(Vector2(-14.0, -42.0)).origin + Vector3(0, 0.3, 0), 1.8, C_PURPLE)
	_ball(Vector2(50.0, -14.5), 1.5)
	_towel(Vector2(44.5, -12.0), 0.3, Color("ff8a1e"))
	_toy("hase", _on_sand(Vector2(44.5, -12.0)).origin + Vector3(0, 0.1, 0), 1.9, 0.5, ToyMotion.Kind.HOP, 0.35, 0.7)
	_toy("traktor", _on_sand(Vector2(16.5, -40.0)).origin, 2.6, 0.9, ToyMotion.Kind.ROCK, 0.02, 1.2)
	_toy("dino", _on_sand(Vector2(5.0, -28.5)).origin, 2.0, 0.7, ToyMotion.Kind.NOD, 0.08, 0.4)
	_boat(_on_sand(Vector2(77.0, -22.0), 0.7))
	# Shells and starfish as big as the karts, along the way.
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var placed := 0
	for attempt in 600:
		if placed >= 46:
			break
		var i := rng.randi() % _count
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var q := _pos[i] + _right[i] * side * rng.randf_range(_edge + 1.4, _edge + 6.0)
		var p := Vector2(q.x, q.z)
		if _road_at(p) < _edge + 1.1 or _outside_castle(p) < _moat + 1.5 or _h(p) < -0.4:
			continue
		placed += 1
		var at := _on_sand(p, rng.randf() * TAU)
		match placed % 4:
			0:
				_parts_star(at, rng.randf_range(0.5, 0.8), [C_CORAL, C_ORANGE, C_PURPLE][placed % 3])
			1, 2:
				_scallop(at, rng.randf_range(0.45, 0.8), [C_SHELL, C_SHELL_PINK][placed % 2])
			3:
				_snail_shell(at, rng.randf_range(0.4, 0.65))

func _parts_star(at: Transform3D, r: float, color: Color) -> void:
	var c := Surf.of(Color(color.r, color.g, color.b), Surf.PLUSH)
	for t in 5:
		var a := TAU * t / 5.0
		var out := at.basis * Vector3(cos(a), 0, sin(a))
		_parts.ball(at.origin + out * r * 0.5 + Vector3(0, r * 0.12, 0), Vector3(r * 0.58, r * 0.2, r * 0.24), c, Basis(Vector3.UP, atan2(-out.z, out.x)))
	_parts.ball(at.origin + Vector3(0, r * 0.16, 0), Vector3(r * 0.38, r * 0.26, r * 0.38), c)

## A scallop standing half in the sand, with ribs.
func _scallop(at: Transform3D, r: float, color: Color) -> void:
	var lean := at.basis * Basis(Vector3.RIGHT, -0.5)
	for k in 9:
		var a := (k - 4) * 0.3
		var out := lean * Vector3(sin(a), cos(a), 0)
		_parts.ball(at.origin + out * r * 0.72 + Vector3(0, r * 0.1, 0), Vector3(r * 0.17, r * 0.75, r * 0.2), color if k % 2 == 0 else (C_SHELL if color == C_SHELL_PINK else C_SHELL_PINK), _along(out))
	_parts.ball(at.origin + Vector3(0, r * 0.12, 0), Vector3(r * 0.4, r * 0.24, r * 0.24), color, at.basis)

func _snail_shell(at: Transform3D, r: float) -> void:
	var tip := (at.basis * Vector3(1, 0.35, 0)).normalized()
	for k in 7:
		var u := k / 6.0
		_parts.ball(at.origin + Vector3(0, r * 0.7, 0) + tip * r * (u * 2.1 - 0.6), Vector3.ONE * r * lerpf(1.0, 0.12, u), C_SHELL if k % 2 == 0 else C_SHELL_PINK)

## A little rowing boat pulled up on the sand.
func _boat(x: Transform3D) -> void:
	var hull := Surf.of(Color("1fa3d8"), Surf.PAINTED)
	for k in 9:
		var u := (k - 4) / 4.0
		var wide := 1.35 * sqrt(maxf(1.0 - pow(absf(u), 2.6), 0.04))
		for side: float in [-1.0, 1.0]:
			_parts.box(x * Vector3(side * wide, 0.65 + 0.35 * u * u, u * 2.9), Vector3(0.18, 0.9, 0.86), hull if side > 0 else hull, x.basis * Basis(Vector3.UP, side * u * absf(u) * 0.62) * Basis(Vector3.BACK, -side * 0.3))
			_parts.box(x * Vector3(side * (wide + 0.12), 1.1 + 0.35 * u * u, u * 2.9), Vector3(0.26, 0.16, 0.9), C_PAINT, x.basis * Basis(Vector3.UP, side * u * absf(u) * 0.62))
		_parts.box(x * Vector3(0, 0.25 + 0.2 * u * u, u * 2.7), Vector3(wide * 1.9, 0.16, 0.8), C_POST, x.basis)
	for z: float in [-1.0, 0.9]:
		_parts.box(x * Vector3(0, 0.85, z), Vector3(2.4, 0.14, 0.6), C_POST, x.basis)
	_pole(x * Vector3(-2.2, 0.35, -1.2), x * Vector3(2.0, 1.35, 0.6), 0.09, C_POST)
	_parts.box(x * Vector3(-2.7, 0.3, -1.4), Vector3(1.1, 0.08, 0.4), C_POST, x.basis * Basis(Vector3.UP, -0.4))

# --- Plants --------------------------------------------------------------------------------

func _taken(p: Vector2, more: float) -> bool:
	return _flat.any(func(spot: Vector3) -> bool: return p.distance_to(Vector2(spot.x, spot.y)) < spot.z + more)

## Where dune grass, palms and pines stand; BeachLife draws them.
func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var tufts := PackedVector4Array()
	for attempt in 90000:
		if tufts.size() >= 5200:
			break
		var p := _lo + Vector2(rng.randf() * _nx, rng.randf() * _nz) * CELL
		var road := _road_at(p)
		if road < _edge + 1.0 or road > 52.0 or _outside_castle(p) < _moat + 0.8:
			continue
		var grows := _scrub(p) * (1.0 - 0.6 * smoothstep(26.0, 52.0, road))
		if rng.randf() > grows * 0.9 + (0.012 if Shore.z_at(p.x) - p.y > 12.0 else 0.0) or _taken(p, -1.0):
			continue
		tufts.append(Vector4(p.x, _h(p) - 0.03, p.y, rng.randf_range(0.75, 1.35)))
	_beach.tufts = tufts
	var palms := PackedVector4Array()
	# Groups by hand where the eye goes, then some along the way.
	var groups: Array[Vector2] = [Vector2(-22, -14), Vector2(68, -14), Vector2(84, -8), Vector2(106, -28), Vector2(-52, -40),
		Vector2(-34, -96), Vector2(24, -146), Vector2(66, -124), Vector2(6, -84), Vector2(-20, -48), Vector2(40, -40), Vector2(112, -66), Vector2(76, -36)]
	for g in groups:
		for k in 3:
			var p := g + Vector2.from_angle(rng.randf() * TAU) * (0.6 + k * 2.3)
			if _road_at(p) < _edge + 2.2 or _outside_castle(p) < _moat + 1.8 or _h(p) < -0.25 or _taken(p, 1.5):
				continue
			palms.append(Vector4(p.x, _h(p) - 0.1, p.y, rng.randf_range(7.0, 11.5)))
	for attempt in 900:
		if palms.size() >= 78:
			break
		var p := _lo + Vector2(rng.randf() * _nx, rng.randf() * _nz) * CELL
		if _road_at(p) < 20.0 or _outside_castle(p) < _moat + 6.0 or Shore.z_at(p.x) - p.y < 14.0 or _dunes.get_noise_2d(p.x * 1.7 + 80.0, p.y * 1.7) < 0.08 or _taken(p, 2.0):
			continue
		palms.append(Vector4(p.x, _h(p) - 0.1, p.y, rng.randf_range(7.0, 12.0)))
	_beach.palms = palms
	print("beach: %d tufts of dune grass, %d palms" % [tufts.size(), palms.size()])
