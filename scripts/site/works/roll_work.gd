class_name RollWork extends SiteWork
## The road rollers: where the drum has been there is smooth black asphalt.

const HALF_WIDE := 2.1
const ENOUGH := 0.93

var _road: SiteZone
var _share := 0.0
var _check := 0

func begin() -> void:
	_road = zone(phase["zone"])
	_share = _road.covered(Earth.Top.ASPHALT)

func tick(_delta: float) -> void:
	_check += 1
	if _check % 15 == 0:
		_share = _road.covered(Earth.Top.ASPHALT)

func progress() -> float:
	return clampf(_share / ENOUGH, 0.0, 1.0)

func while_driving() -> bool:
	return true

func settling() -> SiteZone:
	return _road

func finish() -> void:
	_road.cover_all(Earth.Top.ASPHALT)

func target(rig: SiteRig) -> Vector3:
	return _road.bare(rig.spot(2.5), Earth.Top.ASPHALT, other(rig))

func work(rig: SiteRig, _delta: float) -> void:
	if not rig.at_it() or rig.kart.speed() < 0.4:
		return
	var at := rig.spot(1.0)
	var rect := earth.around(at, HALF_WIDE)
	var fresh := 0
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var i := earth.index(ix, iz)
			if _road.goal[i] <= SiteZone.OUT or earth._far(ix, iz, at) > HALF_WIDE:
				continue
			if earth.paint[i * 4] < 250:
				fresh += 1
				earth.set_top(i, Earth.Top.ASPHALT, 1.0)
				earth.set_top(i, Earth.Top.GRASS, 0.0)
				earth.set_top(i, Earth.Top.FRESH, 0.0)
			if absf(earth.h[i] - _road.goal[i]) > 0.01:
				earth.h[i] = lerpf(earth.h[i], _road.goal[i], 0.3)
				earth._dirty_heights = true
				earth._dirty_body = true
	if fresh > 0:
		rig.did_something(fresh * 0.12)
		if fmod(game.play_time, 0.4) < 0.017:
			world.burst(at, Color(0.85, 0.87, 0.92), 4, 0.22, 1.8, 0.9, 1.5)   # it steams
