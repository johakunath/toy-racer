class_name TowJob extends RescueJob
## The ice-cream van's wheels have rolled away. Left and right work the tow truck's winch: it lifts
## the van. Then wheels are tried on: a doughnut and a pizza first, a biscuit and half a melon next.
## The van bumps along on them until the animals have eaten them up. In the end the real wheels
## come home all by themselves, and every press throws a scoop of ice cream on somebody's head.
## Left alone everything goes by itself.

enum Part { LIFT, FIT, RIDE, EAT, ROLL, ICE, PARTY, DONE }

const BIG := 2.9
const VAN := 1.5
const SUNK := -0.46              ## how low the van sits without wheels
const LIFTS := 3                 ## presses to lift it
const ALONE := 1.15              ## seconds without a press: then it goes by itself
const ROUNDS := [["donut", "pizza"], ["cookie", "melon"]]
const SOUNDS := {"donut": 1.0, "pizza": 0.85, "cookie": 1.2, "melon": 0.7}
const AXLES := [Vector3(-1.42, 0.62, 1.32), Vector3(1.42, 0.62, 1.32)]   ## front and back, on the near side, van's own size
const RIM := 0.62
const RIDE_TIME := 2.7
const EAT_TIME := 2.3
const ROLL_TIME := 3.4
const SCOOPS := 14
const FLY := 0.62
const FLAVOURS: Array[Color] = [Color("ff8fb3"), Color("7a4526"), Color("fff0c9"), Color("9fe0c8"), Color("8a6be0"), Color("ffb13d")]
const GUESTS := [["elch", 2.7, Vector3(-7.7, 0, 5.4)], ["pig", 2.0, Vector3(-4.9, 0, 6.7)], ["frog", 1.5, Vector3(-1.9, 0, 7.4)],
	["duckling", 1.45, Vector3(1.2, 0, 7.5)], ["hase", 2.1, Vector3(4.2, 0, 6.9)], ["baer", 2.5, Vector3(7.2, 0, 5.6)]]

class Scoop:
	var node: Node3D
	var time := 0.0
	var guest := 0
	var from := Vector3.ZERO
	var spin := 0.0

class Tow:
	var visual: KartVisual
	var arm: Node3D
	var foot: Node3D
	var pulley: Node3D
	var hook: Node3D
	var cable: MeshInstance3D
	var hinge := Vector3.ZERO
	var tip := Vector3.ZERO

var part := Part.LIFT

var _time := 0.0
var _part_time := 0.0
var _since := 0.0
var _round := 0
var _lifted := 0
var _fitted := 0
var _lift := 0.0
var _lift_goal := 0.0
var _jolt := 0.0
var _shift := 0.0                ## the van along the grass
var _bump := 0.0
var _was: Array[bool] = [false, false]
var _van: Node3D
var _wheels: Array[Node3D] = []      ## what is on the axles now: near and far of each
var _flying: Array[Tween] = []
var _real: Array[Node3D] = []
var _chase := 0.0                ## the runaway wheels' way round the van ...
var _fled := -1.0                ## ... until the tow truck comes: then off they go (seconds)
var _tows: Array[Tow] = []
var _guests: Array[RescueActor] = []
var _hats := PackedInt32Array()
var _scoops: Array[Scoop] = []
var _thrown := 0
var _hook_on := 1.0

func build() -> void:
	super()
	_van = Node3D.new()
	add_child(_van)
	model("icevan", VAN, Vector3.ZERO, _van).rotation.y = -PI * 0.5
	for spec: Array in GUESTS:
		_guests.append(actor(spec[0], spec[1], spec[2] as Vector3))
		_look_at(_guests[-1], Vector3(0, 0, 0.5))
	_hats.resize(GUESTS.size())
	for k in 4:
		_real.append(model("icewheel", VAN))
	_draw_van(0.0)

