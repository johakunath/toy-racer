class_name TrackDino extends TrackPlay
## The land of the Dino-Vulkan, called by tools/build_round_track.gd when a track's config has
## "dino": the ground with volcano, crater, hills and river bed (<id>_land.res), its water, the
## dinosaur skeleton that carries the road, the nest and the rocks (<id>_bones.res). Lava, plants and
## all living dinosaurs are a DinoLife node. No collision anywhere: the karts stay between the
## track's own walls.

const CELL := 1.0              ## metres between two points of the ground
const BEYOND := 62.0           ## metres of ground round the track (the Horizon starts inside that)
const FAR := 60.0
const WATER_Y := -0.2          ## just under the road, so the river can run over the ford
const CLIFF := 2.3             ## metres a cliff climbs per metre away from the road below it

static var C_BONE := Surf.of(Color("f3e6c8"), Surf.CERAMIC)
static var C_BONE_DARK := Surf.of(Color("dcc79c"), Surf.CERAMIC)
static var C_ROCK := Surf.of(Color("8a7a6a"), Surf.ROCK)
static var C_LAVA_ROCK := Surf.of(Color("46424c"), Surf.ROCK)
static var C_TWIG := Surf.of(Color("8a5a2c"), Surf.BARK)
static var C_TWIG_LIGHT := Surf.of(Color("b98a4a"), Surf.BARK)

var _dino: DinoLife
var _cfg: Dictionary
var _c := Vector2.ZERO               ## middle of the volcano
var _lava := 5.0
var _lo := Vector2.ZERO
var _nx := 0
var _nz := 0
var _near := PackedFloat32Array()    ## metres to the road's middle line, per point
var _limit := PackedFloat32Array()    ## the ground must stay below this (road and its verges)
var _bed := PackedFloat32Array()     ## ... and above this (what carries the road)
var _flank := PackedFloat32Array()   ## height of the volcano's slopes below the road round it
var _ring_h := PackedFloat32Array()  ## height of the climbing road nearest to the point
var _height := PackedFloat32Array()
var _river := PackedVector2Array()
var _hills := FastNoiseLite.new()

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	var dino := TrackDino.new()
	dino._setup(builder)
	dino._build(root, cfg)

func _build(root: Node3D, cfg: Dictionary) -> void:
	_cfg = cfg["dino"]
	var id: String = cfg["id"]
	_c = _cfg["volcano"]
	_lava = _cfg["lava"]
	_hills.seed = 9
	_hills.frequency = 0.019
	_hills.fractal_octaves = 3
	_river = _smooth_line(_cfg["river"])
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_toys = Node3D.new()
	_toys.name = "DinoToys"
	root.add_child(_toys)
	_toys.owner = root
	_dino = DinoLife.new()
	_dino.name = "DinoLife"
	_measure()
	_land(root, id)
	_river_mesh(root, id)
	_skeleton()
	_nest()
	_rocks()
	_start_eggs()
	_dinosaurs()
	_plants()
	_dino.crater = Vector3(_c.x, _lava, _c.y)
	_dino.pool = Vector3(_line_end(_cfg["stream"]).x, _h(_line_end(_cfg["stream"])), _line_end(_cfg["stream"]).y)
	root.add_child(_dino)
	_dino.owner = root
	_ford(root)
	var path := "res://scenes/tracks/%s_bones.res" % id
	_store(root, "Bones", _parts.build().mesh, path)

func _store(root: Node3D, title: String, mesh: Mesh, path: String) -> MeshInstance3D:
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = load(path)
	root.add_child(node)
	node.owner = root
	return node

static func _line_end(line: Array) -> Vector2:
	return line[line.size() - 1]

static func _smooth_line(points: Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	for k in points.size():
		var a: Vector2 = points[maxi(k - 1, 0)]
		var b: Vector2 = points[mini(k + 1, points.size() - 1)]
		curve.add_point(points[k], (a - b) / 6.0, (b - a) / 6.0)
	curve.bake_interval = 1.5
	return curve.get_baked_points()

static func _to_line(p: Vector2, line: PackedVector2Array) -> float:
	var best := INF
	for k in line.size() - 1:
		best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])))
	return sqrt(best)

# --- The ground ----------------------------------------------------------------------------

