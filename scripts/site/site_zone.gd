class_name SiteZone extends RefCounted
## A part of the earth with a plan: every point has a height it shall have in the end. Digging takes
## away what is above the plan, tipping fills up what is below it, never further. So every scoop
## counts, nobody can spoil anything, and the progress is measured from the ground itself.

const OUT := -1000.0
const APART := 6.0               ## metres between two players at work

var earth: Earth
var goal := PackedFloat32Array()     ## for every point of the earth; OUT = not in this zone
var cells := PackedInt32Array()
var middle := Vector3.ZERO
var only_up := false                 ## a hill: only what is missing counts

func _init(p_earth: Earth) -> void:
	earth = p_earth
	goal.resize(Earth.N * Earth.N)
	goal.fill(OUT)

## Every point where `plan` (x, z -> height, or OUT) says something.
func by_plan(plan: Callable) -> SiteZone:
	var sum := Vector3.ZERO
	for iz in range(2, Earth.N - 2):
		for ix in range(2, Earth.N - 2):
			var y: float = plan.call(ix * Earth.CELL - Earth.SIDE * 0.5, iz * Earth.CELL - Earth.SIDE * 0.5)
			if y <= OUT:
				continue
			var i := earth.index(ix, iz)
			goal[i] = y
			cells.append(i)
			sum += Vector3(ix * Earth.CELL - Earth.SIDE * 0.5, 0, iz * Earth.CELL - Earth.SIDE * 0.5)
	middle = sum / maxi(cells.size(), 1)
	return self

func has(p: Vector3) -> bool:
	var c := earth.cell_of(p)
	return c.x >= 0 and c.y >= 0 and c.x < Earth.N and c.y < Earth.N and goal[earth.index(c.x, c.y)] > OUT

## Cubic metres above the plan ...
func above() -> float:
	var sum := 0.0
	for i in cells:
		sum += maxf(0.0, earth.h[i] - goal[i])
	return sum * Earth.AREA

## ... and missing under it.
func below() -> float:
	var sum := 0.0
	for i in cells:
		sum += maxf(0.0, goal[i] - earth.h[i])
	return sum * Earth.AREA

func place(i: int) -> Vector3:
	@warning_ignore("integer_division")
	return earth.place_of(i % Earth.N, i / Earth.N)

## Where the most is to be done, near ones first: `up` looks for missing earth, else for too much.
## `reach` metres round `from` at most. INF when there is nothing.
## Near `other` (the other player) it is worth less: two machines, two places.
func spot(from: Vector3, up: bool, reach := 1000.0, least := 0.12, other := Vector3.INF) -> Vector3:
	var best := Vector3.INF
	var most := 0.0
	for k in range(0, cells.size(), 2 if cells.size() > 300 else 1):
		var i := cells[k]
		var d := goal[i] - earth.h[i] if up else earth.h[i] - goal[i]
		if d < least:
			continue
		var p := place(i)
		var far := Vector2(p.x - from.x, p.z - from.z).length()
		if far > reach:
			continue
		var worth := minf(d, 1.2) / (3.0 + far)
		if other != Vector3.INF and Vector2(p.x - other.x, p.z - other.z).length() < APART:
			worth *= 0.25
		if worth > most:
			most = worth
			best = p
	return best

## One scoop: takes away what is above the plan. Returns cubic metres.
func lower(at: Vector3, radius: float, depth: float) -> float:
	var out := 0.0
	var rect := earth.around(at, radius)
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var i := earth.index(ix, iz)
			if goal[i] <= OUT or earth.hard[i] or earth.h[i] <= goal[i]:
				continue
			var d := earth._far(ix, iz, at) / radius
			if d >= 1.0:
				continue
			var off := minf(earth.h[i] - goal[i], depth * (1.0 - d * d * 0.8))
			earth.h[i] -= off
			out += off
			earth._mark(i, Earth.Top.FRESH, 1.0 - d * 0.5)
			earth._rub(i, 0.75)
	if out > 0.0:
		earth._touched(rect)
	earth.moved += out * Earth.AREA
	return out * Earth.AREA

## Tips earth: it fills what is missing near `at`, and further out if there is more. Returns what
## found room.
func raise(at: Vector3, radius: float, volume: float) -> float:
	var left := volume / Earth.AREA
	for reach: float in [radius, radius * 1.8, radius * 3.5, 200.0]:
		if left < 0.01:
			break
		var rect := earth.around(at, minf(reach, Earth.SIDE))
		var ids := PackedInt32Array()
		var share := PackedFloat32Array()
		var all := 0.0
		for iz in range(rect.position.y, rect.end.y):
			for ix in range(rect.position.x, rect.end.x):
				var i := earth.index(ix, iz)
				if goal[i] <= OUT or earth.hard[i] or earth.h[i] >= goal[i] - 0.001:
					continue
				var d := earth._far(ix, iz, at) / reach
				if d >= 1.0:
					continue
				var w := (goal[i] - earth.h[i]) * (1.05 - d)
				ids.append(i)
				share.append(w)
				all += w
		if all <= 0.0:
			continue
		var laid := 0.0
		for k in ids.size():
			var i := ids[k]
			var up := minf(left * share[k] / all, goal[i] - earth.h[i])
			earth.h[i] += up
			laid += up
			earth._mark(i, Earth.Top.FRESH, minf(1.0, up * 5.0))
			earth._rub(i, up * 3.0)
		left -= laid
		earth._touched(rect)
	return volume - left * Earth.AREA

## The last centimetres: everything a step nearer to the plan.
func settle(share: float) -> void:
	for i in cells:
		if only_up and earth.h[i] > goal[i]:
			continue
		earth.h[i] = lerpf(earth.h[i], goal[i], share)
	earth._dirty_body = true
	earth._dirty_heights = true

func set_hard(on: bool) -> void:
	for i in cells:
		earth.hard[i] = 1 if on else 0

## Share of the zone under a cover (asphalt, sand), 0 .. 1; `both`: concrete.
func covered(top: Earth.Top) -> float:
	var n := 0
	for i in cells:
		if earth.paint[i * 4 + top] > 120:
			n += 1
	return float(n) / maxi(cells.size(), 1)

## The nearest place that has no such cover yet.
func bare(from: Vector3, top: Earth.Top, other := Vector3.INF) -> Vector3:
	var best := Vector3.INF
	var most := INF
	for k in range(0, cells.size(), 3):
		var i := cells[k]
		if earth.paint[i * 4 + top] > 120:
			continue
		var p := place(i)
		var d := Vector2(p.x - from.x, p.z - from.z).length()
		if other != Vector3.INF and Vector2(p.x - other.x, p.z - other.z).length() < APART:
			d += 12.0
		if d > 1.5 and d < most:
			most = d
			best = p
	return best

func cover_all(top: Earth.Top) -> void:
	for i in cells:
		earth.set_top(i, top, 1.0)
		earth.set_top(i, Earth.Top.GRASS, 0.0)
