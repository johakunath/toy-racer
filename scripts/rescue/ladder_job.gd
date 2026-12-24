class_name LadderJob extends RescueJob
## The fire engine's second job: a cat and her kitten sit high up in the big tree and dare not come
## down. Each player turns his ladder left and right; when it points at a cat it runs out by itself.
## The cat slides down the ladder, flies into the jump sheet that four friends hold, turns a
## somersault and lands on her feet. When both are down everybody dances under falling leaves.

enum Part { TREE, PARTY, DONE }
enum Arm { AIM, OUT, WAIT, IN }
enum Cat { UP, BOARD, SLIDE, FLY, DOWN }

const LIMBS := [Vector3(-5.0, 9.0, 3.6), Vector3(5.2, 10.0, 3.4)]   ## where the cats sit
const TALL := [1.0, 0.72]                ## the kitten's share of the guest's height
const SIZE := 1.25                       ## of the ladder model
const LENGTH := 4.4 * SIZE               ## one ladder part
const PIVOT := 0.78 * SIZE               ## the ladder's hinge above the turntable
const REST_PITCH := 0.42
const TURN := 0.75                       ## radians a second
const SWING := 1.15                      ## as far as it turns to each side
const ON_TARGET := 0.055
const SHEET_Y := 1.75
const BOUNCES := [5.6, 3.0]              ## metres up from the sheet
const DECK := 0.62                       ## height of the engine's deck, where the turntable sits
const BIG := 2.9

class Ladder:
	var node: Node3D
	var arms: Array[Node3D] = []
	var state := Arm.AIM
	var yaw := 0.0
	var pitch := REST_PITCH
	var out := 0.0               ## metres run out
	var goal := -1               ## the cat it goes for
	var time := 0.0
	var still := 0.0

class Kitty:
	var actor: RescueActor
	var state := Cat.UP
	var time := 0.0
	var bounce := 0
	var from: Vector3
	var ladder: Ladder
	var land: Vector3

var part := Part.TREE

var _time := 0.0
var _part_time := 0.0
var _dry := 0.0
var _cats: Array[Kitty] = []
var _ladders: Array[Ladder] = []
var _sheet: Node3D
var _cloth: Node3D
var _dip := 0.0
var _dip_speed := 0.0
var _sheet_at := Vector3(0, SHEET_Y, 9.0)
var _friend: RescueActor
var _helpers: Array[RescueActor] = []
var _meow_wait := 2.0

func build() -> void:
	super()
	_grow_tree()
	for k in 2:
		var kitty := Kitty.new()
		var tall: float = mission.guest_height * TALL[k]
		kitty.actor = actor(mission.guest, tall, LIMBS[k] + Vector3(0, 0.36, 0), 0.25 if k == 0 else -0.25)
		kitty.land = Vector3(7.6 - k * 2.6, 0, 5.4 + k * 1.2)
		_cats.append(kitty)
	_friend = actor(mission.caller, mission.caller_height, Vector3(10.6, 0, 4.4), -0.4)
	_sheet = model("jumpsheet", 1.0, _sheet_at)
	_cloth = _sheet.find_child("cloth", true, false) as Node3D
	var ids := ["baer", "duplojunge", "loewenjunges", "bauarbeiterin"]
	for k in ids.size():
		var a := PI * 0.25 + PI * 0.5 * k
		var out := Vector3(cos(a), 0, sin(a))
		var helper := actor(ids[k], 2.7, Vector3(_sheet_at.x, 0, _sheet_at.z) + out * 3.9, atan2(-out.x, -out.z))
		_helpers.append(helper)

