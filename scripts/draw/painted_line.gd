class_name PaintedLine extends RefCounted
## Turns a scribble into the line of a race track: one round line, wide corners, no two bits of road
## too close, a bridge where he crossed his own line, a straight bit for the start.
## Any scribble ends in a track that can be driven: what cannot be saved (a tiny curl, a tangle) is
## left out, loop by loop, until the rest works. In the end that is a plain round line.
## It only computes, so it may run in a thread.

const SPACING := 4.0             ## metres between two points of the line
const RADIUS := 10.5             ## metres: no corner tighter than this
const START_RADIUS := 90.0       ## ... and almost straight where the karts line up
const START_BEFORE := 32.0       ## metres of start straight before the line and after it
const START_AFTER := 14.0
const APART := 13.5              ## metres between the middles of two bits of road
const ALONG := 30.0              ## closer along the line than this, they are the same bit of road
const CROSS_ROOM := 11.0         ## metres on both sides of a crossing where the bits may be close
const SMALL_LOOP := 74.0         ## metres: a shorter loop has no room for the ramps of its bridge
const MAX_BRIDGES := 4
const LENGTH := Vector2(280.0, 700.0)  ## metres of road, at least and at most
## The road is this many times longer than his line on the paper; bigger when it does not work.
const SIZES: Array[float] = [1.55, 1.9, 2.3, 2.8, 3.4]
const BRIDGE_HIGH := 3.0         ## metres
const BRIDGE_FLAT := 14.0        ## metres on both sides of the crossing that stay up there
const SLOPES: Array[float] = [0.075, 0.09, 0.105, 0.12, 0.135]  ## of the ramps: the gentlest that works
const ROUNDS := 260

var points := PackedVector2Array()     ## point 0 is the start line, in driving order
var heights := PackedFloat32Array()
var scale := 1.0                       ## track metres per paper metre
var middle := Vector2.ZERO             ## of the paper line; it becomes (0, 0)
var bridges := 0
var jump_s := -1.0                     ## where a jump fits (metres after the start), or -1
var dropped := 0                       ## loops left out
var tries := 0

## `raw`: the line on the paper in metres, from the flag round to the flag.
static func from(raw: PackedVector2Array) -> PaintedLine:
	var line := PaintedLine.new()
	line._make(raw)
	return line

func length() -> float:
	return _length_of(points)

## Where a spot of the paper lies on the track.
func to_track(p: Vector2) -> Vector2:
	return (p - middle) * scale

## Where the finished line lies on the paper: `count` even points once round, the last one on the first.
func on_paper(count: int) -> PackedVector2Array:
	var closed := points.duplicate()
	closed.append(points[0])
	var curve := Curve2D.new()
	for p in closed:
		curve.add_point(p / scale + middle)
	var long := curve.get_baked_length()
	var out := PackedVector2Array()
	for k in count:
		out.append(curve.sample_baked(long * k / (count - 1.0)))
	return out

func _make(raw: PackedVector2Array) -> void:
	var clean := _even(raw, 0.8)
	if clean.size() < 12 or _length_of(clean) < 30.0 or _spread(clean) < 6.0:
		clean = _even(_ring(raw[0] if not raw.is_empty() else Vector2.ZERO), 0.8)  # hardly a line: a round one
	clean = _average(clean, 2)
	# As it is, then drawn bigger, and only then without its smallest loop.
	while true:
		var last := PackedVector2Array()
		for size in SIZES:
			if size > SIZES[0] and _length_of(clean) * size > LENGTH.y:
				break
			tries += 1
			var grown := _fit(clean, size)
			var crossings := _crossings(grown)
			if not crossings.is_empty() and _smallest_loop(grown, crossings)[1] < SMALL_LOOP * 0.8:
				last = grown
				continue
			points = _relax(grown)
			if _works():
				_find_jump()
				return
			last = points
		var left := _crossings(last)
		if left.is_empty():
			# A plain line that is still too narrow somewhere: rounder and rounder, it always ends.
			clean = _average(last, 3 + tries) if tries < 40 else _ring(Vector2.ZERO)
		else:
			clean = _cut(last, _smallest_loop(last, left)[0])
			dropped += 1
		# Back to paper metres, for another try.
		for i in clean.size():
			clean[i] = clean[i] / scale + middle

