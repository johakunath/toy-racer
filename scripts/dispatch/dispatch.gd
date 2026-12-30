class_name Dispatch extends Explore
## The "Leitstelle", the control room of the Einsatz: calls light up on a map of the town, the
## players send the vehicle that can help, it drives there by itself, and the big screen shows live
## how it helps. Several calls come at once, that is the grown-up's part; whoever does not send
## vehicles right now moves the job on the screen with left and right, as in the Einsatz.
##
## Calls are the missions of the Einsatz (data/missions) and their jobs (RescueJob), one evening six
## of them. Calm and finite: no timer, no score, no losing, and nothing waits for a press: after a
## while the right vehicle blinks and then drives off by itself. Only one job runs at a time (one
## screen, one set of keys); a vehicle that is there before that waits with its lights on.
## The desk with map, screen and vehicles is DispatchDesk; the headless checks are DispatchSmoke.

enum Step { QUIET, RINGING, ON_THE_WAY, THERE, LIVE, DONE }
enum Trip { HOME, OUT, THERE, BACK }

const CALLS := 6
## Not from here: the baby dinosaur has to be waited for on the road, and the building site's jobs
## stand on one another.
const NOT_HERE := ["follow", "pit", "mixer", "crane"]
const TRAIN_JOBS := ["pump", "flowers"]   ## both hold up the town train: never in one evening
const APART := 27.0              ## metres between two scenes of one evening
const HELPERS := ["paper_polizei", "feuerwehr", "krankenwagen"]
const FIRST_RING := 1.4          ## seconds
const RING_GAP := 5.0            ## between a vehicle sent and the next call; half with a grown-up
const OPEN_CALLS := 3            ## so many at once at most (ringing, on the way or being helped)
const BLINK := Vector2(9.0, 16.0)    ## a call's seconds until the right vehicle blinks: kids, grown-up
const GOES := Vector2(15.0, 30.0)    ## ... and until it goes by itself
const WATCH := 1.2               ## seconds a waiting vehicle is seen before its job begins
const EVENING_WAIT := 14.0       ## at most this long for the last vehicles to come home

class Call:
	var def: MissionDef
	var job: RescueJob
	var step := Step.QUIET
	var waited := 0.0
	var ways := []                    ## per place: the floor map's way there
	var way_home := PackedInt32Array()
	var unit: Unit

class Unit:
	var vehicle := ""
	var seat := []                    ## [KartDef, DriverDef]
	var trip := Trip.HOME
	var explorer: Explorer            ## null while it stands in the garage
	var call: Call
	var field := PackedInt32Array()
	var since := 0.0
	var home := Vector3.ZERO
	func free_to_go() -> bool:
		return trip == Trip.HOME or trip == Trip.BACK

var calls: Array[Call] = []
var units: Array[Unit] = []
var live: Call                   ## whose job is on the screen
var done := 0
var sent := 0
var sent_alone := 0              ## how many went by themselves (for the checks)
var stage: RescueStage

var _desk: DispatchDesk
var _next := 0
var _quiet := 0.0                ## seconds since the last vehicle was sent
var _live_wait := 0.0
var _ending := 0.0               ## seconds since the last job was done, then since the lights go out
var _sleepy := false
var _headlights: Headlights
var _grown_up := false
var _shot := ""                  ## what the screen shows between two jobs
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _no_halves := Control.new()  ## the stage switches the split screen off: there is none here

func _ready() -> void:
	super()
	Game.mode = Game.Mode.RESCUE
	_grown_up = Game.players.any(func(cfg: PlayerConfig) -> bool: return cfg.control_mode == Game.ControlMode.FULL)

## Calls and vehicles know each other: untie them, or they stay in memory.
func _exit_tree() -> void:
	super()
	for unit in units:
		unit.call = null
		unit.explorer = null
	live = null

func _world_def() -> WorldDef:
	return Game.world_by_id(Rescue.TOWN)

func _with_doors() -> bool:
	return false

func _weather() -> Atmosphere.Weather:
	return Atmosphere.Weather.OWN

func _add_smoke() -> void:
	add_child(DispatchSmoke.new(self))

# --- Setup ---------------------------------------------------------------------------------

