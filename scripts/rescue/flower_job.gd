class_name FlowerJob extends RescueJob
## The police's job at the level crossing: a triceratops sits on the rails and does not want to move,
## the train has to wait. A bubble shows which flower she would like. Left and right drive the police
## car along three boxes of flowers; where it stops one is picked and flies over. The right one goes
## on her frill, the wrong one makes her sneeze and it lands on the car. When the wreath is full she
## gets up and dances, and the train comes through at last. Left alone the car finds the way itself.

enum Part { PICK, UP, TRAIN, DONE }

const BIG := 2.7
const SIZE := 0.62               ## of the triceratops (16 m)
const BLOOMS := ["red", "yellow", "blue"]
const COLOURS := [Color("f1261d"), Color("ffc40a"), Color("2f6df2")]
const BEDS := [-7.6, 0.0, 7.6]
const BED_Z := 7.4
const LANE_Z := 11.0
const MOVE := 11.0               ## metres a second
const NEAR := 1.5                ## this close to a box ...
const DWELL := 0.32              ## ... for this long, then a flower is picked
const AGAIN := 1.5
const WREATH := 9                ## flowers on the frill
## Where they sit on the frill, in the model's metres.
const SLOTS: Array[Vector3] = [Vector3(0, 7.45, 2.3), Vector3(-1.05, 7.3, 2.4), Vector3(1.05, 7.3, 2.4), Vector3(-2.0, 6.85, 2.6), Vector3(2.0, 6.85, 2.6),
	Vector3(-2.7, 6.1, 2.85), Vector3(2.7, 6.1, 2.85), Vector3(-3.1, 5.15, 3.0), Vector3(3.1, 5.15, 3.0)]
const CROSSING := Vector2(23, 104)

class Car:
	var visual: KartVisual
	var x := 0.0
	var speed := 0.0
	var still := 0.0
	var rest := 0.0
	var dry := 0.0
	var worn := 0                ## flowers it got back

class Flight:
	var node: Node3D
	var kind := 0
	var car := 0
	var time := 0.0
	var from := Vector3.ZERO
	var back := false            ## sneezed back to the car

var part := Part.PICK

var _time := 0.0
var _part_time := 0.0
var _dino: Node3D
var _body: Node3D
var _head: Node3D
var _head_rest: Transform3D
var _beds: Array = []            ## per box its flowers
var _cars: Array[Car] = []
var _flights: Array[Flight] = []
var _wreath: Array[int] = []     ## the kinds on the frill, in order
var _coming := 0                 ## right ones still in the air
var _wishes: Array[int] = []
var _bubble: Node3D
var _shown: Array[Node3D] = []
var _nod := 0.0
var _shake := 0.0
var _sneeze := 0.0
var _train: TownTrain
var _crossing := -1
var _friend: RescueActor
var _rng := RandomNumberGenerator.new()

func build() -> void:
	super()
	_rng.seed = 12
	_dino = Node3D.new()
	add_child(_dino)
	_body = (load("res://assets/models/dinos/%s.glb" % mission.caller) as PackedScene).instantiate() as Node3D
	_body.scale = Vector3.ONE * SIZE
	_dino.add_child(_body)
	ToyLook.apply(_body, ToyLook.Kind.DRIVER)
	_head = _body.find_child("head", true, false) as Node3D
	_head_rest = _head.transform
	_dino.rotation.y = 0.42
	_dino.position = Vector3(0.4, 0, -0.4)
	var parts := ToyParts.new(0.8)
	for b in 3:
		var x: float = BEDS[b]
		parts.box(Vector3(x, 0.42, BED_Z), Vector3(4.6, 0.84, 1.7), Surf.of(Color("b5793f"), Surf.WOOD_X))
		parts.box(Vector3(x, 0.86, BED_Z), Vector3(4.8, 0.16, 1.9), Surf.of((COLOURS[b] as Color).lightened(0.1), Surf.PAINTED))
		parts.box(Vector3(x, 0.93, BED_Z), Vector3(4.3, 0.1, 1.4), Surf.of(Color("5e4023"), Surf.SOIL))
		for s: float in [-1.0, 1.0]:
			parts.box(Vector3(x + s * 2.0, 0.1, BED_Z), Vector3(0.3, 0.2, 1.9), Surf.of(Color("8a5a2c"), Surf.WOOD_Z))
		var bed: Array[Node3D] = []
		for k in 7:
			var flower := model("bloom_" + BLOOMS[b], 1.0, Vector3(x - 1.8 + 0.6 * k, 0.9, BED_Z + (0.32 if k % 2 else -0.32)))
			flower.rotation.y = _rng.randf_range(-0.3, 0.3)
			flower.scale = Vector3.ONE * _rng.randf_range(0.95, 1.15)
			bed.append(flower)
		_beds.append(bed)
	add_child(parts.build())
	_friend = actor(mission.guest, mission.guest_height, Vector3(-9.8, 0, 2.4), 0.8)
	_make_bubble()

