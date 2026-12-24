class_name DigJob extends RescueJob
## The digger's job: rocks rolled down the hill onto a triceratops' nest. Each player swings his
## digger's long arm left and right: over a rock it scoops by itself, over the tipper it tips by
## itself. Under the last rocks lies the egg, whole. Every key press now makes a crack; then the baby
## jumps out with the shell on its head, and its mother is happy.

enum Part { DIG, EGG, HATCH, DONE }
enum Arm { AIM, DOWN, LIFT, CARRY, TIP, REST }

const BIG := 2.9
const BOOM := 3.9                ## the arm's lengths (tools/blender/build_yard_toys.py)
const STICK := 3.0
const PIVOT_Y := 1.5
const TURN := 0.95               ## radians a second
const ON_ROCK := 0.13
const ON_TRAY := 0.16
const SCOOP := Vector3(0, -0.72, 0.62)   ## where a rock lies in the bucket, from its hinge
const NEST := Vector3(0, 0, 1.4)
const EGG_SIZE := 2.7
const CARRY_Y := 4.6
const REACH_MAX := 6.7
## [middle of its foot, model, size, turn, lies on rock number (-1 = on the ground)]
const ROCKS := [
	[Vector3(0.1, 1.35, 3.5), "rock_b", 0.78, 0.4, 3], [Vector3(-2.2, 1.45, 1.9), "rock_c", 0.95, 1.2, 5], [Vector3(2.3, 1.45, 1.7), "rock_a", 0.85, 2.0, 6],
	[Vector3(-1.05, 0, 3.7), "rock_a", 0.95, 0.9, -1], [Vector3(1.25, 0, 3.8), "rock_c", 1.0, 2.6, -1],
	[Vector3(-3.0, 0, 2.2), "rock_b", 1.15, 3.0, -1], [Vector3(3.1, 0, 2.0), "rock_c", 1.05, 0.2, -1],
]
const CRACKS := 6                ## until the shell opens
const CRACK_EVERY := 0.95        ## by itself

class Rock:
	var node: Node3D
	var under := -1
	var taken := false
	var at: Vector3              ## the middle of the stone
	var size := 1.0

class Digger:
	var arm: Node3D
	var boom: Node3D
	var stick: Node3D
	var scoop: Node3D
	var state := Arm.AIM
	var pivot: Vector3
	var yaw := 0.0               ## 0 = away from the camera, + to the right
	var reach := 4.2
	var high := CARRY_Y
	var tilt := 0.0
	var time := 0.0
	var still := 0.0
	var goal := -1
	var side := 1.0              ## where its tipper stands
	var tipper: Node3D
	var tray: Node3D
	var load_count := 0
	var from := Vector3.ZERO     ## yaw, reach, height when the move began

var part := Part.DIG

var _time := 0.0
var _part_time := 0.0
var _dry := 0.0
var _rocks: Array[Rock] = []
var _diggers: Array[Digger] = []
var _mother: RescueActor
var _baby: RescueActor
var _egg: Node3D
var _egg_top: Node3D
var _cracks := 0
var _crack_wait := 0.0
var _shake := 0.0
var _was: Array[bool] = [false, false]
var _cap: Node3D