## What the road asks of every point of the ground near it: not to stick through the road or stand
## in its way, and to carry it where it is not a bridge.
func _measure() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in _pos:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	_lo = (lo - Vector2.ONE * BEYOND).floor()
	_nx = int((hi.x - lo.x + BEYOND * 2.0) / CELL) + 2
	_nz = int((hi.y - lo.y + BEYOND * 2.0) / CELL) + 2
	var n := _nx * _nz
	_near.resize(n)
	_near.fill(FAR)
	_limit.resize(n)
	_limit.fill(INF)
	_bed.resize(n)
	_bed.fill(-INF)
	_flank.resize(n)
	_flank.fill(0.0)
	_ring_h.resize(n)
	_ring_h.fill(0.0)
	var ring_d := PackedFloat32Array()
	ring_d.resize(n)
	ring_d.fill(INF)
	var climb: Array = _cfg["climb"]
	for i in range(0, _count, 2):
		var c := Vector2(_pos[i].x, _pos[i].z)
		var right := Vector2(_right[i].x, _right[i].z)
		var top := _pos[i].y
		var style: Dictionary = _b.call("_st", i)
		var solid: bool = style.get("solid", false) or (top < 0.3 and not style.get("deck", false)) or (not style.get("deck", false) and not style.get("open", false))
		var s := i * _step
		var on_volcano: bool = s > float(climb[0]) and s < float(climb[1]) and solid
		var reach := int((30.0 if on_volcano else 20.0) / CELL)
		var gx := roundi((c.x - _lo.x) / CELL)
		var gz := roundi((c.y - _lo.y) / CELL)
		var gap := lerpf(0.03, 0.2, smoothstep(0.05, 0.6, top))
		for z in range(maxi(gz - reach, 0), mini(gz + reach + 1, _nz)):
			for x in range(maxi(gx - reach, 0), mini(gx + reach + 1, _nx)):
				var off := _lo + Vector2(x, z) * CELL - c
				var d := off.length()
				var k := z * _nx + x
				if d < _near[k]:
					_near[k] = d
				# Across the road by the road's own bank; farther along it another slice is nearer.
				var side := clampf(off.dot(right), -_edge, _edge)
				var road := _at(i, side, 0.0).y - gap
				var out := maxf(d - _edge, 0.0)
				var up := maxf(out - 0.8, 0.0)
				if style.get("open", false) and not style.get("deck", false):
					_limit[k] = minf(_limit[k], road + 0.04 + up * 0.9)   # the ford: the ground is the road
					continue
				_limit[k] = minf(_limit[k], road + up * (0.9 if top < 1.0 else CLIFF) if solid else road - (0.5 if top < 2.0 else 1.4) + up * CLIFF)
				if solid:
					_bed[k] = maxf(_bed[k], road - 0.03 - 1.75 * maxf(out - 1.2, 0.0))
				if on_volcano:
					_flank[k] = maxf(_flank[k], top * pow(1.0 - clampf((out - 1.0) / (5.0 + 2.3 * top), 0.0, 1.0), 1.7))
					if d < ring_d[k]:
						ring_d[k] = d
						_ring_h[k] = top
	_height.resize(n)
	for z in _nz:
		for x in _nx:
			var p := _lo + Vector2(x, z) * CELL
			_height[z * _nx + x] = _shape(p, z * _nx + x)

func _shape(p: Vector2, k: int) -> float:
	var road := _near[k]
	var rim := minf(minf(p.x - _lo.x, _lo.x + _nx * CELL - p.x), minf(p.y - _lo.y, _lo.y + _nz * CELL - p.y))
	var edge_fade := smoothstep(1.0, 22.0, rim)
	var from_c := p.distance_to(_c)
	var n := _hills.get_noise_2d(p.x, p.y) * 0.5 + 0.5
	var small := _hills.get_noise_2d(p.x * 7.0 + 90.0, p.y * 7.0)
	# Jungle hills away from the road, the river and the volcano.
	var free := smoothstep(_edge + 2.5, _edge + 20.0, road) * edge_fade
	var h := _ground + free * (0.3 + 7.5 * n * n + 1.6 * smoothstep(26.0, 50.0, road))
	h += 0.14 * smoothstep(_edge + 0.8, _edge + 4.0, road) * (small + 0.4) * edge_fade
	# The volcano's slopes, with folds running down.
	var folds := sin(p.angle_to_point(_c) * 23.0 + small * 2.0) * 0.5 + small
	var steep := _flank[k]
	h = maxf(h, steep + minf(steep * 0.16, 1.1) * folds * smoothstep(_edge + 1.0, _edge + 5.0, road))
	if from_c < 22.5:
		# The crater: walls round the lava, low where the road looks down into it.
		var low := _lava - 1.2
		var wall := lerpf(maxf(_ring_h[k] - 1.6, _lava + 0.6), 11.0, smoothstep(7.6, 6.4, _ring_h[k])) + small * 0.9
		h = lerpf(low, wall, smoothstep(16.2 + small * 0.7, 19.6, from_c))
	# The river and the lake, with a low bank so they stay in their beds.
	var water := _wet(p)
	if water > -5.0:
		h = lerpf(h, maxf(minf(h, 0.35), 0.06), smoothstep(-4.5, -1.5, water))
		h = lerpf(h, -1.5, smoothstep(-0.9, 2.2, water))
	h = maxf(h, _bed[k])
	h = minf(h, _limit[k])
	# The stream of lava has pressed itself into the slope.
	var hot := _to_line(p, PackedVector2Array(_cfg["stream"]))
	h -= 0.35 * (1.0 - smoothstep(0.8, 2.4, hot)) * smoothstep(_edge + 0.4, _edge + 1.6, road)
	return h

