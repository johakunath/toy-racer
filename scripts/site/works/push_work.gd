class_name PushWork extends SiteWork
## The bulldozers: what stands up goes before the blade, and into the holes it falls.

const AHEAD := 2.3
const HALF_WIDE := 1.9
const REST := 0.24               ## little bumps are left over for the machine

var _road: SiteZone
var _left := 0.0
var _check := 0

func begin() -> void:
	_road = zone(phase["zone"])
	_left = _road.above() + _road.below()

func measure() -> float:
	begin()
	return maxf(_left, 1.0)

func tick(_delta: float) -> void:
	_check += 1
	if _check % 12 == 0:
		_left = _road.above() + _road.below()

func progress() -> float:
	var u := (1.0 - _left / whole) / (1.0 - REST)
	if u < 1.0 and _check > 60 and _road.spot(Vector3.ZERO, false, 1000.0, 0.3) == Vector3.INF and game.rigs.all(func(r: SiteRig) -> bool: return r.cargo < 1.0):
		return 1.0
	return clampf(u, 0.0, 1.0)

func while_driving() -> bool:
	return true

func settling() -> SiteZone:
	return _road

func target(rig: SiteRig) -> Vector3:
	var from := rig.spot(1.0)
	var hole := _road.spot(from, true, 1000.0, 0.25, other(rig))
	var hump := _road.spot(from, false, 1000.0, 0.2, other(rig))
	if rig.cargo > 3.0 and hole != Vector3.INF:
		return hole
	return hump if hump != Vector3.INF else hole

func work(rig: SiteRig, _delta: float) -> void:
	if not rig.at_it() or rig.kart.speed() < 0.4 or rig.kart.linear_speed < 0.0:
		return
	var way := rig._flat_way()
	var side := Vector3(-way.z, 0, way.x)
	var at := rig.spot(AHEAD)
	var rect := earth.around(at, HALF_WIDE + 1.0)
	var changed := false
	var done := 0.0
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var i := earth.index(ix, iz)
			if earth.hard[i]:
				continue
			var p := earth.place_of(ix, iz) - at
			if absf(p.dot(side)) > HALF_WIDE or absf(p.dot(way)) > 1.0:
				continue
			var goal := _road.goal[i]
			var in_road := goal > SiteZone.OUT
			if not in_road:
				goal = 0.06
			var d := earth.h[i] - goal
			if d > 0.01 and rig.cargo < SiteRig.BLADE_ROOM:
				var off := minf(d, 0.4)
				earth.h[i] -= off
				rig.cargo += off * Earth.AREA
				earth._mark(i, Earth.Top.FRESH, 0.7)
				earth._rub(i, 0.5)
				changed = true
				done += off
			elif d < -0.02 and in_road and rig.cargo > 0.0:
				var up := minf(minf(-d, 0.3), rig.cargo / Earth.AREA)
				earth.h[i] += up
				rig.cargo -= up * Earth.AREA
				earth._mark(i, Earth.Top.FRESH, 0.8)
				changed = true
				done += up
	if rig.cargo > SiteRig.BLADE_ROOM * 0.94:
		rig.cargo -= earth.heap(at + way * 2.0, 1.9, rig.cargo * 0.3)
	elif rig.cargo > 0.4 and not _road.has(at):
		rig.cargo -= earth.heap(at + way * 0.8, 1.9, rig.cargo)   # beside the road it stays lying
	rig.did_something(done * Earth.AREA * 1.5)
	if changed:
		earth._touched(rect)
		if fmod(game.play_time, 0.35) < 0.017:
			rig.say("rock", -14.0, 0.8)