func build() -> void:
	super()
	model("nest", 1.25, NEST)
	_egg = Node3D.new()
	_egg.position = NEST + Vector3(0, 0.25, 0)
	add_child(_egg)
	var shell := model("egg", EGG_SIZE, Vector3.ZERO, _egg)
	_egg_top = shell.find_child("egg-top", true, false) as Node3D
	for spec: Array in ROCKS:
		_lay(model(spec[1], spec[2], spec[0]), spec[2], spec[3], spec[4])
	_mother = actor(mission.caller, mission.caller_height, Vector3(-7.4, 0, -2.6), 0.75)
	_baby = actor(mission.guest, mission.guest_height, NEST)
	_baby.visible = false
	# Small stones all the way down from the hill.
	var parts := ToyParts.new(0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 34:
		var a := rng.randf_range(-PI, PI)
		var d := rng.randf_range(3.4, 8.5)
		var s := rng.randf_range(0.12, 0.42)
		parts.ball(Vector3(cos(a) * d, s * 0.35, sin(a) * d * 0.6 - 0.5), Vector3(s, s * 0.7, s * 0.9), [Color("9a9484"), Color("7f8794"), Color("b09a78")][k % 3], Basis(Vector3.UP, a))
	add_child(parts.build())

## One more thing to dig away, standing where it lies.
func _lay(node: Node3D, size: float, turn: float, under := -1) -> void:
	var rock := Rock.new()
	rock.node = node
	rock.node.rotation.y = turn
	rock.size = size
	rock.under = under
	rock.at = node.position + Vector3(0, 0.75 * size, 0)
	_rocks.append(rock)

func picture() -> Array[Vector3]:
	return [Vector3(1.5, 5.2, 18.0), Vector3(-2.2, 3.0, 0)]

func parking(index: int, count: int) -> Transform3D:
	var x := 0.0 if count == 1 else (-3.1 if index == 0 else 3.1)
	return Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, 9.6))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var twin := double(i, BIG)
		twin.transform = parking(i, explorers.size()) * Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3.ZERO)
		var folded := twin.find_child("on-arm", true, false) as Node3D
		if folded:
			folded.visible = false
		var d := Digger.new()
		d.pivot = Vector3(twin.position.x, PIVOT_Y, twin.position.z - 1.7)
		d.side = 1.0 if explorers.size() == 1 or i == 1 else -1.0
		d.arm = model("digarm", 1.0, d.pivot)
		d.boom = d.arm.find_child("arm-a", true, false) as Node3D
		d.stick = d.arm.find_child("arm-b", true, false) as Node3D
		d.scoop = d.arm.find_child("arm-c", true, false) as Node3D
		d.tipper = model("tipper", 1.0, Vector3(d.pivot.x + d.side * 7.4, 0, d.pivot.z - 2.9))
		d.tipper.rotation.y = d.side * 1.15
		d.tray = d.tipper.find_child("tray", true, false) as Node3D
		d.yaw = d.side * 0.7
		_diggers.append(d)
		_pose(d)
	stage.open(to_scene(Vector3(0, 11.5, 31)), to_scene(Vector3(0.8, 2.6, 2)), 42.0)
	var wide := 0.0 if explorers.size() > 1 else 1.6
	stage.move(to_scene(Vector3(wide, 9.6, 21.5 if explorers.size() == 1 else 25.0)), to_scene(Vector3(wide, 1.7, 2.8)), 42.0, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.DIG:
			_dry += delta
			for i in _diggers.size():
				_tick_digger(i, _diggers[i], delta)
			if _rocks.all(func(r: Rock) -> bool: return r.taken) and _diggers.all(func(d: Digger) -> bool: return d.state in [Arm.AIM, Arm.REST]):
				part = Part.EGG
				_part_time = 0.0
				_show_find()
				for d in _diggers:
					d.state = Arm.REST
		Part.EGG:
			_rest_arms(delta)
			_tick_egg(delta)
		Part.HATCH:
			_rest_arms(delta)
			if _part_time > 7.0:
				part = Part.DONE
				finished = true

# --- The diggers -----------------------------------------------------------------------------

func _tick_digger(i: int, d: Digger, delta: float) -> void:
	d.time += delta
	match d.state:
		Arm.AIM:
			d.goal = _pick(i, d)
			if d.goal < 0:
				_rest(d, delta)
				return
			var way := _way(d, _rocks[d.goal].at)
			var off := wrapf(way.x - d.yaw, -PI, PI)
			d.yaw = clampf(d.yaw + helped(i, off * 3.0, _dry, delta) * TURN * delta, -1.75, 1.75)
			_glide(d, Vector2(clampf(way.y, 3.4, REACH_MAX), CARRY_Y - 0.6), 0.0, delta)
			d.still = d.still + delta if absf(off) < ON_ROCK else 0.0
			if d.still > 0.18 and _part_time > 1.2:
				_begin(d, Arm.DOWN)
				_rocks[d.goal].taken = true
				_dry = 0.0
		Arm.DOWN:
			var way := _way(d, _rocks[d.goal].at)
			var s := smoothstep(0.0, 0.75, d.time)
			d.yaw = lerpf(d.from.x, d.from.x + wrapf(way.x - d.from.x, -PI, PI), s)
			d.reach = lerpf(d.from.y, way.y, s)
			d.high = lerpf(d.from.z, way.z, s)
			if d.time > 0.8:
				var rock := _rocks[d.goal]
				_pose(d)
				rock.node.reparent(d.scoop)
				say("rock", -9.0, 1.5)
				burst(rock.at - Vector3(0, 0.4, 0), Color("cbb58c"), 12, 0.22, 3.5)
				_begin(d, Arm.LIFT)
		Arm.LIFT:
			var s := smoothstep(0.0, 0.7, d.time)
			d.high = lerpf(d.from.z, CARRY_Y, s)
			d.reach = lerpf(d.from.y, 4.9, s)
			var rock := _rocks[d.goal].node
			rock.position = rock.position.lerp(SCOOP - Vector3(0, 0.75 * _rocks[d.goal].size, 0), 1.0 - exp(-8.0 * delta))
			if d.time > 0.75:
				_begin(d, Arm.CARRY)
		Arm.CARRY:
			var way := _way(d, _tray_top(d))
			var off := wrapf(way.x - d.yaw, -PI, PI)
			d.yaw = clampf(d.yaw + helped(i, off * 3.0, _dry, delta) * TURN * delta, -1.9, 1.9)
			_glide(d, Vector2(way.y, CARRY_Y), 0.0, delta)
			d.still = d.still + delta if absf(off) < ON_TRAY else 0.0
			if d.still > 0.12:
				_begin(d, Arm.TIP)
		Arm.TIP:
			var way := _way(d, _tray_top(d))
			d.yaw = lerp_angle(d.yaw, way.x, 1.0 - exp(-6.0 * delta))
			d.tilt = -1.5 * smoothstep(0.0, 0.45, d.time) * (1.0 - smoothstep(0.8, 1.2, d.time))
			if d.goal >= 0 and d.time > 0.32:
				_drop(d)
			if d.time > 1.2:
				d.tilt = 0.0
				_begin(d, Arm.AIM)
	_pose(d)

func _begin(d: Digger, state: Arm) -> void:
	d.state = state
	d.time = 0.0
	d.still = 0.0
	d.from = Vector3(d.yaw, d.reach, d.high)

## The nearest rock that nothing lies on: with two players each has his half first.
func _pick(i: int, d: Digger) -> int:
	var best := -1
	var best_d := INF
	for k in _rocks.size():
		if _rocks[k].taken or _rocks.any(func(r: Rock) -> bool: return r.under == k and not r.taken):
			continue
		var far := absf(wrapf(_way(d, _rocks[k].at).x - d.yaw, -PI, PI))
		if _diggers.size() > 1 and signf(_rocks[k].at.x) != d.side:
			far += 5.0
		if k == d.goal:
			far -= 0.25      # no changing its mind half way
		if far < best_d:
			best_d = far
			best = k
	# The last one is for one digger only.
	if best >= 0 and _diggers.size() > 1:
		var other := _diggers[1 - i]
		if other.state == Arm.AIM and other.goal == best and signf(_rocks[best].at.x) != d.side:
			return -1
	return best

## The rock leaves the bucket and falls into the tray.
func _drop(d: Digger) -> void:
	var rock := _rocks[d.goal].node
	var size := _rocks[d.goal].size
	d.goal = -1
	rock.reparent(d.tray)
	var n := d.load_count
	d.load_count += 1
	var to := Vector3(-0.7 if n % 2 == 0 else 0.7, 0.22 + 0.95 * (n / 4), 3.7 - 1.5 * (n / 2 % 2) - (0.6 if n >= 4 else 0.0))
	var from := rock.position
	var turned := rock.rotation
	var fall := create_tween()
	fall.tween_method(func(s: float) -> void:
		rock.position = from.lerp(to, s) + Vector3.UP * sin(s * PI) * 0.4
		rock.rotation = turned.lerp(Vector3(0, n * 1.3, 0), s), 0.0, 1.0, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(func() -> void:
		say("rock", -1.0, 1.15 - 0.2 * size)
		burst(to_local(rock.global_position), Color("cbb58c"), 14, 0.25, 4.5)
		UiKit.play(self, "star", -12.0))
	# The tipper goes down on its springs.
	var bounce := create_tween()
	bounce.tween_interval(0.42)
	bounce.tween_method(func(s: float) -> void: d.tipper.position.y = -0.22 * sin(s * 14.0) * (1.0 - s), 0.0, 1.0, 0.6)

func _tray_top(d: Digger) -> Vector3:
	return d.tipper.position + d.tipper.basis * Vector3(0, 0, -1.0) + Vector3(0, 2.4, 0)

## What the arm needs for the scoop to lie round `at`: [yaw, reach, height of the bucket's hinge].
func _way(d: Digger, at: Vector3) -> Vector3:
	var to := at - d.pivot
	var flat := Vector2(to.x, to.z).length()
	return Vector3(atan2(to.x, -to.z), minf(flat - SCOOP.z, REACH_MAX), maxf(at.y - SCOOP.y, 1.35))

func _glide(d: Digger, to: Vector2, tilt: float, delta: float) -> void:
	var soft := 1.0 - exp(-4.0 * delta)
	d.reach = lerpf(d.reach, to.x, soft)
	d.high = lerpf(d.high, to.y, soft)
	d.tilt = lerpf(d.tilt, tilt, soft)

func _rest(d: Digger, delta: float) -> void:
	d.yaw = lerpf(d.yaw, d.side * 1.35, 1.0 - exp(-2.0 * delta))
	_glide(d, Vector2(3.4, 2.4), 0.0, delta)
	_pose(d)

func _rest_arms(delta: float) -> void:
	for d in _diggers:
		_rest(d, delta)

## Boom and stick as two links from the pivot to the bucket's hinge.
func _pose(d: Digger) -> void:
	d.arm.rotation.y = PI - d.yaw
	var up := d.high - d.pivot.y
	var far := clampf(Vector2(d.reach, up).length(), 1.3, BOOM + STICK - 0.03)
	var base := atan2(up, d.reach)
	var bend := acos(clampf((BOOM * BOOM + far * far - STICK * STICK) / (2.0 * BOOM * far), -1.0, 1.0))
	var first := base + bend
	var elbow := Vector2(cos(first), sin(first)) * BOOM
	var tip := Vector2(cos(base), sin(base)) * far
	var second := (tip - elbow).angle()
	d.boom.transform = Transform3D(Basis(Vector3.RIGHT, -first), Vector3.ZERO)
	d.stick.transform = Transform3D(Basis(Vector3.RIGHT, -second), Vector3(0, elbow.y, elbow.x))
	d.scoop.transform = Transform3D(Basis(Vector3.RIGHT, d.tilt), Vector3(0, tip.y, tip.x))

## The camera goes past the diggers, right up to the nest.
func _show_find() -> void:
	var x := -3.6 if _diggers.size() == 1 else -0.4
	stage.move(to_scene(Vector3(x, 5.2, 13.6)), to_scene(Vector3(-1.5, 2.0, 1.0)), 46.0, 1.5)

# --- The egg ---------------------------------------------------------------------------------

func _tick_egg(delta: float) -> void:
	if _part_time < 1.6:
		return
	_crack_wait += delta
	if press(_was) or _crack_wait > CRACK_EVERY:
		if _crack_wait < 0.22:
			return
		_crack_wait = 0.0
		_cracks += 1
		_shake = 1.0
		say("crack", -2.0, 0.9 + 0.08 * _cracks)
		_egg_top.position.y += 0.012
		_egg_top.rotation.z = 0.03 * _cracks * (1.0 if _cracks % 2 else -1.0)
		if _cracks == 3:
			say("dino", -12.0, 2.2)
		if _cracks >= CRACKS:
			_hatch()

func _hatch() -> void:
	part = Part.HATCH
	_part_time = 0.0
	say("pop", 0.0, 0.9)
	burst(_egg.position + Vector3(0, 1.8, 0), Color("fff3d6"), 22, 0.16, 7.5, 1.1)
	_egg_top.visible = false
	_baby.visible = true
	_baby.position = _egg.position + Vector3(0, 0.6, 0)
	# A piece of the shell stays on its head.
	_cap = model("egg", EGG_SIZE * 0.42, Vector3(0, mission.guest_height * 0.72, mission.guest_height * 0.12), _baby.body)
	(_cap.find_child("egg-low", true, false) as Node3D).visible = false
	_baby.hop_to(Vector3(-0.6, 0, 5.0), 4.2, 0.95, false)
	get_tree().create_timer(0.95, false).timeout.connect(func() -> void:
		say("boing", -3.0, 1.3)
		say("dino", -5.0, 2.1)
		_baby.dancing = true
		_mother.hop_to(Vector3(-5.4, 0, -1.6), 0.8, 0.8)
		get_tree().create_timer(0.85, false).timeout.connect(func() -> void:
			_mother.rotation.y = 0.7
			_mother.dancing = true
			say("dino", -4.0, 0.9)))
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
		UiKit.play(self, "fanfare", -4.0)
		rain_confetti(self)
		for e in explorers:
			e.kart.honk())
	for twin in _doubles:
		if twin.driver:
			twin.driver.set_cheering(true)

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_shake = maxf(0.0, _shake - delta * 2.4)
	var idle := 0.03 if part == Part.EGG or fposmod(_time, 3.0) < 0.5 else 0.0
	if _egg:
		_egg.rotation.z = sin(_time * 30.0) * (0.10 * _shake + idle)
	for twin in _doubles:
		if twin.driver:
			twin.driver.animate(delta, 0.0, 0.0, 0.0)

func leave() -> void:
	super()
	sweep_confetti()
	for d in _diggers:
		d.arm.queue_free()
		d.tipper.queue_free()
	_diggers.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
