class_name HeliJob extends RescueJob
## The rescue helicopter: a cheeky pteranodon has stolen the castle's flag. The driver hops from the
## ambulance up to the hospital's roof, the rotor starts, and the chase goes once over the whole
## town. The thief drops what else it has stolen (a sock, a duck, a boot ...); whatever is caught
## dangles from the helicopter's rope. At its nest it turns out why it took the flag: its baby was
## cold. The baby gets a real blanket, the king gets his flag back.
## Everybody steers his own helicopter left and right. Left alone it follows by itself; what is
## missed sails down on its little parachute, nothing is lost.

enum Part { HOP, START, CHASE, NEST, GIFT, CASTLE, PARTY, DONE }

const SIZE := 3.1
const PADS: Array[Vector3] = [Vector3(-6.4, 11.5, -8.0), Vector3(0.0, 14.25, -3.4)]   ## on the hospital's roof, in its space
const FLIGHT := 31.0             ## seconds over the town
## Once over the town, x, y, z in metres: river, roundabout, car park, bakery, museum, station, hill.
const ROUTE: Array[Vector3] = [Vector3(22, 17, -34), Vector3(6, 24, -14), Vector3(-10, 25, 16), Vector3(-40, 24, 36), Vector3(-74, 26, 20), Vector3(-88, 25, -14),
	Vector3(-82, 24, -48), Vector3(-54, 23, -72), Vector3(-14, 25, -66), Vector3(22, 24, -58), Vector3(50, 24, -52), Vector3(74, 25, -52)]
const AHEAD := 19.0              ## metres the thief flies ahead
const WIDE := 7.5                ## how far a helicopter flies to the side
const STEER := 9.5               ## metres a second
const REACH := 2.7               ## this close a thing is caught
const LOOT := ["sock", "duck", "boot", "ball", "carrot", "kite", "can", "strawberry", "shovel", "dummy"]
const LOOT_SIZE := 1.7
const HILL := Vector3(88, 5.5, -78)          ## the middle of the castle's yard
const ROCK := Vector3(107, 0, -73)           ## the thief's rock with the nest
const ROCK_TOP := 15.5
const GIFT_HIGH := 4.6                       ## the helicopters hover this far above the nest

class Copter:
	var visual: KartVisual
	var rotor: Node3D
	var tail: Node3D
	var pad := Vector3.ZERO
	var at := Vector3.ZERO
	var x := 0.0
	var speed := 0.0
	var spin := 0.0
	var dry := 0.0
	var yaw := 0.0
	var tilt := Vector3.ZERO
	var seat := Vector3.ZERO
	var rope: MeshInstance3D
	var loot: Array[Node3D] = []        ## caught, in a row on the rope
	var spots: Array[Vector3] = []

class Prize:
	var node: Node3D
	var chute: Node3D
	var at := Vector3.ZERO
	var x := 0.0
	var s := 0.0
	var owner := 0
	var missed := false

var part := Part.HOP
var caught := 0

var _time := 0.0
var _part_time := 0.0
var _was: Array[bool] = [false, false]
var _air: Node3D                 ## the town's own space
var _curve := Curve3D.new()
var _length := 1.0
var _copters: Array[Copter] = []
var _prizes: Array[Prize] = []
var _dropped := 0
var _thief: Node3D
var _wings: Array[Node3D] = []
var _thief_at := Vector3.ZERO
var _thief_yaw := 0.0
var _flag: MeshInstance3D
var _cloth: ShaderMaterial
var _baby: RescueActor
var _king: RescueActor
var _quilt: Node3D
var _cover: Node3D
var _dummy: Node3D
var _fall := -1.0                ## the blanket's way down, 0 .. 1
var _hoist := -1.0
var _sound: AudioStreamPlayer
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _kiss := false

