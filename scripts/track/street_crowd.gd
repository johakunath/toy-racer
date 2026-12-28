class_name StreetCrowd extends Node3D
## Big toy animals that watch the race from the pavement (Stadtrennen). They look at the road,
## breathe, and dance for a moment when a kart comes by. Only for the eye: no colliders.
## Who stands where comes from tools/world_race.gd, which looks for free ground.

const NEAR := 15.0             ## metres to a kart that make somebody dance
const DANCE_SECONDS := 2.6
const FAR := 130.0             ## not drawn beyond this

var _track: Track
var _places: PackedVector4Array
var _who: PackedStringArray
var _toys: Array[RescueActor] = []
var _left := PackedFloat32Array()
var _karts: Array[Kart] = []
var _scan := 0.0
var _turn := 0

func _init(track: Track, places: PackedVector4Array, who: PackedStringArray) -> void:
	name = "StreetCrowd"
	_track = track
	_places = places
	_who = who

func _ready() -> void:
	for k in _places.size():
		var words := _who[k].split(":")
		var toy := RescueActor.new()
		add_child(toy)
		toy.setup(words[0], float(words[1]))
		toy.position = Vector3(_places[k].x, _places[k].y, _places[k].z)
		toy.rotation.y = _places[k].w
		for node in toy.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).visibility_range_end = FAR
		_toys.append(toy)
		_left.append(0.0)

func _process(delta: float) -> void:
	if _toys.is_empty():
		return
	for k in _toys.size():
		if _left[k] > 0.0:
			_left[k] -= delta
			if _left[k] <= 0.0:
				_toys[k].stop_dancing()
	# One of them looks up per frame: 25 toys see every kart at least twice a second.
	_turn = (_turn + 1) % _toys.size()
	_scan -= delta
	if _scan <= 0.0:
		_scan = 2.0
		_karts.assign(get_tree().root.find_children("*", "Kart", true, false))
	for kart in _karts:
		if is_instance_valid(kart) and kart.is_visible_in_tree() and kart.ground_position().distance_squared_to(_toys[_turn].global_position) < NEAR * NEAR:
			_toys[_turn].dancing = true
			_left[_turn] = DANCE_SECONDS
			return
