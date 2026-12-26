class_name Ghost extends Node3D
## Time trial: the best drive so far comes along as a friendly see-through double of the vehicle it was
## driven with. It touches nothing and nobody hears it. This node also writes down the drive that is
## going on (GhostRun) and keeps it when it was faster.

const CLEAR := 0.5               ## how see-through it is
const HAZE := preload("res://assets/shaders/ghost.gdshader")
const TOO_NEAR := Vector2(3.0, 6.5)  ## metres from the camera: gone, all there

var run: GhostRun                ## the drive to beat, null on the first go
var beaten := false
var gap := 0.0                   ## seconds the player is behind the ghost (below zero: ahead)

var _race: Race
var _racer: Racer
var _now := GhostRun.new()
var _key := ""
var _camera: Camera3D
var _visual: KartVisual
var _meshes: Array[GeometryInstance3D] = []
var _haze: ShaderMaterial
var _here := 0.0                 ## 0 gone, 1 all there
var _bye := false

func setup(race: Race) -> void:
	name = "Ghost"
	_race = race
	_racer = race.humans[0]
	_key = GhostRun.key(Game.track.id, Game.speed_class, _racer.assist.kid)
	_now.course = "%d x %.0f m" % [Game.race_laps(), race.track.road_length()]
	_now.kart = _racer.kart_def.id if _racer.kart_def else ""
	_now.driver = _racer.driver.id if _racer.driver else ""
	_now.paint = _racer.paint
	_camera = race.find_children("*", "ChaseCamera", true, false).front()
	run = GhostRun.kept(_key, _now.course)
	if run:
		_build()

func _build() -> void:
	_visual = KartVisual.new()
	add_child(_visual)
	var who: DriverDef = null
	for def: DriverDef in Game.drivers:
		if def.id == run.driver:
			who = def
	_visual.build(Game.kart_by_id(run.kart), who, run.paint)
	_haze = ShaderMaterial.new()
	_haze.shader = HAZE
	for node in _visual.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(part.name) == "ContactShadow":
			part.hide()
			continue
		part.material_overlay = _haze
		_meshes.append(part)
	visible = false

func _physics_process(delta: float) -> void:
	if _race.state == Race.State.COUNTDOWN:
		return
	var time := _race.race_time
	if not _racer.finished:
		_now.note(time, _racer.kart.visual.global_transform, _racer.progress.distance())
	if run == null:
		return
	var before := _visual.global_position
	_visual.global_transform = run.pose(time)
	for wheel in _visual.wheels:
		wheel.rotation.x += before.distance_to(_visual.global_position) * 2.6 * _visual.wheel_spin_sign
	if _visual.driver:
		_visual.driver.animate(delta, 0.0, 0.6, 0.0)
	if not _racer.finished:
		gap = time - run.time_at(_racer.progress.distance())
	if time > run.seconds and not _bye:
		_bye = true
		if _visual.driver:
			_visual.driver.set_cheering(true)
	_here = move_toward(_here, 0.0 if time > run.seconds + 1.6 else 1.0, delta * 1.2)

func _process(_delta: float) -> void:
	if run == null:
		return
	# Between the camera and his own kart it would be in the way.
	var free := 1.0
	if _camera:
		free = smoothstep(TOO_NEAR.x, TOO_NEAR.y, _camera.global_position.distance_to(_visual.global_position + Vector3.UP * 0.6))
	var share := _here * free
	visible = share > 0.02
	for part in _meshes:
		part.transparency = 1.0 - (1.0 - CLEAR) * share
	_haze.set_shader_parameter("share", share)

## The race is over: a faster drive becomes the new ghost. True when an older one was beaten.
func finish(seconds: float) -> bool:
	_now.seconds = seconds
	beaten = run != null and seconds < run.seconds
	if (run == null or beaten) and _now.places.size() > 2:
		_now.keep(_key)
	return beaten
