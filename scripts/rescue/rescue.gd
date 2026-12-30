class_name Rescue extends Explore
## The "Einsatz" mode (Kiez-Einsatz): rescue missions in Spielzeugstadt. The phone rings, he picks
## the vehicle that can help, drives there with blue lights along a glowing trail, does the job with
## the two keys he steers with, and drives home. After the last mission the garage closes and the
## town sleeps. An evening is one mission per vehicle, the next time another one. No timer, no score, no losing. The phone, the
## garage and the drive go on by themselves; the job itself waits for him (RescueJob).
##
## Missions are data (data/missions, MissionDef); what there is to do is a RescueJob. The town, the
## vehicles, the floor map and the steering help come from Entdecken (Explore).
## The headless checks live in RescueSmoke.

enum Phase { CALL, GARAGE, DRIVE, JOB, HOME, PARK, EVENING }

const TOWN := TownLandmarks.TOWN
const ARRIVE := 11.0             ## metres from the scene's doorstep (flat) that count as "there"
const HOME_RADIUS := 10.0
const SECOND := {"paper_polizei": "paper_motorrad"}   ## what the second player drives with it
const PULL := 0.6                ## steering of the gentle pull, stick at rest (Entdecken: 0.22)
const WORD_SECONDS := 7.0
const INSIST_AFTER := 35.0       ## seconds of one drive (they take 15 to 37) before the way slowly wins
const INSIST_RAMP := 18.0        ## over a held stick ...
const INSIST_MAX := 0.75         ## ... but never quite
const WIPE := 0.28               ## seconds to dark, and back

var missions: Array[MissionDef] = []
var jobs: Array[RescueJob] = []
var phase := Phase.CALL
var current := 0                 ## index of the running mission
var done := 0
var phase_time := 0.0
var drive_seconds := 0.0

var _stage: RescueStage
var _word: Label                 ## where to go, at the start of a drive
var _call: RescueCall
var _garage: RescueGarage
var _wipe := ColorRect.new()
var _wiping := false
var _trails: Array[WayTrail] = []
var _to_scene: Array[Array] = []         ## per mission, per place: the floor map's way there
var _to_lost := PackedInt32Array()       ## the way back to somebody left behind
var _lost_at := Vector3.INF
var _to_home: Array[PackedInt32Array] = []
var _pictures: Array[Texture2D] = []
var _headlights: Headlights              ## on the last drive, when it gets dark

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
	if seat > 0:
		vehicle = SECOND.get(vehicle, vehicle)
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
	missions = Game.evening_missions()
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
	_garage = RescueGarage.new(missions.size(), missions[0].fleet if not missions.is_empty() else "helpers")
	overlay.add_child(_garage)
	_wipe.color = Color(UiKit.INK, 0.0)
	_wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(_wipe)
	_word = MenuStyle.shadowed(UiKit.label("", 52, Color.WHITE, 16, UiKit.INK))
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_word.offset_top = 40
	_word.theme = UiKit.theme()
	_word.visible = false
	overlay.add_child(_word)
	_night = GoodNight.new()
	overlay.add_child(_night)
	_pause = PauseMenu.new()
	overlay.add_child(_pause)
	_call.answered.connect(func() -> void: _change(_choose))
	_garage.picked.connect(func() -> void: _change(_drive_off))
	_garage.parked.connect(_after_parking)
	_garage.asleep.connect(_sleep)

func _with_doors() -> bool:
	return false

## Its scenes are lit for the day.
func _weather() -> Atmosphere.Weather:
	return Atmosphere.Weather.OWN

func _build_map() -> void:
	super()
	for def in missions:
		var ways := []
		for k in jobs[_to_scene.size()].stops():
			ways.append(map.field_to(def.doorstep(k)))
		_to_scene.append(ways)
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
	_word.visible = next in [Phase.DRIVE, Phase.HOME]
	if _word.visible:
		_word.text = "Folgt den Pfeilen zum Einsatz!" if next == Phase.DRIVE else "Geschafft! Folgt den Pfeilen nach Hause!"
		get_tree().create_timer(WORD_SECONDS, false).timeout.connect(func() -> void:
			if phase_time > WORD_SECONDS - 0.5:
				_word.visible = false)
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

## The day goes by with the missions: the last one is at sunset, with lamps and headlights on.
func _turn_the_day() -> void:
	var u := float(current) / (missions.size() - 1) if missions.size() > 1 else 0.0
	if Game.smoke_args.has("dusk"):
		u = clampf(float(Game.smoke_args["dusk"]), 0.0, 1.0)
	var air := world.get_node_or_null("Atmosphere") as Atmosphere
	if air == null or u <= 0.0:
		return
	air.turn_to_evening(u)
	_garage.turn_to_evening(u)
	if u >= 1.0 and _headlights == null:
		_headlights = Headlights.new()
		world.add_child(_headlights)
		(world.get_node("QuartersLife") as TownQuartersLife).evening_falls()

func _ring() -> void:
	_turn_the_day()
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
		e.kart.visual.add_child(BlueLight.new(box.end.y, box.size.x, e.player_index == 0, mission().fleet == "helpers"))
	_own_engines()
	_set_off()