## The evening's calls: fire engine, ambulance, police, somebody from the yard, then the fire
## engine and the yard once more. Every evening others, and never two at one place.
static func pick_calls(missions: Array[MissionDef], evening: int) -> Array[MissionDef]:
	var by_kind := {"feuerwehr": [], "krankenwagen": [], "paper_polizei": [], "yard": []}
	for def in missions:
		if not def.job in NOT_HERE:
			(by_kind[def.vehicle if def.vehicle in HELPERS else "yard"] as Array).append(def)
	var out: Array[MissionDef] = []
	for turn: Array in [["feuerwehr", 0], ["krankenwagen", 0], ["paper_polizei", 0], ["yard", 0], ["feuerwehr", 3], ["yard", 2]]:
		var all: Array = by_kind[turn[0]]
		for k in all.size():
			var def: MissionDef = all[(evening + int(turn[1]) + k) % all.size()]
			var fits := out.all(func(other: MissionDef) -> bool:
				if def.job in TRAIN_JOBS and other.job in TRAIN_JOBS:
					return false        # there is only one town train to hold up
				return other != def and other.place.distance_to(def.place) > APART and (other.vehicle in HELPERS or other.vehicle != def.vehicle))
			if fits:
				out.append(def)
				break
	return out

## Instead of lost things: the scenes of the calls.
func _spawn_things() -> void:
	for def: MissionDef in pick_calls(Game.missions, Game.dispatch_number()).slice(0, int(Game.smoke_args.get("calls", CALLS))):
		var call := Call.new()
		call.def = def
		call.job = RescueJob.make(def)
		world.add_child(call.job)
		call.job.build()
		calls.append(call)

## Nobody drives here: the vehicles go by themselves, when they are sent.
func _spawn_explorers() -> void:
	_karts = Node3D.new()
	_karts.name = "Karts"
	_karts.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	world.add_child(_karts)
	var vehicles: Array[String] = []
	vehicles.assign(HELPERS)
	for call in calls:
		if not vehicles.has(call.def.vehicle):
			vehicles.append(call.def.vehicle)
	var crew := Game.drivers.filter(func(def: DriverDef) -> bool: return not def.is_vehicle)
	for id in vehicles:
		var unit := Unit.new()
		unit.vehicle = id
		unit.seat = Rescue.seat_for(id, null)
		if not (unit.seat[1] as DriverDef).is_vehicle:
			unit.seat[1] = crew[(units.size() * 2) % crew.size()]     # everybody has another job
		units.append(unit)

func _build_views() -> void:
	var screens := CanvasLayer.new()
	screens.name = "Screens"
	screens.layer = 0
	add_child(screens)
	screens.add_child(_no_halves)
	stage = RescueStage.new(_no_halves)
	stage.name = "Live"
	_desk = DispatchDesk.new(self)
	screens.add_child(_desk)
	stage.open(Vector3(0, 46, 82), Vector3(0, 2, 0), 42.0)
	for call in calls:
		call.job.stage = stage

func _build_overlay() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	_night = GoodNight.new()
	overlay.add_child(_night)
	_pause = PauseMenu.new()
	overlay.add_child(_pause)
	for cfg in Game.players:
		cfg.source.swallow_held()

func _build_map() -> void:
	super()
	for call in calls:
		for k in call.job.stops():
			call.ways.append(map.field_to(call.def.doorstep(k)))
		call.way_home = map.field_to(call.def.home_transform().origin)

# --- The evening ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not map.is_ready():
		_build_map()
	play_time += delta
	if state == State.NIGHT:
		return
	if state == State.ENDING:
		_tick_evening(delta)
	else:
		_ring_next(delta)
		_read_players(delta)
		_help_out(delta)
		_tick_live(delta)
		if done == calls.size() and live == null:
			_feierabend()
	for unit in units:
		_tick_unit(unit, delta)
	_soft_bumps()
	if _headlights:
		_headlights.follow(explorers.map(func(e: Explorer) -> Kart: return e.kart))

func ringing() -> Array[Call]:
	return calls.filter(func(c: Call) -> bool: return c.step == Step.RINGING)

