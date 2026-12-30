class_name WaterWork extends SiteWork
## The fire engines fill the lake.

const SECONDS := 46.0            ## of water from one hose
const ONE := 0.5                 ## seconds one press sprays
const REACH := 9.5

var _spraying := {}

func begin() -> void:
	world.set_water(maxf(world.water_full, 0.02))

func progress() -> float:
	return world.water_full

func target(rig: SiteRig) -> Vector3:
	var out := rig.kart.ground_position() - SitePlan.LAKE
	out.y = 0.0
	return SitePlan.LAKE + out.normalized() * (SitePlan.LAKE_R + 1.0)

func work(rig: SiteRig, delta: float) -> void:
	var to := SitePlan.LAKE - rig.kart.ground_position()
	to.y = 0.0
	rig.busy = to.length() < SitePlan.LAKE_R + REACH - 4.0
	if rig.pressed:
		_spraying[rig] = ONE
	var left: float = _spraying.get(rig, 0.0)
	if not rig.busy or (left <= 0.0 and not rig.held):
		rig.stream(Vector3.INF)
		return
	_spraying[rig] = left - delta
	rig.stream(SitePlan.LAKE)
	if rig._jet:   # the jet always finds the lake
		var way := rig.global_basis.inverse() * (to.normalized() if to.length() > 1.0 else Vector3.FORWARD)
		rig._jet.direction = Vector3(way.x, 0.55, way.z)
	rig.did_something()
	world.set_water(world.water_full + delta / SECONDS)

func finish() -> void:
	for rig in game.rigs:
		rig.stream(Vector3.INF)
