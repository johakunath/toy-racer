class_name RideLife extends AlpineLife
## The moving half of the newer rides on the Riesenrunde (the still half: tools/track_rides.gd):
## the drop tower, the octopus, toys coming down the helter-skelter, bumper cars, the swinging
## dragon ship and the bear at "Hau den Lukas". No colliders, and nothing in the headless checks.

@export var tower := Vector3.ZERO
@export var octopus := Vector3.ZERO
@export var helter := Vector3.ZERO
@export var scooter := Transform3D()     ## middle of the floor, x along its long side
@export var ship := Transform3D()        ## its axle, x along it
@export var lukas := Transform3D()

const TOWER := 25.0
const FLOOR := Vector2(9.0, 5.6)
const SHIP_AXLE := 10.4
const SHIP_R := 8.4
const ARMS := 8
const PAINTS: Array[Color] = [Color("e3242b"), Color("ffbf1f"), Color("2a7de1"), Color("2fae5a"), Color("ff8a1e"), Color("8a4fd8"), Color("ff6fae"), Color("19b8c4")]
const GUESTS: Array[String] = ["baer", "hase", "katze", "elch", "loewe", "robbe", "dino", "schnecke", "loewenjunges", "maehnenloewe"]
const TOWER_ROUND := 14.0
const LUKAS_ROUND := 4.2

var _seats: Node3D
var _hub: Node3D
var _arms: Array[Node3D] = []
var _cups: Array[Node3D] = []
var _sliders: Array[Node3D] = []
var _way := PackedVector3Array()
var _cars: Array[Node3D] = []
var _car_at: Array[Vector2] = []
var _car_way: Array[Vector2] = []
var _car_shake := PackedFloat32Array()
var _ship_node: Node3D
var _hitter: Node3D
var _hammer: Node3D
var _puck: Node3D
var _gong: Node3D
var _ding: AudioStreamPlayer3D
var _rang := -1

## The middle of the slide, from the top of the helter-skelter down to the mat.
static func spiral() -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := 84
	for k in n + 1:
		var u := float(k) / n
		var a := -0.4 + TAU * 2.4 * u
		out.append(Vector3(cos(a), 0, sin(a)) * lerpf(3.6, 4.1, u) + Vector3(0, lerpf(12.0, 0.75, pow(u, 0.96)), 0))
	var last := out[n]
	var ahead := (out[n] - out[n - 1]) * Vector3(1, 0, 1)
	for k in 7:      # and straight out over the lawn
		out.append(last + ahead.normalized() * 0.42 * (k + 1) + Vector3(0, -0.06 * (k + 1), 0))
	return out

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_make_seats()
	_make_octopus()
	_way = spiral()
	for k in 3:
		var toy := _guest(["hase", "loewenjunges", "dino"][k], 1.6)
		var mat := ToyParts.new(0.8, 0.0)
		mat.box(Vector3(0, 0.02, 0.1), Vector3(1.0, 0.08, 1.7), Surf.of(PAINTS[k * 2], Surf.LINEN))
		toy.add_child(mat.build())
		_sliders.append(toy)
	_make_cars()
	_make_ship()
	_make_lukas()
	set_process(true)

func _process(delta: float) -> void:
	_time += minf(delta, 0.1)
	_drop()
	_turn_octopus()
	_slide()
	_bump(minf(delta, 0.05))
	var swing := 0.98 * sin(_time * 1.05) * (0.55 + 0.45 * sin(_time * 0.11) ** 2)
	_ship_node.basis = ship.basis * Basis(Vector3.RIGHT, swing)
	_hit()