func alarm() -> void:
	_train = get_parent().find_child("TownTrain", true, false) as TownTrain
	if _train:
		for k in _train.crossings.size():
			var at: Vector3 = _train.crossings[k]["pos"]
			if Vector2(at.x, at.z).distance_to(CROSSING) < 6.0:
				_crossing = k
		if _crossing >= 0:
			_train.propped = _crossing
			_train.wait_at(_crossing, 34.0, 9.0)

func picture() -> Array[Vector3]:
	return [Vector3(5.6, 5.0, 13.0), Vector3(-1.0, 2.9, 0)]

func parking(index: int, count: int) -> Transform3D:
	var x := -3.8 if count == 1 else (-3.8 if index == 0 else 3.8)
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, LANE_Z))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var c := Car.new()
		c.visual = double(i, BIG)
		c.x = parking(i, explorers.size()).origin.x
		_cars.append(c)
		_wishes.append(0)
	for i in explorers.size():
		_wish(i)
	_bubble.show()
	stage.open(to_scene(Vector3(6, 10.0, 34)), to_scene(Vector3(0, 3.0, 0)), 42.0)
	stage.move(to_scene(Vector3(0, 7.8, 23.6)), to_scene(Vector3(0, 3.5, 0.6)), 42.0, 1.8)

# --- The bubble ------------------------------------------------------------------------------

func _make_bubble() -> void:
	_bubble = Node3D.new()
	add_child(_bubble)
	_bubble.position = Vector3(-5.4, 6.6, -0.6)
	var cloud := StandardMaterial3D.new()
	cloud.albedo_color = Color.WHITE
	cloud.emission_enabled = true
	cloud.emission = Color(0.5, 0.5, 0.5)
	for spec: Array in [[Vector3.ZERO, Vector3(2.0, 1.5, 0.3)], [Vector3(-1.3, 0.35, -0.02), Vector3(1.2, 1.0, 0.28)], [Vector3(1.3, 0.3, -0.02), Vector3(1.2, 1.0, 0.28)], [Vector3(0, 0.8, -0.02), Vector3(1.4, 1.0, 0.28)],
			[Vector3(1.9, -1.75, 0), Vector3(0.42, 0.34, 0.2)], [Vector3(2.7, -2.4, 0), Vector3(0.25, 0.2, 0.15)]]:
		var puff := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		puff.mesh = ball
		puff.scale = spec[1]
		puff.position = spec[0]
		puff.material_override = cloud
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bubble.add_child(puff)
	_bubble.hide()

## Player i's next wish: another colour than now.
func _wish(i: int) -> void:
	var k := _rng.randi() % 3
	for tries in 3:
		if k != _wishes[i] and not (_wishes.size() > 1 and k == _wishes[1 - i]):
			break
		k = (k + 1) % 3
	_wishes[i] = k
	_show_wishes()

