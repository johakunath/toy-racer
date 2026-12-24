class_name Rescue extends Explore
## The "Einsatz" mode (Kiez-Einsatz): rescue missions in Spielzeugstadt. The phone rings, he picks
## the vehicle that can help, drives there with blue lights along a glowing trail, does the job with
## the two keys he steers with, and drives home. After the last mission the garage closes and the
## town sleeps. No timer, no score, no losing; nothing waits for a press.
##
## Missions are data (data/missions, MissionDef); what there is to do is a RescueJob. The town, the
## vehicles, the floor map and the steering help come from Entdecken (Explore).
## The headless checks live in RescueSmoke.

enum Phase { CALL, GARAGE, DRIVE, JOB, HOME, PARK, EVENING }

const TOWN := "spielzeugstadt"
const ARRIVE := 11.0             ## metres from the scene's doorstep (flat) that count as "there"
const HOME_RADIUS := 10.0
const PULL := 0.6                ## steering of the gentle pull, stick at rest (Entdecken: 0.22)
const WIPE := 0.28               ## seconds to dark, and back

var missions: Array[MissionDef] = []
var jobs: Array[RescueJob] = []
var phase := Phase.CALL
var current := 0                 ## index of the running mission
var done := 0
var phase_time := 0.0
var drive_seconds := 0.0

var _stage: RescueStage
var _call: RescueCall
var _garage: RescueGarage
var _wipe := ColorRect.new()
var _wiping := false
var _trails: Array[WayTrail] = []
var _to_scene: Array[PackedInt32Array] = []
var _to_home: Array[PackedInt32Array] = []
var _pictures: Array[Texture2D] = []

func _ready() -> void:
	super()
	Game.mode = Game.Mode.RESCUE
	_ring()

func _world_def() -> WorldDef:
	return Game.world_by_id(TOWN)

func _add_smoke() -> void:
	add_child(RescueSmoke.new(self))

## What a player sits in for a mission: [KartDef, DriverDef]. `own`: the driver he picked; a toy
## vehicle cannot sit in another vehicle, so then a plush animal drives.
static func seat_for(vehicle: String, own: DriverDef, seat := 0) -> Array:
	for driver in Game.drivers:
		if driver.id == vehicle:
			return [Game.karts[0], driver]
	var kart := Game.kart_by_id(vehicle)
	if own and not own.is_vehicle:
		return [kart, own]
	var plush: Array[DriverDef] = []
	for driver in Game.drivers:
		if not driver.is_vehicle:
			plush.append(driver)
	return [kart, plush[seat % plush.size()] if not plush.is_empty() else null]

# --- Setup ---------------------------------------------------------------------------------

## No lost things here: the scenes of the missions stand in the town instead.
func _spawn_things() -> void:
	missions = Game.missions.duplicate()
	for def in missions:
		var job := RescueJob.make(def)
		world.add_child(job)
		job.build()
		jobs.append(job)
		_pictures.append(null)

func _build_views() -> void:
	super()
	_stage = RescueStage.new(get_node("Screens") as Control)
	add_child(_stage)
	for e in explorers:
		var trail := WayTrail.new(e.player_index, e.color)
		world.add_child(trail)
		_trails.append(trail)
	for job in jobs:
		job.stage = _stage
		job.explorers = explorers

func _build_overlay() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	_call = RescueCall.new(self)
	overlay.add_child(_call)
	_garage = RescueGarage.new(missions.size())
	overlay.add_child(_garage)
	_wipe.color = Color(UiKit.INK, 0.0)
	_wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_wipe)
	_night = GoodNight.new()
	overlay.add_child(_night)
	_pause = PauseMenu.new()
	overlay.add_child(_pause)
	_call.answered.connect(func() -> void: _change(_choose))
	_garage.picked.connect(func() -> void: _change(_drive_off))
	_garage.parked.connect(_after_parking)
	_garage.asleep.connect(_sleep)

func _build_map() -> void:
	super()
	for def in missions:
		var doorstep := def.scene_transform() * Vector3(0, 0, def.arrive_distance)
		_to_scene.append(map.field_to(doorstep))
		_to_home.append(map.field_to(def.home_transform().origin))

# --- The round -----------------------------------------------------------------------------

## The bubble is up (for the checks).
func call_told() -> bool:
	return _call.telling()

func mission() -> MissionDef:
	return missions[current]

func _enter(next: Phase) -> void:
	phase = next
	phase_time = 0.0
	if Game.smoke:
		print("SMOKE   %5.1fs %s %s" % [play_time, Phase.keys()[next], mission().id if current < missions.size() else ""])

## Darkens the screen, changes the scene, and lightens it again.
func _change(what: Callable) -> void:
	if _wiping:
		return
	_wiping = true
	var tween := create_tween()
	tween.tween_property(_wipe, "color:a", 1.0, WIPE)
	tween.tween_callback(what)
	tween.tween_interval(0.06)
	tween.tween_property(_wipe, "color:a", 0.0, WIPE)
	tween.tween_callback(func() -> void: _wiping = false)

func _ring() -> void:
	_enter(Phase.CALL)
	_stage.draw_halves(false)
	for e in explorers:
		e.kart.frozen = true
		e.kart.intent.clear()
	jobs[current].alarm()
	_call.open(mission(), jobs[current], explorers)
	Music.play_world(TOWN)