func _guest(id: String, height: float, parent: Node3D = null) -> Node3D:
	var node := Node3D.new()
	var model := (load(TOY % id) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * height / 0.7
	node.add_child(model)
	(parent if parent else self as Node3D).add_child(node)
	ToyLook.apply(node, ToyLook.Kind.DRIVER)
	return node

# --- Drop tower ----------------------------------------------------------------------------------

func _make_seats() -> void:
	var parts := ToyParts.new(0.4, 0.5)
	parts.turned(Vector3.ZERO, PackedVector2Array([Vector2(1.35, -0.3), Vector2(1.75, 0.0), Vector2(1.75, 1.9), Vector2(1.35, 2.2)]), [_paint(PAINTS[2]), _paint(PAINTS[1])] as Array[Color], 8, true)
	for k in 8:
		var a := TAU * k / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var turn := Basis(Vector3.UP, -a)
		parts.box(out * 2.25 + Vector3(0, 0.05, 0), Vector3(1.1, 0.2, 1.1), _paint(PAINTS[k]), turn)
		parts.box(out * 1.85 + Vector3(0, 0.9, 0), Vector3(0.2, 1.7, 1.1), _paint(PAINTS[k]), turn)
		parts.ball(out * 1.95 + Vector3(0, 2.35, 0), Vector3.ONE * 0.16, Surf.of(Color("ffd23c"), Surf.GLOW))
		_bar(parts, out * 2.75 + Vector3(0, 0.75, 0) + turn.z * 0.45, out * 2.75 + Vector3(0, 0.75, 0) - turn.z * 0.45, 0.08, _paint(PAINTS[1]))
	_seats = _holder(Transform3D(Basis.IDENTITY, tower), parts)
	for k in 8:
		var a := TAU * k / 8.0
		var toy := _guest(GUESTS[k], 1.5, _seats)
		toy.position = Vector3(cos(a), 0, sin(a)) * 2.25 + Vector3(0, 0.15, 0)
		toy.rotation.y = PI * 0.5 - a

## Slowly up, a look round, and whoosh; near the ground it springs back softly.
func _drop() -> void:
	var t := fmod(_time, TOWER_ROUND)
	var top := TOWER - 3.6
	var y := 0.9
	if t < 7.5:
		y = lerpf(0.9, top, smoothstep(0.0, 7.5, t))
	elif t < 9.4:
		y = top + 0.15 * sin((t - 7.5) * 9.0)
	else:
		var f := t - 9.4
		y = top - 11.0 * f * f
		if y < 3.0:
			var since := f - sqrt((top - 3.0) / 11.0)
			y = 0.9 + 2.1 * exp(-since * 1.7) * absf(cos(since * 4.2))
	_seats.position = tower + Vector3(0, y, 0)
	_seats.rotation.y = 0.35 * _time

# --- Octopus -------------------------------------------------------------------------------------

func _make_octopus() -> void:
	_hub = Node3D.new()
	_hub.position = octopus
	add_child(_hub)
	var king := (load("res://assets/models/bath/octopus.glb") as PackedScene).instantiate() as Node3D
	king.scale = Vector3.ONE * 1.6
	king.position.y = 2.7
	_hub.add_child(king)
	var drum := ToyParts.new(0.4, 0.5)
	drum.turned(Vector3.ZERO, PackedVector2Array([Vector2(2.6, -0.2), Vector2(2.0, 0.7), Vector2(2.0, 2.0), Vector2(2.7, 2.7), Vector2(0.1, 2.8)]), [_paint(PAINTS[5]), _paint(PAINTS[1])] as Array[Color], 8, true)
	_hub.add_child(drum.build())
	ToyLook.apply(king, ToyLook.Kind.DRIVER)
	for k in ARMS:
		var arm := Node3D.new()
		arm.rotation.y = TAU * k / ARMS
		arm.position.y = 1.9
		_hub.add_child(arm)
		var parts := ToyParts.new(0.4, 0.5)
		var last := Vector3(0, 0, 1.6)
		for q in 6:
			var u := (q + 1) / 6.0
			var next := Vector3(0, 1.5 * sin(PI * u * 0.8), 1.6 + 5.4 * u)
			_bar(parts, last, next, lerpf(0.42, 0.24, u), _paint(PAINTS[5]))
			parts.ball(next, Vector3.ONE * lerpf(0.44, 0.27, u), _paint(PAINTS[6] if q % 2 else PAINTS[5]))
			last = next
		arm.add_child(parts.build())
		_arms.append(arm)
		var bowl := ToyParts.new(0.4, 0.6)
		bowl.turned(Vector3(0, -2.1, 0), PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.9, 0.25), Vector2(1.3, 1.0), Vector2(1.3, 1.25), Vector2(1.15, 1.25), Vector2(0.8, 0.45), Vector2(0.05, 0.4)]), [_paint(PAINTS[k]), _paint(Color("fff4e0"))] as Array[Color], 10, true)
		for s: float in [-1.0, 1.0]:
			_bar(bowl, Vector3(s * 1.2, -0.9, 0), Vector3(0, 0.0, 0), 0.06, _paint(Color("f4f1ea")))
		var cup := Node3D.new()
		cup.position = last
		cup.add_child(bowl.build())
		arm.add_child(cup)
		var toy := _guest(GUESTS[(k * 3 + 1) % 10], 1.6, cup)
		toy.position = Vector3(0, -1.65, 0)
		_cups.append(cup)