func _look_at(toy: RescueActor, at: Vector3) -> void:
	toy.rotation.y = atan2(at.x - toy.position.x, at.z - toy.position.z)

func picture() -> Array[Vector3]:
	return [Vector3(-7.4, 4.4, 10.6), Vector3(-0.6, 2.6, 0.0)]

func parking(index: int, _count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, side * (PI * 0.5 - 0.38)), Vector3(side * 8.6, 0, 1.2))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var tow := Tow.new()
		tow.visual = double(i, BIG)
		tow.visual.transform = parking(i, explorers.size()) * Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3.ZERO)
		var folded := tow.visual.find_child("on-boom", true, false) as Node3D
		if folded:
			folded.hide()
		tow.hinge = tow.visual.transform * Vector3(0, 0.50, -0.42)
		var side := -1.0 if i == 0 else 1.0
		tow.tip = Vector3(side * (3.95 * VAN / 1.5 + 0.35), 4.9, 0.7)
		var rig := model("towarm", 1.0, tow.hinge)
		tow.foot = rig.find_child("foot", true, false) as Node3D
		tow.arm = rig.find_child("arm", true, false) as Node3D
		tow.pulley = rig.find_child("pulley", true, false) as Node3D
		tow.hook = model("hook", 0.62)
		tow.cable = CraneRig.make_cable(0.055, Color("2b2f3c"))
		add_child(tow.cable)
		_tows.append(tow)
	_fled = 0.0
	say("giggle", -8.0, 1.5)
	stage.open(to_scene(Vector3(-7.0, 7.6, 21.0)), to_scene(Vector3(0, 2.6, 0)), 46.0)
	stage.move(to_scene(Vector3(-0.4, 6.8, 18.6)), to_scene(Vector3(-0.4, 2.7, 0)), 45.0, 1.8)

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	_since += delta
	var pressed := press(_was)
	match part:
		Part.LIFT:
			if _part_time > (1.4 if _round == 0 else 0.5) and ((pressed and _since > 0.2) or _since > ALONE):
				_since = 0.0
				_lifted += 1
				_lift_goal = float(_lifted) / LIFTS
				_jolt = 1.0
				say("click", -4.0, 0.7 + 0.12 * _lifted)
				say("rock", -12.0, 1.6)
				_van_smile()
				if _lifted >= LIFTS:
					_go(Part.FIT)
		Part.FIT:
			if _round == ROUNDS.size():
				_go(Part.ROLL)
				_call_wheels()
			elif _fitted < 2 and _part_time > 0.5 and ((pressed and _since > 0.3) or _since > ALONE):
				_since = 0.0
				_fit(ROUNDS[_round][_fitted], _fitted)
				_fitted += 1
			elif _fitted == 2 and _since > 1.15:
				_go(Part.RIDE)
				say("horn", -7.0, 1.3)
		Part.RIDE:
			_ride()
			if _part_time > RIDE_TIME:
				_go(Part.EAT)
				_eat()
		Part.EAT:
			if _part_time > EAT_TIME:
				_round += 1
				_lifted = 0
				_fitted = 0
				_go(Part.LIFT)
		Part.ROLL:
			if _part_time > ROLL_TIME:
				_go(Part.ICE)
				UiKit.play(self, "found", -3.0)
				stage.move(to_scene(Vector3(0, 6.2, 17.6)), to_scene(Vector3(0, 2.5, 1.5)), 45.0, 1.2)
				for k in _guests.size():
					_look_at(_guests[k], Vector3(_guests[k].position.x * 0.5, 0, 24.0))
		Part.ICE:
			if _thrown < SCOOPS and _part_time > 0.8 and ((pressed and _since > 0.16) or _since > 0.85):
				_since = 0.0
				_throw()
			if _thrown >= SCOOPS and _scoops.is_empty():
				_party()
		Part.PARTY:
			if pressed:
				_guests.pick_random().wiggle()
				say("giggle" if randf() < 0.4 else "boing", -8.0, randf_range(0.9, 1.3))
			if _part_time > 6.5:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0
	_since = 0.0

