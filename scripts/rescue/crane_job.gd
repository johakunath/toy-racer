class_name CraneJob extends RescueJob
## The building site's third job: the crane puts up the house. Every part hangs on the hook and
## swings; left and right move it over the place that glows, there it goes down by itself and
## clicks in. Once the hook has got hold of a cow. When the chimney is on, the house opens its eyes,
## yawns, and everybody moves in. Left alone the crane finds the places by itself.

enum Part { BUILD, WAKE, PARTY, DONE }
enum Hook { FETCH, LIFT, CARRY, LOWER, BACK, REST }

const BIG := 2.9
const HIGH := 12.6               ## of the hook when it carries
const MOVE := 6.2                ## metres a second
const NEAR := 0.42               ## this close to its place a part goes down
const SIDE := 9.4                ## where the parts wait, left and right
const STORE_Z := 0.6
const SMALL := 0.5               ## how small a part looks on the pile
const COW_AFTER := 3             ## parts, then the cow
const COW := "cow"
const COW_HOME := Vector3(6.6, 0, 5.4)
const FAMILY := [["hase", 2.0], ["frog", 1.6], ["duckling", 1.5], ["pig", 2.0]]

class Crane:
	var visual: KartVisual
	var boom: Node3D
	var turret: Node3D
	var arms: Array[Node3D] = []
	var hinge := Vector3.ZERO
	var side := -1.0
	var state := Hook.REST
	var time := 0.0
	var load := ""               ## the part's name, or COW
	var at := Vector3.ZERO       ## the hook
	var from := Vector3.ZERO
	var speed := 0.0
	var swing := 0.0             ## of the load, radians
	var swing_speed := 0.0
	var dry := 0.0
	var still := 0.0
	var hook: Node3D
	var cable: MeshInstance3D

var part := Part.BUILD

var _time := 0.0
var _part_time := 0.0
var _site: BuildingSite
var _cranes: Array[Crane] = []
var _queue: Array[String] = []
var _built := 0
var _ghost: Node3D
var _ghosts := {}
var _glow: StandardMaterial3D
var _ring: MeshInstance3D
var _cow: RescueActor
var _family: Array[RescueActor] = []
var _lids: Node3D
var _pupils: Node3D
var _door: Node3D
var _puffs := 0.0
var _jump := 0.0

func build() -> void:
	super()
	_site = BuildingSite.of(get_parent(), mission.scene_transform())
	_cow = actor(COW, 2.7, Vector3(10.4, 0, 3.0), -0.6)
	_cow.hide()
	for spec: Array in FAMILY:
		var toy := actor(spec[0], spec[1], Vector3(0, 0, -30))
		toy.hide()
		_family.append(toy)

func alarm() -> void:
	_site.become(BuildingSite.Stage.FLOOR)
	# In the call the first walls already lean there.
	_cow.show()

func picture() -> Array[Vector3]:
	return [Vector3(-13.0, 4.2, 13.0), Vector3(-5.6, 1.8, 0.0)]

func parking(index: int, _count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, -side * 0.45), Vector3(side * 9.0, 0, 7.6))

func start() -> void:
	super()
	_part_time = 0.0
	_cow.show()
	for id: String in BuildingSite.PARTS:
		_queue.append(id)
	_queue.insert(COW_AFTER, COW)
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.albedo_color = Color(1.0, 0.93, 0.45, 0.4)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.5
	torus.outer_radius = 1.85
	_ring.mesh = torus
	_ring.material_override = _glow
	_ring.position = COW_HOME + Vector3(0, 0.12, 0)
	_ring.hide()
	add_child(_ring)
	for i in explorers.size():
		_cranes.append(_make_crane(i))
	_lids = _site.parts["lids"]
	_pupils = _site.parts["pupils"]
	_door = _site.parts["part-door"]
	var wide := explorers.size() > 1
	stage.open(to_scene(Vector3(6, 10.0, 33)), to_scene(Vector3(0, 4.0, 0)), 42.0)
	stage.move(to_scene(Vector3(0.0 if wide else -1.4, 9.8, 26.5 if wide else 24.5)), to_scene(Vector3(0.0 if wide else -1.4, 5.4, 0)), 46.0, 1.8)