func _turn_octopus() -> void:
	_hub.rotation.y = -_time * 0.85
	for k in _arms.size():
		var lift := 0.22 + 0.22 * sin(_time * 1.7 + k * TAU / ARMS * 2.0)
		_arms[k].rotation.x = -lift
		_cups[k].rotation = Vector3(lift, 0.5 * sin(_time * 1.1 + k), 0.22)

# --- Helter-skelter ------------------------------------------------------------------------------

func _slide() -> void:
	var n := _way.size() - 1
	for k in _sliders.size():
		var t := fmod(_time + k * 3.1, 9.3)
		var u := clampf(t / 7.6, 0.0, 1.0)
		var at := pow(u, 1.25) * n
		var i := mini(int(at), n - 1)
		var d := (_way[i + 1] - _way[i]).normalized()
		var x := Vector3.UP.cross(d).normalized()
		_sliders[k].transform = Transform3D(Basis(x, d.cross(x), d) * Basis(Vector3.BACK, 0.12 * sin(_time * 5.0 + k)), helter + _way[i].lerp(_way[i + 1], at - i) + Vector3(0, 0.12 + (0.5 * absf(sin(t * 5.0)) if u >= 1.0 else 0.0), 0))
		_sliders[k].visible = t < 9.1

# --- Bumper cars ---------------------------------------------------------------------------------

func _make_cars() -> void:
	for k in 6:
		var parts := ToyParts.new(0.3, 0.8)
		parts.ball(Vector3(0, 0.55, 0), Vector3(0.95, 0.5, 1.35), _paint(PAINTS[k]))
		parts.ball(Vector3(0, 0.8, 0.75), Vector3(0.7, 0.4, 0.7), _paint(PAINTS[k].lightened(0.15)))
		for q in 20:
			var a := TAU * q / 20.0
			var b := TAU * (q + 1) / 20.0
			_bar(parts, Vector3(cos(a) * 1.08, 0.32, sin(a) * 1.5), Vector3(cos(b) * 1.08, 0.32, sin(b) * 1.5), 0.2, Surf.of(Color("23262e"), Surf.RUBBER))
		for s: float in [-1.0, 1.0]:
			parts.ball(Vector3(s * 0.4, 0.75, 1.3), Vector3.ONE * 0.16, Surf.of(Color("fff2b0"), Surf.GLOW))
		_bar(parts, Vector3(0, 0.7, -1.15), Vector3(0, 4.75, -1.15), 0.04, _paint(Color("f4f1ea")))
		parts.box(Vector3(0, 1.25, -0.85), Vector3(1.0, 0.9, 0.2), _paint(PAINTS[(k + 1) % 8]))
		var car := _holder(Transform3D.IDENTITY, parts)
		var toy := _guest(GUESTS[(k * 2 + 3) % 10], 1.6, car)
		toy.position = Vector3(0, 0.75, -0.3)
		_cars.append(car)
		_car_at.append(Vector2(-6.0 + (k % 3) * 6.0, -2.4 if k < 3 else 2.4))
		_car_way.append(Vector2.from_angle(k * 1.7) * 2.6)
		_car_shake.append(0.0)