func _show_wishes() -> void:
	for node in _shown:
		node.queue_free()
	_shown.clear()
	for i in _wishes.size():
		var x := 0.0 if _wishes.size() == 1 else (-1.05 if i == 0 else 1.05)
		var flower := model("bloom_" + BLOOMS[_wishes[i]], 0.01, Vector3(x, -1.05, 0.45), _bubble)
		var grow := flower.create_tween()
		grow.tween_property(flower, "scale", Vector3.ONE * 1.35, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_shown.append(flower)

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.PICK:
			for i in _cars.size():
				_tick_car(i, _cars[i], delta)
			if _wreath.size() >= WREATH and _flights.is_empty():
				_get_up()
		Part.UP:
			if _part_time > 3.0:
				_go(Part.TRAIN)
				if _train:
					_train.go_on()
				rain_confetti(self)
				UiKit.play(self, "fanfare", -3.0)
				for e in explorers:
					e.kart.honk()
		Part.TRAIN:
			if _part_time > 6.4:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _tick_car(i: int, c: Car, delta: float) -> void:
	c.dry += delta
	c.rest = maxf(0.0, c.rest - delta)
	var goal: float = BEDS[_wishes[i]]
	var full := _wreath.size() + _coming >= WREATH
	var want := 0.0 if full or _part_time < 1.2 else helped(i, (goal - c.x) * 0.45, maxf(c.dry - 1.5, 0.0), delta)
	c.speed = lerpf(c.speed, clampf(want, -1.0, 1.0) * MOVE, 1.0 - exp(-7.0 * delta))
	c.x = clampf(c.x + c.speed * delta, -10.4, 10.4)
	var bed := -1
	for b in 3:
		if absf(c.x - BEDS[b]) < NEAR:
			bed = b
	c.still = c.still + delta if bed >= 0 else 0.0
	if bed >= 0 and c.still > DWELL and c.rest <= 0.0 and not full and _part_time > 1.2:
		c.rest = AGAIN
		_pick(i, c, bed)

## A flower comes out of the box and flies to her.
func _pick(i: int, c: Car, bed: int) -> void:
	var from: Node3D = null
	for flower: Node3D in _beds[bed]:
		if flower.scale.x > 0.9 and (from == null or absf(flower.position.x - c.x) < absf(from.position.x - c.x)):
			from = flower
	if from == null:
		return
	var f := Flight.new()
	f.node = model("bloom_" + BLOOMS[bed], 1.0, from.position)
	f.from = from.position
	f.kind = bed
	f.car = i
	_flights.append(f)
	say("pop", -4.0, 1.1 + 0.1 * bed)
	# A new one grows.
	from.scale = Vector3.ONE * 0.01
	var grow := from.create_tween()
	grow.tween_interval(0.5)
	grow.tween_property(from, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var wish := _wishes.find(bed)
	if wish >= 0:
		c.dry = 0.0
		_cars[wish].dry = 0.0
		_coming += 1
		_wish(wish)
	f.back = wish < 0

func _tick_flight(f: Flight, delta: float) -> bool:
	f.time += delta
	var s := minf(1.0, f.time / 0.85)
	if not f.back or f.time < 0.85:
		var to := _nose() if f.back else _slot(_wreath.size() + _before(f))
		f.node.position = f.from.lerp(to, s) + Vector3(0, sin(s * PI) * 3.4, 0)
		f.node.rotation = Vector3(0, s * TAU, 0)
		if s < 1.0:
			return false
		if not f.back:
			_stick(f)
			return true
		return false
	# She sniffs ... and sneezes it back.
	var t := f.time - 0.85
	if t < 0.55:
		f.node.position = _nose()
		_shake = 1.0
		return false
	if _sneeze <= 0.0 and t - delta < 0.55:
		_sneeze = 1.0
		say("friend_happy", -9.0, 0.55)
		say("fizz", -8.0, 1.6)
		burst(_nose() + Vector3(0, 0, 0.3), Color("ffffff"), 12, 0.14, 5.0, 0.6)
	var c := _cars[f.car]
	s = minf(1.0, (t - 0.55) / 0.7)
	var top := c.visual.position + Vector3((c.worn % 4 - 1.5) * 0.55, 0.62 * BIG, 0)
	f.node.position = _nose().lerp(top, s) + Vector3(0, sin(s * PI) * 2.4, 0)
	f.node.rotation = Vector3(0, 0, s * TAU * 1.5)
	if s < 1.0:
		return false
	# It stays on the car.
	say("giggle", -8.0, 1.1)
	f.node.queue_free()
	if c.worn < 4:
		var worn := model("bloom_" + BLOOMS[f.kind], 0.3, Vector3((c.worn - 1.5) * 0.2, 0.42, -0.36), c.visual)
		worn.rotation = Vector3(0, PI * 0.5, 0.2 * (c.worn - 1.5))
	c.worn += 1
	return true

## How many right flowers are on the way before this one.
func _before(f: Flight) -> int:
	var n := 0
	for other in _flights:
		if other == f:
			break
		n += 0 if other.back else 1
	return n

func _slot(k: int) -> Vector3:
	return global_transform.affine_inverse() * (_body.global_transform * SLOTS[clampi(k, 0, SLOTS.size() - 1)])

func _nose() -> Vector3:
	return global_transform.affine_inverse() * (_head.global_transform * Vector3(0, -0.6, 4.6))

## The flower sits on the frill now, its stem is gone.
func _stick(f: Flight) -> void:
	_coming -= 1
	var k := _wreath.size()
	_wreath.append(f.kind)
	f.node.queue_free()
	var holder := Node3D.new()
	_head.add_child(holder)
	holder.position = _head_rest.affine_inverse() * SLOTS[mini(k, SLOTS.size() - 1)]
	var bloom := model("bloom_" + BLOOMS[f.kind], 1.0 / SIZE * 1.15, Vector3.ZERO, holder)
	(bloom.find_child("stem", true, false) as Node3D).hide()
	(bloom.find_child("head", true, false) as Node3D).position = Vector3(0, -0.05, 0.1)
	_nod = 1.0
	say("star", -3.0, 0.75 + 0.07 * k)
	burst(_slot(k), COLOURS[f.kind], 10, 0.13, 3.6, 0.6)
	if k % 3 == 2:
		say("dino", -9.0, 1.5)
		_friend.wiggle(0.6)

## The wreath is full: up she gets, and off the rails.
func _get_up() -> void:
	_go(Part.UP)
	_bubble.hide()
	say("dino", -2.0, 1.2)
	say("found", -4.0)
	var from := _dino.position
	var to := Vector3(5.2, 0, -8.6)
	var way := _dino.create_tween()
	way.tween_interval(0.7)
	way.tween_method(func(s: float) -> void:
		_dino.position = from.lerp(to, s) + Vector3(0, absf(sin(s * PI * 4.0)) * 0.55, 0)
		_dino.rotation.y = lerpf(0.42, -0.35, s), 0.0, 1.0, 2.0)
	for k in 4:
		way.parallel().tween_callback(func() -> void: say("rock", -9.0, 0.7)).set_delay(0.5 * k + 0.45)
	stage.move(to_scene(Vector3(0, 7.2, 21.0)), to_scene(Vector3(0.4, 3.0, -2.0)), 44.0, 2.0)

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_nod = maxf(0.0, _nod - delta * 1.6)
	_shake = maxf(0.0, _shake - delta * 3.0)
	_sneeze = maxf(0.0, _sneeze - delta * 2.2)
	if part == Part.PICK:
		# Stubborn: she looks away, and looks where the flowers are when one comes.
		var look := sin(_time * 0.6) * 0.16 - 0.1
		_head.transform = _head_rest * Transform3D(Basis.from_euler(Vector3(0.06 * sin(_time * 1.1) + 0.22 * sin(_nod * PI * 3.0) * _nod + 0.4 * _sneeze - 0.22 * _shake, look, 0.1 * sin(_time * 30.0) * _shake)), Vector3.ZERO)
		_body.scale = Vector3(1, 1.0 + 0.012 * sin(_time * 1.9), 1) * SIZE
	else:
		var dance := 1.0 if part == Part.TRAIN else 0.0
		_head.transform = _head_rest * Transform3D(Basis.from_euler(Vector3(0.12 * sin(_time * 8.0), 0, 0.14 * sin(_time * 4.0)) * dance), Vector3.ZERO)
		if part == Part.TRAIN:
			_dino.position.y = absf(sin(_time * 5.0)) * 0.7
			_dino.rotation.y = -0.35 + 0.25 * sin(_time * 2.5)
			_friend.dancing = true
	for i in range(_flights.size() - 1, -1, -1):
		if _tick_flight(_flights[i], delta):
			_flights.remove_at(i)
	_bubble.position.y = 6.6 + 0.12 * sin(_time * 1.7)
	for flower in _shown:
		flower.rotation.z = 0.12 * sin(_time * 3.0)
	for c in _cars:
		var before := c.visual.position
		c.visual.position = Vector3(c.x, 0, LANE_Z)
		var facing := PI * 0.5 - clampf(c.speed / MOVE, -1.0, 1.0) * 0.2
		c.visual.rotation = Vector3(0, facing, 0)
		c.visual.scale = Vector3.ONE * BIG
		roll(c.visual, c.visual.position.x - before.x)
		if c.visual.driver:
			c.visual.driver.animate(delta, clampf(-c.speed / MOVE, -1.0, 1.0), 0.0, 0.0)

func leave() -> void:
	super()
	sweep_confetti()
	_friend.stop_dancing()
	for f in _flights:
		f.node.queue_free()
	_flights.clear()
	_cars.clear()
	_dino.position.y = 0.0

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
