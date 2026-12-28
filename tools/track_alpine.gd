class_name TrackAlpine extends TrackDino
## The mountain of the Bergab-Abenteuer, called by tools/build_round_track.gd when a track's config
## has "alpine": one snowy mountain from the summit down to the lake (<id>_land.res), the brook with
## its waterfall and the lake, the ice cave, the stone viaduct of the spiral, plank bridges, the
## lift's stations and pylons, huts, the village at the finish and the fences (<id>_things.res).
## Trees, cabins, animals, sledges and everything that moves are an AlpineLife node. No collision
## anywhere: the karts stay between the track's own walls.

const PAD := [100.0, 122.0, 100.0, 96.0]   ## metres of land beyond the road: west, north, east, south
const LAKE_Y := -0.03
const COARSE := 40.0                       ## land this far from the road gets bigger triangles
const BLOCK := 8                           ## cells per block of land that is fine or coarse as a whole
const SNOW_LINE := 58.0

static var C_SNOW := Surf.of(Color("eef4ff"), Surf.PLASTER)
static var C_STONE := Surf.of(Color("a89f92"), Surf.COBBLE)
static var C_STONE_DARK := Surf.of(Color("857d72"), Surf.COBBLE)
static var C_CRAG := Surf.of(Color("8b8f9a"), Surf.ROCK)
static var C_TIMBER := Surf.of(Color("7a4a26"), Surf.WOOD_Y)
static var C_TIMBER_X := Surf.of(Color("7a4a26"), Surf.WOOD_X)
static var C_PLANK := Surf.of(Color("b67c42"), Surf.WOOD_X)
static var C_PLANK_LIGHT := Surf.of(Color("d8a868"), Surf.WOOD_X)
static var C_WALL := Surf.of(Color("f6efe0"), Surf.PLASTER)
static var C_ROOF := Surf.of(Color("9c4a2c"), Surf.PAINTED)
static var C_ROOF_GREY := Surf.of(Color("6b6f78"), Surf.ROCK)
static var C_SHUTTER := Surf.of(Color("2f8f4a"), Surf.PAINTED)
static var C_IRON := Surf.of(Color("aeb6c4"), Surf.METAL)
static var C_CABLE := Surf.of(Color("3a3f4a"), Surf.METAL)
static var C_LAMP := Surf.of(Color("ffd27a"), Surf.GLOW)
static var C_GREENERY := Surf.of(Color("3f8f3a"), Surf.LEAVES)
const C_WHITE_P := Color("f4f5f9")
const C_BLUE_P := Color("1d6fe0")
const C_SUN := Color("ffc81e")

var _alp: AlpineLife
var _wide := PackedVector4Array()      ## road samples: x, z, height, slice
var _brook := PackedVector3Array()
var _brook_flat := PackedVector2Array()
var _ridge := FastNoiseLite.new()
var _coarse_h := PackedFloat32Array()
var _cnx := 0
var _cnz := 0
const COARSE_CELL := 5.0

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	var alpine := TrackAlpine.new()
	alpine._setup(builder)
	alpine._build(root, cfg)

func _build(root: Node3D, cfg: Dictionary) -> void:
	_cfg = cfg["alpine"]
	var id: String = cfg["id"]
	_hills.seed = 21
	_hills.frequency = 0.021
	_hills.fractal_octaves = 3
	_ridge.seed = 8
	_ridge.frequency = 0.014
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.fractal_octaves = 4
	_brook = _smooth_brook(_cfg["brook"])
	for p in _brook:
		_brook_flat.append(Vector2(p.x, p.z))
	_parts = ToyParts.new(0.5, 0.3)
	_parts.thrifty = true
	_toys = Node3D.new()
	_toys.name = "AlpineToys"
	root.add_child(_toys)
	_toys.owner = root
	_alp = AlpineLife.new()
	_alp.name = "AlpineLife"
	_measure()
	_land(root, id)
	_lake_mesh(root, id)
	_brook_mesh(root, id)
	_lift(root as Track, cfg["lift"])
	_ice_cave(root, id)
	_viaduct()
	_bridges()
	_summit()
	_piste_things()
	_alm()
	_village()
	_rocks_and_trees()
	root.add_child(_alp)
	_alp.owner = root
	_store(root, "Things", _parts.build().mesh, "res://scenes/tracks/%s_things.res" % id)

static func _smooth_brook(points: Array) -> PackedVector3Array:
	var curve := Curve3D.new()
	for k in points.size():
		var a: Vector3 = points[maxi(k - 1, 0)]
		var b: Vector3 = points[mini(k + 1, points.size() - 1)]
		curve.add_point(points[k], (a - b) / 7.0, (b - a) / 7.0)
	curve.bake_interval = 1.0
	return curve.get_baked_points()

func _style(i: int) -> Dictionary:
	return _b.call("_st", i)

func _is_lift(i: int) -> bool:
	return _style(i).get("lift", false)

# --- The mountain --------------------------------------------------------------------------

func _measure() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in _count:
		if not _is_lift(i):
			lo = lo.min(Vector2(_pos[i].x, _pos[i].z))
			hi = hi.max(Vector2(_pos[i].x, _pos[i].z))
	_lo = (lo - Vector2(PAD[0], PAD[1])).floor()
	_nx = int(hi.x + float(PAD[2]) - _lo.x) + 2
	_nz = int(hi.y + float(PAD[3]) - _lo.y) + 2
	_nx += BLOCK - (_nx - 1) % BLOCK
	_nz += BLOCK - (_nz - 1) % BLOCK
	var n := _nx * _nz
	_near.resize(n)
	_near.fill(FAR)
	_limit.resize(n)
	_limit.fill(INF)
	_bed.resize(n)
	_bed.fill(-INF)
	for i in range(0, _count, 2):
		if _is_lift(i):
			continue
		_ground_for(i, 0.0)
		var lane: float = _b.call("_lane_c", i)
		if lane > 0.4:
			var side: float = _b.get("_fork_side")
			_ground_for(i, side * lane * 0.5)
			_ground_for(i, side * (lane + 0.2))
	_blend_rows()
	_height.resize(n)
	for z in _nz:
		for x in _nx:
			_height[z * _nx + x] = _shape(_lo + Vector2(x, z), z * _nx + x)

## What the road at slice i (its middle moved `off` metres to the right) asks of the ground near it.
func _ground_for(i: int, off: float) -> void:
	var right := Vector2(_right[i].x, _right[i].z)
	var c := Vector2(_pos[i].x, _pos[i].z) + right * off
	var top := _pos[i].y
	var style := _style(i)
	var solid: bool = style.get("solid", false)
	var wet: bool = solid and style.get("open", false)
	var reach := 22
	var gx := roundi(c.x - _lo.x)
	var gz := roundi(c.y - _lo.y)
	for z in range(maxi(gz - reach, 0), mini(gz + reach + 1, _nz)):
		for x in range(maxi(gx - reach, 0), mini(gx + reach + 1, _nx)):
			var to := _lo + Vector2(x, z) - c
			var d := to.length()
			var k := z * _nx + x
			_near[k] = minf(_near[k], d)
			var side := clampf(to.dot(right), -_edge, _edge) + off
			var road := _at(i, side, 0.0).y - 0.2
			var out := maxf(d - _edge, 0.0)
			var up := maxf(out - 0.9, 0.0)
			if wet:
				_limit[k] = minf(_limit[k], -0.42 + up * 0.3)   # the lake runs over the road here
				_bed[k] = maxf(_bed[k], -0.55 - 0.5 * maxf(out - 1.0, 0.0))
				continue
			_limit[k] = minf(_limit[k], road + up * (CLIFF if top > 3.0 else 0.9) if solid else road - 1.5 + up * CLIFF)
			if solid:
				_bed[k] = maxf(_bed[k], road - 0.03 - 1.5 * maxf(out - 1.4, 0.0))

