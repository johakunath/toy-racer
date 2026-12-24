class_name FairLife extends Node3D
## What turns and flies on the fairground of the Riesenrunde (the still things come from
## tools/track_fair.gd): the Ferris wheel, a carousel with jumping horses, a swing carousel, the dragon
## roller coaster and hot-air balloons, all with his toys aboard.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var wheel := Transform3D()      ## the wheel's axle, z along it
@export var carousel := Vector3.ZERO
@export var chairs := Vector3.ZERO
@export var rail := PackedVector3Array()      ## closed line, one point every STEP metres; 0 = station
@export var rail_ups := PackedVector3Array()
@export var balloons := PackedVector4Array()  ## x, y, z, size

const WHEEL_R := 16.0
const GONDOLAS := 12
const STEP := 0.5
const CAR_GAP := 3.9                    ## metres from car to car
const STOP_SECONDS := 4.0
const CHAIRS := 12
const COLORS: Array[Color] = [Color("e3242b"), Color("ffc21e"), Color("2a7de1"), Color("2fae5a"), Color("ff7f1e"), Color("8a4fd8")]
const BULBS: Array[Color] = [Color("ffd23c"), Color("ff5f8a"), Color("4fc3f7"), Color("7dff8a")]
const TOY := "res://assets/models/toys/%s.glb"
const MODEL := "res://assets/models/fair/%s.glb"

var _time := 0.0
var _wheel: Node3D
var _gondolas: Array[Node3D] = []
var _disc: Node3D
var _horses: Array[Node3D] = []
var _tower: Node3D
var _seats: Array[Node3D] = []
var _cars: Array[Node3D] = []
var _at := 0.0                          ## the train's first car, metres along the rails
var _speed := 0.0
var _wait := 2.0
var _top := 0.0                         ## highest point of the rails
var _lift := 0.0                        ## where the chain lift ends
var _air: Array[Node3D] = []

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_make_wheel()
	_make_carousel()
	_make_chairs()
	_make_train()
	for k in balloons.size():
		_make_balloon(k)
	set_process(true)

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	_wheel.basis = wheel.basis * Basis(Vector3.BACK, _time * 0.16)
	for k in _gondolas.size():
		var a := TAU * k / GONDOLAS + _time * 0.16
		var g := _gondolas[k]
		g.transform = Transform3D(wheel.basis * Basis(Vector3.BACK, 0.06 * sin(_time * 1.3 + k * 1.7)) * Basis(Vector3.UP, 0.5 * sin(_time * 0.23 + k)), wheel * (Vector3(cos(a), sin(a), 0) * WHEEL_R))
	_disc.rotation.y = -_time * 0.45
	for k in _horses.size():
		_horses[k].position.y = 0.55 + 0.42 * sin(_time * 1.9 + k * TAU * 0.4)
		_horses[k].rotation.x = 0.1 * cos(_time * 1.9 + k * TAU * 0.4)
	var pace := 0.75 + 0.25 * sin(_time * 0.17)
	_tower.rotation.y += delta * 1.15 * pace
	for k in _seats.size():
		var a := TAU * k / CHAIRS
		var out := Vector3(cos(a), 0, sin(a))
		_seats[k].basis = Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.62 * pace * pace + 0.03 * sin(_time * 2.0 + k)) 
		_seats[k].position = out * 4.6 + Vector3(0, 8.9, 0)
	_ride(delta)
	for k in _air.size():
		var b := balloons[k]
		var u := _time * 0.07 + k * 2.1
		_air[k].position = Vector3(b.x + 7.0 * sin(u), b.y + 1.6 * sin(_time * 0.35 + k * 1.7), b.z + 7.0 * cos(u * 0.8))
		_air[k].rotation = Vector3(0.035 * sin(_time * 0.6 + k), 0.4 * sin(u * 0.7), 0.035 * cos(_time * 0.5 + k))

# --- Helpers -------------------------------------------------------------------------------

