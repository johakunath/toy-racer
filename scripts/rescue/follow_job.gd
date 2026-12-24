class_name FollowJob extends RescueJob
## The police's job. A baby dinosaur ran away from the museum and plays by the fountain. It comes
## to the police car hop by hop, then runs after it all the way home. When he drives too far ahead
## it sits down and calls; the glowing trail leads back to it. At the museum it hops to its mother:
## a big roar, and all the dinosaurs dance.

enum Part { PLAYING, LURE, FOLLOW, REUNION, DANCE, DONE }

const GAP := 0.6                 ## metres the baby keeps behind the police car ...
const BESIDE := 2.5              ## ... and to its right: behind it, it would stand in front of the camera
const SMALL := 0.62              ## its size on the road (in the scenes it is bigger)
const TOO_FAR := 17.0            ## of way behind: it sits down and calls
const FOUND := 7.0               ## this near again: it gets up
const RUN := 0.84                ## its top speed, as a share of the car's ...
const LEARN := 0.17              ## ... and how much faster it runs after each time it was left behind,
const RUN_MAX := 1.35            ## so that this happens once or twice and never again and again
const CRUMB := 0.5
const SLOW := 0.72               ## the police car drives gently while it leads

var part := Part.PLAYING

var _part_time := 0.0
var _time := 0.0
var _baby: RescueActor
var _mother: RescueActor
var _others: Array[RescueActor] = []
var _flyer: RescueActor
var _bubble: Node3D
var _call: Node3D
var _crumbs: Array[Vector3] = []
var _sitting := false
var _call_wait := 0.0
var _hop := 0
var _hop_wait := 0.0
var _was: Array[bool] = []
var _speed := 0.0
var _at := Vector3.ZERO          ## where it is on the car's track (it runs beside it)
var _side := 0.0
var _confetti: Array[Dictionary] = []
var lost_count := 0              ## how often it was left behind (for the checks)

func stops() -> int:
	return 2

func build() -> void:
	super()
	_baby = actor(mission.guest, mission.guest_height, Vector3(0, 0, 0), 0.4)
	_mother = actor(mission.caller, mission.caller_height, Vector3(6.6, 0, 10.0), -0.35, there)
	# What the phone shows: she thinks of her baby.
	_bubble = _think(_mother, mission.caller_height, 5.4)
	_bubble.visible = false
	_call = _think(_baby, mission.guest_height, 2.6, true)
	_call.visible = false
	for spec: Array in [["tricera", 5.0, Vector3(-11.5, 0, 9.5), 0.5], ["stego", 5.0, Vector3(13.5, 0, 9.0), -0.5], ["baby_pink", 2.2, Vector3(-3.4, 0, 8.6), 0.2], ["baby_blue", 2.2, Vector3(-0.6, 0, 8.2), 0.0]]:
		_others.append(actor(spec[0], spec[1], spec[2], spec[3], there))
	_flyer = actor("ptera", 2.6, Vector3(0, 17, 4), 0.0, there)

func alarm() -> void:
	_bubble.visible = true

func picture_stop() -> int:
	return 1

func picture() -> Array[Vector3]:
	return [Vector3(1.5, 7.0, 33.0), Vector3(2.0, 7.6, 0.0)]

func siren(leg: int) -> bool:
	return leg == 0

func speed_share(leg: int) -> float:
	return 1.0 if leg == 0 else SLOW

func parking(index: int, _count: int) -> Transform3D:
	if stop == 0:
		var side := 1.0 if index == 0 else -1.0
		return Transform3D(Basis(Vector3.UP, PI - side * 0.7), Vector3(side * 4.6, 0, 5.0))
	return Transform3D(Basis(Vector3.UP, PI + 0.6), Vector3(-9.0 - index * 5.0, 0, 15.5 - index * 1.5))