func _ring_next(delta: float) -> void:
	_quiet += delta
	if _next >= calls.size():
		return
	var open := calls.filter(func(c: Call) -> bool: return c.step != Step.QUIET and c.step != Step.DONE).size()
	var gap := FIRST_RING if _next == 0 else RING_GAP * (0.5 if _grown_up else 1.0)
	if _quiet < gap or open >= OPEN_CALLS or ringing().size() >= (2 if _grown_up else 1):
		return
	var call := calls[_next]
	_next += 1
	_quiet = 0.0
	call.step = Step.RINGING
	call.job.alarm()
	_desk.ring(call)
	_log("RING", call)

## Who moves the job on the screen? Everybody while nobody calls. While somebody calls, one of two
## goes on helping (the kid, if the other one is a grown-up) and the other one sends.
func helps(i: int) -> bool:
	if live == null:
		return false
	return ringing().is_empty() or (Game.players.size() > 1 and i == _first_kid())

func _first_kid() -> int:
	for i in Game.players.size():
		if Game.players[i].control_mode == Game.ControlMode.KID:
			return i
	return 0

func _read_players(_delta: float) -> void:
	var steer := 0.0
	for i in Game.players.size():
		var cfg := Game.players[i]
		var poll := cfg.source.menu_poll()
		var held := cfg.source.read(cfg.control_mode)
		if helps(i):
			if absf(held.steer) > absf(steer):
				steer = held.steer
			if held.horn and live.unit.explorer:
				live.unit.explorer.kart.honk()
			continue
		var move := int(poll["right"]) - int(poll["left"])
		if move != 0:
			_desk.point(i, move)
		if poll["accept"] or poll["up"]:
			_choose(units[_desk.pointed[i]])
	if live:
		live.job.keys[0] = steer
		if not range(Game.players.size()).any(helps):
			live.job.idle = 0.0          # his keys pick a vehicle right now

## Somebody picked this vehicle. It goes to whoever needs it; a wrong pick only honks.
func _choose(unit: Unit) -> void:
	for call in ringing():
		if call.def.vehicle == unit.vehicle and unit.free_to_go():
			_send(unit, call)
			return
	_desk.honk(unit)
	for call in ringing():
		_desk.blink(unit_for(call))

func unit_for(call: Call) -> Unit:
	for unit in units:
		if unit.vehicle == call.def.vehicle:
			return unit
	return null

## A call nobody answers: first the right vehicle blinks, then it goes by itself.
func _help_out(delta: float) -> void:
	for call in ringing():
		var before := call.waited
		call.waited += delta
		var blink := BLINK.y if _grown_up else BLINK.x
		if floori(before / blink) == 0 and floori(call.waited / blink) == 1:
			_desk.blink(unit_for(call))
		var unit := unit_for(call)
		if call.waited > (GOES.y if _grown_up else GOES.x) and unit.free_to_go():
			sent_alone += 1
			_send(unit, call)

func _send(unit: Unit, call: Call) -> void:
	sent += 1
	_quiet = 0.0
	call.step = Step.ON_THE_WAY
	call.unit = unit
	unit.call = call
	if unit.trip == Trip.HOME:
		_drive_out(unit, call)
	unit.trip = Trip.OUT
	var kart := unit.explorer.kart
	var box := kart.visual.outline()
	var alone := units.all(func(other: Unit) -> bool: return other == unit or other.trip != Trip.OUT)
	kart.visual.add_child(BlueLight.new(box.end.y, box.size.x, alone, unit.vehicle in HELPERS))
	call.job.explorers = [unit.explorer]
	_set_off(unit)
	_desk.sent(unit, call)
	_log("SEND", call)

func _drive_out(unit: Unit, call: Call) -> void:
	var e := Explorer.new()
	e.source = InputSource.new()        # nobody's hands: the pull along the way drives
	e.control_mode = Game.ControlMode.KID
	e.player_index = 0
	e.color = Game.players[0].color()
	e.display_name = unit.vehicle
	unit.home = call.def.home_transform().origin
	var side := 0.0
	for other in explorers:
		if other.kart.ground_position().distance_to(unit.home) < 4.5:
			side = 3.8
	_seat(e, unit.seat[0], unit.seat[1], call.def.home_transform(side))
	explorers.append(e)
	unit.explorer = e