func _van_smile() -> void:
	burst(Vector3(-2.6, 0.3, 1.6), Color("d9c49a"), 8, 0.16, 3.0, 0.6)

## One wrong wheel flies onto its axle, on both sides of the van.
func _fit(id: String, axle: int) -> void:
	var from := _guests[1 if axle == 0 else 4]
	from.wiggle(0.4)
	say("whistle", -14.0, 1.1)
	for far in 2:
		var wheel := model(id, VAN)
		_wheels.append(wheel)
		var start_at := from.position + Vector3(0, from.tall, 0)
		var yaw := -PI * 0.5 if far == 0 else PI * 0.5
		wheel.set_meta("axle", axle)
		wheel.set_meta("far", far)
		wheel.set_meta("on", false)
		var fly := wheel.create_tween()
		fly.tween_method(func(s: float) -> void:
			var goal := _axle(axle, far)
			wheel.position = start_at.lerp(goal, s) + Vector3(0, sin(s * PI) * 3.4, 0)
			wheel.basis = (Basis(Vector3.UP, yaw + (1.0 - s) * 5.0)).scaled(Vector3.ONE * VAN), 0.0, 1.0, 0.55)
		fly.tween_callback(func() -> void:
			wheel.set_meta("on", true)
			if far == 0:
				_jolt = 1.0
				say("plop", -2.0, SOUNDS[id])
				say("giggle", -11.0, 1.1)
				burst(_axle(axle, 0), [Color("ff8fc0"), Color("ffcf5a"), Color("8a5230"), Color("ff5a5a")][ROUNDS[_round].find(id) + 2 * _round], 10, 0.12, 4.0, 0.6))

## Where an axle ends, in the scene: near side (0) or far side (1).
func _axle(k: int, far: int) -> Vector3:
	var a: Vector3 = AXLES[k]
	return _van.transform * (Vector3(a.x, a.y, a.z * (1.0 if far == 0 else -1.0)) * VAN)

## A test ride to and fro. A doughnut wobbles, half a melon hops.
func _ride() -> void:
	var s := _part_time / RIDE_TIME
	_shift = -1.5 * sin(s * TAU) * smoothstep(0.0, 0.1, s) * (1.0 - smoothstep(0.9, 1.0, s))
	var rough := 0.30 if _round == 0 else 0.62
	var beat := 9.0 if _round == 0 else 6.6
	var before := _bump
	_bump = absf(sin(_part_time * beat)) * rough * (1.0 - smoothstep(0.9, 1.0, s))
	if before < 0.06 and _bump >= 0.06:
		say("boing", -10.0, randf_range(0.8, 1.2))
	if int((_part_time - 0.016) / 0.7) != int(_part_time / 0.7):
		burst(_axle(1, 0) + Vector3(0, -0.7, 0), Color("e8d6a8"), 6, 0.14, 3.0, 0.5)

## Mm, that smells good: two of them come and eat the wheels.
func _eat() -> void:
	for axle in 2:
		var toy := _guests[1 if axle == 0 else 4]
		var home := toy.position
		var at := _axle(axle, 0) + Vector3(0, 0, 1.7)
		at.y = 0.0
		toy.hop_to(at, 1.2, 0.45)
		var tween := toy.create_tween()
		tween.tween_interval(0.5)
		tween.tween_callback(func() -> void: _look_at(toy, _axle(axle, 0)))
		for bite in 3:
			tween.tween_callback(func() -> void:
				toy.wiggle(0.25)
				say("munch", -3.0, 0.9 + 0.12 * bite)
				for wheel in _wheels:
					if is_instance_valid(wheel) and wheel.get_meta("axle") == axle:
						wheel.scale = Vector3.ONE * VAN * (0.72 - 0.26 * bite)
				burst(_axle(axle, 0) + Vector3(0, 0, 0.3), Color("e8b45e") if _round == 0 else Color("c98a4a"), 9, 0.12, 4.0, 0.7))
			tween.tween_interval(0.27)
		tween.tween_callback(func() -> void:
			if axle == 1:
				say("burp", -4.0, 1.15)
			else:
				_drop()
			_guests[1 if axle == 0 else 4].hop_to(home, 1.4, 0.55, true))
		tween.tween_interval(0.6)
		tween.tween_callback(func() -> void: _look_at(toy, Vector3(0, 0, 0.5)))