func _toy(parent: Node3D, id: String, at: Vector3, height: float, yaw: float) -> void:
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height / 0.7), at)
	parent.add_child(holder)
	holder.add_child((load(TOY % id) as PackedScene).instantiate())
	ToyLook.apply(holder, ToyLook.Kind.DRIVER)

func _model(parent: Node3D, id: String) -> Node3D:
	var node := (load(MODEL % id) as PackedScene).instantiate() as Node3D
	parent.add_child(node)
	return node

static func _paint(color: Color) -> Color:
	return Surf.of(color, Surf.PAINTED)

static func _bulb(parts: ToyParts, at: Vector3, k: int, r: float) -> void:
	parts.ball(at, Vector3.ONE * r, Surf.of(BULBS[k % BULBS.size()], Surf.GLOW))

static func _bar(parts: ToyParts, a: Vector3, b: Vector3, r: float, color: Color, sides := 10) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	parts.cylinder((a + b) * 0.5, r, r, a.distance_to(b), color, Basis(x, y, x.cross(y)), sides)

# --- Ferris wheel ----------------------------------------------------------------------------

func _make_wheel() -> void:
	_wheel = Node3D.new()
	_wheel.transform = wheel
	add_child(_wheel)
	var parts := ToyParts.new(0.4, 0.5)
	var white := _paint(Color("f4f1ea"))
	parts.cylinder(Vector3.ZERO, 0.55, 0.55, 5.6, _paint(COLORS[1]), Basis(Vector3.RIGHT, PI * 0.5), 24)
	for e: float in [-1.0, 1.0]:
		var z := e * 1.75
		parts.cylinder(Vector3(0, 0, z), 1.7, 1.7, 0.4, _paint(COLORS[2]), Basis(Vector3.RIGHT, PI * 0.5), 32)
		for ring: Array in [[WHEEL_R, 0.24, 0], [WHEEL_R * 0.66, 0.16, 1]]:
			var n := 48
			for k in n:
				var a := TAU * (k - 0.03) / n
				var b := TAU * (k + 1.03) / n
				var r: float = ring[0]
				var tone: Color = COLORS[(k / 4) % 6] if ring[2] == 0 else white
				_bar(parts, Vector3(cos(a) * r, sin(a) * r, z), Vector3(cos(b) * r, sin(b) * r, z), ring[1], _paint(tone))
		for k in GONDOLAS:
			var a := TAU * k / GONDOLAS
			var out := Vector3(cos(a), sin(a), 0)
			_bar(parts, out * 1.4 + Vector3(0, 0, z), out * WHEEL_R + Vector3(0, 0, z), 0.17, white)
			var c := TAU * (k + 0.5) / GONDOLAS
			var far := Vector3(cos(c), sin(c), 0) * WHEEL_R * 0.66
			_bar(parts, out * WHEEL_R + Vector3(0, 0, z), far + Vector3(0, 0, z), 0.09, white, 8)
			_bar(parts, Vector3(cos(c + TAU / GONDOLAS), sin(c + TAU / GONDOLAS), 0) * WHEEL_R * 0.66 + Vector3(0, 0, z), Vector3(cos(a + TAU / GONDOLAS), sin(a + TAU / GONDOLAS), 0) * WHEEL_R + Vector3(0, 0, z), 0.09, white, 8)
			for q in 7:
				_bulb(parts, out * (3.4 + q * 1.8) + Vector3(0, 0, z + e * 0.2), k + q, 0.15)
		for k in 48:
			var a := TAU * (k + 0.5) / 48.0
			_bulb(parts, Vector3(cos(a), sin(a), 0) * WHEEL_R + Vector3(0, 0, z + e * 0.26), k, 0.2)
	for k in GONDOLAS:
		var a := TAU * k / GONDOLAS
		var hub := Vector3(cos(a), sin(a), 0) * WHEEL_R
		_bar(parts, hub - Vector3(0, 0, 1.75), hub + Vector3(0, 0, 1.75), 0.14, _paint(COLORS[1]))
	_wheel.add_child(parts.build())
	var riders: Array[String] = ["hase", "elch", "schnecke", "katze", "robbe", "loewe"]
	var meshes: Array[Mesh] = []
	for c in 6:
		var tub := ToyParts.new(0.4, 0.5)
		var cloth: Array[Color] = [_paint(COLORS[c]), white]
		tub.turned(Vector3(0, -3.5, 0), PackedVector2Array([Vector2(0.5, 0.0), Vector2(1.1, 0.12), Vector2(1.4, 0.5), Vector2(1.5, 1.15)]), cloth, 12, true)
		tub.cylinder(Vector3(0, -3.4, 0), 1.2, 1.1, 0.12, _paint(COLORS[1]), Basis.IDENTITY, 24)
		for k in 28:
			var a := TAU * (k - 0.03) / 28.0
			var b := TAU * (k + 1.03) / 28.0
			_bar(tub, Vector3(cos(a) * 1.5, -2.35, sin(a) * 1.5), Vector3(cos(b) * 1.5, -2.35, sin(b) * 1.5), 0.09, _paint(COLORS[1]), 8)
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			_bar(tub, Vector3(cos(a) * 1.45, -2.4, sin(a) * 1.45), Vector3(cos(a) * 1.3, -0.55, sin(a) * 1.3), 0.07, white, 8)
		tub.tent_roof(Vector3(0, -0.65, 0), 1.75, 0.85, cloth, 12, 0.35)
		meshes.append(tub.build().mesh)
	for k in GONDOLAS:
		var g := Node3D.new()
		add_child(g)
		var body := MeshInstance3D.new()
		body.mesh = meshes[k % 6]
		g.add_child(body)
		if k % 2 == 0:
			_toy(g, riders[k / 2], Vector3(0, -3.35, 0), 2.0, 0.0 if k % 4 == 0 else PI)
		_gondolas.append(g)