func _make_crane(i: int) -> Crane:
	var c := Crane.new()
	c.side = -1.0 if i == 0 else 1.0
	c.visual = double(i, BIG)
	c.visual.transform = parking(i, explorers.size()) * Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3.ZERO)
	var folded := c.visual.find_child("on-boom", true, false) as Node3D
	if folded:
		folded.hide()
	c.boom = model("boom", 1.0)
	c.turret = c.boom.find_child("turret", true, false) as Node3D
	for id: String in ["boom-a", "boom-b", "boom-c"]:
		c.arms.append(c.boom.find_child(id, true, false) as Node3D)
	c.hinge = c.visual.transform * Vector3(0, 0.86, -0.36)
	c.boom.position = c.hinge
	c.hook = model("hook", 1.0)
	c.cable = MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = 0.05
	line.bottom_radius = 0.05
	line.height = 1.0
	line.radial_segments = 8
	var black := StandardMaterial3D.new()
	black.albedo_color = Color("2b2f3c")
	line.material = black
	c.cable.mesh = line
	add_child(c.cable)
	c.at = Vector3(c.side * SIDE, 8.0, STORE_Z)
	return c

# --- Building --------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.BUILD:
			for i in _cranes.size():
				_tick_crane(i, _cranes[i], delta)
			if _queue.is_empty() and _cranes.all(func(c: Crane) -> bool: return c.state == Hook.REST):
				_wake()
		Part.WAKE:
			if _part_time > 3.4:
				_party()
		Part.PARTY:
			if press_any():
				_jump = 1.0
				say("boing", -8.0, randf_range(0.7, 0.9))
			if _part_time > 7.0:
				_go(Part.DONE)
				finished = true

var _held: Array[bool] = [false, false]

func press_any() -> bool:
	return press(_held)

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _turn(c: Crane, state: Hook) -> void:
	c.state = state
	c.time = 0.0
	c.still = 0.0
	c.from = c.at

func _tick_crane(i: int, c: Crane, delta: float) -> void:
	c.time += delta
	match c.state:
		Hook.REST:
			if _part_time > 1.2 + 0.5 * i and not _queue.is_empty():
				c.load = _queue.pop_front()
				_lay_out(c)
				_turn(c, Hook.FETCH)
		Hook.FETCH:
			var goal := _pick_up(c)
			var s := smoothstep(0.0, 0.75, c.time)
			c.at = c.from.lerp(goal, s)
			if c.time > 0.85:
				say("click", -5.0, 0.9)
				if c.load == COW:
					say("moo", -2.0)
				_turn(c, Hook.LIFT)
		Hook.LIFT:
			var s := smoothstep(0.0, 0.8, c.time)
			c.at = c.from.lerp(Vector3(c.side * SIDE, HIGH, STORE_Z), s)
			if c.time > 0.8:
				_show_place(c, true)
				c.dry = 0.0
				c.speed = 0.0
				_turn(c, Hook.CARRY)
		Hook.CARRY:
			c.dry += delta
			var goal := _place(c)
			var off := goal.x - c.at.x
			var want := helped(i, off * 0.7, maxf(c.dry - 1.0, 0.0), delta)
			c.speed = lerpf(c.speed, clampf(want, -1.0, 1.0) * MOVE, 1.0 - exp(-4.5 * delta))
			c.at.x = clampf(c.at.x + c.speed * delta, -SIDE - 0.5, SIDE + 0.5)
			var way := clampf(1.0 - absf(off) / absf(goal.x - c.side * SIDE), 0.0, 1.0)
			c.at.z = lerpf(c.at.z, lerpf(STORE_Z, goal.z, smoothstep(0.0, 0.8, way)), 1.0 - exp(-6.0 * delta))
			c.still = c.still + delta if absf(off) < NEAR else 0.0
			if c.still > 0.16:
				_turn(c, Hook.LOWER)
				say("whistle", -18.0, 0.7)
		Hook.LOWER:
			var s := clampf(c.time / 0.75, 0.0, 1.0)
			c.at = c.from.lerp(_place(c), s * s)
			if s >= 1.0:
				_set_down(c)
				_turn(c, Hook.BACK)
		Hook.BACK:
			var s := smoothstep(0.0, 0.75, c.time)
			c.at = c.from.lerp(Vector3(c.side * SIDE, HIGH - 2.0, STORE_Z), s) + Vector3(0, sin(s * PI) * 3.0, 0)
			if c.time > 0.75:
				c.load = ""
				_turn(c, Hook.REST)