## Without wheels the van sits down again.
func _drop() -> void:
	for wheel in _wheels:
		wheel.queue_free()
	_wheels.clear()
	_lift_goal = 0.0
	_lift = 0.35
	_jolt = 1.0
	say("boing", -3.0, 0.6)
	burst(Vector3(0, 0.2, 2.0), Color("d9c49a"), 26, 0.22, 5.0, 0.8)

## The real wheels have had enough of rolling about: hop, hop, hop, home.
func _call_wheels() -> void:
	say("whistle", -5.0, 1.0)
	for k in 4:
		var wheel := _real[k]
		wheel.position = Vector3(-40, 0, 6)
		wheel.show()
		var axle := k % 2
		var far := 0 if k < 2 else 1
		var late := 0.35 + 0.34 * k
		var tween := wheel.create_tween()
		tween.tween_interval(late)
		tween.tween_method(func(s: float) -> void:
			# In from the left, over the grass in bounces, looking at us.
			var x := lerpf(-19.0, AXLES[axle].x * VAN - 0.4, s)
			var y := RIM * VAN + absf(sin(s * PI * 3.0)) * 1.5 * (1.0 - 0.4 * s)
			wheel.position = Vector3(x, y, 4.0 + 0.5 * (k % 3))
			wheel.basis = (Basis(Vector3(0, 0, 1), -s * 15.0) * Basis(Vector3.UP, -PI * 0.5)).scaled(Vector3.ONE * VAN), 0.0, 1.0, 1.35)
		tween.tween_method(func(s: float) -> void:
			var from := Vector3(AXLES[axle].x * VAN - 0.4, RIM * VAN, 4.0 + 0.5 * (k % 3))
			var goal := _axle(axle, far)
			wheel.position = from.lerp(goal, s) + Vector3(0, sin(s * PI) * (1.3 if far == 0 else 4.4), 0)
			var yaw := -PI * 0.5 if far == 0 else lerpf(-PI * 0.5, PI * 0.5, s)
			wheel.basis = (Basis(Vector3.UP, yaw)).scaled(Vector3.ONE * VAN), 0.0, 1.0, 0.45)
		tween.tween_callback(func() -> void:
			wheel.set_meta("axle", axle)
			wheel.set_meta("far", far)
			wheel.set_meta("on", true)
			_wheels.append(wheel)
			_jolt = 1.0
			say("pop", -2.0, 0.8 + 0.15 * k)
			say("friend_happy", -10.0, 1.2 + 0.1 * k))

# --- Ice for everybody -----------------------------------------------------------------------

func _throw() -> void:
	var scoop := Scoop.new()
	scoop.guest = [2, 4, 0, 3, 5, 1][_thrown % 6]
	scoop.node = model("scoop", 0.8)
	tint(scoop.node.find_child("scoop", true, false) as Node3D, FLAVOURS[(_thrown * 5 + _thrown / 6) % FLAVOURS.size()])
	if _thrown < SCOOPS - GUESTS.size():
		(scoop.node.find_child("cherry", true, false) as Node3D).hide()
	scoop.from = _van.transform * (Vector3(0.0, 2.1, 1.7) * VAN)
	scoop.node.position = scoop.from
	scoop.spin = randf_range(-7.0, 7.0)
	_scoops.append(scoop)
	_thrown += 1
	_jolt = maxf(_jolt, 0.5)
	say("squelch", -10.0, 1.3)