# --- Carousels -------------------------------------------------------------------------------

func _make_carousel() -> void:
	_disc = Node3D.new()
	_disc.position = carousel
	add_child(_disc)
	var parts := ToyParts.new(0.4, 0.5)
	var gold := _paint(COLORS[1])
	var white := _paint(Color("fff4dc"))
	var r := 7.6
	parts.cylinder(Vector3(0, 0.42, 0), r, r - 0.2, 0.5, _paint(COLORS[0]), Basis.IDENTITY, 56)
	parts.cylinder(Vector3(0, 0.69, 0), r - 0.1, r - 0.1, 0.08, white, Basis.IDENTITY, 56)
	var middle: Array[Color] = [white, _paint(Color("ff8fc0")), white, _paint(Color("8fd8ff"))]
	parts.turned(Vector3(0, 0.7, 0), PackedVector2Array([Vector2(1.9, 0.0), Vector2(1.7, 0.5), Vector2(1.7, 4.2), Vector2(2.3, 5.0)]), middle, 16)
	for y: float in [1.2, 4.9]:
		parts.cylinder(Vector3(0, y, 0), 2.0, 2.0, 0.2, gold, Basis.IDENTITY, 32)
	var cloth: Array[Color] = [Surf.of(Color("ff5f9a"), Surf.LINEN), Surf.of(Color("fff4dc"), Surf.LINEN), Surf.of(Color("5fc3f0"), Surf.LINEN), Surf.of(Color("fff4dc"), Surf.LINEN)]
	parts.cylinder(Vector3(0, 5.75, 0), r + 0.15, r + 0.15, 0.35, gold, Basis.IDENTITY, 56)
	parts.tent_roof(Vector3(0, 5.9, 0), r + 0.4, 3.2, cloth, 16, 0.9)
	for k in 32:
		var a := TAU * k / 32.0
		_bulb(parts, Vector3(cos(a) * (r + 0.45), 5.95, sin(a) * (r + 0.45)), k, 0.17)
		_bulb(parts, Vector3(cos(a) * (r - 0.05), 0.45, sin(a) * (r - 0.05)), k + 1, 0.12)
	var kinds: Array[String] = ["horse_cream", "horse_caramel", "horse_mint"]
	var riders := {1: "katze", 4: "loewenjunges", 7: "hase"}
	for k in 9:
		var a := TAU * k / 9.0
		var out := Vector3(cos(a), 0, sin(a))
		var far := 5.9 if k % 2 == 0 else 4.4
		_bar(parts, out * far + Vector3(0, 0.7, 0), out * far + Vector3(0, 5.7, 0), 0.08, gold)
		var horse := Node3D.new()
		horse.position = out * far
		horse.rotation_order = EULER_ORDER_YXZ
		horse.rotation.y = -a   # the disc turns clockwise, noses first
		_disc.add_child(horse)
		_model(horse, kinds[k % 3])
		if riders.has(k):
			_toy(horse, riders[k], Vector3(0, 1.75, -0.12), 1.35, 0.0)
		_horses.append(horse)
	_disc.add_child(parts.build())