## They drive on, bounce off the walls and off each other, and wobble when they do.
func _bump(delta: float) -> void:
	for k in _cars.size():
		_car_way[k] = _car_way[k].rotated(0.9 * sin(_time * 0.7 + k * 2.1) * delta).normalized() * 2.7
		_car_at[k] += _car_way[k] * delta
		_car_shake[k] = move_toward(_car_shake[k], 0.0, delta * 1.4)
		for axis in 2:
			var edge := FLOOR[axis] - 1.6
			if absf(_car_at[k][axis]) > edge:
				_car_at[k][axis] = clampf(_car_at[k][axis], -edge, edge)
				_car_way[k][axis] = -_car_way[k][axis]
				_car_shake[k] = 1.0
		for j in k:
			var off := _car_at[k] - _car_at[j]
			if off.length() < 2.6:
				var away := off.normalized() if off.length() > 0.01 else Vector2.RIGHT
				var push := (2.6 - off.length()) * 0.5
				_car_at[k] += away * push
				_car_at[j] -= away * push
				if _car_way[k].dot(away) < 0.0:
					_car_way[k] = _car_way[k].bounce(away)
					_car_shake[k] = 1.0
				if _car_way[j].dot(away) > 0.0:
					_car_way[j] = _car_way[j].bounce(away)
					_car_shake[j] = 1.0
		var node := _cars[k]
		var want := atan2(_car_way[k].x, _car_way[k].y)
		var yaw := lerp_angle(node.get_meta("yaw", want), want, 1.0 - exp(-3.0 * delta))
		node.set_meta("yaw", yaw)
		var shake := _car_shake[k]
		node.transform = scooter * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.16 * shake * sin(_time * 26.0)), Vector3(_car_at[k].x, 0.12 * shake * absf(sin(_time * 15.0)), _car_at[k].y))

# --- Dragon ship ---------------------------------------------------------------------------------

func _make_ship() -> void:
	var parts := ToyParts.new(0.4, 0.4)
	var n := 16
	for k in n:       # the hull: an arc under the axle, narrow at both ends
		var a0 := lerpf(-0.62, 0.62, float(k) / n)
		var a1 := lerpf(-0.62, 0.62, float(k + 1) / n)
		var mid := (a0 + a1) * 0.5
		var wide := 1.5 * sqrt(maxf(1.0 - pow(absf(mid) / 0.72, 3.0), 0.05))
		var turn := Basis(Vector3.RIGHT, mid)
		var at := func(r: float) -> Vector3: return Vector3(0, -cos(mid) * r, -sin(mid) * r)
		for row in 4:
			var r := SHIP_R + 0.2 - row * 0.4
			parts.box(at.call(r), Vector3(2.0 * wide * (0.62 + 0.13 * row), 0.42, 2.0 * SHIP_R * tan((a1 - a0) * 0.5) + 0.05), Surf.of([Color("8f5a2a"), Color("b9752f"), Color("8f5a2a"), Color("d8301f")][row], Surf.WOOD_Z if row < 3 else Surf.PAINTED), turn)
		if k % 2 == 0:
			for s: float in [-1.0, 1.0]:
				parts.ball(at.call(SHIP_R - 0.62) + Vector3(s * wide * 1.02, 0, 0), Vector3(0.1, 0.36, 0.36), _paint(PAINTS[(k / 2) % 8]), turn)
	for e: float in [-0.42, 0.42]:
		for s: float in [-1.0, 1.0]:
			_bar(parts, Vector3(s * 1.2, 0, 0), Vector3(s * 1.15, -cos(e) * (SHIP_R - 1.2), -sin(e) * (SHIP_R - 1.2)), 0.13, _paint(Color("ffbf1f")))
	_ship_node = _holder(ship, parts)
	for s: float in [-1.0, 1.0]:
		var head := (load("res://assets/models/fair/dragon_head.glb") as PackedScene).instantiate() as Node3D
		head.scale = Vector3.ONE * 0.85
		head.transform = Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI) * Basis(Vector3.RIGHT, -0.55), Vector3(0, -cos(0.7) * (SHIP_R - 1.5), s * sin(0.7) * (SHIP_R + 0.2))).scaled_local(Vector3.ONE * 0.85)
		_ship_node.add_child(head)
		ToyLook.apply(head, ToyLook.Kind.DRIVER)
	for k in 5:
		var a := (k - 2) * 0.24
		var toy := _guest(GUESTS[(k * 3) % 10], 1.8, _ship_node)
		toy.transform = Transform3D(Basis(Vector3.RIGHT, -a) * Basis(Vector3.UP, 0.0 if k < 3 else PI), Vector3(0, -cos(a) * (SHIP_R - 1.0), sin(a) * (SHIP_R - 1.0)))

