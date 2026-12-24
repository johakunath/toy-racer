class_name PullJob extends RescueJob
## The tractor's job: the bus full of plush animals is stuck in the mud. "Hau ruck": every key press
## is a tug at the rope, left and right in turns pulls best. The bus rocks and squelches out of the
## hole, then it comes free with a fat plop and mud flies everywhere, on the animals, on the tractors
## and on the screen. Everybody shakes it off again. Left alone, the tractor tugs by itself.

enum Part { PULL, POP, SHAKE, PARTY, DONE }

const BIG := 2.9
const RIDERS := [["baer", Vector3(-0.72, 2.4, 1.55)], ["katze", Vector3(0.72, 2.4, 1.55)], ["loewenjunges", Vector3(-0.72, 2.4, -0.35)],
	["robbe", Vector3(0.72, 2.4, -0.35)], ["elch", Vector3(0.0, 2.4, -2.25)]]
const RIDER_TALL := 2.35
const BUS := 1.35                ## of the bus model
const HOLE_Z := -5.0
const FREE_Z := -0.4
const SUNK := -1.3
const TUG := 0.052               ## share of the way per press; one more for the other side
const TUG_TURN := 0.03
const TUG_ALONE := 1.25          ## seconds without a press: then it tugs by itself
const MUD := Color("4d2f17")

var part := Part.PULL

var _time := 0.0
var _part_time := 0.0
var _out := 0.0                  ## 0 = deep in the mud, 1 = free
var _goal := 0.0
var _jerk := 0.0                 ## the last tug still shows
var _roll_side := 1.0
var _alone := 0.0
var _was: Array[bool] = [false, false]
var _last := [0.0, 0.0]
var _bus: Node3D
var _riders: Array[RescueActor] = []
var _friend: RescueActor
var _tractors: Array[KartVisual] = []
var _lean := [0.0, 0.0]
var _ropes: Array[MeshInstance3D] = []
var _coat: ShaderMaterial
var _toy_coat: ShaderMaterial
var _level := 1.3
var _toy_level := -1.0
var _shaken := 0
var _bubbles: Array[MeshInstance3D] = []

func build() -> void:
	super()
	_coat = ShaderMaterial.new()
	_coat.shader = preload("res://assets/shaders/mud.gdshader")
	_coat.set_shader_parameter("level", _level)
	_toy_coat = _coat.duplicate()
	_toy_coat.set_shader_parameter("level", -1.0)
	_make_puddle()
	_bus = Node3D.new()
	add_child(_bus)
	model("bus", 1.0, Vector3.ZERO, _bus)
	_smear(_bus, _coat)
	for spec: Array in RIDERS:
		var rider := actor(spec[0], RIDER_TALL, spec[1], 0.0, _bus)
		_riders.append(rider)
		_smear(rider, _toy_coat)
	_friend = actor(mission.caller, mission.caller_height, Vector3(-6.4, 0, 0.6), 0.6)
	_place_bus()

func _smear(node: Node3D, coat: Material) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.get_aabb().size.y > 0.03:      # not the flat shadow under a vehicle
			mi.material_overlay = coat