## The drive to the job's next place begins.
func _set_off() -> void:
	var job := jobs[current]
	_lost_at = Vector3.INF
	for e in explorers:
		e.kart.class_factor = _drive_speed() * job.speed_share(job.stop)
		var light := e.kart.visual.get_node_or_null("BlueLight") as BlueLight
		if light:
			light.sound(job.siren(job.stop))
		_hit_the_road(e, _to_scene[current][job.stop])
	job.set_off()

func _side(e: Explorer) -> float:
	return 0.0 if explorers.size() < 2 else (-1.9 if e.player_index == 0 else 1.9)

func _hit_the_road(e: Explorer, field: PackedInt32Array) -> void:
	e.kart.frozen = false
	e.source.swallow_held()
	e.assist.pull_hand = PULL
	e.assist.clear()
	e.reset_tracking()
	views[e.player_index].attach(e.kart)
	if map.is_ready():
		_trails[e.player_index].follow(e.kart, map, field)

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
		e.kart.place(mission().scene_transform(jobs[current].stop) * spot)
		e.kart.frozen = true
		e.kart.intent.clear()
		var siren := e.kart.visual.get_node_or_null("BlueLight") as BlueLight
		if siren:
			siren.sound(false)
	jobs[current].fresh(explorers.size())
	jobs[current].start()

## The job at this place is done: on to the next one, or home.
func _drive_on() -> void:
	var job := jobs[current]
	_stage.close()
	job.leave()
	if job.stop + 1 < job.stops():
		job.stop += 1
		_enter(Phase.DRIVE)
		for e in explorers:
			_turn_to(e, _to_scene[current][job.stop])
		_set_off()
		return
	_enter(Phase.HOME)
	var stickers: Array[String] = ["mission_" + mission().id]
	for e in explorers:
		stickers.append_array(Album.seat_stickers(e.kart.visual.kart_def, e.kart.visual.driver_def))
	StickerPop.show_new(self, Game.family.earn(stickers), 1.2)
	for e in explorers:
		e.kart.class_factor = _drive_speed()
		_turn_to(e, _to_home[current])
		var siren := e.kart.visual.get_node_or_null("BlueLight")
		if siren:
			siren.queue_free()
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(false)
		_hit_the_road(e, _to_home[current])

## Turns a parked vehicle to where it has to go.
func _turn_to(e: Explorer, field: PackedInt32Array) -> void:
	var from := e.kart.ground_position()
	var way := map.direction(field, from, 8) if map.is_ready() else Vector3.ZERO
	if way == Vector3.ZERO:
		way = Vector3.FORWARD
	e.kart.place(Transform3D(Basis.looking_at(-way, Vector3.UP), from))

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
	if done == 1:
		Game.evening_begun()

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
	if _headlights:
		_headlights.strength = 1.0 if phase in [Phase.DRIVE, Phase.HOME] else 0.0
		_headlights.follow(explorers.map(func(e: Explorer) -> Kart: return e.kart))
	match phase:
		Phase.DRIVE, Phase.HOME:
			_tick_drive(delta)
		Phase.JOB:
			var job := jobs[current]
			for i in explorers.size():
				var held := explorers[i].source.read(explorers[i].control_mode)
				job.keys[i] = held.steer
				if held.horn:
					explorers[i].kart.honk()
			if not job.finished:
				job.run(delta)
			elif not _wiping:
				_change(_drive_on)

func _tick_drive(delta: float) -> void:
	for e in explorers:
		var guide := _guide(e)
		e.assist.guide = guide
		e.assist.insist = clampf((phase_time - INSIST_AFTER) / INSIST_RAMP, 0.0, 1.0) * INSIST_MAX
		var bot := e.source as ExploreBot
		if bot:
			bot.guide = guide
		e.tick(delta)
		if e.assist.wants_reset:
			_rescue(e)
	if phase == Phase.DRIVE:
		jobs[current].drive(delta)
		_watch_lost()
	_soft_bumps()
	if _wiping or phase_time < 1.0:
		return
	var there := mission().doorstep(jobs[current].stop) if phase == Phase.DRIVE else mission().home_transform().origin
	if _lost_at == Vector3.INF and _somebody_at(there, ARRIVE if phase == Phase.DRIVE else HOME_RADIUS):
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
	return map.direction(_way(), e.kart.ground_position())

## The way everybody follows right now.
func _way() -> PackedInt32Array:
	if phase != Phase.DRIVE:
		return _to_home[current]
	return _to_scene[current][jobs[current].stop] if _lost_at == Vector3.INF else _to_lost

## Somebody was left behind (the baby dinosaur): the trail and the pull lead back there.
func _watch_lost() -> void:
	var at := jobs[current].lost()
	if at.is_equal_approx(_lost_at) or (at == Vector3.INF) == (_lost_at == Vector3.INF):
		return
	_lost_at = at
	if at != Vector3.INF:
		_to_lost = map.field_to(at)
	for e in explorers:
		_trails[e.player_index].follow(e.kart, map, _way())