func build() -> void:
	super()
	_air = Node3D.new()
	_air.name = "Air"
	_air.top_level = true
	add_child(_air)
	_air.global_transform = Transform3D.IDENTITY
	for i in ROUTE.size():
		var before := ROUTE[maxi(i - 1, 0)]
		var after := ROUTE[mini(i + 1, ROUTE.size() - 1)]
		_curve.add_point(ROUTE[i], (before - after) / 6.0, (after - before) / 6.0)
	_length = _curve.get_baked_length()
	_build_rock()
	_king = actor(mission.caller, mission.caller_height, HILL + Vector3(-1.9, 0, 0.4), -0.55, _air)
	_king.body.add_child(_crown(mission.caller_height))
	model("flagpole", 1.25, HILL, _air)
	_baby = actor("baby_blue", 2.3, ROCK + Vector3(0.5, ROCK_TOP + 0.75, -0.3), 0.1, _air)
	_baby.breath = 1.0
	_flag = MeshInstance3D.new()
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(4.6, 3.0)
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.subdivide_width = 24
	cloth.subdivide_depth = 8
	cloth.center_offset = Vector3(2.3, 0, 0)     # the pole's edge is its middle
	_flag.mesh = cloth
	_cloth = ShaderMaterial.new()
	_cloth.shader = load("res://assets/shaders/castle_flag.gdshader")
	_flag.material_override = _cloth
	_flag.extra_cull_margin = 2.0
	_air.add_child(_flag)
	_thief = (load("res://assets/models/dinos/ptera.glb") as PackedScene).instantiate() as Node3D
	ToyLook.apply(_thief, ToyLook.Kind.DRIVER)
	_air.add_child(_thief)
	for wing in ["wing_l", "wing_r"]:
		_wings.append(_thief.find_child(wing, true, false) as Node3D)