## Metres inside the water's edge (negative on land).
func _wet(p: Vector2) -> float:
	var lake: Vector3 = _cfg["lake"]
	var wide := 3.4 + 0.9 * _hills.get_noise_2d(p.x * 2.0 + 500.0, p.y * 2.0)
	wide += 2.4 * (1.0 - smoothstep(4.0, 13.0, absf(p.y + 50.0)))   # broad and shallow at the ford
	var round_lake := lake.z * (1.0 + 0.22 * _hills.get_noise_2d(p.x * 1.6 - 200.0, p.y * 1.6)) - p.distance_to(Vector2(lake.x, lake.y))
	if absf(p.x - 8.0) > 40.0:
		return round_lake
	return maxf(wide - _to_line(p, _river), round_lake)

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

func _slope_at(p: Vector2) -> float:
	return Vector2(_h(p + Vector2(1, 0)) - _h(p - Vector2(1, 0)), _h(p + Vector2(0, 1)) - _h(p - Vector2(0, 1))).length() * 0.5

func _on_land(p: Vector2, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, _h(p), p.y))

## How volcanic the ground is there, 0..1: no plants, black rock.
func _burnt(p: Vector2) -> float:
	var d := p.distance_to(_c) + _hills.get_noise_2d(p.x * 3.0, p.y * 3.0) * 7.0
	return 1.0 - smoothstep(26.0, 46.0, d)

func _land(root: Node3D, id: String) -> void:
	var stream := PackedVector2Array(_cfg["stream"])
	var pool := _line_end(_cfg["stream"])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var ids := PackedInt32Array()
	var turf := Image.create(_nx * 2, _nz * 2, false, Image.FORMAT_RGB8)
	for z in _nz:
		for x in _nx:
			var k := z * _nx + x
			var p := _lo + Vector2(x, z) * CELL
			verts.append(Vector3(p.x, _height[k], p.y))
			var dx := _height[k + (1 if x < _nx - 1 else 0)] - _height[k - (1 if x > 0 else 0)]
			var dz := _height[k + (_nx if z < _nz - 1 else 0)] - _height[k - (_nx if z > 0 else 0)]
			normals.append(Vector3(-dx, 2.0 * CELL, -dz).normalized())
			var burnt := _burnt(p)
			var hot := 1.0 - smoothstep(0.7, 2.6, _to_line(p, stream)) if p.distance_to(pool) < 30.0 else 0.0
			hot = maxf(hot, 1.0 - smoothstep(1.6, 4.2, p.distance_to(pool)))
			hot *= smoothstep(_edge, _edge + 0.8, _near[k])
			var water := _wet(p)
			var soil := smoothstep(-2.4, -0.4, water) + (1.0 - smoothstep(_edge + 0.2, _edge + 1.6, _near[k])) * 0.55
			var bare := maxf(burnt, 1.0 - smoothstep(3.0, 6.5, p.distance_to(pool)))
			colors.append(Color(burnt, clampf(soil, 0.0, 1.0), hot, bare))
	for z in _nz * 2:
		for x in _nx * 2:
			var p := _lo + (Vector2(x, z) + Vector2(0.5, 0.5)) * CELL * 0.5
			var road := _road_at(p)
			var h := _h(p)
			var grows := road > _edge + 0.35 and h < _ground + TurfField.HEIGHT_RANGE - 0.4 and _slope_at(p) < 0.8 and _burnt(p) < 0.42 and _wet(p) < -0.55 and p.distance_to(pool) > 5.4
			var tall := maxf(1.0 - smoothstep(_edge + 0.5, _edge + 2.4, road), smoothstep(0.02, 0.3, _hills.get_noise_2d(p.x * 2.6 + 40.0, p.y * 2.6)))
			turf.set_pixel(x, z, Color(clampf((h - _ground) / TurfField.HEIGHT_RANGE, 0.0, 1.0), 1.0 if grows else 0.0, tall))
	for z in _nz - 1:
		for x in _nx - 1:
			var k := z * _nx + x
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
	plain.albedo_color = Color("5c8a3a")
	plain.roughness = 0.95
	mesh.surface_set_material(0, plain)
	_store(root, "Land", mesh, "res://scenes/tracks/%s_land.res" % id)
	var path := "res://scenes/tracks/%s_turf.res" % id
	ResourceSaver.save(turf, path, ResourceSaver.FLAG_COMPRESS)
	var grass := TurfField.new()
	grass.name = "Turf"
	grass.map = load(path)
	grass.origin = _lo
	grass.cell = CELL * 0.5
	grass.ground_y = _ground
	grass.stripes = 0.0
	root.add_child(grass)
	grass.owner = root
	print("%s land: %d x %d points" % [id, _nx, _nz])