func _set_off(unit: Unit) -> void:
	var job := unit.call.job
	unit.explorer.kart.class_factor = Game.SPEED_FACTOR[Game.speed_class] * job.speed_share(job.stop)
	var light := unit.explorer.kart.visual.get_node_or_null("BlueLight") as BlueLight
	if light:
		light.sound(job.siren(job.stop))
	_hit_the_road(unit, unit.call.ways[job.stop])
	job.set_off()

func _hit_the_road(unit: Unit, field: PackedInt32Array) -> void:
	unit.field = field
	unit.since = 0.0
	var e := unit.explorer
	e.kart.frozen = false
	e.assist.pull_hand = Rescue.PULL
	e.assist.clear()
	e.reset_tracking()

func _tick_unit(unit: Unit, delta: float) -> void:
	if unit.explorer == null or unit.trip == Trip.THERE:
		return
	unit.since += delta
	var e := unit.explorer
	e.assist.guide = map.direction(unit.field, e.kart.ground_position())
	e.assist.insist = clampf((unit.since - Rescue.INSIST_AFTER) / Rescue.INSIST_RAMP, 0.0, 1.0) * Rescue.INSIST_MAX
	e.tick(delta)
	if e.assist.wants_reset:
		_rescue(e)
	var at := e.kart.ground_position()
	if unit.trip == Trip.OUT:
		var job := unit.call.job
		job.drive(delta)
		var there := unit.call.def.doorstep(job.stop)
		if unit.since > 1.0 and Vector2(at.x - there.x, at.z - there.z).length() < Rescue.ARRIVE:
			_arrive(unit)
	elif unit.since > 1.0 and Vector2(at.x - unit.home.x, at.z - unit.home.z).length() < Rescue.HOME_RADIUS:
		_park(unit)

func _arrive(unit: Unit) -> void:
	unit.trip = Trip.THERE
	unit.call.step = Step.THERE
	var kart := unit.explorer.kart
	kart.frozen = true
	kart.intent.clear()
	var light := kart.visual.get_node_or_null("BlueLight") as BlueLight
	if light:
		light.sound(false)
	_log("THERE", unit.call)

func _park(unit: Unit) -> void:
	explorers.erase(unit.explorer)
	unit.explorer.kart.queue_free()
	unit.explorer = null
	unit.trip = Trip.HOME
	_desk.home(unit)

# --- The job on the screen -----------------------------------------------------------------

func _tick_live(delta: float) -> void:
	if live:
		if not live.job.finished:
			live.job.run(delta)
		else:
			_job_done()
		return
	_live_wait += delta
	if _live_wait < WATCH:
		return
	for call in calls:
		if call.step == Step.THERE:
			_go_live(call)
			return

func _go_live(call: Call) -> void:
	live = call
	call.step = Step.LIVE
	var kart := call.unit.explorer.kart
	kart.place(call.def.scene_transform(call.job.stop) * call.job.parking(0, 1))
	kart.frozen = true
	kart.intent.clear()
	call.job.fresh(1)
	_desk.cut()
	call.job.start()
	_desk.live(call)
	_log("LIVE", call)

func _job_done() -> void:
	var call := live
	var job := call.job
	var unit := call.unit
	live = null
	_live_wait = 0.0
	_shot = ""
	_desk.cut()
	job.leave()
	if job.stop + 1 < job.stops():       # on to the second place (the hospital)
		job.stop += 1
		call.step = Step.ON_THE_WAY
		unit.trip = Trip.OUT
		_turn_to(unit, call.ways[job.stop])
		_set_off(unit)
		return
	call.step = Step.DONE
	done += 1
	unit.trip = Trip.BACK
	unit.explorer.kart.class_factor = Game.SPEED_FACTOR[Game.speed_class]
	var light := unit.explorer.kart.visual.get_node_or_null("BlueLight")
	if light:
		light.name = "Off"
		light.queue_free()
	if unit.explorer.kart.visual.driver:
		unit.explorer.kart.visual.driver.set_cheering(false)
	_turn_to(unit, call.way_home)
	_hit_the_road(unit, call.way_home)
	_turn_the_day(float(done) / calls.size())
	_desk.helped(call)
	StickerPop.show_new(self, Game.earn(["mission_" + call.def.id]), 1.2)
	if done == 1:
		Game.dispatch_begun()
	_log("DONE", call)