func _choose() -> void:
	_enter(Phase.GARAGE)
	_pictures[current] = _call.snapshot()
	_call.close()
	_garage.choose(mission().vehicle, _pictures[current], explorers)

func _drive_off() -> void:
	_enter(Phase.DRIVE)
	_garage.close()
	_stage.draw_halves(true)
	for e in explorers:
		var own := Game.players[e.player_index].driver
		var seat := seat_for(mission().vehicle, own, e.player_index)
		_seat(e, seat[0], seat[1], mission().home_transform(_side(e)))
		var box := e.kart.visual.outline()
		e.kart.visual.add_child(BlueLight.new(box.end.y, box.size.x, e.player_index == 0))
		_hit_the_road(e, _to_scene)
	_own_engines()

func _side(e: Explorer) -> float:
	return 0.0 if explorers.size() < 2 else (-1.9 if e.player_index == 0 else 1.9)

func _hit_the_road(e: Explorer, fields: Array[PackedInt32Array]) -> void:
	e.kart.frozen = false
	e.source.swallow_held()
	e.assist.pull_hand = PULL
	e.assist.clear()
	e.reset_tracking()
	views[e.player_index].attach(e.kart)
	if map.is_ready():
		_trails[e.player_index].follow(e.kart, map, fields[current])

func _own_engines() -> void:
	if explorers.size() < 2:
		return
	var karts: Array[Kart] = []
	for e in explorers:
		karts.append(e.kart)
	SplitScreen.own_engines(karts)

func _arrive() -> void:
	drive_seconds += phase_time
	_enter(Phase.JOB)
	for e in explorers:
		_trails[e.player_index].stop()
		var spot := jobs[current].parking(e.player_index, explorers.size())
		e.kart.place(jobs[current].global_transform * spot)
		e.kart.frozen = true
		e.kart.intent.clear()
		var siren := e.kart.visual.get_node_or_null("BlueLight") as BlueLight
		if siren:
			siren.quiet()
	jobs[current].steer.resize(explorers.size())
	jobs[current].steer.fill(0.0)
	jobs[current].start()

func _drive_home() -> void:
	_enter(Phase.HOME)
	_stage.close()
	jobs[current].leave()
	for e in explorers:
		var from := e.kart.ground_position()
		var way := map.direction(_to_home[current], from, 8) if map.is_ready() else Vector3.FORWARD
		if way == Vector3.ZERO:
			way = Vector3.FORWARD
		e.kart.place(Transform3D(Basis.looking_at(-way, Vector3.UP), from))
		var siren := e.kart.visual.get_node_or_null("BlueLight")
		if siren:
			siren.queue_free()
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(false)
		_hit_the_road(e, _to_home)

func _park() -> void:
	drive_seconds += phase_time
	_enter(Phase.PARK)
	_stage.draw_halves(false)
	for e in explorers:
		_trails[e.player_index].stop()
		e.kart.frozen = true
		e.kart.intent.clear()
	_garage.come_home(mission().vehicle, done, _pictures[current], explorers)
	done += 1

func _after_parking() -> void:
	if done < missions.size():
		_change(func() -> void:
			_garage.close()
			current += 1
			_ring())
		return
	# Feierabend.
	_enter(Phase.EVENING)
	state = State.ENDING
	Music.stop(2.0)
	UiKit.play(self, "sleepy", -3.0)
	_garage.good_night(explorers)

func _sleep() -> void:
	state = State.NIGHT
	_night.open()
	Music.play("lullaby", 1.5)

# --- Main loop -----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not map.is_ready():
		_build_map()
	play_time += delta
	phase_time += delta
	match phase:
		Phase.DRIVE, Phase.HOME:
			_tick_drive(delta)
		Phase.JOB:
			var job := jobs[current]
			for i in explorers.size():
				var held := explorers[i].source.read(explorers[i].control_mode)
				job.steer[i] = held.steer
				if held.horn:
					explorers[i].kart.honk()
			if not job.finished:
				job.tick(delta)
			elif not _wiping:
				_change(_drive_home)

func _tick_drive(delta: float) -> void:
	for e in explorers:
		var guide := _guide(e)
		e.assist.guide = guide
		var bot := e.source as ExploreBot
		if bot:
			bot.guide = guide
		e.tick(delta)
		if e.assist.wants_reset:
			_rescue(e)
	_soft_bumps()
	if _wiping or phase_time < 1.0:
		return
	var there := mission().scene_transform() * Vector3(0, 0, mission().arrive_distance) if phase == Phase.DRIVE else mission().home_transform().origin
	if _somebody_at(there, ARRIVE if phase == Phase.DRIVE else HOME_RADIUS):
		_change(_arrive if phase == Phase.DRIVE else _park)

## Is the player there whose drive it is? A kid's own arrival counts, not dad's (dad waits, he
## can); without a kid the first one there.
func _somebody_at(there: Vector3, radius: float) -> bool:
	var kids := explorers.any(func(e: Explorer) -> bool: return e.assist.kid)
	for e in explorers:
		var p := e.kart.ground_position()
		if Vector2(p.x - there.x, p.z - there.z).length() < radius and (e.assist.kid or not kids):
			return true
	return false

func _guide(e: Explorer) -> Vector3:
	if not map.is_ready():
		return Vector3.ZERO
	var fields := _to_scene if phase == Phase.DRIVE else _to_home
	return map.direction(fields[current], e.kart.ground_position())