## River and lake; UV.x tells the shader how far it is from the bank.
func _river_mesh(root: Node3D, id: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wet := PackedFloat32Array()
	wet.resize(_nx * _nz)
	for z in _nz:
		for x in _nx:
			wet[z * _nx + x] = _wet(_lo + Vector2(x, z) * CELL)
	for z in _nz - 1:
		for x in _nx - 1:
			var k := z * _nx + x
			if maxf(maxf(wet[k], wet[k + 1]), maxf(wet[k + _nx], wet[k + _nx + 1])) < -2.0:
				continue
			for c: Vector2i in [Vector2i(x, z), Vector2i(x + 1, z), Vector2i(x, z + 1), Vector2i(x + 1, z), Vector2i(x + 1, z + 1), Vector2i(x, z + 1)]:
				var p := _lo + Vector2(c) * CELL
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(clampf((wet[c.y * _nx + c.x] + 0.25) / 4.6, 0.0, 1.0), 0.0))
				st.add_vertex(Vector3(p.x, WATER_Y, p.y))
	st.index()
	_store(root, "River", st.commit(), "res://scenes/tracks/%s_river.res" % id)

## Splashes where the road runs through the river, and stones that mark the way.
func _ford(root: Node3D) -> void:
	var splash := GardenLife.new()
	splash.name = "FordSplash"
	var ford: Array = _cfg["ford"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in range(_slice(ford[0]), _slice(ford[1]) + 1):
		var p := _pos[i]
		if i % 3 == 0 and _wet(Vector2(p.x, p.z)) > 0.3:
			splash.puddles.append(Vector4(p.x, WATER_Y, p.z, 3.6))
		if i % 2 == 0:
			for side: float in [-1.0, 1.0]:
				var at := _at(i, side * (_edge + rng.randf_range(-0.05, 0.25)), 0.0)
				var r := rng.randf_range(0.5, 0.72)
				_boulder(Vector3(at.x, -0.05, at.z), Vector3(r, r * 0.85, r), C_ROCK, rng)
	root.add_child(splash)
	splash.owner = root

# --- Rocks ---------------------------------------------------------------------------------

func _boulder(at: Vector3, r: Vector3, color: Color, rng: RandomNumberGenerator) -> void:
	var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
	_parts.ball(at, r, color, turn)
	for k in 2:
		var out := Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.2, 0.35), rng.randf_range(-0.6, 0.6)) * r
		_parts.ball(at + out, r * rng.randf_range(0.5, 0.75), color, turn * Basis(Vector3.BACK, rng.randf() * 1.5))

func _rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	var placed := 0
	for attempt in 3000:
		if placed >= 120:
			break
		var p := _lo + Vector2(rng.randf() * _nx, rng.randf() * _nz) * CELL
		var road := _road_at(p)
		if road < _edge + 1.4 or road > 34.0 or _h(p) > 11.0 or p.distance_to(_c) < 21.0:
			continue
		var by_water := smoothstep(-3.0, -0.6, _wet(p))
		if rng.randf() > 0.12 + by_water * 0.8 + _burnt(p) * 0.5:
			continue
		var r := rng.randf_range(0.35, 0.9) * (1.0 + smoothstep(8.0, 20.0, road) * 1.4)
		if road < _edge + 0.8 + r:
			continue
		_boulder(Vector3(p.x, _h(p) + r * 0.15, p.y), Vector3(r, r * 0.8, r * 0.9), C_LAVA_ROCK if _burnt(p) > 0.4 else C_ROCK, rng)
		placed += 1

# --- The skeleton --------------------------------------------------------------------------