## Sizes the paper line so that a lap is neither short nor endless, and puts its middle at (0, 0).
func _fit(line: PackedVector2Array, size: float) -> PackedVector2Array:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in line:
		lo = lo.min(p)
		hi = hi.max(p)
	middle = (lo + hi) * 0.5
	var long := _length_of(line)
	scale = clampf(long * size, LENGTH.x, LENGTH.y) / maxf(long, 1.0)
	var out := PackedVector2Array()
	for p in line:
		out.append((p - middle) * scale)
	return _even(out, SPACING)

# --- Loops and crossings ---------------------------------------------------------------------

## Where the line crosses itself: [[i, j], ...], between points i and i + 1 and points j and j + 1.
static func _crossings(line: PackedVector2Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var n := line.size()
	for i in n:
		var a := line[i]
		var b := line[(i + 1) % n]
		var lo := a.min(b)
		var hi := a.max(b)
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			var c := line[j]
			var d := line[(j + 1) % n]
			if minf(c.x, d.x) > hi.x or maxf(c.x, d.x) < lo.x or minf(c.y, d.y) > hi.y or maxf(c.y, d.y) < lo.y:
				continue
			if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
				out.append(Vector2i(i, j))
	return out

## [crossing, metres of its shorter loop] with the shortest loop of all.
static func _smallest_loop(line: PackedVector2Array, crossings: Array[Vector2i]) -> Array:
	var best := Vector2i(-1, -1)
	var short := INF
	var step := _length_of(line) / maxi(line.size(), 1)
	for c in crossings:
		var inside := (c.y - c.x) * step
		var loop := minf(inside, line.size() * step - inside)
		if loop < short:
			short = loop
			best = c
	return [best, short]

## The line without the shorter loop of a crossing. The start stays the first point where it can.
static func _cut(line: PackedVector2Array, c: Vector2i) -> PackedVector2Array:
	var inside := c.y - c.x
	if inside * 2 <= line.size():
		return line.slice(0, c.x + 1) + line.slice(c.y + 1)
	return line.slice(c.x + 1, c.y + 1)

# --- Making room -----------------------------------------------------------------------------

## Pulls the line into shape: corners get wide, bits of road that run too close push each other
## away, crossings turn until they are nearly square.
func _relax(line: PackedVector2Array) -> PackedVector2Array:
	var p := line.duplicate()
	var n := p.size()
	var near: Array[Vector2i] = []
	for round_nr in ROUNDS:
		if round_nr % 10 == 0:
			if round_nr % 30 == 0 and round_nr > 0:
				# Even steps again, and what the wide corners took from its length comes back.
				var long := _length_of(p)
				p = _even(p, long / n)
				if round_nr < ROUNDS - 60:
					var mid := Vector2.ZERO
					for q in p:
						mid += q / p.size()
					var grow := clampf(n * SPACING / long, 1.0, 1.12)
					for i in p.size():
						p[i] = mid + (p[i] - mid) * grow
				n = p.size()
			near = _close_pairs(p, _crossings(p))
		var move := PackedVector2Array()
		move.resize(n)
		for pair in near:
			var away := p[pair.x] - p[pair.y]
			var d := away.length()
			if d < APART:
				var push := (away / d if d > 0.01 else Vector2.RIGHT) * (APART - d) * 0.22
				move[pair.x] += push
				move[pair.y] -= push
		for i in n:
			move[i] = move[i].limit_length(1.1)
			var s := i * SPACING
			var tight := START_RADIUS if s <= START_AFTER or s >= n * SPACING - START_BEFORE else RADIUS
			var a := p[(i - 1 + n) % n]
			var b := p[(i + 1) % n]
			# How far the middle of the neighbours may be from the point on a circle this wide.
			var bend := (a + b) * 0.5 - p[i]
			var allowed := SPACING * SPACING * 0.5 / tight
			var much := bend.length()
			if much > allowed:
				move[i] += bend * (1.0 - allowed / much) * 0.62
			# A look farther along, so a whole corner widens and not only its tip.
			var a2 := p[(i - 3 + n) % n]
			var b2 := p[(i + 3) % n]
			var bend2 := (a2 + b2) * 0.5 - p[i]
			var allowed2 := 9.0 * SPACING * SPACING * 0.5 / tight
			var much2 := bend2.length()
			if much2 > allowed2:
				move[i] += bend2 * (1.0 - allowed2 / much2) * 0.1
			# Even steps: the line keeps its length.
			for q: Vector2 in [a, b]:
				var to := q - p[i]
				var gap := to.length()
				if gap > 0.001:
					move[i] += to / gap * (gap - SPACING) * 0.2
		for i in n:
			p[i] += move[i]
	return _even(p, SPACING)

## Pairs of points that run close and are not the two bits of one crossing.
static func _close_pairs(p: PackedVector2Array, crossings: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var n := p.size()
	var far := int(ALONG / SPACING)
	var room := int(ceil(CROSS_ROOM / SPACING))
	var reach := (APART + 5.0) * (APART + 5.0)
	for i in n:
		for j in range(i + far, n):
			if n - (j - i) < far:
				break
			if p[i].distance_squared_to(p[j]) > reach:
				continue
			var crossing := false
			for c in crossings:
				if (_steps(i, c.x, n) <= room and _steps(j, c.y, n) <= room) or (_steps(i, c.y, n) <= room and _steps(j, c.x, n) <= room):
					crossing = true
					break
			if not crossing:
				out.append(Vector2i(i, j))
	return out

static func _steps(i: int, j: int, n: int) -> int:
	var d := absi(i - j)
	return mini(d, n - d)

# --- Bridges ---------------------------------------------------------------------------------

## Finds which bit goes over at every crossing, with ramps as gentle as they can be, and checks that
## no two bits of road are too close anywhere. False: something has to go.
func _works() -> bool:
	var n := points.size()
	heights = PackedFloat32Array()
	heights.resize(n)
	if _tightest(points) < RADIUS * 0.8 or _length_of(points) < LENGTH.x * 0.8:
		return false
	var crossings := _crossings(points)
	bridges = crossings.size()
	if crossings.size() > MAX_BRIDGES:
		return false
	var close := PackedInt32Array()     # pairs that need one of them higher
	var far := int(ALONG / SPACING)
	for i in n:
		for j in range(i + far, n):
			if n - (j - i) < far:
				break
			if points[i].distance_to(points[j]) < APART - 1.4:
				close.append(i)
				close.append(j)
	if crossings.is_empty():
		return close.is_empty()
	for slope in SLOPES:
		for pick in 1 << crossings.size():
			var high := PackedFloat32Array()
			high.resize(n)
			for k in crossings.size():
				var over := crossings[k].x if pick >> k & 1 else crossings[k].y
				_raise(high, over, slope)
			high = _smooth_heights(high)
			if _clear_heights(high, close):
				heights = high
				return true
	return false

static func _raise(high: PackedFloat32Array, over: int, slope: float) -> void:
	var n := high.size()
	for i in n:
		var d := maxf((_steps(i, over, n) - 0.5) * SPACING - BRIDGE_FLAT, 0.0)
		high[i] = maxf(high[i], BRIDGE_HIGH - d * slope)

static func _smooth_heights(high: PackedFloat32Array) -> PackedFloat32Array:
	var n := high.size()
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var sum := 0.0
		for k in range(-2, 3):
			sum += high[(i + k + n) % n]
		out[i] = sum / 5.0
	return out

func _clear_heights(high: PackedFloat32Array, close: PackedInt32Array) -> bool:
	for k in range(0, close.size(), 2):
		if absf(high[close[k]] - high[close[k + 1]]) < RoadBuilder.BRIDGE_CLEARANCE + 0.12:
			return false
	# The start is on flat ground.
	var n := high.size()
	for i in range(-int(START_BEFORE / SPACING), int(START_AFTER / SPACING) + 1):
		if high[(i + n) % n] > 0.05:
			return false
	return true

## The straightest flat bit of the line with room for a ramp and its landing.
func _find_jump() -> void:
	jump_s = -1.0
	var n := points.size()
	var before := int(20.0 / SPACING)
	var after := int(34.0 / SPACING)
	var best := 0.024                   # 1/m: more bend than this and a jump would miss the road
	for i in range(int((START_AFTER + 24.0) / SPACING), n - int((START_BEFORE + 40.0) / SPACING)):
		var most := 0.0
		for k in range(-before, after + 1):
			most = maxf(most, 1.0 / _radius_at(points, (i + k) % n))
			for q in range(k - 1, k + 2):
				if heights[(i + q + n) % n] > 0.02:
					most = INF
		# Nothing may lie over or beside the flight.
		if most < best and _alone(i, before, after):
			best = most
			jump_s = i * SPACING

func _alone(i: int, before: int, after: int) -> bool:
	var n := points.size()
	for k in range(-before, after + 1):
		for j in n:
			if _steps(i + k, j, n) >= int(ALONG / SPACING) and points[(i + k) % n].distance_to(points[j]) < APART:
				return false
	return true

# --- Small helpers ---------------------------------------------------------------------------

static func _length_of(line: PackedVector2Array) -> float:
	var sum := 0.0
	for i in line.size():
		sum += line[i].distance_to(line[(i + 1) % line.size()])
	return sum

static func _spread(line: PackedVector2Array) -> float:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in line:
		lo = lo.min(p)
		hi = hi.max(p)
	return minf(hi.x - lo.x, hi.y - lo.y)

static func _radius_at(line: PackedVector2Array, i: int) -> float:
	var n := line.size()
	var least := INF
	for k in [1, 2]:
		var a := line[(i - k + n) % n]
		var b := line[i]
		var c := line[(i + k) % n]
		var turn := absf((b - a).angle_to(c - b))
		least = minf(least, ((b - a).length() + (c - b).length()) * 0.5 / maxf(turn, 0.0001))
	return least

static func _tightest(line: PackedVector2Array) -> float:
	var least := INF
	for i in line.size():
		least = minf(least, _radius_at(line, i))
	return least

## The closed line with points at even steps; the first point stays.
static func _even(line: PackedVector2Array, step: float) -> PackedVector2Array:
	var long := _length_of(line)
	var count := maxi(int(round(long / step)), 8)
	if long < 0.01 or line.size() < 2:
		return line.duplicate()
	var out := PackedVector2Array()
	var want := 0.0
	var gone := 0.0
	var n := line.size()
	for i in n:
		var a := line[i]
		var b := line[(i + 1) % n]
		var d := a.distance_to(b)
		while out.size() < count and want <= gone + d and d > 0.0:
			out.append(a.lerp(b, (want - gone) / d))
			want += long / count
		gone += d
	return out

## Every point becomes the middle of its neighbours, `rounds` times.
static func _average(line: PackedVector2Array, rounds: int) -> PackedVector2Array:
	var p := line.duplicate()
	var n := p.size()
	for r in rounds:
		var q := p.duplicate()
		for i in n:
			q[i] = (p[(i - 1 + n) % n] + p[i] * 2.0 + p[(i + 1) % n]) * 0.25
		p = q
	return p

static func _ring(around: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		out.append(around + Vector2(sin(a) * 34.0, 22.0 - cos(a) * 22.0))
	return out
