class_name LevelCrossing extends ToyTrain
## Weihnachtsrunde's toy train crosses the road on the level, from one present-box tunnel to the
## other, with a ringing bell and red-white barrier arms. The kid promise comes first: the train
## only sets off when no kart is coming up to the crossing (or still on it), so nobody ever has to
## wait and no kart drives through the train. Rails, tunnels and posts come from tools/track_xmas.gd.
## Nothing here has collision.

@export var road_forward := Vector3.FORWARD     ## direction of travel on the road at the crossing
@export var post_spots: Array[Vector3] = []     ## top-of-post points where the arms are hinged
@export var arm_length := 4.0

const CLEAR_BEFORE := 70.0     ## no kart closer than this before the crossing ...
const CLEAR_AFTER := 6.0       ## ... nor still on it
const REST := 5.0              ## seconds the train rests in a tunnel between two trips
const ARM_UP := 1.45           ## radians: the arm stands nearly upright
const ARM_SPEED := 2.2         ## radians per second

var _arms: Array[Node3D] = []
var _arm_angle := ARM_UP
var _bell: AudioStreamPlayer3D
var _karts: Array[Node3D] = []
var _kart_index := {}          ## kart -> sample index on the racing line
var _kart_scan := 0.0

func _ready() -> void:
	super._ready()
	_bell = AudioStreamPlayer3D.new()
	_bell.stream = load("res://assets/sfx/crossing_bell.wav")
	_bell.bus = &"Effects"
	_bell.volume_db = -4.0
	_bell.max_distance = 60.0
	add_child(_bell)
	for spot in post_spots:
		_arms.append(_make_arm(spot))

func _process(delta: float) -> void:
	super._process(delta)
	# Arms down while the train is out, up again once it is back in a tunnel.
	var want := 0.0 if _running else ARM_UP
	_arm_angle = move_toward(_arm_angle, want, ARM_SPEED * delta)
	for arm in _arms:
		arm.rotation.z = _arm_angle
	if _running and _bell.stream and not _bell.playing:
		_bell.global_position = road_point + Vector3.UP * 2.0
		_bell.play()
	elif not _running and _bell.playing:
		_bell.stop()

## Replaces the bridge train's "start when a player comes": start only when the road is clear.
func _watch_players(delta: float) -> void:
	if _track == null:
		_track = get_parent() as Track
		if _track == null or _track.count == 0:
			_track = null
			return
		_s_bridge = _track.s_at(_track.closest_index(road_point))
	_kart_scan -= delta
	if _kart_scan <= 0.0:
		_kart_scan = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	var clear := true
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var at: Vector3 = kart.call("ground_position")
		var index := _track.closest_index(at, int(_kart_index.get(kart, -1)))
		_kart_index[kart] = index
		var ahead := fposmod(_s_bridge - _track.s_at(index), _track.length)
		if ahead < CLEAR_BEFORE or ahead > _track.length - CLEAR_AFTER:
			clear = false
	if not _running and _rest > REST and clear:
		_start()

## A red-white arm on a hinge at the post's top, lying across the road when down.
func _make_arm(spot: Vector3) -> Node3D:
	var hinge := Node3D.new()
	hinge.top_level = true
	add_child(hinge)
	var across := (road_point - spot)
	across.y = 0.0
	across = across.normalized()
	# The hinge's local x points across the road; the arm turns about the local z (along the road).
	hinge.global_transform = Transform3D(Basis(across, Vector3.UP, across.cross(Vector3.UP).normalized()), spot + Vector3.UP * 2.6)
	var stripes := 6
	for k in stripes:
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(arm_length / stripes, 0.22, 0.12)
		piece.mesh = box
		piece.material_override = ToyParts.material(Color("e3241b") if k % 2 == 0 else Color("f4f6fb"))
		piece.position = Vector3((k + 0.5) * arm_length / stripes, 0, 0)
		hinge.add_child(piece)
	return hinge
