class_name OpenMap extends RefCounted
## A coarse floor map of an open world without a racing line: which 2 m cells a kart fits in,
## and "which way to" fields toward a spot (breadth-first, round furniture). The explore mode
## uses them for the kid's gentle pull toward the next lost thing, for the test bot, and to
## put a stuck kart back on free floor.
## The ground may have height (bridges, ramps, a roof to drive on): bodies in the group DRIVE
## are ground; a spot's floor is the highest of them, and two cells only join when the step
## between them is small. Under a body in the group DECK (a spiral ramp) the floors below count
## too: then a spot has more than one cell, one per floor (levels; cell i is on level i / plane,
## level 0 the top one). Bodies in the group NO_DRIVE (a river) block their cells.
## A world without DRIVE bodies (the living room) is flat: height 0, one level, as before.

const NO_WAY := 100000          ## steps() where a field does not reach
const CELL := 2.0
const PROBE_RADIUS := 1.3   ## a cell is free if a ball this big fits at kart height
const PROBE_HEIGHT := 1.5
const TOP := 60.0           ## the ground is searched from this high down
const MAX_STEP := 0.8       ## metres of height between two neighbouring cells that still join
const MAX_LEVELS := 4       ## floors one above the other at one spot (a spiral ramp, a bridge over it)
const LEVEL_GAP := 2.5      ## two floors at one spot are at least this far apart
const SAME_FLOOR := 2.0     ## metres up or down that still count as the kart's own floor (open_spot)
const HEIGHT_WEIGHT := 2.0  ## nearest cell: a metre up or down counts like this many sideways
const DRIVE := &"drive"
const NO_DRIVE := &"no_drive"
const DECK := &"deck"       ## a DRIVE body with room under it: the floor below counts too

var origin := Vector2.ZERO   ## x, z of the corner of cell 0
var nx := 0
var nz := 0
var plane := 0               ## cells per level (nx * nz); cell i is on level i / plane
var levels := 1
var blocked := PackedByteArray()
var height := PackedFloat32Array()   ## ground height per cell
var _joined: Array[PackedInt32Array] = []  ## cell -> its neighbours, remembered (nothing moves after build)
var _known := PackedByteArray()

## Probes every cell against layer 1 (furniture, walls). Call from _physics_process.
func build(space: PhysicsDirectSpaceState3D, lo: Vector2, hi: Vector2) -> void:
	origin = lo
	nx = ceili((hi.x - lo.x) / CELL)
	nz = ceili((hi.y - lo.y) / CELL)
	plane = nx * nz
	# The floors at every spot first (top down), then one level of cells per floor.
	var floors: Array[PackedFloat32Array] = []
	levels = 1
	for i in plane:
		var flat := center(i)
		var found := _grounds(space, Vector3(flat.x, TOP, flat.z))
		floors.append(found)
		levels = maxi(levels, found.size())
	blocked.resize(plane * levels)
	blocked.fill(1)
	height.resize(plane * levels)
	height.fill(-1000.0)
	var shape := SphereShape3D.new()
	shape.radius = PROBE_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	for i in plane:
		var found := floors[i]
		if found.is_empty():
			height[i] = 0.0  # water (blocked)
			continue
		var flat := center(i)
		for level in found.size():
			var j := level * plane + i
			height[j] = found[level]
			query.transform = Transform3D(Basis.IDENTITY, Vector3(flat.x, height[j] + PROBE_HEIGHT, flat.z))
			blocked[j] = 1 if not space.intersect_shape(query, 1).is_empty() else 0

## Straight down from `from`: the floors to drive on, top first. The first DRIVE body (a floor,
## a deck, a roof to drive on), and under a DECK body the next ones too. Empty when a NO_DRIVE
## body (water) comes first; [0.0] when there is no DRIVE body (a flat world).
static func _grounds(space: PhysicsDirectSpaceState3D, from: Vector3) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (TOP + 20.0), 1)
	var exclude: Array[RID] = []
	var water := false
	for k in 16:
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var body := hit["collider"] as Node
		var at := hit["position"] as Vector3
		if body and body.is_in_group(NO_DRIVE):
			water = out.is_empty()
			break
		if body and body.is_in_group(DRIVE):
			if out.is_empty() or out[out.size() - 1] - at.y >= LEVEL_GAP:
				out.append(at.y)
			if not body.is_in_group(DECK) or out.size() >= MAX_LEVELS:
				break
			query.from = at + Vector3.DOWN * 0.05  # on below the deck (its top faces only)
			continue
		exclude.append(hit["rid"])  # a roof, furniture, a wall: look past it
	if out.is_empty() and not water:
		out.append(0.0)
	return out

func is_ready() -> bool:
	return nx > 0

func free_count() -> int:
	var n := 0
	for b in blocked:
		n += 1 - b
	return n

## The cell under `p`: on the floor it is on (the highest one not above it).
func cell_at(p: Vector3) -> int:
	var cx := int(floor((p.x - origin.x) / CELL))
	var cz := int(floor((p.z - origin.y) / CELL))
	if cx < 0 or cz < 0 or cx >= nx or cz >= nz:
		return -1
	var flat := cz * nx + cx
	var lowest := flat
	for level in levels:
		var j := level * plane + flat
		if j >= height.size() or height[j] < -999.0:
			break
		lowest = j
		if height[j] <= p.y + 1.2:
			return j  # floors go top down: the first one not above `p`
	return lowest

## The middle of cell i, on its ground (height 0 until the map is built).
func center(i: int) -> Vector3:
	var flat := i % plane if plane > 0 else i
	@warning_ignore("integer_division")
	var cz := flat / nx
	var cx := flat % nx
	var y := height[i] if i >= 0 and i < height.size() else 0.0
	return Vector3(origin.x + (cx + 0.5) * CELL, y, origin.y + (cz + 0.5) * CELL)

