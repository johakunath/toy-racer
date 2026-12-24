class_name ArenaBrick extends Node3D
## One toy brick of the Sandkasten: it pops out of the sand (or falls from the sky), waits
## there turning, and flies into the family's jar when somebody drives through it.

enum State { POP, REST, FLY }

const SIZE := 2.3                ## the race's bricks are 0.5 m long
const GOLD_VALUE := 5
const FLOAT := 0.95              ## metres over the sand

static var _gold: ArrayMesh

var state := State.POP
var value := 1
var color_index := 0

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _high := 0.0
var _time := 0.0
var _seconds := 1.0
var _spin := 0.0

func _init(p_color: int, golden := false) -> void:
	color_index = p_color
	value = GOLD_VALUE if golden else 1
	_spin = randf() * TAU
	var mesh := MeshInstance3D.new()
	mesh.mesh = _golden() if golden else Brick.mesh_of(p_color)
	mesh.scale = Vector3.ONE * SIZE * (1.45 if golden else 1.0)
	add_child(mesh)

## Out of the ground or the sky: an arc from `from` to the sand at `to`.
func pop(from: Vector3, to: Vector3, high: float, seconds: float) -> void:
	state = State.POP
	_start(from, to + Vector3(0, FLOAT, 0), high, seconds)

func fly(to: Vector3) -> void:
	state = State.FLY
	var d := position.distance_to(to)
	_start(position, to, 5.0 + d * 0.12, 0.55 + d * 0.014)

func _start(from: Vector3, to: Vector3, high: float, seconds: float) -> void:
	_from = from
	_to = to
	_high = high
	_seconds = seconds
	_time = 0.0
	position = from

## Can be collected: as soon as it is on its way down.
func ripe() -> bool:
	return state == State.REST or (state == State.POP and _time > _seconds * 0.55)

## Where it will lie.
func spot() -> Vector3:
	return _to if state == State.POP else position

## One tick; true when it has landed in the jar.
func tick(delta: float) -> bool:
	_time += delta
	_spin += delta * (2.0 if state == State.REST else 9.0)
	rotation = Vector3(0, _spin, 0) if state == State.REST else Vector3(_spin * 0.7, _spin, 0)
	if state == State.REST:
		position.y = _to.y + sin(_time * 3.0) * 0.12
		return false
	var u := minf(_time / _seconds, 1.0)
	position = _from.lerp(_to, u) + Vector3(0, _high * 4.0 * u * (1.0 - u), 0)
	if u < 1.0:
		return false
	if state == State.POP:
		state = State.REST
		_time = 0.0
		return false
	return true

static func _golden() -> ArrayMesh:
	if _gold == null:
		_gold = Brick.mesh_of(2).duplicate()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("ffc928")
		mat.metallic = 0.75
		mat.roughness = 0.22
		mat.emission_enabled = true
		mat.emission = Color("ffb300")
		mat.emission_energy_multiplier = 0.9
		_gold.surface_set_material(0, mat)
	return _gold
