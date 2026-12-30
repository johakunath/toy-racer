class_name PourWork extends SiteWork
## The concrete mixers fill the pit: it runs level by itself.

const RATE := 4.2                ## m³ a second while he holds the key
const ONE := 0.55                ## seconds one press pours
const REACH := 6.5

var _floor: SiteZone
var _left := 0.0
var _check := 0
var _pouring := {}               ## rig -> seconds

func begin() -> void:
	_floor = zone(phase["zone"])
	_left = _floor.below()

func measure() -> float:
	begin()
	return maxf(_left, 1.0)

func tick(_delta: float) -> void:
	_check += 1
	if _check % 12 == 0:
		_left = _floor.below()

func progress() -> float:
	return clampf((1.0 - _left / whole) / 0.95, 0.0, 1.0)

func settling() -> SiteZone:
	return _floor

func finish() -> void:
	for i in _floor.cells:
		_grey(i)

func target(rig: SiteRig) -> Vector3:
	return _floor.spot(rig.spot(2.0), true, 1000.0, 0.04, other(rig))

func work(rig: SiteRig, delta: float) -> void:
	var at := _floor.spot(rig.spot(3.0), true, REACH - 3.0, 0.04)
	rig.busy = at != Vector3.INF
	if rig.pressed:
		_pouring[rig] = ONE
	var left: float = _pouring.get(rig, 0.0)
	if not rig.busy or (left <= 0.0 and not rig.held):
		rig.stream(Vector3.INF)
		return
	_pouring[rig] = left - delta
	rig.stream(at)
	rig.did_something()
	if game.ticks % 6:
		return
	earth.fill(at, 3.4, RATE * delta * 6.0, SitePlan.GROUND)
	var rect := earth.around(at, 3.4)
	var level := INF
	for pass_no in 2:
		for iz in range(rect.position.y, rect.end.y):
			for ix in range(rect.position.x, rect.end.x):
				var i := earth.index(ix, iz)
				if _floor.goal[i] <= SiteZone.OUT or earth._far(ix, iz, at) >= 3.4:
					continue
				if pass_no == 0:
					level = minf(level, earth.h[i])
				elif earth.h[i] <= level + 0.02:
					_grey(i)
	if game.ticks % 18 == 0:
		rig.say("squelch", -12.0, 0.8)

func _grey(i: int) -> void:
	earth.set_top(i, Earth.Top.ASPHALT, 1.0)
	earth.set_top(i, Earth.Top.SAND, 1.0)
	earth.set_top(i, Earth.Top.GRASS, 0.0)
	earth.set_top(i, Earth.Top.FRESH, 0.0)