static func _flat_d2(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length_squared()

## Distance for "nearest": sideways, and up or down counting more (another floor is far away).
static func _d2(a: Vector3, b: Vector3) -> float:
	return _flat_d2(a, b) + pow((a.y - b.y) * HEIGHT_WEIGHT, 2.0)

func is_free(i: int) -> bool:
	return i >= 0 and i < blocked.size() and blocked[i] == 0

## Steps (cells) from every cell to `target`; -1 where it cannot be reached.
func field_to(target: Vector3) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(blocked.size())
	dist.fill(-1)
	var start := nearest_free_cell(target, 5)
	if start < 0:
		return dist
	var queue := PackedInt32Array([start])
	dist[start] = 0
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var next := dist[i] + 1
		for j in _neighbours(i):
			if dist[j] < 0:
				dist[j] = next
				queue.append(j)
	return dist

## Free neighbours of a cell (8 ways; diagonals only past two free sides), on any floor that
## joins this one (a small step up or down).
func _neighbours(i: int) -> PackedInt32Array:
	if _known.size() != blocked.size():
		_known.resize(blocked.size())
		_known.fill(0)
		_joined.resize(blocked.size())
	if _known[i] == 0:
		_known[i] = 1
		_joined[i] = _find_neighbours(i)
	return _joined[i]

func _find_neighbours(i: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var flat := i % plane
	@warning_ignore("integer_division")
	var cz := flat / nx
	var cx := flat % nx
	var h := height[i]
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dz == 0:
				continue
			var x: int = cx + dx
			var z: int = cz + dz
			if x < 0 or z < 0 or x >= nx or z >= nz:
				continue
			var j := _joining(z * nx + x, h)
			if j < 0:
				continue  # a wall, or a step up or down (the edge of a bridge, a roof)
			if dx != 0 and dz != 0 and (_joining(cz * nx + x, h) < 0 or _joining(z * nx + cx, h) < 0):
				continue
			out.append(j)
	return out

## The free cell at spot `flat` on a floor within MAX_STEP of height `h` (-1 if none).
func _joining(flat: int, h: float) -> int:
	for level in levels:
		var j := level * plane + flat
		if blocked[j] == 0 and absf(height[j] - h) <= MAX_STEP:
			return j
	return -1

## Steps from `p` along a field (large when unknown).
func steps(field: PackedInt32Array, p: Vector3) -> int:
	var i := nearest_free_cell(p, 2)
	if i < 0 or field.is_empty() or field[i] < 0:
		return NO_WAY
	return field[i]

## Flat direction to drive from `p` to follow a field: a few cells down the hill, so the
## line is smooth. Zero when there is no way.
func direction(field: PackedInt32Array, p: Vector3, look := 3) -> Vector3:
	if field.is_empty():
		return Vector3.ZERO
	var i := cell_at(p)
	if not is_free(i) or field[i] < 0:
		i = nearest_free_cell(p, 3, field)
		if i < 0:
			return Vector3.ZERO
		var to := center(i) - p
		to.y = 0.0
		return to.normalized() if to.length() > 0.1 else Vector3.ZERO
	var here := i
	for _step in look:
		var best := here
		for j in _neighbours(here):
			if field[j] >= 0 and field[j] < field[best]:
				best = j
		if best == here:
			break
		here = best
	var d := center(here) - p
	d.y = 0.0
	return d.normalized() if d.length() > 0.2 else Vector3.ZERO

## The free cell closest to `p` within `radius` cells, on any floor (-1 if none). With a
## field, only cells that can reach its target count.
func nearest_free_cell(p: Vector3, radius: int, field := PackedInt32Array()) -> int:
	var cx := int(floor((p.x - origin.x) / CELL))
	var cz := int(floor((p.z - origin.y) / CELL))
	var best := -1
	var best_d := INF
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var x := cx + dx
			var z := cz + dz
			if x < 0 or z < 0 or x >= nx or z >= nz:
				continue
			for level in levels:
				var i := level * plane + z * nx + x
				if blocked[i] == 1 or (not field.is_empty() and field[i] < 0):
					continue
				var d := _d2(center(i), p)
				if d < best_d:
					best_d = d
					best = i
	return best

## A spot with room all around (for putting a stuck kart back), near `p`. On the kart's own
## floor first (a kart on the spiral ramp is never sent toward the lawn below it), any floor
## only if its own has no such spot nearby.
func open_spot(p: Vector3, reachable := Callable()) -> Vector3:
	var cx := int(floor((p.x - origin.x) / CELL))
	var cz := int(floor((p.z - origin.y) / CELL))
	for same_floor: bool in [true, false]:
		for radius in range(1, 12):
			var found: Array[Array] = []  # [distance², cell]
			for dz in range(-radius, radius + 1):
				for dx in range(-radius, radius + 1):
					if reachable.is_valid() and maxi(absi(dx), absi(dz)) < radius:
						continue  # tried with the smaller squares
					var x := cx + dx
					var z := cz + dz
					if x < 1 or z < 1 or x >= nx - 1 or z >= nz - 1:
						continue
					for level in levels:
						var i := level * plane + z * nx + x
						if blocked[i] == 1 or _neighbours(i).size() < 8:
							continue
						var at := center(i)
						if same_floor and absf(at.y - p.y) > SAME_FLOOR:
							continue
						found.append([_d2(at, p), i])
			found.sort()
			for spot in found:
				var at := center(spot[1])
				if not reachable.is_valid() or reachable.call(at):
					return at
	return Vector3(p.x, p.y, p.z)