## The next part appears on its pile, small; the crane makes it big.
func _lay_out(c: Crane) -> void:
	if c.load == COW:
		_cow.position = Vector3(c.side * SIDE, 0, STORE_Z)
		_cow.rotation.y = -c.side * 0.4
		return
	var node: Node3D = _site.parts[c.load]
	node.show()
	node.scale = Vector3.ONE * 0.01
	var grow := node.create_tween()
	grow.tween_property(node, "scale", Vector3.ONE * SMALL, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	say("pop", -9.0, 0.9)

## How far a part reaches down from where it hangs.
func _tall(id: String) -> float:
	return 2.7 if id == COW else (_site.homes[id] as Vector3).y - _bottom(id)

func _bottom(id: String) -> float:
	var mesh := _site.parts[id] as MeshInstance3D
	return mesh.mesh.get_aabb().position.y + (_site.homes[id] as Vector3).y

const HANG := 1.7                ## from the hook's end of the cable down to the load

func _pick_up(c: Crane) -> Vector3:
	return Vector3(c.side * SIDE, _tall(c.load) * (SMALL if c.load != COW else 1.0) + HANG, STORE_Z)

## Where the hook has to be for the load to sit.
func _place(c: Crane) -> Vector3:
	if c.load == COW:
		return COW_HOME + Vector3(0, 2.7 + HANG, 0) if c.side < 0.0 else Vector3(-COW_HOME.x, 2.7 + HANG, COW_HOME.z)
	return _site.house.position + (_site.homes[c.load] as Vector3) + Vector3(0, HANG, 0)

func _show_place(c: Crane, on: bool) -> void:
	if c.load == COW:
		_ring.position = _place(c) * Vector3(1, 0, 1) + Vector3(0, 0.12, 0)
		_ring.visible = on
		return
	if on:
		var ghost := MeshInstance3D.new()
		ghost.mesh = (_site.parts[c.load] as MeshInstance3D).mesh
		ghost.material_override = _glow
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_site.house.add_child(ghost)
		ghost.position = _site.homes[c.load]
		_ghosts[c.load] = ghost
	elif _ghosts.has(c.load):
		(_ghosts[c.load] as Node3D).queue_free()
		_ghosts.erase(c.load)

func _set_down(c: Crane) -> void:
	_show_place(c, false)
	_built += 1
	if c.load == COW:
		say("moo", -3.0, 1.25)
		say("giggle", -7.0)
		_cow.wiggle(0.9)
		_cow.position = _place(c) * Vector3(1, 0, 1)
		return
	var node: Node3D = _site.parts[c.load]
	node.position = _site.homes[c.load]
	node.rotation = Vector3.ZERO
	node.scale = Vector3.ONE
	say("rock", -8.0, 1.5)
	say("star", -5.0, 0.8 + 0.09 * _built)
	var low := _site.house.position + (_site.homes[c.load] as Vector3)
	burst(Vector3(low.x, maxf(BuildingSite.FLOOR_Y, _bottom(c.load) + BuildingSite.FLOOR_Y), low.z + 0.6), Color("e8dcc4"), 16, 0.24, 4.5, 0.7)
	_jump = 0.35

# --- It wakes up -----------------------------------------------------------------------------

func _wake() -> void:
	_go(Part.WAKE)
	_lids.show()
	_lids.scale = Vector3.ONE
	stage.move(to_scene(Vector3(-2.2, 5.8, 19.5)), to_scene(Vector3(0, 4.2, 0)), 42.0, 1.6)
	say("sleepy", -8.0, 0.8)
	var open := _lids.create_tween()
	open.tween_interval(1.7)
	open.tween_callback(func() -> void:
		_pupils.show()
		say("pop", -3.0, 0.7))
	open.tween_property(_lids, "scale", Vector3(1, 0.55, 1), 0.3)
	open.tween_interval(0.35)
	open.tween_property(_lids, "scale", Vector3(1, 0.85, 1), 0.15)
	open.tween_interval(0.25)
	open.tween_property(_lids, "scale", Vector3(1, 0.04, 1), 0.25)
	open.tween_callback(func() -> void:
		say("friend_happy", -2.0, 0.55)
		_jump = 1.0)

func _party() -> void:
	_go(Part.PARTY)
	UiKit.play(self, "fanfare", -3.0)
	rain_confetti(self, 110)
	stage.move(to_scene(Vector3(0.4, 7.4, 24.0)), to_scene(Vector3(0, 4.4, 0)), 42.0, 2.0)
	_cow.dancing = true
	_site.cheer(true)
	for c in _cranes:
		if c.visual.driver:
			c.visual.driver.set_cheering(true)
	for e in explorers:
		e.kart.honk()
	# They come out of the door and wave.
	for k in _family.size():
		var toy := _family[k]
		var tween := toy.create_tween()
		tween.tween_interval(0.35 + 0.5 * k)
		tween.tween_callback(func() -> void:
			toy.show()
			toy.position = Vector3(0, BuildingSite.FLOOR_Y, 0.6)
			toy.hop_to(Vector3(-3.6 + 2.4 * k, BuildingSite.FLOOR_Y, 3.0), 1.6, 0.8, false)
			say("boing", -8.0, 1.2 + 0.12 * k))
		tween.tween_interval(0.85)
		tween.tween_callback(func() -> void: toy.dancing = true)

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	if _cranes.is_empty():
		return
	_glow.albedo_color.a = 0.32 + 0.16 * sin(_time * 6.0)
	_ring.scale = Vector3.ONE * (1.0 + 0.08 * sin(_time * 6.0))
	for c in _cranes:
		_draw_crane(c, delta)
	_jump = maxf(0.0, _jump - delta * 1.7)
	var s := sin(_jump * PI * 2.0) * 0.05 * _jump
	_site.house.scale = Vector3(1.0 - s * 0.6, 1.0 + s, 1.0 - s * 0.6)
	if part >= Part.WAKE:
		_pupils.position = (_site.homes["pupils"] as Vector3) + Vector3(sin(_time * 1.3) * 0.14, cos(_time * 0.9) * 0.05, 0)
	if part == Part.PARTY:
		_door.rotation.y = -1.5 * smoothstep(0.1, 0.5, _part_time) + 0.12 * sin(_time * 7.0)
		_puffs -= delta
		if _puffs <= 0.0:
			_puffs = 0.55
			_heart()

func _heart() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var heart := Label3D.new()
	heart.text = "♥"
	heart.font_size = 200
	heart.pixel_size = 0.008
	heart.modulate = [Color("ff4f7a"), Color("ff9a2e"), Color("ff6fb0")][randi() % 3]
	heart.outline_size = 26
	heart.outline_modulate = Color.WHITE
	heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(heart)
	var from := _site.house.position + Vector3(1.75, 7.3, -0.9)
	heart.position = from
	heart.scale = Vector3.ONE * 0.2
	var tween := heart.create_tween()
	tween.tween_property(heart, "scale", Vector3.ONE, 0.5)
	tween.parallel().tween_property(heart, "position", from + Vector3(randf_range(-0.8, 1.2), 4.0, 0), 2.4)
	tween.tween_property(heart, "scale", Vector3.ONE * 0.01, 0.25)
	tween.tween_callback(heart.queue_free)

func _draw_crane(c: Crane, delta: float) -> void:
	if c.visual.driver:
		c.visual.driver.animate(delta, 0.0, 0.0, 0.0)
	if part != Part.BUILD:
		c.at = c.at.lerp(Vector3(c.side * (SIDE + 0.6), 9.5, STORE_Z + 1.0), 1.0 - exp(-1.5 * delta))
	# The load swings behind.
	c.swing_speed += (-c.swing * 14.0 - c.swing_speed * 1.6 - (c.speed if c.state == Hook.CARRY else 0.0) * 0.9) * delta
	c.swing = clampf(c.swing + c.swing_speed * delta, -0.5, 0.5)
	var tip := Vector3(c.at.x, HIGH + 1.9, c.at.z)
	var way := tip - c.hinge
	var flat := Vector2(way.x, way.z).length()
	c.boom.rotation.y = atan2(way.x, way.z)
	var up := atan2(way.y, flat)
	var long := way.length()
	var out := maxf(0.0, long - 6.0)
	for k in 3:
		c.arms[k].transform = Transform3D(Basis(Vector3.RIGHT, -up), Basis(Vector3.RIGHT, -up) * Vector3(0, 0, out * 0.5 * k))
	var end := tip + Vector3(0, -0.5, 0)
	var drop := maxf(0.2, end.y - c.at.y)
	var lean := Basis(Vector3(0, 0, 1), c.swing * 0.5)
	var hook := end + lean * Vector3(0, -drop, 0)
	c.cable.transform = Transform3D(lean.scaled_local(Vector3(1, drop, 1)), (end + hook) * 0.5)
	c.hook.transform = Transform3D(lean, hook + Vector3(0, 0.1, 0))
	if c.load == "" or c.state in [Hook.REST, Hook.BACK]:
		return
	var tilt := Basis(Vector3(0, 0, 1), c.swing)
	if c.load == COW:
		if c.state != Hook.FETCH:
			_cow.position = hook + tilt * Vector3(0, -HANG - 2.7 + 0.2, 0)
			_cow.body.rotation.z = c.swing + sin(_time * 9.0) * 0.08
			_cow.rotation.y = sin(_time * 1.2) * 0.5
		if c.state == Hook.LOWER and c.time > 0.7:
			_cow.body.rotation.z = 0.0
		return
	var node: Node3D = _site.parts[c.load]
	var size := SMALL
	var at := Vector3(c.side * SIDE, _tall(c.load) * SMALL, STORE_Z)
	if c.state != Hook.FETCH:
		size = lerpf(SMALL, 1.0, smoothstep(0.0, 0.8, c.time)) if c.state == Hook.LIFT else 1.0
		at = hook + tilt * Vector3(0, -HANG, 0)
	elif c.time < 0.4:
		size = node.scale.x
	if c.state == Hook.LOWER:
		tilt = Basis(Vector3(0, 0, 1), c.swing * (1.0 - clampf(c.time / 0.7, 0.0, 1.0)))
	node.transform = Transform3D(tilt.scaled(Vector3.ONE * size), at - _site.house.position)

func leave() -> void:
	super()
	sweep_confetti()
	for c in _cranes:
		c.boom.queue_free()
		c.hook.queue_free()
		c.cable.queue_free()
	_cranes.clear()
	_cow.stop_dancing()
	_site.cheer(false)
	_site.house.scale = Vector3.ONE
	for toy in _family:
		toy.stop_dancing()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
