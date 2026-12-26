class_name Giant extends Node
## The item "Riese": the vehicle and its driver grow to nearly twice their size for a few seconds. A
## giant is a little faster, sweeps up stars' and bricks' neighbours (Race), cannot be tickled, and
## whoever it bumps into wobbles (never a kid, SplitScreen and Race see to that). Under a bridge it
## ducks: it only grows as tall as there is room. On a rail (looping, tube slide) it is small.

const SECONDS := 7.0
const SIZE := 1.8
const SPEED := 0.1               ## that much more top speed when fully grown
const REACH := 2.3               ## metres: bricks this close come along
const LOOK := 0.3                ## seconds ahead it looks for a low bridge
const LAST_CALL := 1.4           ## seconds before the end it starts to tremble

var kart: Kart
var left := 0.0
var size := 1.0                  ## 1 = normal
var times := 0                   ## for the checks
var biggest := 1.0

var _age := 0.0
var _tall := 1.6
var _horn_pitch := 1.0
var _voice: AudioStreamPlayer3D

func _init(p_kart: Kart) -> void:
	kart = p_kart
	name = "Giant"

func on() -> bool:
	return left > 0.0

func start() -> void:
	times += 1
	if not on():
		_horn_pitch = kart.horn_sound.pitch_scale
		_tall = _height()
	left = SECONDS
	_age = 0.0
	kart.horn_sound.pitch_scale = _horn_pitch * 0.55
	kart.honk()  # a deep one
	_say("boing", 0.6)
	kart.rumble_requested.emit(0.5, 0.7, 0.3)
	if kart.visual.driver:
		kart.visual.driver.hop(1.3)

## At once and without a sound: after a rescue, or when the kart is put somewhere.
func stop() -> void:
	if size <= 1.0 and not on():
		return                  # (somebody else may be growing the kart just now: Verstecken)
	kart.horn_sound.pitch_scale = _horn_pitch
	left = 0.0
	size = 1.0
	_show(Vector3.ONE)

func more_speed() -> float:
	return SPEED * (size - 1.0) / (SIZE - 1.0)

## Engine and horn sound deeper the bigger it is.
func voice() -> float:
	return lerpf(1.0, 0.68, (size - 1.0) / (SIZE - 1.0))

## Every physics tick (Kart calls it).
func tick(delta: float) -> void:
	if not on() and size <= 1.0:
		return
	_age += delta
	if on():
		left -= delta
		if not on():
			kart.horn_sound.pitch_scale = _horn_pitch
			_say("pop", 0.8)
	var want := _room() if on() and not kart.riding() else 1.0
	size = move_toward(size, want, delta * (2.6 if want > size else 5.0))
	biggest = maxf(biggest, size)
	# It pops up like a balloon and trembles before it shrinks again.
	var wave := sin(_age * 17.0) * exp(-_age * 3.5) * 0.16
	if on() and left < LAST_CALL:
		wave += sin(left * 26.0) * 0.045
	_show(Vector3(size * (1.0 - wave * 0.5), size * (1.0 + wave), size * (1.0 - wave * 0.5)) if size > 1.0 else Vector3.ONE)

func _show(shown: Vector3) -> void:
	kart.visual.scale = shown
	var fx := kart.container.get_node_or_null("Fx") as Node3D
	if fx:
		fx.scale = Vector3.ONE * shown.x

## How big it may be here: under a bridge or a table only as tall as the gap.
func _room() -> float:
	var space := kart.get_world_3d().direct_space_state
	var ground := kart.ground_position().y
	var fits := SIZE
	for ahead: float in [0.0, kart.speed() * LOOK]:
		var from := kart.sphere.global_position + kart.forward() * ahead
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * (_tall * SIZE + 0.3), kart.raycast.collision_mask)
		query.hit_back_faces = true
		query.exclude = [kart.sphere.get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			fits = minf(fits, ((hit["position"] as Vector3).y - ground - 0.25) / _tall)
	return clampf(fits, 1.0, SIZE)

func _height() -> float:
	var top := 0.8
	var home := kart.visual.global_transform.affine_inverse()
	for node in kart.visual.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.is_visible_in_tree():
			top = maxf(top, (home * part.global_transform * part.get_aabb()).end.y)
	return minf(top, 2.6)

func _say(sound: String, pitch: float) -> void:
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.bus = &"Effects"
		_voice.max_distance = 40.0
		kart.container.add_child(_voice)
	_voice.stream = load("res://assets/sfx/%s.wav" % sound)
	_voice.pitch_scale = pitch
	_voice.volume_db = kart.engine_db_offset * 0.5
	_voice.play()