# --- Hau den Lukas -------------------------------------------------------------------------------

func _make_lukas() -> void:
	var bear := _guest("baer", 2.6)
	bear.transform = lukas * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.6, 0.1, 0.7))
	_hitter = bear
	var parts := ToyParts.new(0.4, 0.4)
	_bar(parts, Vector3.ZERO, Vector3(0, 2.0, 0), 0.09, Surf.of(Color("c98a4b"), Surf.WOOD_X))
	parts.cylinder(Vector3(0, 2.1, 0), 0.42, 0.42, 1.1, _paint(Color("e3242b")), Basis(Vector3.RIGHT, PI * 0.5), 20)
	_hammer = _holder(Transform3D.IDENTITY, parts)
	var puck := ToyParts.new(0.3, 0.6)
	puck.ball(Vector3.ZERO, Vector3(0.36, 0.26, 0.2), _paint(Color("2a7de1")))
	_puck = _holder(Transform3D.IDENTITY, puck)
	var gong := ToyParts.new(0.2, 0.9)
	gong.ball(Vector3.ZERO, Vector3(0.75, 0.6, 0.45), Surf.of(Color("ffc83a"), Surf.METAL))
	_gong = _holder(lukas * Transform3D(Basis.IDENTITY, Vector3(0, 10.2, -0.1)), gong)
	_ding = AudioStreamPlayer3D.new()
	_ding.stream = load("res://assets/sfx/chime.wav")
	_ding.bus = &"Effects"
	_ding.pitch_scale = 1.9
	_ding.unit_size = 9.0
	_ding.max_distance = 45.0
	add_child(_ding)
	_ding.global_position = lukas.origin + Vector3(0, 9, 0)

## Every third blow rings the bell.
func _hit() -> void:
	var round := int(_time / LUKAS_ROUND)
	var t := fmod(_time, LUKAS_ROUND)
	var full := round % 3 == 2
	var swing := -0.9 * smoothstep(0.0, 1.2, t) + 2.45 * smoothstep(1.35, 1.6, t) - 1.55 * smoothstep(2.6, 3.4, t)
	_hammer.transform = lukas * Transform3D(Basis(Vector3.BACK, -swing), Vector3(-1.9, 1.2, 0.7))
	_hitter.transform = lukas * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.2 * swing), Vector3(-2.6, 0.1 + (0.6 * absf(sin(t * 6.0)) if full and t > 2.3 else 0.0), 0.7))
	var goal: float = 8.4 if full else [3.6, 6.0][round % 2]
	var rise := t - 1.6
	var y := 0.9
	if rise > 0.0:
		var peak := 0.55
		y = 0.9 + goal * maxf(1.0 - pow((rise - peak) / peak, 2.0), 0.0) if rise < peak else 0.9 + goal * maxf(1.0 - pow((rise - peak) / (peak * 1.6), 2.0), 0.0)
		if full and rise > peak and _rang != round:
			_rang = round
			if _ding.is_inside_tree():
				_ding.play()
	_puck.position = lukas * Vector3(0, y, 0.02)
	var since := t - 2.15
	_gong.rotation.z = 0.5 * sin(since * 24.0) * exp(-since * 2.4) if full and since > 0.0 else 0.0
