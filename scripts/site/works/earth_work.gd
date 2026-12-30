class_name EarthWork extends SiteWork
## Digging, loading, driving, tipping. The digger takes earth out of the pit and throws it into a lorry
## that stands near, or onto the heap. The lorry fetches earth from the heap (or the pit) and tips it
## where it is needed. Whatever leaves one place arrives at the other.

const REACH := 6.0
const SCOOP := 1.8               ## metres round, and how deep
const DEEP := 0.62
const EVERY := 0.8               ## seconds from scoop to scoop while he holds the key
const LOAD_EVERY := 0.5
const TO_TRUCK := 14.0
const TIP_REACH := 7.5
const REST := 0.07               ## of the earth may be left: the machine smooths it

var pit: SiteZone
var pile: SiteZone
var to: SiteZone
var _left := 0.0
var _check := 0

func begin() -> void:
	pit = zone(phase["pit"]) if phase.has("pit") else null
	pile = zone(phase["heap"]) if phase.has("heap") else null
	to = zone(phase["to"])
	_measure_left()

func measure() -> float:
	begin()
	return maxf(_left, 1.0)

func _measure_left() -> void:
	if pit:
		_left = pit.above()
	elif phase.has("until_full"):
		_left = to.below()
	else:
		_left = maxf(0.0, pile.above() - 9.0)

func tick(_delta: float) -> void:
	_check += 1
	if _check % 12 == 0:
		_measure_left()

func progress() -> float:
	var u := 1.0 - _left / whole
	if phase.has("until_full") and _left > 0.0 and u < 1.0 - REST and pile.above() < 9.0 and game.rigs.all(func(r: SiteRig) -> bool: return r.cargo < 0.5):
		return 1.0   # no more earth to fetch: the rest is smoothing
	return clampf(u / (1.0 - REST), 0.0, 1.0)

func settling() -> SiteZone:
	return pit if pit else to if phase.has("until_full") else pile

func target(rig: SiteRig) -> Vector3:
	var from := rig.kart.ground_position()
	if rig.kind == "bagger":
		return pit.spot(rig.spot(2.0), false, 1000.0, 0.12, other(rig))
	if rig.bringing:
		var there := to.spot(from, true)
		return there if there != Vector3.INF else to.middle
	return _source(rig).spot(from, false, 1000.0, 0.12, other(rig))

## Where a lorry loads: the heap while there is one, else straight from the pit.
func _source(rig: SiteRig) -> SiteZone:
	if pile and (pit == null or pile.spot(rig.kart.ground_position(), false, 1000.0, 0.5) != Vector3.INF):
		return pile
	return pit

func line(rig: SiteRig) -> String:
	if rig.kind != "kipper":
		return phase["line"]
	if rig.bringing:
		return "Voll! Kippt die Erde an die Rampen!" if phase["to"] == "ramps" else "Voll! Fahrt zum Berg und kippt aus!"
	return "Fahrt an den Bagger heran, oder ladet selbst!" if pit else phase["line"]

func work(rig: SiteRig, _delta: float) -> void:
	if rig.kind == "bagger":
		_dig(rig)
	elif rig.kind == "kipper":
		_haul(rig)

func _dig(rig: SiteRig) -> void:
	var at := pit.spot(rig.spot(2.4), false, REACH - 2.0)
	rig.busy = at != Vector3.INF
	if not rig.busy or not rig.strikes(EVERY):
		return
	rig.dig_at(at)
	rig.did_something()
	game.later(0.32, func() -> void:
		var volume := pit.lower(at, SCOOP, DEEP)
		rig.say("rock", -9.0, 1.3)
		if volume > 0.01:
			world.burst(at + Vector3.UP * 0.3, SiteRig.EARTH, 7, 0.16, 3.5, 0.6)
			game.later(0.2, func() -> void: _throw(rig, volume), rig, _deliver(volume)), rig)

## The scoop's load flies to the nearest lorry with room, onto the heap, or to where it is needed.
func _throw(rig: SiteRig, volume: float) -> void:
	var from := rig.bucket()
	var truck: SiteRig = null
	for other in game.rigs:
		if other.kind == "kipper" and not other.bringing and other.kart.ground_position().distance_to(from) < TO_TRUCK:
			truck = other
	if truck:
		game.throw(from, truck.tray_top, 0.55, SiteRig.EARTH, func() -> void: _into(truck, volume), truck, _deliver(volume))
	elif pile:
		var at := pile.middle + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
		game.throw(from, func() -> Vector3: return earth.on_ground(at), 0.8, SiteRig.EARTH, func() -> void: earth.heap(at, 4.5, volume))
	else:
		var at := to.spot(from, true)
		if at == Vector3.INF:
			at = to.middle
		game.throw(from, func() -> Vector3: return earth.on_ground(at), 1.1, SiteRig.EARTH, func() -> void: to.raise(at, 3.0, volume))

## The vehicle changed while its earth was in the air: it arrives where it was meant to go anyway.
func _deliver(volume: float) -> Callable:
	return func() -> void: to.raise(to.middle, 3.0, volume)

func _into(truck: SiteRig, volume: float) -> void:
	truck.cargo = minf(truck.cargo + volume, SiteRig.ROOM + 2.0)
	truck.say("rock", -12.0, 0.9)
	truck.did_something()
	if truck.cargo >= SiteRig.ROOM - 1.0:
		truck.bringing = true

func _haul(rig: SiteRig) -> void:
	var from := rig.kart.ground_position()
	if not rig.bringing:
		var source := _source(rig)
		var at := source.spot(rig.spot(1.5), false, REACH)
		rig.busy = at != Vector3.INF
		if rig.busy and rig.strikes(LOAD_EVERY):
			var volume := source.lower(at, 1.8, 0.75)
			rig.did_something()
			rig.say("rock", -10.0, 1.2)
			game.throw(at + Vector3.UP * 0.4, rig.tray_top, 0.45, SiteRig.EARTH, func() -> void: _into(rig, volume), rig, _deliver(volume))
		elif rig.cargo > 0.5 and source.spot(from, false) == Vector3.INF:
			rig.bringing = true
		return
	var there := to.spot(rig.spot(2.0), true, TIP_REACH)
	if there == Vector3.INF and to.spot(from, true) == Vector3.INF and to.middle.distance_to(from) < 16.0:
		there = to.middle
	rig.busy = there != Vector3.INF
	if rig.busy and rig.strikes(1.1):
		var volume := rig.cargo
		rig.tip()
		rig.did_something()
		rig.cargo = 0.0
		rig.bringing = false
		rig.say("rock", -4.0, 0.7)
		for k in 4:
			game.later(0.15 + k * 0.13, func() -> void:
				game.throw(rig.tray_top(), func() -> Vector3: return earth.on_ground(there), 0.5, SiteRig.EARTH, func() -> void:
					to.raise(there, 3.2, volume * 0.25)), rig, func() -> void: to.raise(there, 3.2, volume * 0.25))
