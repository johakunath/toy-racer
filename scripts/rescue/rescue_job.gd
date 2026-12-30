class_name RescueJob extends Node3D
## What there is to do at a mission's scene. The node stands at the scene (x to the right as seen
## from the street, z toward the street). Built when the town loads, so smoke and callers can be
## seen from afar. The Kiez-Einsatz (Rescue) parks the vehicles, shows the big stage and calls
## run() until `finished`. A job never fails, but it is his work: nothing gets done without his keys
## (since 29 Dec 2026; before, everything went by itself after a moment). While it waits for him,
## the stage shows which keys to press.

## job id in MissionDef -> script
const BUSY := 1.3                  ## seconds a press keeps the water running, the brush rubbing ...
const SETTLE := 1.0                ## ... and helps his thing onto the goal, once it is nearly there
const AWAY := 6.0                  ## a second player who does nothing for so long: the other one's keys move both
const HINT_AFTER := 4.0            ## seconds without a press until the stage shows the keys
const KINDS := {"hose": "res://scripts/rescue/hose_job.gd", "plaster": "res://scripts/rescue/plaster_job.gd", "follow": "res://scripts/rescue/follow_job.gd",
	"ladder": "res://scripts/rescue/ladder_job.gd", "ducks": "res://scripts/rescue/ducks_job.gd", "brush": "res://scripts/rescue/brush_job.gd",
	"dig": "res://scripts/rescue/dig_job.gd", "pull": "res://scripts/rescue/pull_job.gd", "catch": "res://scripts/rescue/catch_job.gd",
	"rocket": "res://scripts/rescue/rocket_job.gd", "scarf": "res://scripts/rescue/scarf_job.gd", "search": "res://scripts/rescue/search_job.gd",
	"heli": "res://scripts/rescue/heli_job.gd", "lights": "res://scripts/rescue/lights_job.gd", "foam": "res://scripts/rescue/foam_job.gd",
	"pit": "res://scripts/rescue/pit_job.gd", "mixer": "res://scripts/rescue/mixer_job.gd", "crane": "res://scripts/rescue/crane_job.gd",
	"egg": "res://scripts/rescue/egg_job.gd", "flowers": "res://scripts/rescue/flower_job.gd", "neck": "res://scripts/rescue/neck_job.gd",
	"pump": "res://scripts/rescue/pump_job.gd", "tow": "res://scripts/rescue/tow_job.gd", "tree": "res://scripts/rescue/tree_job.gd",
	"crash": "res://scripts/rescue/crash_job.gd"}
const MODEL := "res://assets/models/rescue/%s.glb"

var mission: MissionDef
var stage: RescueStage
var explorers: Array[Explorer] = []
var keys: Array[float] = []        ## what each player holds right now: -1 left .. +1 right (set before run())
var steer: Array[float] = []       ## the same, with the other one's keys for a player who is away
var idle := 0.0                    ## seconds since anybody pressed anything
var worked := 0.0                  ## seconds at this place so far
var asks := false                  ## this tick something waited for a key
var goals := PackedFloat32Array()  ## how far each player's goal was (helped); NAN = just press (JobBot)
var finished := false
var stop := 0                      ## which place we are at, or on the way to (0 = the first)
var _tints := {}
var _away := PackedFloat32Array()      ## seconds each player has pressed nothing himself
var _resting := PackedFloat32Array()   ## seconds nothing has moved each player's thing
var _confetti: Array[Dictionary] = []
var _flutter := 0.0
var _doubles: Array[KartVisual] = []
var there: Node3D                  ## the second place's own space (null without one)

static func make(def: MissionDef) -> RescueJob:
	var job := (load(KINDS[def.job]) as GDScript).new() as RescueJob
	job.mission = def
	job.name = "Job_%s" % def.id
	job.transform = def.scene_transform()
	return job

## Builds the scene in the town (called once, before the floor map is made).
func build() -> void:
	if stops() > 1:
		there = Node3D.new()
		there.name = "There"
		add_child(there)
		there.global_transform = mission.scene_transform(1)

## How many places the job has (2: the ambulance drives on to the hospital).
func stops() -> int:
	return 1

## Which place the phone's picture shows.
func picture_stop() -> int:
	return 0

## Driving to place `leg`: with the siren? How fast, as a share of the usual?
func siren(_leg: int) -> bool:
	return true