## A smooth, tapering tube through `points` with rounded ends.
func _sweep(points: PackedVector3Array, radii: PackedFloat32Array, color: Color, sides := 12) -> void:
	var curve := Curve3D.new()
	for k in points.size():
		var a := points[maxi(k - 1, 0)]
		var b := points[mini(k + 1, points.size() - 1)]
		curve.add_point(points[k], (a - b) / 6.0, (b - a) / 6.0)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var ids := PackedInt32Array()
	var steps := (points.size() - 1) * 5
	var prev := Vector3.ZERO
	for k in steps + 1:
		var u := float(k) / 5.0
		var i := mini(int(u), points.size() - 2)
		var at := curve.sample(i, u - i)
		var dir := (curve.sample(mini(int(u + 0.1), points.size() - 2), minf(u + 0.1 - mini(int(u + 0.1), points.size() - 2), 1.0)) - curve.sample(maxi(int(maxf(u - 0.1, 0.0)), 0), maxf(u - 0.1, 0.0) - int(maxf(u - 0.1, 0.0)))).normalized()
		var x := prev - dir * prev.dot(dir) if prev != Vector3.ZERO else dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
		x = x.normalized()
		prev = x
		var y := dir.cross(x)
		var r := lerpf(radii[i], radii[i + 1], u - i)
		for s in sides:
			var ang := TAU * s / sides
			var n := x * cos(ang) + y * sin(ang)
			verts.append(at + n * r)
			normals.append(n)
	for k in steps:
		for s in sides:
			var a := k * sides + s
			var b := k * sides + (s + 1) % sides
			ids.append_array([a, a + sides, b, b, a + sides, b + sides])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = ids
	_parts.add(arrays, Transform3D.IDENTITY, color)
	_parts.ball(points[0], Vector3.ONE * radii[0], color)
	_parts.ball(points[points.size() - 1], Vector3.ONE * radii[radii.size() - 1], color)

## A long bone with thick ends.
func _bone(a: Vector3, b: Vector3, r: float) -> void:
	_sweep([a, a.lerp(b, 0.25), a.lerp(b, 0.75), b], [r * 1.35, r * 0.85, r * 0.85, r * 1.35], C_BONE)
	var side := _along(b - a).x
	for end: Vector3 in [a, b]:
		for e: float in [-1.0, 1.0]:
			_parts.ball(end + side * e * r * 0.85, Vector3.ONE * r * 1.3, C_BONE)

## A vertebra round `at` with a spine up and a wing to each side.
func _vertebra(at: Vector3, right: Vector3, forward: Vector3, r: float, tall: float) -> void:
	var up := right.cross(forward).normalized()
	if up.y < 0.0:
		up = -up
	var turn := Basis(right, up, right.cross(up))
	_parts.ball(at, Vector3(r, r * 0.9, r * 0.95), C_BONE, turn)
	if tall > 0.05:
		_sweep([at + up * r * 0.5, at + up * (r * 0.6 + tall * 0.5) - forward * tall * 0.1, at + up * (r * 0.7 + tall) - forward * tall * 0.3], [r * 0.4, r * 0.28, r * 0.2], C_BONE, 8)
	for e: float in [-1.0, 1.0]:
		_sweep([at + right * e * r * 0.6, at + right * e * r * 1.2 + up * r * 0.15, at + right * e * r * 1.75 - forward * r * 0.2], [r * 0.34, r * 0.24, r * 0.16], C_BONE, 8)

