class_name SpreadWork extends SiteWork
## The lorries tip sand: along the shore, into the sandpit.

const REACH := 6.5
const ENOUGH := 0.94

var _shore: SiteZone
var _share := 0.0
var _check := 0

func begin() -> void:
	_shore = zone(phase["zone"])
	_share = _shore.covered(Earth.Top.SAND)
	for rig in game.rigs:
		(rig._heap.material_override as StandardMaterial3D).albedo_color = SiteRig.SAND
		rig.cargo = SiteRig.ROOM

func tick(_delta: float) -> void:
	_check += 1
	if _check % 15 == 0:
		_share = _shore.covered(Earth.Top.SAND)

func progress() -> float:
	return clampf(_share / ENOUGH, 0.0, 1.0)

func finish() -> void:
	for i in _shore.cells:
		_sand(i)

func target(rig: SiteRig) -> Vector3:
	return _shore.bare(rig.spot(2.0), Earth.Top.SAND, other(rig))

func work(rig: SiteRig, _delta: float) -> void:
	rig.cargo = move_toward(rig.cargo, SiteRig.ROOM, 0.05)
	var at := _shore.bare(rig.spot(2.5), Earth.Top.SAND)
	rig.busy = at != Vector3.INF and at.distance_to(rig.spot(2.5)) < REACH - 2.5
	if not rig.busy or not rig.strikes(0.6):
		return
	rig.tip()
	rig.did_something()
	rig.cargo -= 2.5
	rig.say("rock", -9.0, 1.5)
	game.throw(rig.tray_top(), func() -> Vector3: return earth.on_ground(at), 0.5, SiteRig.SAND, func() -> void:
		var rect := earth.around(at, 2.3)
		for iz in range(rect.position.y, rect.end.y):
			for ix in range(rect.position.x, rect.end.x):
				var i := earth.index(ix, iz)
				if _shore.goal[i] > SiteZone.OUT and earth._far(ix, iz, at) < 2.3:
					_sand(i))

func _sand(i: int) -> void:
	earth.set_top(i, Earth.Top.SAND, 1.0)
	earth.set_top(i, Earth.Top.ASPHALT, 0.0)
	earth.set_top(i, Earth.Top.GRASS, 0.0)
	earth.set_top(i, Earth.Top.FRESH, 0.0)