func _turn_to(unit: Unit, field: PackedInt32Array) -> void:
	var from := unit.explorer.kart.ground_position()
	var way := map.direction(field, from, 8)
	if way == Vector3.ZERO:
		way = Vector3.FORWARD
	unit.explorer.kart.place(Transform3D(Basis.looking_at(-way, Vector3.UP), from))

## The day goes by with the calls: after the last one the lamps are on.
func _turn_the_day(u: float) -> void:
	var air := world.get_node_or_null("Atmosphere") as Atmosphere
	if air == null:
		return
	air.turn_to_evening(u)
	_desk.turn_to_evening(u)
	if u >= 0.8 and _headlights == null:
		_headlights = Headlights.new()
		world.add_child(_headlights)
		(world.get_node("QuartersLife") as TownQuartersLife).evening_falls()

func _feierabend() -> void:
	state = State.ENDING
	_ending = 0.0
	_desk.rest()
	UiKit.play(self, "fanfare", -4.0)

func _tick_evening(delta: float) -> void:
	_ending += delta
	if not _sleepy:
		if _ending < EVENING_WAIT and units.any(func(unit: Unit) -> bool: return unit.trip != Trip.HOME):
			return
		_sleepy = true
		_ending = 0.0
		Music.stop(2.5)
		UiKit.play(self, "sleepy", -3.0)
		_desk.good_night()
	elif _ending > 5.0:
		state = State.NIGHT
		_night.open()
		Music.play("lullaby", 1.5)

## The vehicles drive by themselves here: no need to go slowly.
func _drive_speed() -> float:
	return Game.SPEED_FACTOR[Game.speed_class]

func _log(what: String, call: Call) -> void:
	if Game.smoke:
		print("SMOKE   %5.1fs %s %s" % [play_time, what, call.def.id])

# --- What the screen shows between two jobs ------------------------------------------------

func _process(delta: float) -> void:
	if live or not map.is_ready():
		return
	var shot := "town"
	var follow: Unit = null
	var calling := ringing()
	if state == State.ENDING:
		shot = "evening"
	elif not calling.is_empty() and calling.back().waited < 7.0:
		shot = calling.back().def.id
	else:
		for unit in units:
			if unit.explorer and unit.trip in [Trip.OUT, Trip.THERE] and (follow == null or unit.since < follow.since):
				follow = unit
		if follow:
			shot = "on the way " + follow.vehicle
	if shot != _shot:
		_shot = shot
		_eye = Vector3.INF
		_desk.cut()
	if follow:
		_ride_along(follow.explorer.kart, delta)
	elif shot == "town" or shot == "evening":
		var turn := play_time * 0.05
		stage.look(Vector3(sin(turn) * 92.0, 46.0, cos(turn) * 82.0), Vector3(0, 2, 0), 42.0)
	else:
		var call: Call = calling.back()
		var view := call.job.picture()
		var scene := call.def.scene_transform(call.job.picture_stop())
		var near := smoothstep(0.0, 6.0, call.waited) * 0.16      # it moves in slowly
		stage.look(scene * view[0].lerp(view[1], near), scene * view[1], 42.0)

## Behind the vehicle, a little to the side, from above.
func _ride_along(kart: Kart, delta: float) -> void:
	var at := kart.container.get_global_transform_interpolated()
	var ahead := at.basis.z.normalized()
	var eye := at.origin - ahead * 6.0 + at.basis.x.normalized() * 2.2 + Vector3.UP * 3.1
	var look := at.origin + ahead * 3.0 + Vector3.UP * 1.1
	var ease_in := 1.0 if _eye == Vector3.INF else 1.0 - exp(-4.0 * delta)
	_eye = eye if _eye == Vector3.INF else _eye.lerp(eye, ease_in)
	_look = _look.lerp(look, ease_in)
	stage.look(_eye, _look, 44.0)

# --- Pause ---------------------------------------------------------------------------------

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected or state != State.PLAYING or _pause.visible:
		return
	var sources: Array[InputSource] = []
	for cfg in Game.players:
		sources.append(cfg.source)
	if SplitScreen.is_players_pad(sources, device):
		_pause.open()