## The road runs down through a dinosaur: under its tail and hips, along inside its ribs, out
## between its teeth. The ribs hold the boards.
func _skeleton() -> void:
	var from := float(_cfg["bones"][0])
	var to := float(_cfg["bones"][1])
	var skull_s := to - 15.0
	# Height of the backbone over the road: hips, a long back, down a little at the neck.
	var over := func(s: float) -> float:
		return 7.7 + 0.9 * sin(clampf((s - from - 8.0) / (skull_s - from - 8.0), 0.0, 1.0) * PI) + 1.1 * smoothstep(skull_s - 14.0, skull_s, s)
	var s := from + 8.0
	while s < skull_s - 1.0:
		var i := _slice(s)
		_vertebra(_at(i, 0.0, float(over.call(s))), _right[i], _forward(i), 0.72, 1.5 + 0.9 * sin((s - from) / (to - from) * PI))
		s += 2.1
	# Ribs: longest in the middle; each pair bends round the road and meets below the boards.
	s = from + 15.0
	while s < skull_s - 13.0:
		var i := _slice(s)
		var u := (s - from - 15.0) / (skull_s - 28.0 - from)
		var wide := 6.3 + 1.5 * sin(u * PI)
		var top: float = over.call(s)
		for e: float in [-1.0, 1.0]:
			_sweep([_at(i, e * 0.45, top), _at(i, e * wide * 0.6, top + 0.15), _at(i, e * wide * 0.95, top * 0.66), _at(i, e * wide * 0.98, top * 0.3),
				_at(i, e * wide * 0.8, -0.5), _at(i, e * 3.4, -1.15), _at(i, e * 0.2, -1.3)], [0.42, 0.42, 0.4, 0.36, 0.32, 0.3, 0.28], C_BONE)
		s += 4.5
	# A breastbone under the boards keeps the ribs together.
	var keel := PackedVector3Array()
	var keel_r := PackedFloat32Array()
	for k in 9:
		keel.append(_at(_slice(lerpf(from + 13.0, skull_s - 12.0, k / 8.0)), 0.0, -1.35))
		keel_r.append(0.5)
	_sweep(keel, keel_r, C_BONE_DARK)
	# Hips and shoulders with their legs, down to the jungle floor.
	for limb: Array in [[from + 11.5, 1.0, -1.0], [skull_s - 15.5, 0.85, 1.0]]:
		var i := _slice(limb[0])
		var big: float = limb[1]
		var fwd := _forward(i)
		var top: float = over.call(limb[0])
		for e: float in [-1.0, 1.0]:
			var hip := _at(i, e * 6.4, top * 0.72)
			_sweep([_at(i + 3, e * 0.7, top + 0.1), _at(i + 2, e * 3.6, top + 0.5 * big), hip, _at(i - 3, e * 5.4, top * 0.42)], [0.8 * big, 1.0 * big, 0.95 * big, 0.5 * big], C_BONE)
			var q := _at(i, e * 7.8, 0.0) + fwd * 2.0 * float(limb[2])
			var foot := Vector3(q.x, _h(Vector2(q.x, q.z)) + 0.35, q.z)
			var knee := hip.lerp(foot, 0.48) + _right[i] * e * 1.4 - fwd * 1.7 * float(limb[2])
			_bone(hip, knee, 0.62 * big)
			_bone(knee, foot + Vector3(0, 0.5, 0), 0.5 * big)
			for t in 3:
				var way := (fwd * float(limb[2] if limb[2] > 0.0 else 1.0) + _right[i] * (t - 1) * 0.55).normalized()
				var toe := foot + way * 2.3
				_bone(foot + way * 0.3, Vector3(toe.x, maxf(_h(Vector2(toe.x, toe.z)), foot.y - 0.6) + 0.15, toe.z), 0.3)
	# The tail: from the hips back and down beside the road, a big curl on the slope.
	var first := _slice(from + 8.0)
	var tail: Array[Vector3] = [_at(first, 0.0, float(over.call(from + 8.0)))]
	for step: Array in [[6.0, 2.6, 8.3], [2.5, 7.0, 7.6], [-0.5, 11.5, 5.6], [-3.0, 16.0, 2.6], [-6.0, 20.0, 0.2], [-10.5, 22.5, -2.4], [-15.5, 22.0, -4.4]]:
		var at := _at(_slice(from + float(step[0])), float(step[1]), float(step[2]))
		tail.append(Vector3(at.x, maxf(at.y, _h(Vector2(at.x, at.z)) + 0.35), at.z))
	var line := Curve3D.new()
	for k in tail.size():
		var a := tail[maxi(k - 1, 0)]
		var b := tail[mini(k + 1, tail.size() - 1)]
		line.add_point(tail[k], (a - b) / 6.0, (b - a) / 6.0)
	var long := line.get_baked_length()
	var along := 1.4
	while along < long:
		var u := along / long
		var at := line.sample_baked(along)
		var dir := (line.sample_baked(minf(along + 0.4, long)) - line.sample_baked(along - 0.4)).normalized()
		_vertebra(at, dir.cross(Vector3.UP).normalized(), -dir, lerpf(0.7, 0.16, u), lerpf(1.3, 0.0, minf(u * 1.4, 1.0)))
		along += lerpf(1.75, 0.55, u)
	# The skull, with the road running out of its mouth.
	var i := _slice(skull_s)
	var ahead := (_pos[_slice(skull_s + 9.0)] - _pos[i])
	var yaw := atan2(ahead.x, ahead.z)
	var foot := _at(i, 0.0, 0.0)
	_dino.skull = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, atan2(-ahead.y, Vector2(ahead.x, ahead.z).length())), foot - Vector3(0, 0.35, 0))

# --- Nest and eggs -------------------------------------------------------------------------