func _grow_tree() -> void:
	var parts := ToyParts.new(0.85)
	var bark := Color("8a5a36")
	parts.cylinder(Vector3(0, 4.2, -0.6), 0.95, 1.5, 8.4, bark, Basis.IDENTITY, 24)
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		parts.ball(Vector3(cos(a) * 1.4, 0.2, sin(a) * 1.4 - 0.6), Vector3(0.7, 0.7, 1.3), bark, Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, 0.5))
	var crown: Array[Vector3] = [LIMBS[0] + Vector3(-1.4, 0.1, 0.1), LIMBS[1] + Vector3(1.4, 0.1, 0.1), Vector3(-2.6, 13.0, -1.6), Vector3(2.8, 14.0, -1.0), Vector3(0.2, 12.0, -3.6)]
	for tip in crown:
		var from := Vector3(0, 6.6, -0.6)
		var bend := (from + tip) * 0.5 + Vector3(0, -0.5, 0)
		_limb(parts, from, bend, 0.8, 0.62, bark)
		parts.ball(bend, Vector3.ONE * 0.62, bark)
		_limb(parts, bend, tip, 0.6, 0.34, bark)
	add_child(parts.build())
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var trunk := CylinderShape3D.new()
	trunk.radius = 1.7
	trunk.height = 4.0
	shape.shape = trunk
	shape.position = Vector3(0, 2.0, -0.6)
	body.add_child(shape)
	add_child(body)
	if DisplayServer.get_name() == "headless":
		return
	# Leaves behind and above the cats, so both can be seen.
	var clumps: Array[Transform3D] = []
	for spec: Array in [[Vector3(-8.6, 9.2, -2.6), 6.4], [Vector3(8.6, 10.2, -2.8), 6.4], [Vector3(-4.6, 12.4, -2.6), 7.6], [Vector3(4.2, 13.6, -2.4), 7.6],
			[Vector3(0, 15.0, -2.0), 8.2], [Vector3(0, 10.2, -4.6), 8.0], [Vector3(-8.2, 8.6, 3.4), 2.8], [Vector3(8.2, 9.6, 3.2), 2.8]]:
		var s: float = spec[1]
		clumps.append(Transform3D(Basis(Vector3.UP, s * 3.0).scaled(Vector3(s * 1.2, s, s * 1.2)), spec[0] - Vector3(0, s * 0.42, 0)))
	Foliage.plant(self, clumps, [Foliage.Kind.BUSH], "summer", false, true)

func _limb(parts: ToyParts, a: Vector3, b: Vector3, ra: float, rb: float, color: Color) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD).normalized()
	parts.cylinder((a + b) * 0.5, rb, ra, a.distance_to(b), color, Basis(side, up, side.cross(up)), 14)

func picture() -> Array[Vector3]:
	return [Vector3(-7.6, 9.4, 14.2), Vector3(-4.0, 10.0, 2.0)]