## A needle of rock beside the castle hill's top, with a big nest on it.
func _build_rock() -> void:
	var parts := ToyParts.new(0.6)
	var stone := Surf.of(Color("a58a72"), Surf.ROCK)
	var light := Surf.of(Color("c2a88c"), Surf.ROCK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var y := 0.0
	var wide := 4.6
	for k in 6:
		var high := (ROCK_TOP - y) / float(6 - k)
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		parts.cylinder(ROCK + Vector3(rng.randf_range(-0.35, 0.35), y + high * 0.5, rng.randf_range(-0.35, 0.35)), wide * 0.86, wide, high + 0.5, stone if k % 2 == 0 else light, turn, 9)
		y += high
		wide *= 0.87
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		parts.ball(ROCK + Vector3(cos(a) * 4.8, 0.6, sin(a) * 4.8), Vector3.ONE * rng.randf_range(0.9, 1.7), stone if k % 2 else light)
	var mesh := parts.build()
	_air.add_child(mesh)
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 5.4
	tube.height = 12.0
	shape.shape = tube
	shape.position = ROCK + Vector3(0, 5.0, 0)
	solid.add_child(shape)
	_air.add_child(solid)
	model("nest", 1.25, ROCK + Vector3(0, ROCK_TOP, 0), _air)

func _crown(tall: float) -> Node3D:
	var crown := Node3D.new()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffc21e")
	gold.metallic = 0.5
	gold.roughness = 0.25
	var ring := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.17 * tall
	tube.bottom_radius = 0.15 * tall
	tube.height = 0.1 * tall
	tube.material = gold
	ring.mesh = tube
	crown.add_child(ring)
	for k in 7:
		var a := TAU * k / 7.0
		var tip := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.05 * tall
		cone.height = 0.12 * tall
		cone.material = gold
		tip.mesh = cone
		tip.position = Vector3(cos(a) * 0.15, 0.1, sin(a) * 0.15) * tall
		crown.add_child(tip)
	crown.position = Vector3(0, 0.99 * tall, 0)
	crown.rotation = Vector3(-0.08, 0, 0.12)
	return crown

func picture() -> Array[Vector3]:
	var back := mission.scene_transform().affine_inverse()
	return [back * (HILL + Vector3(-4.0, 1.7, 7.0)), back * (HILL + Vector3(-0.7, 3.6, -2.5))]

func parking(index: int, count: int) -> Transform3D:
	var x := -3.4 if count == 1 else (-5.4 if index == 0 else 5.4)
	return Transform3D(Basis(Vector3.UP, 0.9 if x < 0.0 else -0.9), Vector3(x, 0, 6.2))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		_copters.append(_make_copter(i))
	_sound = AudioStreamPlayer.new()
	var loop := (load("res://assets/sfx/rotor.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_sound.stream = loop
	_sound.bus = &"Effects"
	_sound.volume_db = -40.0
	_sound.pitch_scale = 0.4
	add_child(_sound)
	_sound.play()
	_quilt = model("blanket", 1.35, Vector3.ZERO, _air)
	_quilt.hide()
	stage.open(to_scene(Vector3(-9, 7.0, 30)), to_scene(Vector3(-1, 7.2, 0)), 46.0)
	stage.move(to_scene(Vector3(-11, 13.0, 24)), to_scene(Vector3(-2.6, 11.4, -5)), 44.0, 2.4)

func _make_copter(i: int) -> Copter:
	var c := Copter.new()
	var parked := explorers[i].kart.visual
	c.visual = KartVisual.new()
	_air.add_child(c.visual)
	var rider := parked.driver_def if parked.driver_def and not parked.driver_def.is_vehicle else Game.drivers[0]
	c.visual.build(Game.kart_by_id("heli"), rider, explorers[i].color)
	c.rotor = c.visual.find_child("rotor", true, false) as Node3D
	c.tail = c.visual.find_child("tailrotor", true, false) as Node3D
	c.pad = to_scene(PADS[i])
	c.at = c.pad
	c.yaw = mission.place_yaw + 0.35
	c.visual.scale = Vector3.ONE * SIZE
	c.x = 0.0 if explorers.size() == 1 else (-3.5 if i == 0 else 3.5)
	# The driver jumps up from his ambulance.
	c.seat = c.visual.driver.position
	if parked.driver:
		parked.driver.hide()
	c.visual.driver.hide()
	c.rope = MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = 0.05
	line.bottom_radius = 0.05
	line.height = 1.0
	line.radial_segments = 8
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color("f3e3b4")
	line.material = hemp
	c.rope.mesh = line
	c.rope.hide()
	_air.add_child(c.rope)
	return c

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.HOP:
			if _part_time > 2.4:
				_go(Part.START)
				for i in _copters.size():
					_copters[i].visual.driver.position = _copters[i].seat
					say("plop", -4.0, 1.2 + 0.2 * i)
		Part.START:
			if _part_time > 3.0:
				_go(Part.CHASE)
				say("screech", -1.0)
		Part.CHASE:
			for i in _copters.size():
				_steer(i, delta)
			_drop()
			_catch()
			if _part_time > FLIGHT:
				_go(Part.NEST)
				say("friend_happy", -6.0, 1.3)
		Part.NEST:
			# He sees the baby shiver under the flag; the helicopters come over the nest.
			if _part_time > 4.2:
				_go(Part.GIFT)
				for i in _copters.size():
					_copters[i].x = -5.0 if i == 0 else 5.0
					_copters[i].dry = 0.0
		Part.GIFT:
			_tick_gift(delta)
		Part.CASTLE:
			_tick_castle(delta)
		Part.PARTY:
			if press(_was):
				_king.wiggle()
				say("giggle", -5.0, randf_range(0.9, 1.2))
			if _part_time > 6.4:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

## How far along the route the helicopters are after `t` seconds: a soft start, a soft end.
func _way(t: float) -> float:
	var s := clampf(t / FLIGHT, 0.0, 1.0)
	return _length * lerpf(s, smoothstep(0.0, 1.0, s), 0.55)

## A place in the air `x` metres to the right of the route.
func _spot(s: float, x: float) -> Vector3:
	return _curve.sample_baked(clampf(s, 0.0, _length), true) + _side(s) * x

func _dir(s: float) -> Vector3:
	var a := clampf(s, 0.0, _length - 1.5)
	return (_curve.sample_baked(a + 1.5, true) - _curve.sample_baked(a, true)).normalized()

func _side(s: float) -> Vector3:
	return _dir(s).cross(Vector3.UP).normalized()

## Where the thief is, to the side: it weaves.
func _weave(t: float) -> float:
	return sin(t * 0.62) * 4.6 + sin(t * 1.37 + 0.6) * 1.8

func _steer(i: int, delta: float) -> void:
	var c := _copters[i]
	c.dry += delta
	var s := _way(_part_time)
	var off := (_weave(_part_time) * 0.4 + (0.0 if _copters.size() == 1 else (-3.0 if i == 0 else 3.0))) - c.x
	for prize in _prizes:
		if prize.owner == i and not prize.missed and prize.s > s - 1.0:
			off = prize.x - c.x
			break
	var want := helped(i, off * 0.4, maxf(c.dry - 1.5, 0.0), delta)
	if _part_time < 1.5 or _part_time > FLIGHT - 2.0:
		want = -c.x * 0.1
	c.speed = lerpf(c.speed, clampf(want, -1.0, 1.0) * STEER, 1.0 - exp(-4.0 * delta))
	c.x += c.speed * delta
	# Two helicopters never touch.
	if _copters.size() > 1:
		var gap := _copters[1].x - _copters[0].x
		if gap < 5.4:
			c.x += (5.4 - gap) * 0.5 * (-1.0 if i == 0 else 1.0) * minf(1.0, delta * 9.0)
	if absf(c.x) > WIDE:
		c.x = clampf(c.x, -WIDE, WIDE)
		c.speed = 0.0

## The thief drops something every few seconds, one thing for each helicopter.
func _drop() -> void:
	if _dropped >= LOOT.size() or _part_time < 3.2 + _dropped * 2.45 or _part_time > FLIGHT - 3.4:
		return
	var s := _way(_part_time) + AHEAD
	for i in _copters.size():
		var prize := Prize.new()
		prize.node = Node3D.new()
		_air.add_child(prize.node)
		var thing := (load("res://assets/models/finds/%s.glb" % LOOT[(_dropped + i * 5) % LOOT.size()]) as PackedScene).instantiate() as Node3D
		prize.node.add_child(thing)
		_fit(thing, LOOT_SIZE)
		ToyLook.apply(thing, ToyLook.Kind.DRIVER)
		prize.chute = model("parachute", 0.32, Vector3(0, 0.1, 0), prize.node)
		prize.owner = i
		prize.s = s
		prize.x = clampf(_weave(_part_time) * 0.95 + (0.0 if _copters.size() == 1 else (-3.4 if i == 0 else 3.4)), -WIDE + 0.5, WIDE - 0.5)
		if _copters.size() > 1:
			prize.x = clampf(prize.x, -WIDE + 0.5, 1.4) if i == 0 else clampf(prize.x, -1.4, WIDE - 0.5)
		prize.at = _thief_at
		_prizes.append(prize)
	_dropped += 1
	say("screech" if _dropped % 3 == 0 else "pop", -7.0, 1.1)

## Brings a model to `size` metres (its longest side), its middle at the parent's origin.
func _fit(thing: Node3D, size: float) -> void:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var b := RescueActor._chain(mi, thing) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var s := size / maxf(0.01, maxf(box.size.x, maxf(box.size.y, box.size.z)))
	thing.scale = Vector3.ONE * s
	thing.position = -box.get_center() * s

func _catch() -> void:
	var s := _way(_part_time)
	for prize: Prize in _prizes.duplicate():
		if prize.missed:
			continue
		for c in _copters:
			if absf(prize.s - s) < 3.0 and absf(prize.x - c.x) < REACH:
				_prizes.erase(prize)
				c.loot.append(prize.node)
				c.spots.append(prize.at)
				c.dry = 0.0
				caught += 1
				prize.chute.queue_free()
				say("star", -3.0, 0.9 + 0.07 * c.loot.size())
				_sparkle(prize.at)
				break
		if prize.s < s - 4.0:
			prize.missed = true

func _sparkle(at: Vector3) -> void:
	burst(to_local(at), Color("ffe37a"), 12, 0.16, 6.0, 0.7, 0.0)

## Left and right until the blanket hangs right over the baby; then it falls.
func _tick_gift(delta: float) -> void:
	for i in _copters.size():
		var c := _copters[i]
		c.dry += delta
		var goal := 0.0 if i == 0 else 6.2
		var off := goal - c.x
		var want := helped(i, off * 0.45, maxf(c.dry - 1.5, 0.0), delta)
		c.speed = lerpf(c.speed, clampf(want, -1.0, 1.0) * 5.5, 1.0 - exp(-5.0 * delta))
		c.x = clampf(c.x + c.speed * delta, -8.0 if i == 0 else 4.4, 8.0 if _copters.size() == 1 else (2.0 if i == 0 else 9.0))
	if _fall < 0.0 and _part_time > 0.8 and absf(_copters[0].x) < 1.0:
		_fall = 0.0
		say("plop", -5.0, 1.3)
	if _fall >= 0.0 and _fall < 1.0:
		_fall = minf(1.0, _fall + delta / 1.1)
		if _fall >= 1.0:
			_part_time = 100.0
			_baby.wiggle()
			_baby.breath = 1.6
			say("giggle", -1.0, 1.35)
			for k in 5:
				_heart(ROCK + Vector3(randf_range(-1.6, 1.6), ROCK_TOP + 2.6, 0.8), k * 0.28)
	if _part_time > 103.4:
		_go(Part.CASTLE)
		say("friend_happy", -3.0)
		for i in _copters.size():
			_copters[i].x = -9.0 if i == 0 else 9.0
			_copters[i].speed = 0.0
			_copters[i].dry = 0.0

func _heart(at: Vector3, wait: float) -> void:
	var heart := Label3D.new()
	heart.text = "♥"
	heart.font_size = 220
	heart.pixel_size = 0.009
	heart.modulate = Color("ff4f7a")
	heart.outline_size = 30
	heart.outline_modulate = Color.WHITE
	heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_air.add_child(heart)
	heart.position = at
	heart.scale = Vector3.ONE * 0.01
	var tween := heart.create_tween()
	tween.tween_interval(wait)
	tween.tween_property(heart, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(heart, "position", at + Vector3(0, 3.4, 0), 1.9)
	tween.tween_property(heart, "scale", Vector3.ONE * 0.01, 0.25)
	tween.tween_callback(heart.queue_free)

## Over the pole: as soon as a helicopter is above it, the flag slides on and is hoisted.
func _tick_castle(delta: float) -> void:
	for i in _copters.size():
		var c := _copters[i]
		c.dry += delta
		var goal := 0.0 if i == 0 else 7.5
		var want := helped(i, (goal - c.x) * 0.4, maxf(c.dry - 1.5, 0.0), delta)
		if _hoist >= 0.0:
			want = 0.6 if i == 1 else -0.5
		c.speed = lerpf(c.speed, clampf(want, -1.0, 1.0) * 5.5, 1.0 - exp(-4.0 * delta))
		c.x = clampf(c.x + c.speed * delta, -12.0 if i == 0 else 4.4, 12.0 if _copters.size() == 1 else (2.0 if i == 0 else 13.0))
	if _hoist < 0.0 and _part_time > 1.2 and absf(_copters[0].x) < 1.1:
		_hoist = 0.0
		say("click", 0.0, 0.8)
		say("select", -4.0)
	if _hoist >= 0.0:
		_hoist = minf(1.0, _hoist + delta / 1.6)
		if _hoist >= 1.0:
			_go(Part.PARTY)
			UiKit.play(self, "fanfare", -2.0)
			_king.dancing = true
			_baby.dancing = true
			for e in explorers:
				e.kart.honk()
			_shower()

func _shower() -> void:
	var over := Node3D.new()
	_air.add_child(over)
	over.position = HILL + Vector3(0, -2.0, -8.0)
	rain_confetti(over)

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_draw_thief(delta)
	if _copters.is_empty():
		return
	for i in _copters.size():
		_draw_copter(_copters[i], i, delta)
	_draw_prizes(delta)
	_draw_quilt()
	_film(delta)
	var loud := clampf(_copters[0].spin / 22.0, 0.0, 1.0)
	_sound.volume_db = lerpf(-34.0, -11.0, loud) - (30.0 if part == Part.DONE else 0.0)
	_sound.pitch_scale = 0.45 + 0.55 * loud

func _draw_thief(delta: float) -> void:
	var at := _thief_at
	var yaw := _thief_yaw
	var beat := 5.0
	match part:
		Part.HOP, Part.START:
			# Round the castle with its loot, until somebody comes.
			var a := _time * 0.55
			at = HILL + Vector3(cos(a) * 13.0, 11.5 + sin(_time * 0.9) * 1.2, sin(a) * 13.0)
			yaw = atan2(-sin(a), cos(a))
			if part == Part.START and _copters.size() > 0:
				# Past the hospital's roof, right before their noses.
				var s := smoothstep(0.0, 1.0, clampf(_part_time / 3.0, 0.0, 1.0))
				at = to_scene(Vector3(26, 20, -4)).lerp(_spot(AHEAD, 0), s) + Vector3(0, sin(s * PI) * -2.5, 0)
				yaw = lerp_angle(to_yaw(_spot(AHEAD, 0) - to_scene(Vector3(26, 20, -4))), to_yaw(_dir(AHEAD)), s)
		Part.CHASE:
			var s := _way(_part_time) + AHEAD * clampf((FLIGHT - _part_time) / 4.0, 0.35, 1.0)
			at = _spot(s, _weave(_part_time) * smoothstep(0.0, 2.0, _part_time)) + Vector3(0, 0.6 + sin(_time * 1.7) * 0.9, 0)
			yaw = to_yaw(_dir(s)) - cos(_part_time * 0.62) * 0.35
		Part.NEST, Part.GIFT:
			var s := smoothstep(0.0, 1.0, clampf(_part_time / 1.6, 0.0, 1.0)) if part == Part.NEST else 1.0
			at = _spot(_length, 0).lerp(ROCK + Vector3(-3.4, ROCK_TOP + 1.5, -1.8), s) + Vector3(0, sin(s * PI) * 4.0, 0)
			yaw = lerp_angle(to_yaw(_dir(_length)), 0.5, s)
			beat = 1.6 if s >= 1.0 else 6.0
		Part.CASTLE, Part.PARTY, Part.DONE:
			var a := _time * 0.7
			var out := smoothstep(0.0, 1.0, clampf(_part_time / 2.0, 0.0, 1.0)) if part == Part.CASTLE else 1.0
			at = (ROCK + Vector3(-3.4, ROCK_TOP + 1.5, -1.8)).lerp(HILL + Vector3(cos(a) * 14.0, 12.5 + sin(_time) * 1.2, sin(a) * 14.0 - 3.0), out)
			yaw = atan2(-sin(a), cos(a))
	_thief_at = at
	_thief_yaw = lerp_angle(_thief_yaw, yaw, 1.0 - exp(-7.0 * delta))
	var perched := part == Part.GIFT or (part == Part.NEST and _part_time > 1.7)
	_thief.transform = Transform3D(Basis.from_euler(Vector3(0.0 if perched else 0.12, _thief_yaw, sin(_time * 1.3) * (0.03 if perched else 0.16))).scaled(Vector3.ONE * 0.8), at)
	for k in 2:
		if _wings[k]:
			_wings[k].rotation.z = (1.0 if k == 0 else -1.0) * ((0.55 if perched else 0.1) + sin(_time * beat) * (0.08 if perched else 0.42))
	_draw_flag(at)

static func to_yaw(d: Vector3) -> float:
	return atan2(d.x, d.z)

func _draw_flag(thief: Vector3) -> void:
	var under := Transform3D(Basis(Vector3.UP, _thief_yaw + PI * 0.5), thief + Vector3(0, -2.0, 0) + Basis(Vector3.UP, _thief_yaw) * Vector3(0, 0, 1.6))
	var at := under
	var hang := 0.6
	match part:
		Part.NEST, Part.GIFT:
			# Over the baby like a blanket; later aside.
			var laid := Transform3D(Basis.from_euler(Vector3(-0.75, 0.0, -0.08)).scaled(Vector3(0.6, 0.62, 0.7)), ROCK + Vector3(-0.85, ROCK_TOP + 1.35, 1.15))
			var s := smoothstep(1.2, 2.0, _part_time) if part == Part.NEST else 1.0
			at = under.interpolate_with(laid, s)
			hang = 1.0
			if part == Part.GIFT and _fall >= 0.4:
				var c := _copters[0]
				var up := smoothstep(0.0, 1.0, (_part_time - 100.8) / 1.4) if _part_time > 100.0 else 0.0
				var aside := Transform3D(Basis.from_euler(Vector3(-1.0, -0.3, 0.2)).scaled(Vector3(0.62, 0.8, 0.7)), ROCK + Vector3(-4.6, ROCK_TOP + 1.4, 1.6))
				at = laid.interpolate_with(aside, smoothstep(0.4, 0.9, _fall)).interpolate_with(_below(c), up)
		Part.CASTLE, Part.PARTY, Part.DONE:
			var pole := Transform3D(Basis(Vector3.UP, -0.15), HILL + Vector3(0.1, 5.6, 0))
			if part == Part.CASTLE:
				at = _below(_copters[0])
				if _hoist >= 0.0:
					at = at.interpolate_with(pole.translated(Vector3(0, -2.6 * (1.0 - smoothstep(0.45, 1.0, _hoist)), 0)), smoothstep(0.0, 0.4, _hoist))
			else:
				at = pole
			hang = 0.0
	_flag.transform = at
	_cloth.set_shader_parameter("hang", hang)

## Hanging on a helicopter's hook.
func _below(c: Copter) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, sin(_time * 1.1) * 0.12 - 0.15), c.at + Vector3(0, -3.6, 0) + Vector3(sin(_time * 1.7) * 0.3, 0, 0))

func _draw_copter(c: Copter, i: int, delta: float) -> void:
	var want := 0.0
	var yaw := c.yaw
	var tilt := Vector3.ZERO
	var at := c.at
	match part:
		Part.HOP:
			_draw_hop(c, i)
		Part.START:
			want = 26.0
			var up := smoothstep(1.3, 3.0, _part_time)
			at = c.pad + Vector3(0, up * up * 4.0, 0)
			tilt.z = sin(_time * 3.0) * 0.03 * up
			yaw = lerp_angle(mission.place_yaw + 0.35, to_yaw(_dir(0)), up)
			if _part_time > 0.5 and _part_time < 0.5 + delta:
				say("select", -8.0, 0.8)
		Part.CHASE:
			want = 26.0
			var s := _way(_part_time)
			var on := smoothstep(0.0, 2.6, _part_time)
			at = (c.pad + Vector3(0, 4.0 + _part_time * 2.0, 0)).lerp(_spot(s, c.x) + Vector3(0, sin(_time * 1.5 + i * 2.0) * 0.45, 0), on)
			yaw = to_yaw(_dir(s)) - c.speed * 0.035
			tilt = Vector3(0.16 * on, 0, c.speed * 0.045)
		Part.NEST, Part.GIFT:
			want = 24.0
			var hover := ROCK + Vector3(c.x, ROCK_TOP + GIFT_HIGH + 2.2 + sin(_time * 1.6 + i) * 0.25, 0.4)
			if part == Part.NEST:
				var s := smoothstep(0.0, 1.0, clampf(_part_time / 4.0, 0.0, 1.0))
				hover.x = ROCK.x + (-5.0 if i == 0 else 5.0)
				at = _spot(_length, c.x).lerp(hover, s) + Vector3(0, sin(s * PI) * 2.0, 0)
				yaw = lerp_angle(to_yaw(_dir(_length)), 0.55, s)
			else:
				at = hover
				yaw = 0.55
			tilt.z = c.speed * 0.045 if part == Part.GIFT else 0.0
		Part.CASTLE, Part.PARTY, Part.DONE:
			want = 24.0
			at = HILL + Vector3(c.x, 14.2 + sin(_time * 1.6 + i) * 0.3, 0.2)
			yaw = -0.45
			tilt.z = c.speed * 0.045
			if part != Part.CASTLE:
				# Dancing in the air, a turn now and then.
				at.y += absf(sin(_time * 3.0 + i)) * 0.8 + minf(_part_time, 1.5)
				at.x += minf(_part_time * 2.0, 3.5) * (-1.0 if i == 0 else 1.0)
				yaw += smoothstep(0.0, 1.0, fposmod(_part_time / 2.6 + i * 0.5, 1.0)) * TAU
	c.at = at
	c.yaw = lerp_angle(c.yaw, yaw, 1.0 - exp(-8.0 * delta)) if part == Part.CHASE else yaw
	c.tilt = c.tilt.lerp(tilt, 1.0 - exp(-6.0 * delta))
	c.spin = move_toward(c.spin, want, delta * 13.0)
	c.visual.transform = Transform3D((Basis(Vector3.UP, c.yaw) * Basis.from_euler(Vector3(c.tilt.x, 0, c.tilt.z))).scaled(Vector3.ONE * SIZE), at)
	if c.rotor:
		c.rotor.rotation.y = fposmod(c.rotor.rotation.y + c.spin * delta, TAU)
	if c.tail:
		c.tail.rotation.x = fposmod(c.tail.rotation.x + c.spin * 1.4 * delta, TAU)
	_draw_rope(c, delta)

## He jumps from the ambulance to the roof, with a somersault.
func _draw_hop(c: Copter, i: int) -> void:
	var s := clampf((_part_time - 0.9 - i * 0.2) / 1.1, 0.0, 1.0)
	var driver := c.visual.driver
	if s > 0.0 and not driver.visible:
		driver.show()
		say("boing", -3.0, 1.0 + 0.2 * i)
	var from := explorers[i].kart.visual.global_position + Vector3(0, 1.2, 0)
	var to := c.visual.to_global(c.seat) if s >= 1.0 else c.visual.global_transform * c.seat
	var at := from.lerp(to, s) + Vector3.UP * sin(s * PI) * 5.5
	driver.position = c.visual.global_transform.affine_inverse() * at if s < 1.0 else c.seat
	driver.rotation.x = -s * TAU if s < 1.0 else 0.0

## What he has caught hangs on the rope, one thing under the other, and swings behind.
func _draw_rope(c: Copter, delta: float) -> void:
	var hook := c.at + Vector3(0, 0.6, 0)
	var show_loot := part <= Part.CHASE
	c.rope.visible = not c.loot.is_empty() and show_loot
	for k in c.loot.size():
		var node := c.loot[k]
		node.visible = show_loot
		var lag := _way(_part_time) - (k + 1) * 0.45
		var row := k / 2          # in pairs, left and right of the rope
		var goal := hook + Vector3(0, -2.0 - row * 1.3, 0) - _dir(lag) * (0.4 + row * 0.7) + _side(lag) * ((-0.75 if k % 2 == 0 else 0.75) - c.speed * 0.09 * (row + 1))
		c.spots[k] = c.spots[k].lerp(goal, 1.0 - exp(-(13.0 - minf(6.0, k * 0.6)) * delta))
		node.global_position = c.spots[k]
		node.rotation = Vector3(0, _time * 0.8 + k * 1.3, sin(_time * 3.0 + k) * 0.25)
	if c.rope.visible:
		var last := c.loot.size() - 1
		var end: Vector3 = (c.spots[last] + c.spots[maxi(last - 1, 0)]) * 0.5
		var d := end - hook
		var up := -d.normalized()
		var side := up.cross(Vector3(0.3, 0.1, 0.94)).normalized()
		c.rope.transform = Transform3D(Basis(side, up * d.length(), side.cross(up)), (hook + end) * 0.5)

func _draw_prizes(delta: float) -> void:
	for prize in _prizes:
		if prize.missed or part != Part.CHASE:
			prize.at += Vector3(sin(_time * 1.4 + prize.x) * 0.6, -2.4, 0) * delta
			prize.node.visible = prize.at.y > 1.0 and part == Part.CHASE
		else:
			prize.at = prize.at.lerp(_spot(prize.s, prize.x) + Vector3(0, -0.4 + sin(_time * 2.0 + prize.x) * 0.2, 0), 1.0 - exp(-5.0 * delta))
		prize.node.transform = Transform3D(Basis.from_euler(Vector3(0, _time * 1.1 + prize.x, sin(_time * 2.4 + prize.s) * 0.16)), prize.at)

func _draw_quilt() -> void:
	if _quilt == null:
		return
	_quilt.visible = part >= Part.NEST
	if not _quilt.visible:
		return
	var c := _copters[0]
	var held := Transform3D(Basis.from_euler(Vector3(0, 0.4, sin(_time * 1.9) * 0.12)).scaled(Vector3.ONE * 1.35), c.at + Vector3(sin(_time * 1.9) * 0.3, -1.7, 0))
	var lying := Transform3D(Basis.from_euler(Vector3(-0.35, -0.6, 0)).scaled(Vector3.ONE * 1.2), ROCK + Vector3(0.5, ROCK_TOP + 0.85, 0.75))
	if _fall < 0.0:
		_quilt.transform = held
	else:
		var s := _fall
		var way := held.interpolate_with(lying, s * s * (3.0 - 2.0 * s))
		way.origin.x += sin(s * 9.0) * 0.7 * (1.0 - s)
		_quilt.transform = way
	# The baby shivers until it is warm.
	if _fall < 1.0 and part <= Part.GIFT:
		_baby.body.rotation.z = sin(_time * 38.0) * 0.035
	elif not _baby.dancing:
		_baby.body.rotation.z = sin(_time * 2.4) * 0.08

## The camera: behind the helicopters over the town, then at the nest, then in the castle's yard.
func _film(delta: float) -> void:
	if part <= Part.START:
		_eye = stage.camera.global_position
		_look = _eye - stage.camera.global_basis.z * 26.0
		return
	var eye := _eye
	var look := _look
	var soft := 3.2
	var two := _copters.size() > 1
	match part:
		Part.CHASE:
			var s := _way(_part_time)
			var mid := 0.0
			for c in _copters:
				mid += c.x / _copters.size()
			eye = _spot(s, mid * 0.55) - _dir(s) * (15.5 if two else 13.5) + Vector3(0, 5.6, 0)
			look = _spot(s + 9.0, mid * 0.5) + Vector3(0, -0.6, 0)
			soft = lerpf(1.4, 7.0, smoothstep(0.5, 3.0, _part_time))
		Part.NEST:
			var s := smoothstep(0.0, 1.0, clampf(_part_time / 2.0, 0.0, 1.0))
			eye = ROCK + Vector3(1.0, ROCK_TOP + 5.4, 11.5).lerp(Vector3(0.5, ROCK_TOP + 5.8, 19.5), smoothstep(2.4, 4.2, _part_time))
			look = ROCK + Vector3(0, ROCK_TOP + 1.8, 0).lerp(Vector3(0, ROCK_TOP + 4.5, 0), smoothstep(2.4, 4.2, _part_time))
			soft = 1.6 + 2.4 * s
		Part.GIFT:
			var near := smoothstep(100.0, 101.0, _part_time) * (1.0 - smoothstep(102.0, 103.2, _part_time))
			eye = ROCK + Vector3(0.5, ROCK_TOP + 5.8, 19.5 if not two else 21.5).lerp(Vector3(1.0, ROCK_TOP + 3.6, 10.0), near)
			look = ROCK + Vector3(0 if not two else 1.6, ROCK_TOP + 4.5, 0).lerp(Vector3(0, ROCK_TOP + 1.6, 0), near)
		Part.CASTLE, Part.PARTY, Part.DONE:
			var s := smoothstep(0.5, 5.0, _part_time) if part == Part.PARTY else 0.0
			eye = HILL + Vector3(-7.0, 10.5, 26.0).lerp(Vector3(-13.0, 9.0, 23.0), s)
			look = HILL + Vector3(0, 8.4, 0)
			soft = 2.4
	_eye = _eye.lerp(eye, 1.0 - exp(-soft * delta))
	_look = _look.lerp(look, 1.0 - exp(-soft * delta))
	stage.look(_eye, _look, 46.0)

func leave() -> void:
	super()
	sweep_confetti()
	_sound.stop()
	for i in _copters.size():
		var c := _copters[i]
		c.visual.queue_free()
		c.rope.queue_free()
		for thing in c.loot:
			thing.queue_free()
		if explorers[i].kart.visual.driver:
			explorers[i].kart.visual.driver.show()
	_copters.clear()
	for prize in _prizes:
		prize.node.queue_free()
	_prizes.clear()
	_king.stop_dancing()
	_baby.stop_dancing()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
