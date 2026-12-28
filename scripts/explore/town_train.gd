class_name TownTrain extends ToyTrain
## Spielzeugstadt's toy train: Kurvenkurs' bridge train (same engine and wagons, puffs and
## whistle), but going round the town on its own rail all the time, through the castle hill's
## tunnel. Where the rail crosses a street the barrier arms come down while it passes and a bell
## rings. The rail and the posts come from tools/build_town.gd. No collision: a kart in its way
## is pushed gently aside (never stopped), so no kart ends up inside the train.

@export var rail: Curve3D
## Level crossings: {"pos": Vector3, "s": metres along the rail, "street": the street's direction}.
@export var crossings: Array[Dictionary] = []
@export var street_half := 3.5

## Somebody sits on the rails (Kiez-Einsatz): the engine stops this far along the rail; below 0 = no.
var hold_at := -1.0
var propped := -1                   ## at this crossing the arms cannot close: they rest on somebody

const CLOSE_BEFORE := 28.0     ## arms come down when the engine is this far before a crossing
const OPEN_AFTER := 4.0        ## ... and go up this far after the last wagon has passed
const ARM_UP := 1.45
const ARM_SPEED := 2.0

var _rail_length := 0.0
var _arms: Array[Node3D] = []      ## two per crossing
var _arm_angles := PackedFloat32Array()
var _bells: Array[AudioStreamPlayer3D] = []
var _whistled := {}                 ## crossing index -> whistled on this pass
var _karts: Array[Node3D] = []
var _kart_scan := 0.0
var _pushed := {}                   ## kart -> time of its last push
const PUSH := 5.0                   ## m/s sideways when the train meets a kart
const PROP := 0.62                  ## the arms' angle when they rest on somebody
var _pace := SPEED

func _ready() -> void:
	super._ready()
	_rail_length = rail.get_baked_length() if rail else 0.0
	for car in _cars:
		car.visible = true
	_running = true
	_dir = 1.0
	_front = 0.0
	_chug.play()
	for k in crossings.size():
		var cr := crossings[k]
		var pos: Vector3 = cr["pos"]
		var street: Vector3 = cr["street"]
		var across := Vector3(-street.z, 0, street.x)
		for e: float in [-1.0, 1.0]:
			var post := pos + street * e * 3.2 + across * e * (street_half + 0.6)
			_arms.append(_make_arm(post, -across * e))
			_arm_angles.append(ARM_UP)
		var bell := AudioStreamPlayer3D.new()
		bell.stream = load("res://assets/sfx/crossing_bell.wav")
		bell.bus = &"Effects"
		bell.volume_db = -6.0
		bell.max_distance = 55.0
		add_child(bell)
		bell.global_position = pos + Vector3.UP * 2.0
		_bells.append(bell)

## Round and round: no waiting for players (the base class does that for its bridge).
func _watch_players(_delta: float) -> void:
	pass

func _drive(delta: float) -> void:
	if _rail_length <= 0.0:
		return
	var way := fposmod(hold_at - _front, _rail_length) if hold_at >= 0.0 else INF
	_pace = move_toward(_pace, clampf(way * 0.7, 0.0, SPEED), delta * 7.0) if way < 40.0 else move_toward(_pace, SPEED, delta * 4.0)
	_front = fposmod(_front + minf(_pace * delta, way), _rail_length)
	_chug.pitch_scale = lerpf(0.55, 1.0, _pace / SPEED)
	var at := _front
	for k in _cars.size():
		var half := CAR_LENGTHS[k] * 0.5
		at -= half
		var d := fposmod(at, _rail_length)
		var p := rail.sample_baked(d)
		var q := rail.sample_baked(fposmod(d + 0.6, _rail_length))
		var forward := (q - p)
		forward.y = 0.0
		forward = forward.normalized() if forward.length() > 0.001 else Vector3.FORWARD
		var bob := 0.035 * absf(sin(_time * 9.0 + k * 1.3))
		var basis := Basis(Vector3.UP.cross(forward).normalized(), Vector3.UP, forward)
		_cars[k].global_transform = Transform3D(basis, p + Vector3.UP * (0.18 + bob))
		at -= half + CAR_GAP
	var spin := _pace * delta / 0.34
	for axle in _axles:
		axle.rotate_object_local(Vector3.RIGHT, spin)
	_chug.global_position = _cars[0].global_position + Vector3.UP
	_puff_timer -= delta
	if _puff_timer <= 0.0:
		_puff_timer = PUFF_EVERY
		_emit_puff(_cars[0].to_global(Vector3(0, 2.55, 1.25)))
	_crossings(delta)
	_push_karts(delta)