func speed_share(_leg: int) -> float:
	return 1.0

## The drive to the next place begins; then every tick on the way.
func set_off() -> void:
	pass

func drive(_delta: float) -> void:
	pass

## Somebody was left behind on the way: where (INF = nobody). The trail then leads back there.
func lost() -> Vector3:
	return Vector3.INF

## Someone has called: the trouble starts (it can be seen from the street).
func alarm() -> void:
	pass

## The picture in the phone's bubble: [camera at, looking at] in the job's space.
func picture() -> Array[Vector3]:
	return [Vector3(0, 5, 20), Vector3(0, 4, 0)]

## Where player `index` of `count` parks for the job, in the job's space.
func parking(_index: int, _count: int) -> Transform3D:
	return Transform3D.IDENTITY

## The vehicles are parked: opens the stage.
func start() -> void:
	finished = false

## One step of the job with `players` pairs of hands; the caller fills `keys` first.
func run(delta: float) -> void:
	if Game.smoke:
		JobBot.play(self, delta)
	steer.resize(keys.size())
	_away.resize(keys.size())
	_resting.resize(keys.size())
	goals.resize(keys.size())
	goals.fill(NAN)
	var awake := -1
	idle += delta
	worked += delta
	for i in keys.size():
		_away[i] = 0.0 if absf(keys[i]) > 0.15 else _away[i] + delta
		if _away[i] == 0.0:
			idle = 0.0
		if _away[i] < AWAY and (awake < 0 or _away[i] < _away[awake]):
			awake = i
	for i in keys.size():
		steer[i] = keys[awake] if awake >= 0 and _away[i] >= AWAY else keys[i]
		_resting[i] = 0.0 if absf(steer[i]) > 0.15 else _resting[i] + delta
	asks = false
	tick(delta)
	stage.show_keys(asks and idle > HINT_AFTER and not finished)
	stage.show_line("" if finished else JobText.line(mission.job, moment()))

## Nobody has pressed anything yet: at the start of the job at each place.
func fresh(players: int) -> void:
	keys.resize(players)
	keys.fill(0.0)
	steer.resize(players)
	steer.fill(0.0)
	_away.resize(players)
	_away.fill(0.0)
	_resting.resize(players)
	_resting.fill(BUSY)
	idle = 0.0
	worked = 0.0

func tick(_delta: float) -> void:
	finished = true

## The vehicles drive on or home: what is left of the scene.
func leave() -> void:
	for e in explorers:
		e.kart.visual.scale = Vector3.ONE
		e.kart.visible = true
	for twin in _doubles:
		twin.queue_free()
	_doubles.clear()

## What is going on right now, for the checks' pictures.
func moment() -> String:
	return ""

# --- Helpers ---------------------------------------------------------------------------------

func model(id: String, size := 1.0, at := Vector3.ZERO, parent: Node3D = null) -> Node3D:
	var node := (load(MODEL % id) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * size
	node.position = at
	(parent if parent else self as Node3D).add_child(node)
	ToyLook.apply(node, ToyLook.Kind.KART)
	return node

## Player i's vehicle as an actor of this scene, big, free to be moved about; the parked one hides.
func double(i: int, size: float) -> KartVisual:
	var parked := explorers[i].kart.visual
	var twin := KartVisual.new()
	add_child(twin)
	twin.build(parked.kart_def, parked.driver_def, parked.paint_color)
	twin.scale = Vector3.ONE * size
	explorers[i].kart.visible = false
	_doubles.append(twin)
	return twin

## Turns a double's wheels for `metres` driven.
func roll(twin: KartVisual, metres: float) -> void:
	for wheel in twin.wheels:
		wheel.rotate_object_local(Vector3.RIGHT, twin.wheel_spin_sign * metres / (0.17 * twin.scale.x))

## A soft burst of round bits (sand, mud, crumbs) at a point of the scene; removes itself.
func burst(at: Vector3, color: Color, count := 14, size := 0.3, speed := 5.0, seconds := 0.9, fall := -14.0) -> void:
	if Surf.unseen():
		return
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.emitting = false
	bits.amount = count
	bits.lifetime = seconds
	bits.explosiveness = 0.95
	bits.direction = Vector3.UP
	bits.spread = 65.0
	bits.initial_velocity_min = speed * 0.5
	bits.initial_velocity_max = speed
	bits.gravity = Vector3(0, fall, 0)
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.2
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 1.7
	ball.radial_segments = 12
	ball.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	ball.material = mat
	bits.mesh = ball
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(0.6, 0.8))
	curve.add_point(Vector2(1, 0))
	bits.scale_amount_curve = curve
	add_child(bits)
	bits.position = at
	bits.emitting = true
	get_tree().create_timer(seconds + 0.3, false).timeout.connect(bits.queue_free)

