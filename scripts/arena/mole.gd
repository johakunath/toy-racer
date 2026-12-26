class_name ArenaMole extends Node3D
## The mole of the Sandkasten: a heap of sand grows, he pops up with his yellow helmet, throws bricks
## out of his hole, waves and dives again. Comes a kart too close, he ducks at once with a squeak.
## Nothing here has a collider.

signal threw                     ## one brick leaves the hole

enum State { AWAY, HEAP, UP, DOWN }

const THROWS := 9
const THROW_EVERY := 0.34
const SHY := 4.6                 ## metres to a kart at which he ducks

var state := State.AWAY

var _time := 0.0
var _left := 0
var _body: Node3D
var _heap: Node3D
var _arms: Array[Node3D] = []

func _init() -> void:
	name = "Mole"
	visible = false

func _ready() -> void:
	if Surf.unseen():
		return
	_heap = Node3D.new()
	add_child(_heap)
	var sand := Surf.of(Color("e6c48e"), Surf.SAND)
	var parts := ToyParts.new(0.9, 0.0)
	for k in 9:
		var a := TAU * k / 9.0
		parts.ball(Vector3(cos(a) * 1.35, 0.1, sin(a) * 1.35), Vector3(0.85, 0.6 + 0.12 * (k % 3), 0.85), sand)
	parts.cylinder(Vector3(0, 0.42, 0), 1.0, 1.0, 0.06, Color("4a3018"), Basis.IDENTITY, 20)
	_put(_heap, parts)
	_body = Node3D.new()
	add_child(_body)
	var fur := Surf.of(Color("6a4a3c"), Surf.WOOL)
	var pink := Color("ff9d9a")
	parts = ToyParts.new(0.6, 0.2)
	parts.ball(Vector3(0, 0.8, 0), Vector3(0.95, 1.25, 0.85), fur)
	parts.ball(Vector3(0, 0.7, 0.42), Vector3(0.62, 0.85, 0.5), Surf.of(Color("b08a6c"), Surf.WOOL))
	parts.ball(Vector3(0, 1.45, 0.75), Vector3(0.42, 0.34, 0.45), Surf.of(Color("b08a6c"), Surf.WOOL))
	parts.ball(Vector3(0, 1.55, 1.18), Vector3(0.2, 0.17, 0.16), pink)
	parts.box(Vector3(0, 1.16, 1.0), Vector3(0.24, 0.2, 0.06), Color.WHITE)
	for s: float in [-1.0, 1.0]:
		parts.ball(Vector3(s * 0.34, 1.72, 0.68), Vector3(0.17, 0.2, 0.12), Color.WHITE)
		parts.ball(Vector3(s * 0.33, 1.72, 0.78), Vector3(0.09, 0.11, 0.06), Color("20242e"))
	# The helmet, a little askew.
	var tilt := Basis(Vector3(0, 0, 1), 0.12)
	parts.ball(Vector3(0.05, 2.0, 0.0), Vector3(0.8, 0.62, 0.8), Color("ffc21e"), tilt)
	parts.cylinder(Vector3(0.05, 1.98, 0.08), 0.98, 0.98, 0.1, Color("ffc21e"), tilt, 28)
	parts.box(Vector3(0.0, 2.58, 0.0), Vector3(0.2, 0.12, 1.0), Color("ffe07a"), tilt)
	_put(_body, parts)
	for s: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(s * 0.8, 1.0, 0.1)
		_body.add_child(arm)
		parts = ToyParts.new(0.6, 0.2)
		parts.ball(Vector3(s * 0.35, 0.25, 0), Vector3(0.5, 0.26, 0.26), fur, Basis(Vector3(0, 0, 1), s * 0.6))
		parts.ball(Vector3(s * 0.75, 0.55, 0), Vector3(0.32, 0.32, 0.16), pink)
		for f in 3:
			parts.ball(Vector3(s * (0.72 + 0.17 * (f - 1)), 0.88, 0), Vector3(0.07, 0.16, 0.07), Color.WHITE)
		_put(arm, parts)
		_arms.append(arm)

func _put(parent: Node3D, parts: ToyParts) -> void:
	parent.add_child(parts.build())
	SurfaceLook.dress_things(parent)

func pop_up(at: Vector3, toward: Vector3) -> void:
	position = at
	var d := toward - at
	rotation.y = atan2(d.x, d.z)
	state = State.HEAP
	_time = 0.0
	_left = THROWS
	visible = true
	UiKit.play(self, "pop", -2.0)

## The round is over: he goes home and keeps what he has not thrown.
func pack_up() -> void:
	_left = 0
	duck_down()

func duck_down() -> void:
	if state == State.UP or state == State.HEAP:
		state = State.DOWN
		_time = 0.0
		UiKit.play(self, "giggle", -3.0)

func tick(delta: float, karts: Array[Kart]) -> void:
	if state == State.AWAY:
		return
	_time += delta
	for kart in karts:
		if state != State.DOWN and kart.ground_position().distance_to(position) < SHY:
			duck_down()
	match state:
		State.HEAP:
			if _time > 0.7:
				state = State.UP
				_time = 0.0
				UiKit.play(self, "boing", -4.0)
		State.UP:
			if _left > 0 and _time > 0.5 + (THROWS - _left) * THROW_EVERY:
				_left -= 1
				threw.emit()
			if _left == 0 and _time > 0.5 + THROWS * THROW_EVERY + 1.8:
				duck_down()
		State.DOWN:
			# Whatever he has not thrown yet flies out in one go: nobody loses a brick.
			while _left > 0:
				_left -= 1
				threw.emit()
			if _time > 1.0:
				state = State.AWAY
				visible = false
	_pose()

func _pose() -> void:
	if _body == null:
		return
	var up := 0.0
	var heap := 1.0
	match state:
		State.HEAP:
			heap = ease(minf(_time / 0.6, 1.0), 0.4)
		State.UP:
			var u := minf(_time / 0.35, 1.0)
			up = u + sin(u * PI) * 0.3
		State.DOWN:
			up = 1.0 - minf(_time / 0.25, 1.0)
			heap = 1.0 - smoothstep(0.5, 1.0, _time)
	_heap.scale = Vector3(1.0, maxf(heap, 0.01), 1.0)
	_body.visible = up > 0.01
	_body.position.y = -2.6 + 2.6 * up
	_body.rotation.y = 0.2 * sin(_time * 3.0)
	for k in _arms.size():
		var s := -1.0 if k == 0 else 1.0
		var wild := sin(_time * (19.0 if _left > 0 else 9.0) + k * PI)
		_arms[k].rotation = Vector3(0.7 * wild, 0, s * (0.35 + 0.35 * wild))