## A nest of branches, `r` metres wide.
func _twigs(at: Vector3, r: float, count: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k in count:
		var a := rng.randf() * TAU
		var up := rng.randf()
		var ring := r * (1.0 + 0.22 * rng.randf_range(-1.0, 1.0) * (1.0 - up * 0.5))
		var arc := rng.randf_range(0.35, 0.75)
		var y := 0.1 + up * r * 0.26
		var points := PackedVector3Array()
		for j in 3:
			var b := a + arc * (j - 1.0) / 1.0
			points.append(at + Vector3(cos(b) * ring, y + rng.randf_range(-0.12, 0.16) * r * 0.4, sin(b) * ring))
		var thick := r * rng.randf_range(0.022, 0.045)
		_sweep(points, [thick, thick, thick * 0.6], C_TWIG if rng.randf() < 0.6 else C_TWIG_LIGHT, 7)

func _egg(at: Vector3, tall: float, shell: Color, dots: Color, yaw: float, lean := 0.12) -> void:
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean)
	var r := Vector3(tall * 0.38, tall * 0.5, tall * 0.38)
	var mid := at + Vector3(0, tall * 0.46, 0)
	_parts.ball(mid, r, Surf.of(shell, Surf.CERAMIC), turn, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(yaw * 100.0) + int(tall * 10.0)
	for k in 11:
		var n := Vector3(cos(k * 2.4), rng.randf_range(-0.7, 0.85), sin(k * 2.4)).normalized()
		var s := tall * rng.randf_range(0.05, 0.09)
		_parts.ball(mid + turn * (n * r * 0.965), Vector3(s, s * 0.22, s), Surf.of(dots, Surf.CERAMIC), _along(turn * (n / r).normalized()))

func _nest() -> void:
	var p: Vector2 = _cfg["nest"]
	var at := Vector3(p.x, _h(p), p.y)
	_twigs(at - Vector3(0, 0.75, 0), 6.2, 215, 3)
	_parts.ball(at + Vector3(0, 0.1, 0), Vector3(5.6, 0.75, 5.6), Surf.of(Color("c9a35c"), Surf.BARK))
	var y := Vector3(0, 0.55, 0)
	_egg(at + y + Vector3(-1.6, 0, -2.3), 4.2, Color("fff3d8"), Color("5cb84a"), 0.4)
	_egg(at + y + Vector3(2.6, 0, -1.4), 3.7, Color("dff4ff"), Color("3f9fe0"), 1.3)
	_egg(at + y + Vector3(-3.0, 0, 1.6), 3.4, Color("ffe9ef"), Color("f0679a"), 2.2, -0.1)
	for baby: Array in [["baby_green", Vector2(0.5, 1.9), 1.5, 0.2], ["baby_blue", Vector2(3.4, 2.4), 1.15, 0.9], ["baby_pink", Vector2(-1.0, 4.0), 1.05, -0.5]]:
		var q: Vector2 = baby[1]
		_dino.babies.append(Transform3D(Basis(Vector3.UP, _face(p + q, _slice(548.0)) + float(baby[3]) * 0.4).scaled(Vector3.ONE * float(baby[2])), at + y + Vector3(q.x, 0, q.y)))
		_dino.baby_names.append(baby[0])

## The way from p to slice i, as a turn round the up axis (models look along +Z).
func _face(p: Vector2, i: int) -> float:
	return atan2(_pos[i].x - p.x, _pos[i].z - p.y)

## Small nests along the start: the eggs crack open when the karts come by.
func _start_eggs() -> void:
	var names: Array[String] = ["baby_green", "baby_pink", "baby_blue"]
	var k := 0
	for spot: Vector2 in [Vector2(-4.0, -8.4), Vector2(-1.5, 8.6), Vector2(24.0, -8.4), Vector2(26.5, 8.6), Vector2(38.0, -8.6), Vector2(41.5, 8.6)]:
		var at := Vector3(spot.x, _h(spot), spot.y)
		_twigs(at - Vector3(0, 0.05, 0), 1.75, 46, 20 + k)
		var i := _slice(spot.x + 18.0 - 7.0)
		_dino.babies.append(Transform3D(Basis(Vector3.UP, _face(spot, i)).scaled(Vector3.ONE * (1.15 - 0.1 * (k % 2))), at + Vector3(0, 0.05, 0)))
		_dino.baby_names.append(names[k % 3])
		var side := 1.0 if spot.y > 0.0 else -1.0
		_egg(at + Vector3(1.9, -0.1, side * 1.4), 1.5, [Color("ffe9ef"), Color("fff3d8"), Color("dff4ff")][k % 3], [Color("f0679a"), Color("ff9f3c"), Color("3f9fe0")][k % 3], k * 1.1, 0.25)
		k += 1

# --- Living dinosaurs ----------------------------------------------------------------------

func _put(kind: String, p: Vector2, yaw: float, size := 1.0, sink := 0.0) -> void:
	_dino.names.append(kind)
	_dino.places.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(p.x, _h(p) - sink, p.y)))

func _dinosaurs() -> void:
	# The long-neck the road runs through, looking down at who comes along.
	var i := _slice(694.0)
	var back := -_forward(i)
	_dino.names.append("brachio")
	_dino.places.append(Transform3D(Basis(Vector3.UP, atan2(back.x, back.z)), Vector3(_pos[i].x, _ground, _pos[i].z) + back * 0.2))
	_put("trex", Vector2(30.0, -40.0), _face(Vector2(30, -40), _slice(628.0)), 1.12)
	_put("tricera", Vector2(20.0, 16.5), _face(Vector2(20, 16.5), _slice(20.0)), 1.05)
	_put("tricera", Vector2(28.0, 20.0), -2.1, 0.55)
	_put("stego", Vector2(-25.8, -68.5), -1.9, 1.0)
	_put("stego", Vector2(-24.0, 12.0), 2.4, 0.6)
	_put("brachio", Vector2(-16.0, 47.0), 1.9, 0.8)
	_put("brachio", Vector2(-79.0, -42.0), 0.6, 0.9)
	_put("trex", Vector2(-24.0, -124.0), 0.5, 1.0)
	_put("tricera", Vector2(108.0, -4.0), -2.4, 1.0)