func to_scene(p: Vector3) -> Vector3:
	return mission.scene_transform(stop) * p

func landmark(id: String) -> Node3D:
	return TownLandmarks.find(get_parent(), id)

func actor(id: String, tall: float, at: Vector3, yaw := 0.0, parent: Node3D = null) -> RescueActor:
	var one := RescueActor.new()
	one.setup(id, tall)
	one.position = at
	one.rotation.y = yaw
	(parent if parent else self as Node3D).add_child(one)
	return one

## Player i's left or right for something he moves with it.
func hand(i: int) -> float:
	asks = true
	return steer[i] if i < steer.size() else 0.0

## Is player i at work? True while he presses and a moment longer, so that tapping is enough.
func busy(i: int) -> bool:
	asks = true
	return i < _resting.size() and _resting[i] < BUSY

## Did somebody just press left or right? `was` keeps who held it before.
func press(was: Array[bool]) -> bool:
	asks = true
	var pressed := false
	for i in steer.size():
		var on := absf(steer[i]) > 0.4
		pressed = pressed or (on and not was[i])
		was[i] = on
	return pressed

## How player i's thing moves (-1 .. +1): his key. Right after he lets go it settles onto the goal,
## if it is nearly there. `off`: how far away the goal is (below 1 = nearly there).
func helped(i: int, off: float) -> float:
	# The longer it takes him, the further it settles (up to three times): it still needs his key.
	var reach := lerpf(1.0, 3.0, clampf((worked - 40.0) / 40.0, 0.0, 1.0))
	if i < goals.size():
		goals[i] = off
	var hold := hand(i)
	if absf(hold) > 0.15:
		return hold
	return clampf(off, -1.0, 1.0) * 0.6 if i < _resting.size() and _resting[i] < SETTLE and absf(off) < reach else 0.0

## Coloured paper falls over the scene; call flutter() every frame.
func rain_confetti(into: Node3D, count := 90, seed_value := 8) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for k in count:
		var bit := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.42, 0.42, 0.05)
		bit.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Game.PLAYER_COLORS[k % Game.PLAYER_COLORS.size()]
		bit.material_override = mat
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		into.add_child(bit)
		bit.position = Vector3(rng.randf_range(-15, 15), rng.randf_range(16, 34), rng.randf_range(6, 16))
		_confetti.append({"node": bit, "fall": rng.randf_range(2.2, 4.0), "spin": Vector3(rng.randf_range(-4, 4), rng.randf_range(-4, 4), 0), "phase": rng.randf() * TAU})

func flutter(delta: float) -> void:
	_flutter += delta
	for c in _confetti:
		var node: Node3D = c["node"]
		if node.position.y > 0.1:
			node.position += Vector3(sin(_flutter * 2.0 + c["phase"]) * 0.8, -c["fall"], 0) * delta
			node.rotation += (c["spin"] as Vector3) * delta

func sweep_confetti() -> void:
	for c in _confetti:
		(c["node"] as Node3D).queue_free()
	_confetti.clear()

## A sound of this scene, higher or lower than it was recorded.
func say(sound: String, db := 0.0, pitch := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://assets/sfx/%s.wav" % sound)
	player.pitch_scale = pitch
	player.volume_db = db
	player.bus = &"Effects"
	add_child(player)
	player.finished.connect(player.queue_free)
	assert((player.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED, "somebody looped the shared %s (LoopSound.of makes a copy)" % sound)
	player.play()

func tint(node: Node3D, color: Color) -> void:
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mi: MeshInstance3D in meshes:
		for i in mi.mesh.get_surface_count():
			var key := "%d:%s" % [mi.mesh.surface_get_material(i).get_instance_id(), color.to_html()]
			if not _tints.has(key):
				var mat := mi.get_active_material(i).duplicate() as BaseMaterial3D
				mat.albedo_color = color
				_tints[key] = mat
			mi.set_surface_override_material(i, _tints[key])