## The height of the slope between the rows of road: every bit of road pulls the land to its height,
## the nearest the most. Worked out on a wide grid, it is smooth anyway.
func _blend_rows() -> void:
	var from := PackedVector3Array()
	for i in range(0, _count, 6):
		if _style(i).get("solid", false):
			from.append(_pos[i])
	_cnx = int(_nx / COARSE_CELL) + 2
	_cnz = int(_nz / COARSE_CELL) + 2
	_coarse_h.resize(_cnx * _cnz)
	for z in _cnz:
		for x in _cnx:
			var px := _lo.x + x * COARSE_CELL
			var pz := _lo.y + z * COARSE_CELL
			var sum := 0.0
			var all := 0.0
			for p in from:
				var dx := p.x - px
				var dz := p.z - pz
				var w := 1.0 / pow(dx * dx + dz * dz + 30.0, 1.7)
				sum += w * p.y
				all += w
			_coarse_h[z * _cnx + x] = sum / all

func _row_height(p: Vector2) -> float:
	var g := (p - _lo) / COARSE_CELL
	var x := clampi(int(g.x), 0, _cnx - 2)
	var z := clampi(int(g.y), 0, _cnz - 2)
	var u := clampf(g.x - x, 0.0, 1.0)
	var v := clampf(g.y - z, 0.0, 1.0)
	var k := z * _cnx + x
	return lerpf(lerpf(_coarse_h[k], _coarse_h[k + 1], u), lerpf(_coarse_h[k + _cnx], _coarse_h[k + _cnx + 1], u), v)

func _shape(p: Vector2, k: int) -> float:
	var road := _near[k]
	var rim := minf(minf(p.x - _lo.x, _lo.x + _nx - p.x), minf(p.y - _lo.y, _lo.y + _nz - p.y))
	var close := 1.0 - smoothstep(12.0, 46.0, road)
	var free := smoothstep(_edge + 2.0, _edge + 24.0, road)
	var h := _row_height(p)
	var high := smoothstep(6.0, 40.0, h)
	# The peaks behind the summit.
	var north := smoothstep(-176.0, -228.0, p.y) * smoothstep(0.0, 58.0, rim)
	h += north * (16.0 + 46.0 * pow(_ridge.get_noise_2d(p.x, p.y) * 0.5 + 0.5, 1.6))
	# Crags and folds between the rows, gentler down in the valley.
	var fold := _ridge.get_noise_2d(p.x * 1.4 + 300.0, p.y * 1.4)
	h += free * lerpf(1.2, 6.5, high) * (fold * 0.9 + _hills.get_noise_2d(p.x, p.y) * 0.8)
	h = lerpf(-0.7, h, maxf(smoothstep(1.0, 78.0, rim), close * smoothstep(0.0, 20.0, rim)))
	h += 0.16 * smoothstep(_edge + 0.8, _edge + 4.0, road) * _hills.get_noise_2d(p.x * 7.0, p.y * 7.0)
	# The needle of rock the spiral winds round.
	var needle: Vector3 = _cfg["needle"]
	var from := p.distance_to(Vector2(needle.x, needle.z))
	if from < 20.0:
		var lumps := _ridge.get_noise_2d(p.x * 4.0, p.y * 4.0)
		h = maxf(h, needle.y - 1.1 * from - 0.16 * from * from + lumps * 2.2 * smoothstep(1.0, 6.0, from))
	# The gorge of the brook, and the lake.
	var by := _by_brook(p)
	if by.x < 14.0:
		var wall := smoothstep(2.0, 5.2 + 1.5 * _hills.get_noise_2d(p.x * 3.0, p.y * 3.0), by.x)
		h = lerpf(minf(h, by.y - 0.9), h, wall)
	var wet := _wet(p)
	if wet > -9.0:
		h = lerpf(h, minf(h, 0.34), smoothstep(-9.0, -2.0, wet))
		h = lerpf(h, -3.0, smoothstep(-1.4, 7.0, wet))
	h = maxf(h, _bed[k])
	return minf(h, _limit[k])

## Metres to the brook's middle, and its water's height there.
func _by_brook(p: Vector2) -> Vector2:
	var best := INF
	var y := 0.0
	for k in range(0, _brook_flat.size() - 1):
		var d := p.distance_squared_to(_brook_flat[k])
		if d < best:
			best = d
			y = _brook[k].y
	return Vector2(sqrt(best), y)

## Metres inside the lake's shore (negative on land).
func _wet(p: Vector2) -> float:
	var lake: Vector4 = _cfg["lake"]   # middle, half sizes
	var q := Vector2((p.x - lake.x) / lake.z, (p.y - lake.y) / lake.w)
	return (1.0 - q.length()) * lake.w + 2.2 * _hills.get_noise_2d(p.x * 1.7 + 70.0, p.y * 1.7)

func _snow_at(p: Vector2, h: float) -> float:
	return smoothstep(SNOW_LINE - 7.0, SNOW_LINE + 7.0, h + 9.0 * _hills.get_noise_2d(p.x * 1.6, p.y * 1.6))