func _make_chairs() -> void:
	var base := ToyParts.new(0.4, 0.5)
	var gold := _paint(COLORS[1])
	var white := _paint(Color("fff4dc"))
	var tower: Array[Color] = [_paint(COLORS[2]), white]
	base.turned(chairs, PackedVector2Array([Vector2(2.6, 0.0), Vector2(2.4, 0.7), Vector2(1.5, 1.1), Vector2(1.15, 2.0), Vector2(1.1, 8.0), Vector2(1.6, 9.0)]), tower, 16)
	base.cylinder(chairs + Vector3(0, 1.05, 0), 1.75, 1.75, 0.2, gold, Basis.IDENTITY, 32)
	for k in 18:
		_bulb(base, chairs + Vector3(cos(k * 1.05) * 1.2, 2.0 + k * 0.36, sin(k * 1.05) * 1.2), k, 0.15)
	add_child(base.build())
	_tower = Node3D.new()
	_tower.position = chairs
	add_child(_tower)
	var parts := ToyParts.new(0.4, 0.5)
	parts.cylinder(Vector3(0, 9.1, 0), 5.2, 4.9, 0.5, gold, Basis.IDENTITY, 48)
	parts.tent_roof(Vector3(0, 9.3, 0), 5.5, 2.6, [Surf.of(COLORS[2], Surf.LINEN), Surf.of(Color("fff4dc"), Surf.LINEN)] as Array[Color], 16, 0.8)
	for k in 24:
		var a := TAU * k / 24.0
		_bulb(parts, Vector3(cos(a) * 5.55, 9.4, sin(a) * 5.55), k, 0.18)
	_tower.add_child(parts.build())
	var seat_meshes: Array[Mesh] = []
	for c in 3:
		var seat := ToyParts.new(0.4, 0.5)
		seat.box(Vector3(0, -5.0, 0), Vector3(0.9, 0.14, 1.0), _paint(COLORS[c * 2]))
		seat.box(Vector3(0, -4.55, 0.48), Vector3(0.9, 0.85, 0.12), _paint(COLORS[c * 2]))
		for x: float in [-0.42, 0.42]:
			_bar(seat, Vector3(x, 0, 0), Vector3(x, -4.95, 0.42), 0.035, _paint(Color("dfe4ee")), 6)
			_bar(seat, Vector3(x, 0, 0), Vector3(x, -4.95, -0.42), 0.035, _paint(Color("dfe4ee")), 6)
		seat_meshes.append(seat.build().mesh)
	var riders := {0: "baer", 3: "dino", 6: "robbe", 9: "junge"}
	for k in CHAIRS:
		var seat := Node3D.new()
		_tower.add_child(seat)
		var body := MeshInstance3D.new()
		body.mesh = seat_meshes[k % 3]
		seat.add_child(body)
		if riders.has(k):
			_toy(seat, riders[k], Vector3(0, -4.95, 0), 1.5, PI)
		_seats.append(seat)

# --- The dragon --------------------------------------------------------------------------------