func _draw_scoops(delta: float) -> void:
	for scoop: Scoop in _scoops.duplicate():
		scoop.time += delta
		var s := clampf(scoop.time / FLY, 0.0, 1.0)
		var toy := _guests[scoop.guest]
		var goal := toy.position + Vector3(0, _hat_height(scoop.guest), 0)
		scoop.node.position = scoop.from.lerp(goal, s) + Vector3(0, sin(s * PI) * 3.2, 0)
		scoop.node.rotation = Vector3(scoop.spin * (1.0 - s), 0, scoop.spin * 0.6 * (1.0 - s))
		if s >= 1.0:
			_land(scoop)
			_scoops.erase(scoop)

func _scoop_size(guest: int) -> float:
	return 0.36 * float(GUESTS[guest][1])

func _hat_height(guest: int) -> float:
	return float(GUESTS[guest][1]) * 0.93 + _hats[guest] * _scoop_size(guest) * 0.72

func _land(scoop: Scoop) -> void:
	var toy := _guests[scoop.guest]
	var size := _scoop_size(scoop.guest)
	scoop.node.reparent(toy.body, false)
	scoop.node.position = Vector3((_hats[scoop.guest] % 2) * 0.06 * size, _hat_height(scoop.guest), 0)
	scoop.node.rotation = Vector3(0, randf() * TAU, 0)
	_hats[scoop.guest] += 1
	var squash := scoop.node.create_tween()
	squash.tween_property(scoop.node, "scale", Vector3(1.35, 0.6, 1.35) * size, 0.07)
	squash.tween_property(scoop.node, "scale", Vector3.ONE * size, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	toy.wiggle(0.5)
	say("plop", -3.0, 0.8 + 0.07 * (_thrown % 7))
	if scoop.guest % 2 == 0:
		say("giggle", -11.0, randf_range(0.9, 1.3))

func _party() -> void:
	_go(Part.PARTY)
	UiKit.play(self, "fanfare", -3.0)
	rain_confetti(self, 100)
	for toy in _guests:
		toy.dancing = true
	for tow in _tows:
		if tow.visual.driver:
			tow.visual.driver.set_cheering(true)
	for e in explorers:
		e.kart.honk()

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_run_about(delta)
	_draw_van(delta)
	if _tows.is_empty():
		return
	_draw_scoops(delta)
	var held := part in [Part.LIFT, Part.FIT, Part.ROLL]
	_hook_on = move_toward(_hook_on, 1.0 if held else 0.0, delta * 3.0)
	for i in _tows.size():
		_draw_tow(i, _tows[i], delta)

## The four wheels are off: they chase each other round the van, and away when somebody comes.
func _run_about(delta: float) -> void:
	if _fled > 3.0:
		return
	_chase += delta * 5.0
	if _fled >= 0.0:
		_fled += delta
	for k in 4:
		var wheel := _real[k]
		var a := (_chase - 2.1 * k) / 5.6
		var at := Vector3(cos(a) * 6.4, 0, 0.3 + sin(a) * 4.3)
		var way := Vector3(-sin(a) * 6.4, 0, cos(a) * 4.3).normalized()
		if _fled >= 0.0:
			var away := clampf((_fled - 0.15 * k) / 2.2, 0.0, 1.0)
			at = at.lerp(Vector3(-26.0, 0, 3.0 + k), away * away)
			way = way.lerp(Vector3.LEFT, minf(1.0, away * 4.0)).normalized()
			wheel.visible = away < 1.0
		wheel.position = at + Vector3(0, RIM * VAN + absf(sin(_chase * 0.9 + k * 1.3)) * 0.8, 0)
		# Its face looks out to the side, it rolls where it goes.
		var side := Vector3.UP.cross(way).normalized()
		wheel.basis = (Basis(side, Vector3.UP, side.cross(Vector3.UP)) * Basis(Vector3.RIGHT, _chase / (RIM * VAN))).scaled(Vector3.ONE * VAN)

func _draw_van(delta: float) -> void:
	if part in [Part.EAT, Part.LIFT, Part.FIT] and not _wheels.is_empty():
		_lift = 1.0
	else:
		_lift = lerpf(_lift, _lift_goal, 1.0 - exp(-8.0 * delta))
	_jolt = maxf(0.0, _jolt - delta * 2.2)
	if part != Part.RIDE:
		_bump = move_toward(_bump, 0.0, delta * 2.0)
		_shift = move_toward(_shift, 0.0, delta * 2.0)
	var s := sin(_jolt * PI * 3.0) * 0.045 * _jolt
	var lean := -0.17 * sin(_lift * PI) * (1.0 if _tows.size() < 2 else 0.0) - 0.05 * (1.0 - _lift)
	if part == Part.RIDE:
		lean = 0.09 * sin(_part_time * (9.0 if _round == 0 else 6.6)) * _bump / 0.4
	if part in [Part.ICE, Part.PARTY]:
		lean = 0.03 * sin(_time * 8.0)
	_van.transform = Transform3D(Basis(Vector3(0, 0, 1), lean).scaled(Vector3(1.0 - s, 1.0 + s, 1.0 - s)), Vector3(_shift, lerpf(SUNK, 0.0, _lift) + _bump, 0))
	for wheel in _wheels:
		if not wheel.get_meta("on") or part == Part.EAT and wheel.scale.x < VAN * 0.9:
			if wheel.get_meta("on"):
				wheel.position = _axle(wheel.get_meta("axle"), wheel.get_meta("far"))
			continue
		var far: int = wheel.get_meta("far")
		wheel.position = _axle(wheel.get_meta("axle"), far)
		var turn := -_shift / (RIM * VAN)
		if part == Part.PARTY:
			turn = _time * 3.0
		wheel.basis = (Basis(Vector3(0, 0, 1), turn) * Basis(Vector3.UP, -PI * 0.5 if far == 0 else PI * 0.5)).scaled(Vector3.ONE * VAN)

func _draw_tow(i: int, tow: Tow, delta: float) -> void:
	if tow.visual.driver:
		tow.visual.driver.animate(delta, 0.0, 0.0, 0.0)
	var side := -1.0 if i == 0 else 1.0
	# It strains when it pulls: down on its back wheels.
	tow.visual.basis = parking(i, _tows.size()).basis * Basis(Vector3.RIGHT, -0.06 * _jolt * _hook_on) * Basis.from_scale(Vector3.ONE * BIG)
	var way := tow.tip + Vector3(0, -0.25 * _jolt * _hook_on, 0) - tow.hinge
	var up := way.normalized()
	var across := Vector3.UP.cross(up).normalized()
	var turn := Basis(across, up.cross(across), up)
	tow.arm.transform = Transform3D(turn.scaled_local(Vector3(1, 1, way.length())), Vector3.ZERO)
	tow.pulley.transform = Transform3D(turn, way)
	var tip := tow.hinge + way
	var eye := _van.transform * Vector3(side * 2.5 * VAN, 0.95 * VAN, 0.0)
	var hook := (tip + Vector3(0.06 * sin(_time * 2.0), -1.5, 0)).lerp(eye + Vector3(side * 0.1, 0.55, 0), smoothstep(0.0, 1.0, _hook_on))
	CraneRig.stretch(tow.cable, tip, hook)
	tow.hook.position = hook

func leave() -> void:
	super()
	sweep_confetti()
	for tow in _tows:
		tow.foot.get_parent().queue_free()
		tow.hook.queue_free()
		tow.cable.queue_free()
	_tows.clear()
	for toy in _guests:
		toy.stop_dancing()

func moment() -> String:
	return String(Part.keys()[part]).to_lower() + ("2" if _round == 1 and part < Part.ROLL else "")