## A kart on the rail where a car of the train is: a gentle shove to the side it is on.
func _push_karts(delta: float) -> void:
	_kart_scan -= delta
	if _kart_scan <= 0.0:
		_kart_scan = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	for kart in _karts:
		if not is_instance_valid(kart) or _time - float(_pushed.get(kart, -9.0)) < 0.35:
			continue
		var at: Vector3 = kart.call("ground_position")
		for k in _cars.size():
			var car := _cars[k]
			var local := car.global_transform.affine_inverse() * at
			if absf(local.x) < 1.7 and absf(local.z) < CAR_LENGTHS[k] * 0.5 + 0.9 and absf(local.y) < 2.0:
				var side := car.global_basis.x * (1.0 if local.x >= 0.0 else -1.0)
				kart.call("push", side * PUSH)
				_pushed[kart] = _time
				break

## Barrier arms down while the train is at a crossing, a bell, and a whistle coming up to it.
func _crossings(delta: float) -> void:
	for k in crossings.size():
		var s: float = crossings[k]["s"]
		var ahead := fposmod(s - _front, _rail_length)          # metres until the engine is there
		var behind := fposmod(_front - s, _rail_length)         # metres the engine is past it
		var closed := ahead < CLOSE_BEFORE or behind < _length + OPEN_AFTER
		if ahead < CLOSE_BEFORE and not _whistled.get(k, false):
			_whistled[k] = true
			_whistle.global_position = _cars[0].global_position
			_whistle.play()
		elif ahead > CLOSE_BEFORE + 10.0 and behind > _length + OPEN_AFTER:
			_whistled[k] = false
		for e in 2:
			var i := k * 2 + e
			# A propped arm knocks on what lies there.
			var shut := PROP + 0.16 * absf(sin(_time * 3.0 + e)) if k == propped else 0.0
			_arm_angles[i] = move_toward(_arm_angles[i], shut if closed else ARM_UP, ARM_SPEED * delta)
			_arms[i].rotation.z = _arm_angles[i]
		var bell := _bells[k]
		if closed and not bell.playing:
			bell.play()
		elif not closed and bell.playing:
			bell.stop()

## A red-white arm on a hinge at the post's top, lying across its half of the street when down.
func _make_arm(post: Vector3, along: Vector3) -> Node3D:
	var hinge := Node3D.new()
	hinge.top_level = true
	add_child(hinge)
	var across := along.normalized()  # from the post toward the street's middle
	hinge.global_transform = Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP).normalized()), post + Vector3.UP * 2.7)
	var stripes := 5
	var length := street_half + 0.4
	for k in stripes:
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(length / stripes, 0.22, 0.12)
		piece.mesh = box
		piece.material_override = ToyParts.material(Color("e3241b") if k % 2 == 0 else Color("f4f6fb"))
		piece.position = Vector3((k + 0.5) * length / stripes, 0, 0)
		hinge.add_child(piece)
	return hinge

## Puts the train `before` metres in front of a crossing and lets it wait there, `stop` metres before it.
func wait_at(crossing: int, before: float, stop: float) -> void:
	var s: float = crossings[crossing]["s"]
	hold_at = fposmod(s - stop, _rail_length)
	_front = fposmod(s - before, _rail_length)
	_whistled[crossing] = false

## Lets it come from `before` metres away and wait where the rail is nearest to `point`.
func wait_near(point: Vector3, before: float) -> void:
	hold_at = rail.get_closest_offset(point)
	_front = fposmod(hold_at - before, _rail_length)

func go_on() -> void:
	hold_at = -1.0
	propped = -1
	_whistle.global_position = _cars[0].global_position
	_whistle.play()