func _make_train() -> void:
	for k in rail.size():
		if rail[k].y > _top:
			_top = rail[k].y
			_lift = k * STEP
	var kinds: Array[String] = ["dragon_head", "dragon_car", "dragon_car", "dragon_tail"]
	var riders: Array[String] = ["maehnenloewe", "duplojunge", "baer", "bauarbeiterin"]
	for k in kinds.size():
		var car := Node3D.new()
		add_child(car)
		_model(car, kinds[k])
		_toy(car, riders[k], Vector3(0, 0.95, -0.1), 1.75, 0.0)
		_cars.append(car)

func _on_rail(s: float) -> Transform3D:
	var n := rail.size()
	var u := fposmod(s / STEP, n)
	var i := int(u) % n
	var f := u - floorf(u)
	var at := rail[i].lerp(rail[(i + 1) % n], f)
	var ahead := (rail[(i + 3) % n].lerp(rail[(i + 4) % n], f) - rail[(i - 3 + n) % n].lerp(rail[(i - 2 + n) % n], f)).normalized()
	var up := rail_ups[i].lerp(rail_ups[(i + 1) % n], f)
	var x := up.cross(ahead).normalized()
	return Transform3D(Basis(x, ahead.cross(x), ahead), at + ahead.cross(x) * 0.12)

## Waits in the station, is pulled up the first hill, then rolls: fast below, slow on top.
func _ride(delta: float) -> void:
	var long := rail.size() * STEP
	if _wait > 0.0:
		_wait -= delta
	else:
		var s := _at
		var want := 4.5
		if s > _lift:
			want = sqrt(16.0 + 2.0 * 9.8 * 0.55 * maxf(_top - rail[int(s / STEP) % rail.size()].y, 0.0))
		want = minf(want, sqrt(2.0 * 3.5 * maxf(long - s, 0.0)) + 0.6)   # brakes before the station
		_speed = lerpf(_speed, want, 1.0 - exp(-delta * 2.5))
		_at += _speed * delta
		if _at >= long:
			_at = 0.0
			_speed = 0.0
			_wait = STOP_SECONDS
	for k in _cars.size():
		_cars[k].transform = _on_rail(_at + 5.0 - k * CAR_GAP)

# --- Balloons ------------------------------------------------------------------------------------

func _make_balloon(k: int) -> void:
	var b := balloons[k]
	var node := Node3D.new()
	node.scale = Vector3.ONE * b.w
	add_child(node)
	var parts := ToyParts.new(0.6, 0.15)
	var sets: Array = [[0, 1], [2, -1, 0, -1], [3, 1, 4, 1], [5, -1], [4, -1, 2, -1]]
	var colors: Array[Color] = []
	for c: int in sets[k % sets.size()]:
		colors.append(Surf.of(COLORS[c] if c >= 0 else Color("fff4dc"), Surf.SATIN))
	var skin := PackedVector2Array()
	for j in 15:
		var u := j / 14.0
		var a := lerpf(-1.18, PI * 0.5, u)
		var r := 5.0 * cos(a)
		skin.append(Vector2(r, 5.4 * sin(a) + (minf(a, 0.0) * 1.6)))
	skin[0].x = 1.4
	skin[14].x = 0.02
	parts.turned(Vector3(0, 10.4, 0), skin, colors, 16, true)
	var wicker := Surf.of(Color("c08a4a"), Surf.WOOL)
	parts.cylinder(Vector3(0, 0.65, 0), 1.15, 0.95, 1.3, wicker, Basis.IDENTITY, 24)
	parts.cylinder(Vector3(0, 1.32, 0), 1.24, 1.24, 0.16, _paint(Color("8a5526")), Basis.IDENTITY, 24)
	for q in 8:
		var a := TAU * q / 8.0
		_bar(parts, Vector3(cos(a) * 1.15, 1.3, sin(a) * 1.15), Vector3(cos(a) * 1.4, 10.4 + skin[0].y, sin(a) * 1.4), 0.035, _paint(Color("fff4dc")), 6)
	node.add_child(parts.build())
	_toy(node, ["loewe", "elch", "duplojunge", "katze", "dino"][k % 5], Vector3(0, 0.75, 0), 1.9, 2.0 + k)
	_air.append(node)
