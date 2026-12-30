class_name JumpWork extends SiteWork
## Up the hill, off the lip, and with a big splash into the lake.

const JUMPS := 6

var jumps := 0
var _air := {}                   ## rig -> seconds since the lip
var _pads: Array[BoostPad] = []
var _climbs := {}                ## rig -> on the way up

func begin() -> void:
	for x: float in [-19.0, -8.0]:
		var pad := BoostPad.new()
		var slope := atan2(SitePlan.HILL_HIGH, SitePlan.HILL_LIP - SitePlan.HILL_FOOT)
		pad.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -slope), Vector3(x, SitePlan.hill_y(x, SitePlan.HILL_Z) + 0.2, SitePlan.HILL_Z))
		world.add_child(pad)
		_pads.append(pad)

func while_driving() -> bool:
	return true

func target(rig: SiteRig) -> Vector3:
	var p := rig.kart.ground_position()
	var off := absf(p.z - SitePlan.HILL_Z)
	if p.x > SitePlan.HILL_LIP + 1.0 or off > 7.0 or p.x < SitePlan.HILL_FOOT - 13.0:
		_climbs.erase(rig)
	elif off < 3.6 and p.x < SitePlan.HILL_LIP - 6.0:
		_climbs[rig] = true
	if _climbs.has(rig):
		return Vector3(minf(p.x + 8.0, SitePlan.HILL_LIP + 4.0), p.y, SitePlan.HILL_Z)
	return Vector3(SitePlan.HILL_FOOT - 7.0, 0, SitePlan.HILL_Z)

func straight(rig: SiteRig) -> bool:
	return _climbs.has(rig)

func work(rig: SiteRig, delta: float) -> void:
	var p := rig.kart.ground_position()
	if _air.has(rig):
		_air[rig] += delta
		var wet := world.over_water(p)
		if wet or (_air[rig] > 0.7 and rig.kart.colliding):
			_air.erase(rig)
			jumps += 1
			rig.say("splash" if wet else "boing", 2.0)
			world.burst(p, Color("9fe0ff") if wet else SiteRig.EARTH, 40, 0.24, 11.0, 1.1)
			rig.did_something()
		elif _air[rig] > 4.0:
			_air.erase(rig)
		return
	if not rig.at_it():
		return
	if absf(p.z - SitePlan.HILL_Z) < 4.6 and p.x > SitePlan.HILL_LIP - 0.7 and p.x < SitePlan.HILL_LIP + 1.6 and rig.kart.forward().x > 0.4 and p.y > SitePlan.HILL_HIGH - 1.0:
		rig.kart.boost(0.7, 0.5)
		rig.kart.ramp_launch()
		_air[rig] = 0.0

func progress() -> float:
	return minf(1.0, float(jumps) / JUMPS)

func finish() -> void:
	pass