func _land(root: Node3D, id: String) -> void:
	var fine := {}      # block -> small triangles?
	var bx := (_nx - 1) / BLOCK
	var bz := (_nz - 1) / BLOCK
	for z in bz:
		for x in bx:
			var least := INF
			for v in range(0, BLOCK + 1, 2):
				for u in range(0, BLOCK + 1, 2):
					least = minf(least, _near[(z * BLOCK + v) * _nx + x * BLOCK + u])
			fine[z * bx + x] = least < COARSE
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var ids := PackedInt32Array()
	var known := {}
	var point := func(x: int, z: int, drop: float) -> int:
		var key := (z * _nx + x) * 2 + (1 if drop > 0.0 else 0)
		if known.has(key):
			return known[key]
		var k := z * _nx + x
		var p := _lo + Vector2(x, z)
		var dx := _height[k + (1 if x < _nx - 1 else 0)] - _height[k - (1 if x > 0 else 0)]
		var dz := _height[k + (_nx if z < _nz - 1 else 0)] - _height[k - (_nx if z > 0 else 0)]
		verts.append(Vector3(p.x, _height[k] - drop, p.y))
		normals.append(Vector3(-dx, 2.0, -dz).normalized())
		var by := _by_brook(p) if p.x > -80.0 and p.x < 30.0 and p.y > -20.0 else Vector2(99, 0)
		var damp := maxf(1.0 - smoothstep(1.6, 3.6, by.x), smoothstep(-2.6, -0.3, _wet(p)))
		var soil := (1.0 - smoothstep(_edge + 0.2, _edge + 1.5, _near[k])) * 0.6
		colors.append(Color(_snow_at(p, _height[k]), clampf(soil, 0.0, 1.0), clampf(damp, 0.0, 1.0), 1.0))
		known[key] = verts.size() - 1
		return verts.size() - 1
	for z in bz:
		for x in bx:
			var small: bool = fine[z * bx + x]
			var step := 1 if small else BLOCK / 2
			var x0 := x * BLOCK
			var z0 := z * BLOCK
			for v in range(0, BLOCK, step):
				for u in range(0, BLOCK, step):
					var a: int = point.call(x0 + u, z0 + v, 0.0)
					var b: int = point.call(x0 + u + step, z0 + v, 0.0)
					var c: int = point.call(x0 + u, z0 + v + step, 0.0)
					var d: int = point.call(x0 + u + step, z0 + v + step, 0.0)
					ids.append_array([a, b, c, b, d, c])
			if small:
				continue
			# Hanging edges hide the cracks beside a block of small triangles.
			for t in range(0, BLOCK, step):
				for edge: Array in [[x0 + t, z0, x0 + t + step, z0], [x0 + t, z0 + BLOCK, x0 + t + step, z0 + BLOCK],
						[x0, z0 + t, x0, z0 + t + step], [x0 + BLOCK, z0 + t, x0 + BLOCK, z0 + t + step]]:
					var a: int = point.call(edge[0], edge[1], 0.0)
					var b: int = point.call(edge[2], edge[3], 0.0)
					var c: int = point.call(edge[0], edge[1], 2.5)
					var d: int = point.call(edge[2], edge[3], 2.5)
					ids.append_array([a, b, c, b, d, c, a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color("8fae7a")
	plain.roughness = 0.95
	mesh.surface_set_material(0, plain)
	_store(root, "Land", mesh, "res://scenes/tracks/%s_land.res" % id)
	print("%s land: %d x %d m, %d points" % [id, _nx, _nz, verts.size()])
	_turf(root, id)

func _turf(root: Node3D, id: String) -> void:
	var range_y := 100.0
	var turf := Image.create(_nx, _nz, false, Image.FORMAT_RGBH)
	for z in _nz:
		for x in _nx:
			var p := _lo + Vector2(x, z) + Vector2(0.5, 0.5)
			var road := _road_at(p)
			var h := _h(p)
			var grows := road > _edge + 0.5 and h < SNOW_LINE + 4.0 and h > -0.05 and _snow_at(p, h) < 0.35 and _slope_at(p) < 0.72 and _wet(p) < -0.8
			if grows and p.x > -80.0 and p.x < 30.0 and p.y > -20.0:
				grows = _by_brook(p).x > 2.6
			var tall := maxf(1.0 - smoothstep(_edge + 0.5, _edge + 2.4, road), smoothstep(0.0, 0.3, _hills.get_noise_2d(p.x * 2.6 + 40.0, p.y * 2.6)))
			turf.set_pixel(x, z, Color(clampf((h - _ground) / range_y, 0.0, 1.0), 1.0 if grows else 0.0, tall))
	var path := "res://scenes/tracks/%s_turf.res" % id
	ResourceSaver.save(turf, path, ResourceSaver.FLAG_COMPRESS)
	var grass := TurfField.new()
	grass.name = "Turf"
	grass.map = load(path)
	grass.origin = _lo
	grass.cell = 1.0
	grass.ground_y = _ground
	grass.height_range = range_y
	grass.stripes = 0.0
	root.add_child(grass)
	grass.owner = root

# --- Water ---------------------------------------------------------------------------------

func _lake_mesh(root: Node3D, id: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wet := PackedFloat32Array()
	wet.resize(_nx * _nz)
	for z in _nz:
		for x in _nx:
			wet[z * _nx + x] = _wet(_lo + Vector2(x, z))
	var step := 2
	for z in range(0, _nz - step, step):
		for x in range(0, _nx - step, step):
			var k := z * _nx + x
			if maxf(maxf(wet[k], wet[k + step]), maxf(wet[k + _nx * step], wet[k + _nx * step + step])) < -2.5:
				continue
			if minf(minf(_height[k], _height[k + step]), minf(_height[k + _nx * step], _height[k + _nx * step + step])) > LAKE_Y + 0.05:
				continue
			for c: Vector2i in [Vector2i(x, z), Vector2i(x + step, z), Vector2i(x, z + step), Vector2i(x + step, z), Vector2i(x + step, z + step), Vector2i(x, z + step)]:
				var p := _lo + Vector2(c)
				st.set_normal(Vector3.UP)
				var deep := LAKE_Y - _height[c.y * _nx + c.x]
				st.set_uv(Vector2(clampf(deep / 2.2, 0.0, 1.0), 0.0))
				st.add_vertex(Vector3(p.x, LAKE_Y, p.y))
	st.index()
	_store(root, "Lake", st.commit(), "res://scenes/tracks/%s_lake.res" % id)
	# Splashes where the road runs through the shallows.
	var splash := GardenLife.new()
	splash.name = "LakeSplash"
	for i in range(0, _count, 3):
		var style := _style(i)
		if style.get("open", false) and not style.get("lift", false):
			splash.puddles.append(Vector4(_pos[i].x, LAKE_Y, _pos[i].z, 3.6))
	root.add_child(splash)
	splash.owner = root
	# Buoys on a rope along both sides of the ford.
	for i in range(0, _count, 4):
		var style := _style(i)
		if not style.get("open", false) or style.get("lift", false):
			continue
		for side: float in [-1.0, 1.0]:
			var at := _at(i, side * 4.1, 0.0)
			at.y = LAKE_Y + 0.1
			_parts.ball(at, Vector3(0.42, 0.4, 0.42), C_RED if (i / 4) % 2 == 0 else C_WHITE_P)

## The brook: a ribbon along its bed. UV.x runs across, UV.y metres down the stream; COLOR.r = foam.
func _brook_mesh(root: Node3D, id: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := _brook.size()
	var along := 0.0
	var rows: Array = []
	for k in n:
		var a := _brook[maxi(k - 1, 0)]
		var b := _brook[mini(k + 1, n - 1)]
		var dir := b - a
		var flat := Vector3(dir.x, 0, dir.z).normalized()
		var right := flat.cross(Vector3.UP)
		var steep := clampf(-dir.y / maxf(Vector2(dir.x, dir.z).length(), 0.01), 0.0, 6.0)
		var half := lerpf(2.6, 2.1, smoothstep(0.4, 1.5, steep)) + 0.4 * sin(k * 0.23)
		if k > 0:
			along += _brook[k].distance_to(_brook[k - 1])
		var up := right.cross(dir.normalized())
		rows.append([_brook[k], right * half, up, along, smoothstep(0.12, 1.2, steep)])
	for k in n - 1:
		for corner: Array in [[k, -1], [k, 0], [k + 1, -1], [k, 0], [k + 1, 0], [k + 1, -1], [k, 0], [k, 1], [k + 1, 0], [k, 1], [k + 1, 1], [k + 1, 0]]:
			var row: Array = rows[corner[0]]
			var side: float = corner[1]
			st.set_normal(row[2])
			st.set_color(Color(row[4], 0, 0))
			st.set_uv(Vector2(side * 0.5 + 0.5, row[3]))
			st.add_vertex((row[0] as Vector3) + (row[1] as Vector3) * side + (row[2] as Vector3) * (0.12 if side == 0.0 else 0.0))
	st.index()
	_store(root, "Brook", st.commit(), "res://scenes/tracks/%s_brook.res" % id)
	# The pool under the waterfall, and stones along the water.
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for k in range(0, n, 2):
		var row: Array = rows[k]
		for side: float in [-1.0, 1.0]:
			if rng.randf() > 0.55 or _brook[k].z > 150.0:
				continue
			var at := (row[0] as Vector3) + (row[1] as Vector3) * side * rng.randf_range(1.05, 1.5)
			var r := rng.randf_range(0.35, 1.0)
			_boulder(at + Vector3(0, r * 0.1 - 0.2, 0), Vector3(r, r * 0.75, r * 0.9), C_CRAG, rng)
	_alp.fall_top = _cfg["fall"][0]
	_alp.fall_foot = _cfg["fall"][1]

# --- The lift ------------------------------------------------------------------------------

func _lift(track: Track, cfg: Dictionary) -> void:
	var i0 := _slice(cfg["from"])
	var i1 := _slice(cfg["to"])
	var way := PackedVector3Array()
	for i in range(i0, i1 + 1):
		way.append(_pos[i])
	# Evenly spaced along the rope, climbing gets as many metres a second as the flat bits.
	var lengths := PackedFloat32Array([0.0])
	for k in range(1, way.size()):
		lengths.append(lengths[-1] + way[k].distance_to(way[k - 1]))
	var total := lengths[-1]
	var n := int(total / 1.0)
	var rail := PackedVector3Array()
	var ups := PackedVector3Array()
	var at := 0
	for k in n + 1:
		var d := total * k / n
		while at < way.size() - 2 and lengths[at + 1] < d:
			at += 1
		rail.append(way[at].lerp(way[at + 1], clampf((d - lengths[at]) / maxf(lengths[at + 1] - lengths[at], 0.001), 0.0, 1.0)))
		ups.append(Vector3.UP)
	track.tubes = [{"from": cfg["from"], "to": cfg["to"], "side": 1.0, "grab": -99.0, "seconds": cfg["seconds"],
		"points": rail, "ups": ups, "top": 0.55, "view": cfg["view"], "lift": true}]
	print("lift: %.0f m, %.0f m/s" % [total, total / float(cfg["seconds"])])
	_alp.rail = rail
	# Pylons where the rope is well above the ground and not over a road.
	var next := 46.0
	for k in range(20, rail.size() - 24):
		if k < next:
			continue
		var p := rail[k]
		var flat := Vector2(p.x, p.z)
		if _road_at(flat) < _edge + 3.0 or p.y - _h(flat) < 4.0:
			continue
		# Its two feet need room beside the road as well.
		var dir := rail[k + 2] - rail[k - 2]
		var right := Vector2(dir.x, dir.z).normalized().orthogonal() * 7.0
		if minf(_road_at(flat + right), _road_at(flat - right)) < _edge + 1.8:
			continue
		_pylon(p, dir, _h(flat))
		_alp.pylons.append(p)
		next = k + 62.0
	_station(_slice(float(cfg["from"]) + 3.0), "Talstation")
	_station(_slice(float(cfg["to"]) + 1.0), "Gipfel")

const ROPE_Y := 5.6          ## the rope hangs this far above the kart's wheels
const ROPE_OFF := 3.4        ## ropes to the left and right of the ride's line

func _pylon(p: Vector3, dir: Vector3, ground: float) -> void:
	var fwd := Vector3(dir.x, 0, dir.z).normalized()
	var right := fwd.cross(Vector3.UP)
	var top := p + Vector3(0, ROPE_Y + 1.0, 0)
	# Beside the way of the cabins: one leg on each side, a beam across.
	for side: float in [-1.0, 1.0]:
		var foot := p + right * side * 7.0
		foot.y = _h(Vector2(foot.x, foot.z)) - 0.6
		_pole(foot, top + right * side * 5.4, 0.42, C_BLUE_P)
		_parts.box(Vector3(foot.x, foot.y + 0.7, foot.z), Vector3(2.0, 1.4, 2.0), C_STONE)
		_pole(foot.lerp(top + right * side * 5.4, 0.55), top + right * side * 1.0, 0.16, C_IRON)
		for w: float in [-0.7, 0.0, 0.7]:
			_parts.cylinder(top + right * side * ROPE_OFF + fwd * w - Vector3(0, 0.55, 0), 0.34, 0.34, 0.24, C_SUN, _along(right), 14)
	_pole(top + right * -5.9, top + right * 5.9, 0.34, C_RED)
	assert(ground < p.y)

## A station: a deck roof on timber posts over the road, the big wheel under it, a gable sign.
func _station(i: int, title: String) -> void:
	var p := _pos[i] + Vector3(0, -0.15, 0)
	var fwd := _forward(i)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	var turn := Basis(right, Vector3.UP, -fwd)
	var place := func(x: float, y: float, z: float) -> Vector3: return p + right * x + Vector3.UP * y + fwd * z
	for side: float in [-1.0, 1.0]:
		for z: float in [-6.0, 0.0, 6.0]:
			_pole(place.call(side * 6.0, -1.5, z), place.call(side * 6.0, 7.2, z), 0.32, C_TIMBER)
			_pole(place.call(side * 6.0, 5.2, z), place.call(side * 4.2, 7.2, z), 0.2, C_TIMBER)
			_parts.box(place.call(side * 6.0, -0.3, z), Vector3(1.4, 2.6, 1.4), C_STONE, turn)
		_parts.box(place.call(side * 6.0, 7.3, 0), Vector3(0.5, 0.5, 14.6), Surf.of(Color("7a4a26"), Surf.WOOD_Z), turn)
		# Two sloped roof halves, snow on top at the summit.
		var lean := turn * Basis(Vector3.BACK, side * -0.42)
		_parts.box(place.call(side * 3.7, 9.0, 0), Vector3(8.6, 0.35, 16.4), C_ROOF, lean)
		if title == "Gipfel":
			_parts.box(place.call(side * 3.65, 9.3, 0), Vector3(8.4, 0.5, 16.2), C_SNOW, lean)
		# Flower boxes and lamps on the posts.
		for z: float in [-3.0, 3.0]:
			_parts.box(place.call(side * 6.0, 1.7, z), Vector3(0.6, 0.45, 2.6), C_PLANK, turn)
			for f in 5:
				_parts.ball(place.call(side * 6.0, 2.05, z + (f - 2) * 0.5), Vector3.ONE * 0.24, C_RED if f % 2 == 0 else Color("ff8ac0"))
		_parts.ball(place.call(side * 5.2, 6.0, 0), Vector3.ONE * 0.3, C_LAMP)
	# The sign on the gable: a gondola on a rope.
	for face: float in [-8.0, 8.0]:
		var n := signf(face)
		_parts.box(place.call(0, 9.1, face * 1.0), Vector3(6.4, 2.5, 0.3), C_BLUE_P, turn)
		_parts.box(place.call(0, 9.1, face + n * 0.12), Vector3(5.9, 2.0, 0.2), C_WHITE_P, turn)
		_pole(place.call(-2.6, 9.6, face + n * 0.3), place.call(2.6, 9.95, face + n * 0.3), 0.06, C_CABLE)
		_parts.box(place.call(0, 8.9, face + n * 0.3), Vector3(1.5, 1.0, 0.2), C_RED, turn)
		_parts.box(place.call(0, 9.02, face + n * 0.38), Vector3(1.1, 0.42, 0.16), Color("bfe6ff"), turn)
	_alp.wheels.append(Transform3D(turn, place.call(0, 6.6, 0)))

# --- Ice cave ------------------------------------------------------------------------------

## A glacier the road runs into: a shell of ice round the road, open at both ends, with snow on its
## back. Two meshes: inside (ice) and outside (snow and ice).
func _ice_cave(root: Node3D, id: String) -> void:
	var i0 := _slice(_cfg["cave"][0])
	var i1 := _slice(_cfg["cave"][1])
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.16
	const ARC := 26
	var inner := SurfaceTool.new()
	var outer := SurfaceTool.new()
	inner.begin(Mesh.PRIMITIVE_TRIANGLES)
	outer.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(i: int, a: float, out: bool) -> Vector3:
		var u := clampf(float(i - i0) / (i1 - i0), 0.0, 1.0)
		var mouth := pow(absf(u * 2.0 - 1.0), 6.0)       # wider and higher at the two mouths
		var wide := 6.1 + 1.6 * mouth
		var high := 7.0 + 2.2 * mouth
		if out:
			wide += 4.5 + 1.5 * (1.0 - mouth)
			high += 2.6 + 2.2 * sin(u * PI)
		var c := cos(a)
		var s := sin(a)
		var base := _pos[posmod(i, _count)]
		var p := base + _right[posmod(i, _count)] * c * wide + Vector3.UP * (s * high - 0.9)
		var r := noise.get_noise_3d(p.x, p.y, p.z)
		var push := r * (1.3 if out else 0.75) * smoothstep(0.0, 0.25, s)
		return p + (_right[posmod(i, _count)] * c + Vector3.UP * s) * push
	var step := 2
	for shell: Array in [[inner, false], [outer, true]]:
		var st: SurfaceTool = shell[0]
		var out: bool = shell[1]
		var row := 0
		for i in range(i0, i1 + 1, step):
			for k in ARC + 1:
				var a := PI * (-0.05 + 1.1 * k / ARC)
				var p: Vector3 = ring.call(i, a, out)
				var e: Vector3 = (ring.call(i, a + 0.05, out) as Vector3) - (ring.call(i, a - 0.05, out) as Vector3)
				var f: Vector3 = (ring.call(i + 1, a, out) as Vector3) - (ring.call(i - 1, a, out) as Vector3)
				var nrm := e.cross(f).normalized()
				var mid := _pos[posmod(i, _count)] + Vector3(0, 2.0, 0)
				if nrm.dot(p - mid) * (1.0 if out else -1.0) < 0.0:
					nrm = -nrm
				st.set_normal(nrm)
				st.set_uv(Vector2(float(k) / ARC, (i - i0) * _step))
				st.add_vertex(p)
			if row > 0:
				for k in ARC:
					var a0 := (row - 1) * (ARC + 1) + k
					var b0 := row * (ARC + 1) + k
					for id_: int in ([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1] if out else [a0, a0 + 1, b0, a0 + 1, b0 + 1, b0]):
						st.add_index(id_)
			row += 1
	# The two faces of the glacier round the mouths.
	var count := 0
	var lip := SurfaceTool.new()
	lip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for end: Array in [[i0, -1.0], [i0 + (i1 - i0) / step * step, 1.0]]:
		var n := _forward(end[0]) * float(end[1])
		for k in ARC:
			var a := PI * (-0.05 + 1.1 * k / ARC)
			var b := PI * (-0.05 + 1.1 * (k + 1) / ARC)
			var v := [ring.call(end[0], a, false), ring.call(end[0], a, true), ring.call(end[0], b, true), ring.call(end[0], b, false)]
			for id_: int in ([0, 1, 2, 0, 2, 3] if float(end[1]) < 0.0 else [0, 2, 1, 0, 3, 2]):
				lip.set_normal(n)
				lip.set_uv(Vector2(float(k) / ARC, 0.0))
				lip.add_vertex(v[id_])
				count += 1
	var ice := inner.commit()
	ice = lip.commit(ice)
	_store(root, "IceCave", ice, "res://scenes/tracks/%s_ice.res" % id)
	_store(root, "Glacier", outer.commit(), "res://scenes/tracks/%s_glacier.res" % id)
	# Snow on the rims of the mouths, and drifts at their feet.
	for end: Array in [[i0, -1.0], [i0 + (i1 - i0) / step * step, 1.0]]:
		var n := _forward(end[0]) * float(end[1])
		for k in 25:
			var a := PI * (-0.02 + 1.04 * k / 24.0)
			var at: Vector3 = ring.call(end[0], a, true)
			var fat := 1.0 + 0.55 * sin(a) + 0.35 * sin(k * 2.3)
			_parts.ball(at - n * 0.7 - (Vector3.UP * sin(a)) * 0.25, Vector3(1.45, 0.95, 1.5) * fat, C_SNOW)
		for side: float in [-1.0, 1.0]:
			for k in 5:
				var foot := _at(end[0], side * (7.4 + k * 1.5), 0.0) + n * (0.7 - 0.25 * k)
				foot.y = _h(_flat2(foot)) + 0.1
				_parts.ball(foot, Vector3(1.7, 1.25 + 0.4 * sin(k * 1.9), 1.5), C_SNOW)
	# Icicles, crystals and lights: AlpineLife draws them in glassy ice.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in range(i0 + 2, i1 - 2):
		if rng.randf() < 0.6:
			var a := PI * rng.randf_range(0.25, 0.75)
			var tip: Vector3 = ring.call(i, a, false)
			_alp.icicles.append(Vector4(tip.x, tip.y + 0.25, tip.z, rng.randf_range(0.7, 2.0)))
		if i % 6 == 0:
			for side: float in [-1.0, 1.0]:
				var foot := _at(i, side * rng.randf_range(4.7, 5.6), 0.0)
				_alp.crystals.append(Vector4(foot.x, foot.y - 0.3, foot.z, rng.randf_range(0.8, 1.9)))
	for k in 4:
		var i := i0 + int((i1 - i0) * (k + 0.5) / 4.0)
		_alp.cave_lights.append(_pos[i] + Vector3(0, 4.2, 0))
	# A dinosaur frozen in a block of ice, beside the way out.
	var i := i1 + 16
	var side := 1.0 if _h(_flat2(_at(i, 11.0, 0.0))) > _h(_flat2(_at(i, -11.0, 0.0))) else -1.0
	var spot := _at(i, side * 9.6, 0.0)
	spot.y = _h(_flat2(spot)) - 0.3
	_alp.frozen = Transform3D(Basis(Vector3.UP, atan2(_pos[i].x - spot.x, _pos[i].z - spot.z)), spot)

static func _flat2(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# --- Viaduct and bridges -------------------------------------------------------------------

## Stone piers with arches under the upper turn of the spiral, wherever the lower one leaves room.
func _viaduct() -> void:
	var s0: float = _cfg["viaduct"][0]
	var s1: float = _cfg["viaduct"][1]
	var piers: Array[int] = []
	var i := _slice(s0) + 2
	while i < _slice(s1) - 1:
		var clear := true
		for side: float in [-3.4, 0.0, 3.4]:
			var foot := _at(i, side, 0.0)
			for j in range(0, _count, 3):
				if _pos[j].y < _pos[i].y - 4.0 and Vector2(_pos[j].x - foot.x, _pos[j].z - foot.z).length() < _edge + 1.5 and not _is_lift(j):
					clear = false
		if clear or not _pier_beside(i):
			if clear:
				_pier(i, 0.0, 6.4)
			piers.append(i)
		i += 14
	print("viaduct: %d piers" % piers.size())

## Over the lower road: two slim piers left and right of it with a cross beam.
func _pier_beside(i: int) -> bool:
	var done := false
	for side: float in [-1.0, 1.0]:
		for far: float in [5.4, 7.0, 9.0]:
			var foot := _at(i, side * far, 0.0)
			var ok := true
			for j in range(0, _count, 2):
				if _pos[j].y < _pos[i].y - 4.0 and Vector2(_pos[j].x - foot.x, _pos[j].z - foot.z).length() < _edge + 1.6 and not _is_lift(j):
					ok = false
			if ok:
				var ground := _h(_flat2(foot)) - 1.0
				var turn := _along(_forward(i))
				var top := _pos[i].y - 1.6
				_parts.box(Vector3(foot.x, (ground + top) * 0.5, foot.z), Vector3(1.9, top - ground, 1.9), C_STONE, Basis.looking_at(_flat_dir(i)))
				var mid := _at(i, 0.0, 0.0)
				var beam := Vector3(mid.x - foot.x, 0, mid.z - foot.z)
				_parts.box(Vector3(foot.x, top - 0.2, foot.z) + beam * 0.5, Vector3(1.7, 1.5, beam.length() + 1.9), C_STONE_DARK, Basis.looking_at(beam.normalized()))
				done = turn != Basis.IDENTITY or done
				break
	return done

func _flat_dir(i: int) -> Vector3:
	var f := _forward(i)
	return Vector3(f.x, 0, f.z).normalized()

func _pier(i: int, off: float, wide: float) -> void:
	var p := _at(i, off, 0.0)
	var ground := _h(_flat2(p)) - 1.2
	var top := p.y - 0.5
	var turn := Basis.looking_at(_flat_dir(i))
	_parts.box(Vector3(p.x, (ground + top) * 0.5, p.z), Vector3(wide, top - ground, 2.2), C_STONE, turn)
	_parts.box(Vector3(p.x, top - 0.7, p.z), Vector3(wide + 1.0, 0.7, 3.0), C_STONE_DARK, turn)
	_parts.box(Vector3(p.x, ground + 1.6, p.z), Vector3(wide + 0.8, 1.8, 3.0), C_STONE_DARK, turn)

## Plank bridges: trestles of round timber down to the ground, and lanterns on the rails.
func _bridges() -> void:
	for span: Array in _cfg["bridges"]:
		var i0 := _slice(span[0])
		var i1 := _slice(span[1])
		var k := 0
		for i in range(i0 + 3, i1 - 2, 6):
			var by := _by_brook(_flat2(_pos[i])).x
			k += 1
			for side: float in [-1.0, 1.0]:
				var top := _at(i, side * 3.7, -0.5)
				var foot := _at(i, side * 5.4, 0.0)
				foot.y = _h(_flat2(foot)) - 0.6
				if by > 2.4 and top.y - foot.y > 0.8:
					_pole(foot, top, 0.3, C_TIMBER)
					_pole(foot + (top - foot) * 0.15, _at(i, -side * 3.0, -0.6), 0.16, C_TIMBER)
				if k % 2 == 0:
					var post := _at(i, side * 4.35, 0.0)
					_pole(post, post + Vector3(0, 2.6, 0), 0.13, C_TIMBER)
					_parts.ball(post + Vector3(0, 2.8, 0), Vector3(0.3, 0.36, 0.3), C_LAMP)
					_parts.cylinder(post + Vector3(0, 3.2, 0), 0.05, 0.42, 0.3, C_ROOF)
			_pole(_at(i, -4.4, -0.65), _at(i, 4.4, -0.65), 0.24, C_TIMBER_X)

# --- Summit and piste ----------------------------------------------------------------------

func _on(p: Vector2, sink := 0.0) -> Vector3:
	return Vector3(p.x, _h(p) - sink, p.y)

func _summit() -> void:
	# The summit cross and flags on the needle and by the start; prayer flags across the start straight.
	var needle: Vector3 = _cfg["needle"]
	var top := _on(Vector2(needle.x, needle.z), 0.4)
	_pole(top, top + Vector3(0, 5.6, 0), 0.24, C_TIMBER)
	_pole(top + Vector3(-1.7, 3.9, 0), top + Vector3(1.7, 3.9, 0), 0.2, C_TIMBER)
	_alp.goat = Transform3D(Basis(Vector3.UP, 0.6), top + Vector3(2.0, -0.6, 1.4))
	var colors := [C_BLUE_P, C_WHITE_P, C_RED, Color("2fb84a"), C_SUN]
	for s: float in [30.0, 58.0]:
		var i := _slice(s)
		var a := _at(i, -5.6, 0.0)
		var b := _at(i + 4, 5.6, 0.0)
		a.y = _h(_flat2(a)) - 0.5
		b.y = _h(_flat2(b)) - 0.5
		var ta := a + Vector3(0, 9.2, 0)
		var tb := b + Vector3(0, 9.2, 0)
		_pole(a, ta, 0.2, C_TIMBER)
		_pole(b, tb, 0.2, C_TIMBER)
		_sag(ta, tb, 0.05, 1.3, C_CABLE, 10)
		var dir := (tb - ta).normalized()
		for f in 11:
			var u := (f + 1) / 12.0
			var at := ta.lerp(tb, u) - Vector3(0, 1.3 * 4.0 * u * (1.0 - u), 0)
			var n := dir.cross(Vector3.UP).normalized()
			_quad_into(_parts, at - dir * 0.4, at + dir * 0.4, at + dir * 0.4 - Vector3(0, 0.95, 0), at - dir * 0.4 - Vector3(0, 0.95, 0), n, colors[f % 5])
			_quad_into(_parts, at + dir * 0.4, at - dir * 0.4, at - dir * 0.4 - Vector3(0, 0.95, 0), at + dir * 0.4 - Vector3(0, 0.95, 0), -n, colors[f % 5])

## A snowman: three balls, coal, a carrot, a hat in `color` and a scarf.
func _snowman(p: Vector3, yaw: float, k: float, color: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_parts.ball(p + Vector3(0, 0.8, 0) * k, Vector3(1.05, 0.95, 1.05) * k, C_SNOW)
	_parts.ball(p + Vector3(0, 2.05, 0) * k, Vector3(0.78, 0.74, 0.78) * k, C_SNOW)
	_parts.ball(p + Vector3(0, 3.05, 0) * k, Vector3(0.56, 0.54, 0.56) * k, C_SNOW)
	_parts.cylinder(p + Vector3(0, 2.62, 0) * k, 0.56 * k, 0.6 * k, 0.26 * k, color)
	_parts.box(p + turn * Vector3(0.36, 2.2, 0.62) * k, Vector3(0.24, 0.8, 0.12) * k, color, turn)
	_parts.cylinder(p + turn * Vector3(0, 3.02, 0.8) * k, 0.02, 0.1 * k, 0.66 * k, Color("ff7a12"), turn * Basis(Vector3.RIGHT, PI * 0.5), 10)
	for e: float in [-0.2, 0.2]:
		_parts.ball(p + turn * Vector3(e, 3.2, 0.48) * k, Vector3.ONE * 0.085 * k, Color("1c1c22"))
	for b in 3:
		_parts.ball(p + turn * Vector3(0, 1.75 + b * 0.27, 0.74 - 0.03 * b) * k, Vector3.ONE * 0.085 * k, Color("1c1c22"))
	_parts.cylinder(p + Vector3(0, 3.5, 0) * k, 0.72 * k, 0.72 * k, 0.08 * k, color)
	_parts.cylinder(p + Vector3(0, 3.82, 0) * k, 0.4 * k, 0.46 * k, 0.6 * k, color)
	for side: float in [-1.0, 1.0]:
		var hand := p + turn * Vector3(side * 1.5, 2.75, 0.2) * k
		_pole(p + turn * Vector3(side * 0.6, 2.15, 0) * k, hand, 0.06 * k, C_TIMBER)
		_pole(hand, hand + turn * Vector3(side * 0.25, 0.25, 0.1) * k, 0.04 * k, C_TIMBER)

func _piste_things() -> void:
	# Slalom flags on the outside of the snowy bends, snowmen, and slopes for the sledges.
	var last := -99
	for i in range(0, _count, 9):
		var style := _style(i)
		if _is_lift(i) or int(style.get("mat", 0)) != 33 or _pos[i].y > 103.5 and i < 90:
			continue
		var color := C_RED if (i / 9) % 2 == 0 else C_BLUE_P
		for side: float in [-1.0, 1.0]:
			if absf(_curv(i)) > 0.02 and signf(_curv(i)) == side:
				continue
			var foot := _at(i, side * 5.0, 0.0)
			foot.y = _h(_flat2(foot)) - 0.3
			_pole(foot, foot + Vector3(0, 2.5, 0), 0.06, color)
			var f := _flat_dir(i)
			var n := f.cross(Vector3.UP)
			for face: float in [1.0, -1.0]:
				var a := foot + Vector3(0, 2.45, 0)
				var b := a + f * 1.1 * face
				_quad_into(_parts, a, b, b - Vector3(0, 0.7, 0), a - Vector3(0, 0.7, 0), n * face, color)
				_quad_into(_parts, b, a, a - Vector3(0, 0.7, 0), b - Vector3(0, 0.7, 0), -n * face, color)
		last = i
	var hats := [C_RED, C_BLUE_P, Color("2fb84a"), Color("8e44d8"), C_SUN]
	var k := 0
	for spot: Array in _cfg["snowmen"]:
		var i := _slice(spot[0])
		var at := _at(i, spot[1], 0.0)
		at.y = _h(_flat2(at)) - 0.15
		_snowman(at, atan2(_pos[i].x - at.x, _pos[i].z - at.z) + 0.3, spot[2], hats[k % 5])
		k += 1
	for slope: Array in _cfg["sledges"]:
		var way := PackedVector3Array()
		var a: Vector2 = slope[0]
		var b: Vector2 = slope[1]
		for q in 25:
			var p := a.lerp(b, q / 24.0) + Vector2(sin(q * 0.45) * 1.6, 0)
			way.append(_on(p))
		_alp.sledge_ways.append(way)

func _curv(i: int) -> float:
	return (_b.get("_curv") as PackedFloat32Array)[posmod(i, _count)]

# --- Meadow, huts, village -----------------------------------------------------------------

## A chalet: stone foot, plaster, timber upper floor with a balcony, wide roof with stones on it.
func _chalet(p: Vector2, yaw: float, size: Vector3, shutters: Color, snow := false) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var ground := INF
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		var q := turn * Vector3(c.x * size.x * 0.5, 0, c.y * size.z * 0.5)
		ground = minf(ground, _h(p + Vector2(q.x, q.z)))
	var top_ground := _h(p)
	var base := Vector3(p.x, maxf(top_ground, ground + 0.4), p.y)
	var put := func(x: float, y: float, z: float) -> Vector3: return base + turn * Vector3(x, y, z)
	var w := size.x
	var h := size.y
	var d := size.z
	_parts.box(put.call(0, (ground - base.y - 1.0) * 0.5 + 0.35, 0), Vector3(w + 0.5, base.y - ground + 2.0, d + 0.5), C_STONE, turn)
	_parts.box(put.call(0, h * 0.27 + 0.5, 0), Vector3(w, h * 0.55, d), C_WALL, turn)
	_parts.box(put.call(0, h * 0.72 + 0.5, 0), Vector3(w + 0.3, h * 0.38, d + 0.3), C_PLANK, turn)
	# Gables: steps of shrinking planks up to the ridge.
	var rise := w * 0.27
	for g in 6:
		var u := (g + 0.5) / 6.0
		_parts.box(put.call(0, h * 0.91 + 0.5 + rise * u, 0), Vector3((w + 0.3) * (1.0 - u), rise / 6.0 + 0.04, d + 0.3), C_PLANK, turn)
	var slope := atan2(rise, w * 0.5)
	var half := w * 0.5 / cos(slope) + 1.5
	for side: float in [-1.0, 1.0]:
		var lean := turn * Basis(Vector3.BACK, -side * slope)
		var mid := put.call(side * (w * 0.25 + 0.55), h * 0.91 + 0.62 + rise * 0.5 - 0.55 * tan(slope), 0) as Vector3
		_parts.box(mid, Vector3(half, 0.3, d + 3.0), C_SNOW if snow else C_ROOF_GREY, lean)
		if snow:
			_parts.box(mid + Vector3(0, 0.3, 0), Vector3(half - 0.2, 0.4, d + 2.8), C_SNOW, lean)
		else:
			for r in 3:
				_parts.ball(mid + lean * Vector3(half * 0.32 * side, 0.25, (r - 1) * d * 0.4), Vector3(0.4, 0.25, 0.32), C_CRAG)
		# Edge board.
		_parts.box(mid + lean * Vector3(0, -0.05, d * 0.5 + 1.5), Vector3(half, 0.42, 0.16), C_TIMBER_X, lean)
	# Front: door, windows with shutters, balcony with geraniums.
	var front := d * 0.5
	_parts.box(put.call(-w * 0.24, 1.5, front + 0.05), Vector3(1.5, 2.6, 0.2), C_TIMBER, turn)
	_parts.ball(put.call(-w * 0.24 + 0.45, 1.5, front + 0.2), Vector3.ONE * 0.1, C_SUN)
	for spot: Vector2 in [Vector2(w * 0.12, 1.9), Vector2(w * 0.34, 1.9), Vector2(-w * 0.28, h * 0.74 + 0.5), Vector2(0, h * 0.74 + 0.5), Vector2(w * 0.28, h * 0.74 + 0.5)]:
		_parts.box(put.call(spot.x, spot.y, front + 0.17), Vector3(1.16, 1.3, 0.1), C_WHITE_P, turn)
		_parts.box(put.call(spot.x, spot.y, front + 0.2), Vector3(0.94, 1.08, 0.12), Surf.of(Color("ffdf9a"), Surf.GLOW) if snow else Color("8fc7ea"), turn)
		_parts.box(put.call(spot.x, spot.y, front + 0.25), Vector3(0.08, 1.08, 0.1), C_WHITE_P, turn)
		for side: float in [-1.0, 1.0]:
			_parts.box(put.call(spot.x + side * 0.86, spot.y, front + 0.2), Vector3(0.5, 1.3, 0.1), Surf.of(shutters, Surf.PAINTED), turn)
	_parts.box(put.call(0, h * 0.52 + 0.5, front + 0.75), Vector3(w + 0.2, 0.2, 1.5), C_PLANK_LIGHT, turn)
	_parts.box(put.call(0, h * 0.52 + 1.45, front + 1.42), Vector3(w + 0.2, 0.16, 0.16), C_TIMBER_X, turn)
	for b in int(w / 0.8):
		_parts.box(put.call(-w * 0.5 + 0.4 + b * 0.8, h * 0.52 + 1.0, front + 1.42), Vector3(0.34, 0.85, 0.08), C_PLANK, turn)
	for b in int(w / 0.55):
		_parts.ball(put.call(-w * 0.5 + 0.3 + b * 0.55, h * 0.52 + 1.62, front + 1.5), Vector3(0.3, 0.26, 0.28), [C_RED, Color("ff5a8a"), C_GREENERY][b % 3])
	# Chimney.
	var stack: Vector3 = put.call(w * 0.24, h * 0.91 + rise + 0.9, -d * 0.2)
	_parts.box(stack, Vector3(0.9, 2.2, 0.9), C_STONE, turn)
	_parts.box(stack + Vector3(0, 1.2, 0), Vector3(1.2, 0.2, 1.2), C_STONE_DARK, turn)
	_alp.chimneys.append(stack + Vector3(0, 1.4, 0))

## A round-pole fence along the outside of the road.
func _fence(s0: float, s1: float, off: float) -> void:
	var before := Vector3.INF
	for i in range(_slice(s0), _slice(s1), 4):
		var p := _at(i, off, 0.0)
		p.y = _h(_flat2(p))
		_pole(p - Vector3(0, 0.4, 0), p + Vector3(0, 1.35, 0), 0.13, C_TIMBER)
		if before != Vector3.INF:
			for y: float in [0.6, 1.1]:
				_pole(before + Vector3(0, y, 0), p + Vector3(0, y + 0.06, 0), 0.08, C_PLANK)
		before = p

func _alm() -> void:
	for hut: Array in _cfg["huts"]:
		_chalet(hut[0], hut[1], hut[2], hut[3], hut.size() > 4 and hut[4])
	for f: Array in _cfg["fences"]:
		_fence(f[0], f[1], f[2])
	# The cows' trough: a hollow log with a wooden spout, and milk churns by the hut.
	var trough: Vector2 = _cfg["trough"]
	var t := _on(trough)
	_parts.cylinder(t + Vector3(0, 0.55, 0), 0.62, 0.62, 4.2, C_TIMBER_X, Basis(Vector3.BACK, PI * 0.5), 14)
	_parts.box(t + Vector3(0, 0.95, 0), Vector3(3.7, 0.3, 0.86), Surf.of(Color("5fc4ee"), Surf.CERAMIC))
	_pole(t + Vector3(2.5, -0.3, 0), t + Vector3(2.5, 2.1, 0), 0.22, C_TIMBER)
	_pole(t + Vector3(2.5, 1.75, 0), t + Vector3(1.4, 1.55, 0), 0.12, C_TIMBER)
	_alp.spout = t + Vector3(1.35, 1.5, 0)
	for at: Vector2 in _cfg["churns"]:
		var c := _on(at)
		_parts.cylinder(c + Vector3(0, 0.5, 0), 0.36, 0.42, 1.0, C_IRON)
		_parts.cylinder(c + Vector3(0, 1.12, 0), 0.24, 0.34, 0.26, C_IRON)
		_parts.cylinder(c + Vector3(0, 1.3, 0), 0.3, 0.3, 0.12, C_IRON)
	for a: Array in _cfg["animals"]:
		var p: Vector2 = a[1]
		_alp.names.append(a[0])
		_alp.places.append(Transform3D(Basis(Vector3.UP, a[2]).scaled(Vector3.ONE * float(a[3])), _on(p)))

func _village() -> void:
	# A small church with an onion tower by the lake, bunting over the finish.
	var c: Vector2 = _cfg["church"]
	var g := _on(c, 0.5)
	_parts.box(g + Vector3(0, 3.6, 4.6), Vector3(7.0, 7.2, 10.0), C_WALL)
	for side: float in [-1.0, 1.0]:
		_parts.box(g + Vector3(side * 2.1, 8.7, 4.6), Vector3(5.6, 0.35, 11.2), C_ROOF, Basis(Vector3.BACK, -side * 0.72))
		for z: float in [2.0, 4.8, 7.6]:
			_parts.box(g + Vector3(side * 3.52, 4.0, z), Vector3(0.12, 2.2, 0.9), Color("5a7fd0"))
			_parts.ball(g + Vector3(side * 3.52, 5.1, z), Vector3(0.07, 0.45, 0.45), Color("ffc81e"))
	for s in 5:
		_parts.box(g + Vector3(0, 7.4 + s * 0.52, 4.6), Vector3(6.6 - s * 1.3, 0.56, 9.9), C_WALL)
	_parts.box(g + Vector3(0, 7.5, -2.0), Vector3(4.2, 15.0, 4.2), C_WALL)
	for y: float in [5.2, 10.4]:
		_parts.box(g + Vector3(0, y, -2.0), Vector3(4.5, 0.3, 4.5), C_STONE)
	for side: float in [-1.0, 1.0]:
		for face in 2:
			var at := Vector3(side * 2.12, 12.6, -2.0) if face == 0 else Vector3(0, 12.6, -2.0 + side * 2.12)
			_parts.ball(g + at, Vector3(0.1, 1.05, 1.05) if face == 0 else Vector3(1.05, 1.05, 0.1), C_WHITE_P)
			_parts.box(g + at * Vector3(1.03, 1, 1) + Vector3(0, 0.35, 0), Vector3(0.12, 0.75, 0.12), Color("1c1c22"))
	var onion := PackedVector2Array([Vector2(2.5, 0), Vector2(2.7, 0.5), Vector2(2.0, 1.0), Vector2(2.2, 1.8), Vector2(2.3, 2.6), Vector2(1.7, 3.6), Vector2(0.7, 4.5), Vector2(0.3, 5.4), Vector2(0.0, 6.4)])
	_parts.turned(g + Vector3(0, 15.0, -2.0), onion, [Surf.of(Color("3f9d8a"), Surf.METAL)], 24)
	_parts.ball(g + Vector3(0, 21.6, -2.0), Vector3.ONE * 0.4, C_SUN)
	_pole(g + Vector3(0, 21.6, -2.0), g + Vector3(0, 23.4, -2.0), 0.09, C_SUN)
	_pole(g + Vector3(-0.6, 22.8, -2.0), g + Vector3(0.6, 22.8, -2.0), 0.09, C_SUN)
	_alp.bell = g + Vector3(0, 13.0, -2.0)
	# Bunting between poles along the last straight.
	for s: Array in _cfg["bunting"]:
		var i := _slice(s[0])
		var a := _at(i, -5.4, 0.0)
		var b := _at(i, 5.4, 0.0)
		a.y = maxf(_h(_flat2(a)), LAKE_Y - 0.4)
		b.y = maxf(_h(_flat2(b)), LAKE_Y - 0.4)
		_pole(a - Vector3(0, 0.5, 0), a + Vector3(0, 7.2, 0), 0.16, C_WHITE_P)
		_pole(b - Vector3(0, 0.5, 0), b + Vector3(0, 7.2, 0), 0.16, C_WHITE_P)
		_parts.ball(a + Vector3(0, 7.4, 0), Vector3.ONE * 0.3, C_RED)
		_parts.ball(b + Vector3(0, 7.4, 0), Vector3.ONE * 0.3, C_RED)
		_sag(a + Vector3(0, 7.1, 0), b + Vector3(0, 7.1, 0), 0.04, 1.0, C_CABLE, 8)
		var dir := _flat_dir(i)
		for f in 9:
			var u := (f + 0.8) / 9.6
			var at := (a + Vector3(0, 7.05, 0)).lerp(b + Vector3(0, 7.05, 0), u) - Vector3(0, 4.0 * u * (1.0 - u), 0)
			_pennant(at, (b - a).normalized() * 0.42, at - Vector3(0, 0.95, 0), dir, [C_RED, C_WHITE_P, C_BLUE_P, C_SUN, Color("2fb84a")][f % 5])
	# A landing stage with a rowing boat.
	var pier: Array = _cfg["pier"]
	var from: Vector2 = pier[0]
	var to: Vector2 = pier[1]
	var way := Vector3(to.x - from.x, 0, to.y - from.y)
	var n := int(way.length() / 0.75)
	for k in n:
		var at := Vector3(from.x, 0.42, from.y) + way * (k + 0.5) / n
		_parts.box(at, Vector3(2.4, 0.14, 0.64), C_PLANK_LIGHT, Basis.looking_at(way.normalized()))
		if k % 4 == 0:
			for side: float in [-1.0, 1.0]:
				var leg := at + way.normalized().cross(Vector3.UP) * side * 1.1
				_pole(leg - Vector3(0, 2.6, 0), leg + Vector3(0, 0.7, 0), 0.14, C_TIMBER)
	_alp.boat = Vector3(to.x + 3.0, LAKE_Y, to.y - 2.0)

# --- Rocks and trees -----------------------------------------------------------------------

func _taken(p: Vector2, r: float) -> bool:
	for hut: Array in _cfg["huts"]:
		if p.distance_to(hut[0]) < 9.0 + r:
			return true
	for a: Array in _cfg["animals"]:
		if p.distance_to(a[1]) < 3.0 + r:
			return true
	for slope: Array in _cfg["sledges"]:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, slope[0], slope[1])) < 4.0 + r:
			return true
	if p.distance_to(_cfg["church"]) < 11.0 + r or p.distance_to(_cfg["trough"]) < 5.0 + r:
		return true
	for at in _alp.pylons:
		if p.distance_to(_flat2(at)) < 10.0 + r:
			return true
	return p.distance_to(_flat2(_alp.frozen.origin)) < 7.0 + r

func _rocks_and_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var rocks := 0
	for attempt in 6000:
		if rocks >= 170:
			break
		var p := _lo + Vector2(rng.randf() * _nx, rng.randf() * _nz)
		var road := _road_at(p)
		var r := rng.randf_range(0.5, 1.5) * (1.0 + smoothstep(8.0, 26.0, road))
		if road < _edge + 1.4 + r or road > 36.0 or _wet(p) > -2.0 or _taken(p, r) or _under_lift(p, 4.0, 12.0):
			continue
		if rng.randf() > 0.15 + smoothstep(0.5, 1.1, _slope_at(p)) * 0.7:
			continue
		_boulder(_on(p, -r * 0.1), Vector3(r, r * 0.8, r * 0.9), C_CRAG, rng)
		if _snow_at(p, _h(p)) > 0.6:
			_parts.ball(_on(p, -r * 0.62), Vector3(r * 0.92, r * 0.42, r * 0.84), C_SNOW)
		rocks += 1
	# Firs: dense in the forest belt, sparse high up, groves with open meadow below.
	var trunks: Array[Vector3] = []
	var cells := {}
	for attempt in 60000:
		if trunks.size() >= 1500:
			break
		var p := _lo + Vector2(rng.randf() * _nx, rng.randf() * _nz)
		var road := _road_at(p)
		var h := _h(p)
		if h < 0.3 or h > 100.0 or _slope_at(p) > 1.15 or _wet(p) > -4.0:
			continue
		var belt := smoothstep(27.0, 34.0, h) * (1.0 - smoothstep(56.0, 74.0, h))
		var grove := smoothstep(0.06, 0.26, _hills.get_noise_2d(p.x * 1.5 + 400.0, p.y * 1.5))
		var want := clampf(belt * 0.75 + grove * lerpf(0.55, 0.3, smoothstep(50.0, 80.0, h)), 0.02, 1.0)
		if rng.randf() > want:
			continue
		var tall := rng.randf_range(6.5, 12.5) * lerpf(1.0, 0.72, smoothstep(55.0, 90.0, h))
		var room := 1.1 + tall * 0.24
		if road < _edge + room + 0.6 or _taken(p, room) or _under_lift(p, 7.5, tall + 2.0):
			continue
		if road < 40.0 and _by_brook(p).x < 4.0:
			continue
		var key := Vector2i(floori(p.x / 4.0), floori(p.y / 4.0))
		if cells.has(key):
			continue
		cells[key] = true
		trunks.append(Vector3(p.x, p.y, tall))
		var at := Vector4(p.x, h - 0.25, p.y, tall)
		if _snow_at(p, h) > 0.25 or h > 62.0:
			_alp.snowy_trees.append(at)
		else:
			_alp.trees.append(at)
	# Flowers on the meadows, in drifts by colour.
	for attempt in 90000:
		if _alp.flowers.size() >= 5200:
			break
		var p := _lo + Vector2(rng.randf() * _nx, rng.randf() * _nz)
		var road := _road_at(p)
		if road < _edge + 0.8 or road > 34.0:
			continue
		var h := _h(p)
		if h > 40.0 or h < 0.25 or _slope_at(p) > 0.7:
			continue
		if rng.randf() > smoothstep(0.0, 0.3, _hills.get_noise_2d(p.x * 3.1 - 90.0, p.y * 3.1)) + 0.04 or _by_brook(p).x < 3.0:
			continue
		_alp.flowers.append(Vector4(p.x, h, p.y, _hills.get_noise_2d(p.x * 1.3 + 800.0, p.y * 1.3) + rng.randf_range(-0.12, 0.12)))
	print("alpine: %d rocks, %d snowy firs, %d firs, %d flowers" % [rocks, _alp.snowy_trees.size(), _alp.trees.size(), _alp.flowers.size()])

## Would something `tall` at p reach into the way of the cabins?
func _under_lift(p: Vector2, reach: float, tall: float) -> bool:
	var h := _h(p)
	for k in range(0, _alp.rail.size(), 4):
		var q := _alp.rail[k]
		if Vector2(q.x - p.x, q.z - p.y).length() < reach and q.y - 3.0 < h + tall:
			return true
	return false