func start() -> void:
	super()
	_part_time = 0.0
	_hop = 0
	_hop_wait = 0.0
	_was.resize(explorers.size())
	_was.fill(false)
	for e in explorers:
		e.kart.visual.scale = Vector3.ONE * 1.7
	if stop == 0:
		part = Part.LURE
		stage.open(to_scene(Vector3(0, 6.0, 24)), to_scene(Vector3(0, 2.8, 0)), 38.0)
		stage.move(to_scene(Vector3(0, 3.6, 15.5)), to_scene(Vector3(0, 1.9, 1)), 38.0, 1.4)
		return
	part = Part.REUNION
	_call.visible = false
	_sitting = false
	_baby.top_level = false
	_baby.reparent(there, false)
	_baby.position = Vector3(-7.0, 0, 13.0)
	_baby.scale = Vector3.ONE
	_baby.body.position = Vector3.ZERO
	_baby.body.rotation = Vector3.ZERO
	stage.open(to_scene(Vector3(0, 9.5, 40)), to_scene(Vector3(0, 6.6, 2)), 42.0)
	stage.move(to_scene(Vector3(0, 7.6, 33)), to_scene(Vector3(0.5, 5.6, 2)), 42.0, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	_hop_wait += delta
	var pressed := press(_was)
	match part:
		Part.LURE:
			_tick_lure(pressed)
		Part.REUNION:
			_tick_reunion(pressed)
		Part.DANCE:
			if _part_time > 7.5:
				part = Part.DONE
				finished = true

# --- By the fountain -------------------------------------------------------------------------

func _tick_lure(pressed: bool) -> void:
	if _part_time < 1.6:
		return
	if (pressed and _hop_wait > 0.45) or _hop_wait > 1.3:
		_hop_wait = 0.0
		_hop += 1
		if _hop <= 3:
			_baby.hop_to(Vector3([0.8, -0.7, 0.4][_hop - 1], 0, _hop * 1.2), 1.3, 0.42, false)
			_chirp(0.0)
			explorers[0].kart.honk()
		elif _hop == 4:
			_baby.dancing = true
			UiKit.play(self, "friend_happy", -3.0)
			_hop_wait = -0.6
		else:
			_baby.stop_dancing()
			part = Part.FOLLOW
			finished = true

func _chirp(db: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://assets/sfx/dino.wav")
	player.pitch_scale = randf_range(1.9, 2.3)
	player.volume_db = db - 7.0
	player.bus = &"Effects"
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

# --- On the way ------------------------------------------------------------------------------

func leader() -> Explorer:
	for e in explorers:
		if e.assist.kid:
			return e
	return explorers[0]

func set_off() -> void:
	if stop != 1:
		return
	_baby.top_level = true
	var from := leader().kart.ground_position()
	_at = from - leader().kart.forward() * (GAP + 0.5)
	_side = 0.0
	_baby.global_transform = Transform3D(Basis.IDENTITY, _at)
	_baby.scale = Vector3.ONE * SMALL
	_crumbs = [_at]
	_speed = 0.0

func drive(delta: float) -> void:
	if stop != 1:
		return
	var car := leader().kart
	var ahead := car.ground_position()
	if ahead.distance_to(_crumbs.back()) > CRUMB:
		_crumbs.append(ahead)
	var here := _at
	if _sitting:
		_call_wait -= delta
		if _call_wait <= 0.0:
			_call_wait = 2.2
			_chirp(4.0)
			_baby.hop_to(_baby.position, 0.9, 0.4, false)
		if here.distance_to(ahead) < FOUND:
			_sitting = false
			_call.visible = false
			_crumbs = [here, ahead]
			_chirp(0.0)
		return
	var behind := (_crumbs.size() - 1) * CRUMB + here.distance_to(_crumbs[0])
	if behind > TOO_FAR:
		_sitting = true
		_call.visible = true
		_call_wait = 0.0
		lost_count += 1
		return
	var top := car.top_speed() * minf(RUN + LEARN * lost_count, RUN_MAX)
	_speed = move_toward(_speed, clampf((behind - GAP) * 3.5, 0.0, top), delta * 24.0)
	var step := _speed * delta
	while step > 0.0 and _crumbs.size() > 1:
		var to := _crumbs[0] - here
		if to.length() <= step:
			step -= to.length()
			here = _crumbs.pop_front()
		else:
			here += to.normalized() * step
			step = 0.0
	var moved := here - _at
	_at = here
	if Vector2(moved.x, moved.z).length() > 0.002:
		_baby.rotation.y = lerp_angle(_baby.rotation.y, atan2(moved.x, moved.z), 1.0 - exp(-10.0 * delta))
	_side = move_toward(_side, BESIDE, delta * 2.5)
	_baby.global_position = _at - Basis(Vector3.UP, _baby.rotation.y).x * _side
	var gait := clampf(_speed / 6.0, 0.0, 1.0)
	_baby.body.position.y = absf(sin(_time * 11.0)) * 0.34 * gait
	_baby.body.rotation.z = sin(_time * 11.0) * 0.16 * gait

func lost() -> Vector3:
	return _at if _sitting and stop == 1 else Vector3.INF

# --- At the museum ---------------------------------------------------------------------------

func _tick_reunion(pressed: bool) -> void:
	if _part_time < 1.6:
		return
	if (pressed and _hop_wait > 0.4) or _hop_wait > 1.0:
		_hop_wait = 0.0
		_hop += 1
		if _hop <= 5:
			_baby.hop_to(Vector3(-7.0 + _hop * 1.95, 0, 13.0 - _hop * 0.2), 1.6, 0.4)
			_chirp(0.0)
		else:
			_dance()

func _dance() -> void:
	part = Part.DANCE
	_part_time = 0.0
	_bubble.visible = false
	_baby.rotation.y = 0.0
	_mother.rotation.y = 0.0
	var roar := AudioStreamPlayer.new()
	roar.stream = load("res://assets/sfx/dino.wav")
	roar.pitch_scale = 0.7
	roar.bus = &"Effects"
	add_child(roar)
	roar.play()
	UiKit.play(self, "fanfare", -5.0)
	for one: RescueActor in [_baby, _mother] + _others:
		one.dancing = true
	stage.move(to_scene(Vector3(0, 8.6, 38)), to_scene(Vector3(0, 7.0, 2)), 42.0, 1.4)
	for e in explorers:
		e.kart.honk()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 90:
		var bit := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.42, 0.42, 0.05)
		bit.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Game.PLAYER_COLORS[k % Game.PLAYER_COLORS.size()]
		bit.material_override = mat
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		there.add_child(bit)
		bit.position = Vector3(rng.randf_range(-15, 15), rng.randf_range(16, 34), rng.randf_range(6, 16))
		_confetti.append({"node": bit, "fall": rng.randf_range(2.2, 4.0), "spin": Vector3(rng.randf_range(-4, 4), rng.randf_range(-4, 4), 0), "phase": rng.randf() * TAU})

func _process(delta: float) -> void:
	_time += delta
	if part == Part.PLAYING:
		# It jumps in the puddle all by itself.
		_baby.body.position.y = absf(sin(_time * 3.2)) * 0.7
		_baby.body.rotation.y = sin(_time * 0.9) * 0.8
	var a := _time * 0.55
	_flyer.position = Vector3(cos(a) * 15.0, 17.0 + sin(_time * 1.3), 2.0 + sin(a) * 7.0)
	_flyer.rotation = Vector3(0, -a, 0.3)
	if _bubble.visible:
		_bubble.position.y = mission.caller_height + 3.0 + absf(sin(_time * 2.4)) * 0.4
	if _call.visible:
		_call.scale = Vector3.ONE * (1.0 + 0.14 * sin(_time * 7.0))
	for c in _confetti:
		var node: Node3D = c["node"]
		if node.position.y > 0.1:
			node.position += Vector3(sin(_time * 2.0 + c["phase"]) * 0.8, -c["fall"], 0) * delta
			node.rotation += (c["spin"] as Vector3) * delta

func leave() -> void:
	super()
	if stop == 1 and part == Part.DONE:
		for c in _confetti:
			(c["node"] as Node3D).queue_free()
		_confetti.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()

## A white bubble over somebody's head: the baby's picture, or a heart when it calls.
func _think(over: RescueActor, tall: float, size: float, heart := false) -> Node3D:
	var holder := Node3D.new()
	holder.position.y = tall + size * 0.55
	over.add_child(holder)
	for spec: Array in [["bubble.svg", 1.0, 0.0, 1], ["find_dino.png" if not heart else "horn.svg", 0.6, 0.06, 2]]:
		var pic := Sprite3D.new()
		pic.texture = load("res://assets/icons/" + spec[0]) as Texture2D
		pic.pixel_size = size * float(spec[1]) / pic.texture.get_width()
		pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		pic.shaded = false
		pic.position.y = size * float(spec[2])
		pic.render_priority = spec[3]
		pic.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		if heart and spec[3] == 2:
			pic.modulate = Color("e3241b")
		holder.add_child(pic)
	return holder