func _make_puddle() -> void:
	var parts := ToyParts.new(0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mud := Surf.of(MUD, Surf.PAINTED)
	for spec: Array in [[Vector3(0, 0.05, -3.8), Vector3(5.6, 0.16, 6.6)], [Vector3(-3.4, 0.05, -1.6), Vector3(3.0, 0.14, 2.6)], [Vector3(3.2, 0.05, -5.8), Vector3(3.2, 0.14, 3.0)], [Vector3(2.6, 0.05, 0.8), Vector3(2.4, 0.13, 1.8)],
			[Vector3(-1.2, 0.05, 2.4), Vector3(1.5, 0.11, 1.1)]]:
		parts.ball(spec[0], spec[1], mud)
	for k in 30:    # thrown-up lumps round the edge
		var a := TAU * k / 30.0
		var s := rng.randf_range(0.35, 0.95)
		parts.ball(Vector3(cos(a) * 5.6, s * 0.1, -3.8 + sin(a) * 6.5), Vector3(s * 1.3, s * 0.45, s), mud, Basis(Vector3.UP, a))
	add_child(parts.build())
	var skin := SphereMesh.new()
	skin.radius = 1.0
	skin.height = 1.0
	skin.is_hemisphere = true
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color("5b391d")
	wet.roughness = 0.12
	skin.material = wet
	for k in 7:
		var bubble := MeshInstance3D.new()
		bubble.mesh = skin
		var a := k * 2.4
		bubble.position = Vector3(cos(a) * rng.randf_range(2.4, 4.6), 0.12, -3.8 + sin(a) * rng.randf_range(2.5, 5.4))
		add_child(bubble)
		_bubbles.append(bubble)

func picture() -> Array[Vector3]:
	return [Vector3(-8.0, 6.2, 9.0), Vector3(-0.4, 2.0, -2.6)]

func parking(index: int, count: int) -> Transform3D:
	var x := 0.0 if count == 1 else (-2.3 if index == 0 else 2.3)
	return Transform3D(Basis.IDENTITY, Vector3(x, 0, 8.4))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var twin := double(i, BIG)
		twin.position = parking(i, explorers.size()).origin
		_tractors.append(twin)
		_smear(twin, _toy_coat)
		var rope := MeshInstance3D.new()
		var line := CylinderMesh.new()
		line.top_radius = 0.09
		line.bottom_radius = 0.09
		line.height = 1.0
		line.radial_segments = 10
		var hemp := StandardMaterial3D.new()
		hemp.albedo_color = Color("f3dca0")
		hemp.roughness = 0.9
		line.material = hemp
		rope.mesh = line
		add_child(rope)
		_ropes.append(rope)
	stage.open(to_scene(Vector3(-14, 9.0, 22)), to_scene(Vector3(0, 2.2, 0.5)), 42.0)
	stage.move(to_scene(Vector3(-9.6, 6.6, 16.6)), to_scene(Vector3(0.5, 1.5, 0.6)), 42.0, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.PULL:
			if _part_time > 1.2:
				_tick_pull(delta)
		Part.POP:
			if _part_time > 2.3:
				part = Part.SHAKE
				_part_time = 0.0
				stage.move(to_scene(Vector3(-7.2, 5.8, 12.6)), to_scene(Vector3(0.2, 2.6, 0.6)), 42.0, 1.4)
		Part.SHAKE:
			_tick_shake()
		Part.PARTY:
			if _part_time > 5.0:
				part = Part.DONE
				finished = true

func _tick_pull(delta: float) -> void:
	_alone += delta
	for i in steer.size():
		var on := absf(steer[i]) > 0.4
		if on and not _was[i]:
			var way := signf(steer[i])
			_tug(i, way, TUG + (TUG_TURN if way != _last[i] else 0.0))
			_last[i] = way
		_was[i] = on
	if _alone > TUG_ALONE:
		var i := randi() % _tractors.size()
		_last[i] = -1.0 if _last[i] > 0.0 else 1.0
		_tug(i, _last[i], TUG + TUG_TURN)
	_out = lerpf(_out, _goal, 1.0 - exp(-7.0 * delta))
	if _goal >= 1.0 and _out > 0.96:
		_pop()

func _tug(i: int, way: float, strong: float) -> void:
	_alone = 0.0
	_goal = minf(1.0, _goal + strong / sqrt(float(_tractors.size())))
	_jerk = 1.0
	_roll_side = way
	_lean[i] = way
	say("squelch", -4.0, randf_range(0.85, 1.2))
	burst(Vector3(way * 2.6, 0.3, _bus.position.z + 2.2), MUD, 12, 0.22, 6.5)
	burst(_tractors[i].position + Vector3(way * 0.8, 0.2, -1.6), Color("8a6a40"), 7, 0.16, 4.0)
	for rider in _riders:
		var jump := create_tween()
		jump.tween_method(func(s: float) -> void: rider.body.position.y = sin(s * PI) * 0.55, 0.0, 1.0, randf_range(0.28, 0.42))
	if randf() < 0.3:
		say("giggle", -12.0, randf_range(0.9, 1.2))

func _pop() -> void:
	part = Part.POP
	_part_time = 0.0
	say("plop", 2.0)
	for rope in _ropes:
		rope.visible = false
	get_tree().create_timer(0.36, false).timeout.connect(func() -> void:
		stage.add_child(MudSplat.new())
		for k in 5:
			burst(Vector3(-3.0 + k * 1.5, 0.4, -2.0), MUD, 18, 0.34, 12.0, 1.4, -13.0)
		_toy_level = 5.0
		say("splash", -4.0, 0.7)
		say("giggle", -3.0, 0.95))
	stage.move(to_scene(Vector3(-9.0, 6.4, 18.0)), to_scene(Vector3(0.2, 2.3, 1.4)), 42.0, 0.9)

## Three good shakes and the mud is off.
func _tick_shake() -> void:
	if _part_time > 0.7 + _shaken * 0.75 and _shaken < 3:
		_shaken += 1
		say("brush", -10.0, 1.3)
		for one: RescueActor in _riders:
			one.wiggle(0.6)
			var at := to_local(one.global_position) + Vector3(0, 1.2, 0)
			burst(at, MUD, 7, 0.13, 5.0, 0.7)
		_toy_level = [3.6, 2.1, -1.0][_shaken - 1]
		_level = [0.95, 0.5, -1.0][_shaken - 1]
	if _part_time > 3.3:
		part = Part.PARTY
		_part_time = 0.0
		UiKit.play(self, "fanfare", -4.0)
		rain_confetti(self)
		_friend.dancing = true
		for rider in _riders:
			rider.dancing = true
		for e in explorers:
			e.kart.honk()

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_jerk = maxf(0.0, _jerk - delta * 2.6)
	_place_bus()
	_coat.set_shader_parameter("level", lerpf(float(_coat.get_shader_parameter("level")), _level, 1.0 - exp(-5.0 * delta)))
	_coat.set_shader_parameter("ground", maxf(0.0, _bus.position.y))
	_toy_coat.set_shader_parameter("level", lerpf(float(_toy_coat.get_shader_parameter("level")), _toy_level, 1.0 - exp(-9.0 * delta)))
	for k in _bubbles.size():
		var t := fposmod(_time * 0.42 + k * 0.37, 1.0)
		_bubbles[k].scale = Vector3.ONE * maxf(0.001, 0.42 * smoothstep(0.0, 0.8, t) * (1.0 - step_at(0.93, t)))
	for i in _tractors.size():
		_move_tractor(i, delta)

static func step_at(edge: float, x: float) -> float:
	return 1.0 if x >= edge else 0.0

func _place_bus() -> void:
	var tug := sin(_jerk * PI) * 0.35
	var y := lerpf(SUNK, 0.0, _out * _out)
	var z := lerpf(HOLE_Z, -2.2, _out) + tug
	var pitch := lerpf(-0.12, 0.0, _out) - tug * 0.10
	if part > Part.PULL:
		var t := clampf(_part_time / 0.95, 0.0, 1.0) if part == Part.POP else 1.0
		y = sin(t * PI) * 2.0
		z = lerpf(-2.2, FREE_Z, t)
		pitch = -sin(t * TAU) * 0.16
	var wobble := _jerk * sin(_time * 24.0) * 0.045 + sin(_time * 1.4) * 0.02 * (1.0 - _out)
	_bus.transform = Transform3D(Basis.from_euler(Vector3(pitch, 0, wobble + _roll_side * _jerk * 0.05)).scaled(Vector3.ONE * BUS), Vector3(sin(_time * 20.0) * 0.04 * _jerk, y, z))

func _move_tractor(i: int, delta: float) -> void:
	var twin := _tractors[i]
	var home := parking(i, _tractors.size()).origin
	_lean[i] = move_toward(_lean[i], 0.0, delta * 1.6)
	var far := 0.9 * _out + sin(_jerk * PI) * 0.3
	if part > Part.PULL:
		far = lerpf(0.9, 3.0, smoothstep(0.0, 0.8, _part_time)) if part == Part.POP else 3.0
	var before := twin.position.z
	twin.position = home + Vector3(0, absf(sin(_time * 30.0)) * 0.06 * _jerk, far)
	twin.rotation.y = _lean[i] * 0.2
	twin.rotation.x = -0.10 * _jerk            # the front lifts when it pulls
	roll(twin, twin.position.z - before + _jerk * 6.0 * delta)
	if twin.driver:
		twin.driver.animate(delta, _lean[i], 0.4 * _jerk, 0.0)
	# The rope: tight in a tug, loose between.
	var a := _bus.transform * Vector3(clampf(twin.position.x, -0.9, 0.9), 1.0, 4.1)
	var b := twin.position + Vector3(0, 1.0, -1.9)
	var way := b - a
	var long := way.length()
	var up := way / long
	var side := up.cross(Vector3.RIGHT).normalized()
	_ropes[i].transform = Transform3D(Basis(side.cross(up), up * long, side), (a + b) * 0.5)

func leave() -> void:
	super()
	sweep_confetti()
	for rope in _ropes:
		rope.queue_free()
	_ropes.clear()
	_tractors.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