# --- Plants --------------------------------------------------------------------------------

func _free_for(p: Vector2, r: float) -> bool:
	if _wet(p) > -0.6 - r * 0.3 or _burnt(p) > 0.35 or _slope_at(p) > 0.75 or p.distance_to(_cfg["nest"]) < 9.0 + r:
		return false
	for k in _dino.places.size():
		var at := _dino.places[k]
		var big := at.basis.get_scale().x
		var long: float = {"brachio": 13.0, "trex": 6.0, "tricera": 6.5, "stego": 7.5}.get(_dino.names[k], 5.0) * big
		if p.distance_to(Vector2(at.origin.x, at.origin.z)) < long + r:
			return false
	for house: Vector2 in [Vector2(40, 14.5), Vector2(55, 12.5)]:   # Roadside's police station and shop
		if p.distance_to(house) < 6.5 + r:
			return false
	for baby in _dino.babies:
		if p.distance_to(Vector2(baby.origin.x, baby.origin.z)) < 2.6 + r:
			return false
	return p.distance_to(_line_end(_cfg["stream"])) > 6.0 + r

## Where palms, trees, ferns and big-leaved plants stand; DinoLife draws them.
func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var spot := func() -> Vector2: return _lo + Vector2(rng.randf() * _nx, rng.randf() * _nz) * CELL
	var trunks: Array[Vector3] = []
	var bones_from := _slice(float(_cfg["bones"][0]))
	var bones_to := _slice(float(_cfg["bones"][1]))
	for attempt in 5000:
		if _dino.palms.size() + _dino.trees.size() >= 330:
			break
		var p: Vector2 = spot.call()
		var road := _road_at(p)
		if road < _edge + 5.5 or road > 58.0 or not _free_for(p, 1.5):
			continue
		var palm := rng.randf() < 0.42
		var tall := rng.randf_range(8.0, 13.5) if palm else rng.randf_range(8.0, 15.0)
		if not palm and road < _edge + 3.0 + tall * 0.42:
			continue
		# Keep the view of the volcano from the start, and the crown out of the skeleton.
		if p.x > 15.0 and p.x < 60.0 and p.y > -32.0 and p.y < -4.0:
			continue
		if p.y < -80.0 and p.x < 78.0 and road < 18.0 and _h(p) + tall > 3.0:
			continue
		var near := false
		for t in trunks:
			near = near or p.distance_to(Vector2(t.x, t.y)) < t.z + (2.4 if palm else tall * 0.26)
		if near:
			continue
		trunks.append(Vector3(p.x, p.y, 1.6 if palm else tall * 0.22))
		var at := Vector4(p.x, _h(p) - 0.15, p.y, tall)
		if palm:
			_dino.palms.append(at)
		else:
			_dino.trees.append(at)
	for attempt in 60000:
		if _dino.ferns.size() >= 1500:
			break
		var p: Vector2 = spot.call()
		var road := _road_at(p)
		if road < _edge + 1.9 or road > 40.0 or not _free_for(p, 0.4):
			continue
		var thick := smoothstep(-0.1, 0.3, _hills.get_noise_2d(p.x * 2.2 - 70.0, p.y * 2.2))
		if rng.randf() > thick * 0.9 + 0.05:
			continue
		_dino.ferns.append(Vector4(p.x, _h(p) - 0.05, p.y, rng.randf_range(0.8, 1.5) * (1.0 + 0.7 * smoothstep(8.0, 20.0, road))))
	for attempt in 30000:
		if _dino.big_leaves.size() >= 420:
			break
		var p: Vector2 = spot.call()
		var road := _road_at(p)
		if road < _edge + 2.6 or road > 40.0 or not _free_for(p, 1.0):
			continue
		if rng.randf() > smoothstep(-0.05, 0.3, _hills.get_noise_2d(p.x * 1.8 + 210.0, p.y * 1.8)) + 0.03:
			continue
		_dino.big_leaves.append(Vector4(p.x, _h(p) - 0.05, p.y, rng.randf_range(1.3, 2.6)))
	print("dino: %d palms, %d trees, %d ferns, %d big plants, %d..%d bones" % [_dino.palms.size(), _dino.trees.size(), _dino.ferns.size(), _dino.big_leaves.size(), bones_from, bones_to])