func parking(index: int, count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, -side * 1.15), Vector3(side * (6.6 if count == 1 else 8.6), 0, 10.4))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var kart := explorers[i].kart
		kart.visual.scale = Vector3.ONE * BIG
		var spot := parking(i, explorers.size())
		var ladder := Ladder.new()
		ladder.node = model("ladder", SIZE, spot * (Vector3(0, DECK, -0.34) * BIG))
		for id: String in ["arm-a", "arm-b", "arm-c"]:
			ladder.arms.append(ladder.node.find_child(id, true, false) as Node3D)
		ladder.yaw = PI - 0.7 * signf(spot.origin.x)
		_ladders.append(ladder)
		_pose(ladder)
	stage.open(to_scene(Vector3(0, 9.0, 36)), to_scene(Vector3(0, 7.6, 0)), 42.0)
	stage.move(to_scene(Vector3(0, 7.8, 29.5)), to_scene(Vector3(0, 6.9, 0)), 42.0, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	if part == Part.TREE:
		_dry += delta
		for i in _ladders.size():
			_tick_ladder(i, _ladders[i], delta)
		for kitty in _cats:
			_tick_cat(kitty, delta)
		if _cats.all(func(c: Kitty) -> bool: return c.state == Cat.DOWN):
			_party()
	elif part == Part.PARTY:
		for ladder in _ladders:
			_tuck(ladder, delta)
		if _part_time > 6.0:
			part = Part.DONE
			finished = true

# --- The ladder ------------------------------------------------------------------------------

func _tick_ladder(i: int, ladder: Ladder, delta: float) -> void:
	ladder.time += delta
	match ladder.state:
		Arm.AIM:
			var k := _goal(ladder)
			if k < 0:
				_tuck(ladder, delta)
				return
			var way := _way_to(ladder, k)
			# Turning to the right on the screen makes the angle smaller.
			var off := wrapf(way.x - ladder.yaw, -PI, PI)
			ladder.yaw = clampf(ladder.yaw - helped(i, -off * 4.0, _dry, delta) * TURN * delta, PI - SWING, PI + SWING)
			ladder.pitch = lerpf(ladder.pitch, way.y, 1.0 - exp(-3.0 * delta))
			ladder.still = ladder.still + delta if absf(off) < ON_TARGET and _part_time > 1.8 else 0.0
			if ladder.still > 0.3:
				ladder.state = Arm.OUT
				ladder.goal = k
				ladder.time = 0.0
				ladder.still = 0.0
				_dry = 0.0
				say("select", -4.0, 0.8)
				say("garage_door", -10.0, 1.7)
		Arm.OUT:
			var way := _way_to(ladder, ladder.goal)
			var soft := 1.0 - exp(-5.0 * delta)
			ladder.yaw = lerp_angle(ladder.yaw, way.x, soft)
			ladder.pitch = lerpf(ladder.pitch, way.y, soft)
			ladder.out = move_toward(ladder.out, way.z, delta * 5.0)
			if ladder.time > 0.7 and absf(ladder.out - way.z) < 0.05:
				ladder.state = Arm.WAIT
				ladder.time = 0.0
				var kitty := _cats[ladder.goal]
				kitty.state = Cat.BOARD
				kitty.time = 0.0
				kitty.ladder = ladder
				kitty.actor.hop_to(_on_ladder(ladder, 1.0), 0.9, 0.5)
				say("meow", -3.0, 1.0 if ladder.goal == 0 else 1.45)
		Arm.WAIT:
			_dry = 0.0
			if _cats[ladder.goal].state >= Cat.FLY:
				ladder.state = Arm.IN
				ladder.time = 0.0
		Arm.IN:
			ladder.out = move_toward(ladder.out, 0.0, delta * 7.0)
			if ladder.out <= 0.0:
				ladder.state = Arm.AIM
				ladder.goal = -1
				_dry = 0.0
	_pose(ladder)

## The nearest cat that is still up there and that no other ladder goes for.
func _goal(ladder: Ladder) -> int:
	var best := -1
	var best_d := INF
	for k in _cats.size():
		if _cats[k].state != Cat.UP or _ladders.any(func(l: Ladder) -> bool: return l != ladder and l.goal == k):
			continue
		var d := absf(wrapf(_way_to(ladder, k).x - ladder.yaw, -PI, PI))
		# Two players: each has the cat on his side first.
		if _ladders.size() > 1 and signf(LIMBS[k].x) != signf(ladder.node.position.x) and _still_up() > 1:
			d += 5.0
		if d < best_d:
			best_d = d
			best = k
	return best

func _still_up() -> int:
	return _cats.filter(func(c: Kitty) -> bool: return c.state == Cat.UP).size()

## What the ladder needs for cat k: [angle round, angle up, metres run out].
func _way_to(ladder: Ladder, k: int) -> Vector3:
	var to := LIMBS[k] as Vector3 + Vector3(0, 0.1, 1.1) - ladder.node.position - Vector3(0, PIVOT, 0)
	var flat := Vector2(to.x, to.z).length()
	return Vector3(fposmod(atan2(to.x, to.z), TAU), atan2(to.y, flat), clampf(to.length() - LENGTH - 0.5, 0.0, LENGTH * 1.8))

func _pose(ladder: Ladder) -> void:
	ladder.node.rotation.y = ladder.yaw
	for k in ladder.arms.size():
		var arm := ladder.arms[k]
		var tilt := Basis(Vector3.RIGHT, -ladder.pitch)
		arm.transform = Transform3D(tilt, Vector3(0, PIVOT / SIZE, 0) + tilt * Vector3(0, 0, ladder.out / SIZE * 0.5 * k))

func _tuck(ladder: Ladder, delta: float) -> void:
	ladder.out = move_toward(ladder.out, 0.0, delta * 7.0)
	ladder.pitch = move_toward(ladder.pitch, REST_PITCH, delta * 0.5)
	_pose(ladder)

## A place on the ladder in the job's space: 0 = at its foot, 1 = in the basket.
func _on_ladder(ladder: Ladder, share: float) -> Vector3:
	var along := lerpf(0.6, LENGTH + ladder.out + 0.45, share)
	var dir := Basis(Vector3.UP, ladder.yaw) * Basis(Vector3.RIGHT, -ladder.pitch)
	return ladder.node.position + Vector3(0, PIVOT, 0) + dir * Vector3(0, 0.3, along)

# --- The cats --------------------------------------------------------------------------------

func _tick_cat(kitty: Kitty, delta: float) -> void:
	kitty.time += delta
	var cat := kitty.actor
	match kitty.state:
		Cat.BOARD:
			if kitty.time > 1.0:
				kitty.state = Cat.SLIDE
				kitty.time = 0.0
				say("giggle", -4.0, 1.1)
		Cat.SLIDE:
			var s := clampf(kitty.time / 1.25, 0.0, 1.0)
			cat.position = _on_ladder(kitty.ladder, 1.0 - s * s * 0.92)
			var away := cat.position - kitty.ladder.node.position
			cat.rotation.y = lerp_angle(cat.rotation.y, atan2(-away.x, -away.z), 1.0 - exp(-12.0 * delta))
			cat.body.rotation.x = -0.45
			cat.body.position.y = absf(sin(kitty.time * 26.0)) * 0.12
			if s >= 1.0:
				_fly(kitty)
		Cat.FLY:
			var high: float = 3.6 if kitty.bounce == 0 else BOUNCES[kitty.bounce - 1]
			var s := clampf(kitty.time / (0.42 * sqrt(high)), 0.0, 1.0)
			var to := _sheet_at if kitty.bounce <= BOUNCES.size() - 1 else kitty.land
			cat.position = kitty.from.lerp(to, s) + Vector3.UP * 4.0 * s * (1.0 - s) * high
			var turns := TAU * s * (2.0 if kitty.bounce == 1 else 1.0)
			cat.body.position.y = cat.tall * 0.5 * (1.0 - cos(turns))
			cat.body.position.z = -cat.tall * 0.5 * sin(turns)
			cat.body.rotation.x = turns
			cat.rotation.y = lerp_angle(cat.rotation.y, 0.0, 1.0 - exp(-6.0 * delta))
			if s >= 1.0:
				if kitty.bounce <= BOUNCES.size() - 1:
					_dip_speed = -7.0
					say("boing", -2.0, 1.0 + 0.15 * kitty.bounce)
					kitty.bounce += 1
					_fly(kitty)
				else:
					kitty.state = Cat.DOWN
					cat.position = kitty.land
					cat.body.transform = Transform3D.IDENTITY
					cat.dancing = true
					say("meow", 0.0, 1.0 if kitty == _cats[0] else 1.45)
					UiKit.play(self, "friend_happy", -4.0)
					_friend.wiggle()

func _fly(kitty: Kitty) -> void:
	kitty.state = Cat.FLY
	kitty.time = 0.0
	kitty.from = kitty.actor.position
	kitty.actor.body.transform = Transform3D.IDENTITY

func _party() -> void:
	part = Part.PARTY
	_part_time = 0.0
	UiKit.play(self, "fanfare", -4.0)
	for one: RescueActor in _helpers + [_friend]:
		one.dancing = true
	for e in explorers:
		e.kart.honk()
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	rain_confetti(self)
	stage.move(to_scene(Vector3(1.5, 5.8, 25)), to_scene(Vector3(1.5, 4.6, 2)), 42.0, 1.6)

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	# The sheet springs under whoever lands on it.
	_dip_speed += (-_dip * 160.0 - _dip_speed * 7.0) * delta
	_dip += _dip_speed * delta
	_cloth.scale.y = clampf(1.0 - _dip * 4.0, 0.2, 4.0)
	_sheet.position.y = _sheet_at.y + _dip * 0.5
	for k in _cats.size():
		if _cats[k].state == Cat.UP:
			_cats[k].actor.body.rotation = Vector3(0, sin(_time * 1.3 + k * 2.0) * 0.35, sin(_time * 14.0) * 0.02)
	if _still_up() > 0 and part == Part.TREE and not steer.is_empty():
		_meow_wait -= delta
		if _meow_wait <= 0.0:
			_meow_wait = randf_range(3.0, 4.5)
			say("meow", -9.0, 1.0 if _cats[0].state == Cat.UP else 1.45)

func leave() -> void:
	super()
	sweep_confetti()
	for ladder in _ladders:
		ladder.node.queue_free()
	_ladders.clear()

func moment() -> String:
	if part == Part.TREE and _cats.any(func(c: Kitty) -> bool: return c.state in [Cat.SLIDE, Cat.FLY]):
		return "slide"
	return String(Part.keys()[part]).to_lower()
