class_name HoseJob extends RescueJob
## The fire engine's job: little flames with faces sit on the bakery. Each player turns his hose
## left and right; the height is found by itself. Water tickles a flame until it giggles and pops
## into a laughing cloud of steam. When all are clouds a rainbow comes up. Then the broken wall is
## put back brick by brick, the baker jumps for joy and it rains pretzels.
## Nobody has to press anything: a hose left alone drifts to the next flame, bricks come by themselves.

enum Part { FIRE, RAINBOW, BRICKS, PARTY, DONE }

## Where the flames sit (front of the house, metres) and how big they are.
const FLAMES := [
	[Vector3(-4.7, 1.5, 1.1), 1.35], [Vector3(3.1, 0.6, 1.2), 1.6], [Vector3(-4.2, 9.2, 0.9), 1.15],
	[Vector3(4.3, 9.2, 0.9), 1.15], [Vector3(0.0, 9.1, 0.9), 1.0], [Vector3(6.9, 0.2, 1.8), 1.0],
]
const HOLE := Vector3(3.1, 2.35, 0.5)    ## middle of the broken wall
const REACH := 8.6                       ## how far a hose can be turned to each side
const TURN := 8.5                        ## metres a second across the house
const WET := 2.1                         ## water this close to a flame counts
const FLAME_SECONDS := 1.5               ## of water until a flame is a cloud
const DRY_HELP := 2.5                    ## seconds without a hit: from now on the hose helps, too
const BRICK_SECONDS := 1.1
const BAKER := Vector3(-10.4, 0, 4.2)
const BIG := 1.9                         ## the fire engines are drawn this much bigger on the stage

class Flame:
	var node: Node3D
	var at: Vector3
	var size := 1.0
	var life := 1.0
	var wet := 0.0
	var giggled := -9.0
	func alive() -> bool:
		return life > 0.0
	func heart() -> Vector3:
		return at + Vector3.UP * size * 0.9

class Cloud:
	var node: Node3D
	var from: Vector3
	var to: Vector3
	var time := 0.0
	var size := 1.0

var part := Part.FIRE
var flames: Array[Flame] = []
var bricks_left := 0

var _clouds: Array[Cloud] = []
var _jets: Array[WaterJet] = []
var _aim: Array[Vector3] = []
var _rest: Array[float] = []
var _dry := 0.0
var _front: Node3D
var _bricks: Array[Node3D] = []
var _brick_home: Array[Transform3D] = []
var _next_brick := 0
var _smoke: GPUParticles3D
var _baker: ToyFriend
var _rainbow := MeshInstance3D.new()
var _snacks: Array[Dictionary] = []
var _time := 0.0
var _part_time := 0.0
var _burning := false
var _was_steering: Array[bool] = []

func build() -> void:
	_front = model("front")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(16.0, 18.0, 0.8)
	shape.shape = box
	shape.position = Vector3(0, 9, 0.2)
	body.add_child(shape)
	add_child(body)
	for k in 16:
		var brick := _front.find_child("brick-%02d" % (k + 1), true, false) as Node3D
		if brick:
			_bricks.append(brick)
			_brick_home.append(brick.transform)
	_baker = ToyFriend.new()
	_baker.setup("caller", mission.caller, mission.caller_height, "")
	_baker.position = BAKER
	_baker.rotation.y = 0.35
	add_child(_baker)
	_baker.quiet()
	# He wears a baker's hat: on the top of his head, wherever this toy's head is.
	var hat := model("hat", mission.caller_height * 0.36, Vector3(0, mission.caller_height * 0.92, mission.caller_height * 0.2), _baker.holder())
	hat.rotation = Vector3(-0.06, 0, -0.12)
	_build_smoke()
	_build_rainbow()

func alarm() -> void:
	_burning = true
	for entry: Array in FLAMES:
		var f := Flame.new()
		f.at = entry[0]
		f.size = entry[1]
		f.node = model("flame", f.size, f.at)
		flames.append(f)
		_glow(f.node)
	# The wall is broken: its bricks lie on the pavement.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in _bricks.size():
		var x := rng.randf_range(0.2, 8.6)
		var z := rng.randf_range(3.2, 7.2)
		var turn := Basis.from_euler(Vector3(0, rng.randf_range(-PI, PI), rng.randf_range(-0.2, 0.2)))
		_bricks[k].transform = Transform3D(turn, Vector3(x, 0.02 + (0.9 if k % 5 == 4 else 0.0), z))
	bricks_left = _bricks.size()
	_smoke.emitting = true
	_smoke.restart()

func picture() -> Array[Vector3]:
	return [Vector3(-5.5, 5.6, 23.0), Vector3(-2.0, 6.6, 0.0)]

func parking(index: int, count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, PI - side * 0.95), Vector3(side * (4.6 if count == 1 else 6.6), 0, 13.0))

func start() -> void:
	part = Part.FIRE
	_part_time = 0.0
	for i in explorers.size():
		var spot := parking(i, explorers.size())
		var jet := WaterJet.new()
		var side := signf(spot.origin.x)
		explorers[i].kart.visual.scale = Vector3.ONE * BIG
		jet.position = spot.origin + Vector3(-side * 2.6, 0, -1.6)
		add_child(jet)
		var cannon := (load(MODEL % "cannon") as PackedScene).instantiate() as Node3D
		jet.setup(cannon, explorers[i].color)
		ToyLook.apply(cannon, ToyLook.Kind.KART)
		_jets.append(jet)
		_aim.append(Vector3(side * 2.0, 4.0, 0.9))
		_rest.append(0.0)
		_was_steering.append(false)
		jet.target = _aim[i]
	stage.open(to_scene(Vector3(0, 7.2, 34)), to_scene(Vector3(0, 7.2, 0)), 40.0)
	stage.move(to_scene(Vector3(0, 8.0, 31)), to_scene(Vector3(0, 6.6, 0)), 42.0, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.FIRE:
			_tick_fire(delta)
		Part.RAINBOW:
			if _part_time > 3.6:
				_go(Part.BRICKS)
				stage.move(to_scene(Vector3(4.6, 4.2, 17.5)), to_scene(Vector3(2.6, 3.1, 0)), 42.0, 1.4)
		Part.BRICKS:
			_tick_bricks(delta)
		Part.PARTY:
			if _part_time > 6.0:
				part = Part.DONE
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

# --- The fire --------------------------------------------------------------------------------

func _tick_fire(delta: float) -> void:
	_dry += delta
	for i in _jets.size():
		_jets[i].set_open(_part_time > 0.9)
		var hold := steer[i] if i < steer.size() else 0.0
		_rest[i] = 0.0 if absf(hold) > 0.15 else _rest[i] + delta
		var aim := _aim[i]
		var goal := _nearest(aim.x)
		var pull := 0.0
		if goal:
			pull = clampf((goal.at.x - aim.x) * 2.5, -1.0, 1.0)
		# His hand first; the hose finds its flame alone when he rests, or when nothing got wet for long.
		var help := 0.4 if _rest[i] > 0.5 else 0.0
		if _dry > DRY_HELP:
			help = minf(1.6, 0.4 + (_dry - DRY_HELP) * 0.4)
		aim.x = clampf(aim.x + (hold + pull * help) * TURN * delta, -REACH, REACH)
		var high := goal.heart().y if goal else 5.0
		aim.y = lerpf(aim.y, high, 1.0 - exp(-7.0 * delta))
		aim.z = 1.3
		_aim[i] = aim
		_jets[i].target = aim
		if not _jets[i].open or _part_time < 1.4:
			continue
		for f in flames:
			if f.alive() and Vector2(f.at.x - aim.x, f.heart().y - aim.y).length() < WET:
				f.wet = 0.25
				_dry = 0.0
				f.life -= delta / FLAME_SECONDS
				if _time - f.giggled > 0.8:
					f.giggled = _time
					UiKit.play(self, "giggle", -9.0)
				if not f.alive():
					_puff(f)
	if flames.all(func(f: Flame) -> bool: return not f.alive()):
		_go(Part.RAINBOW)
		_smoke.emitting = false
		for jet in _jets:
			jet.set_open(false)
		var tween := create_tween()
		tween.tween_method(func(s: float) -> void: (_rainbow.material_override as ShaderMaterial).set_shader_parameter("strength", s), 0.0, 0.75, 2.2)
		stage.move(to_scene(Vector3(0, 7.5, 40)), to_scene(Vector3(0, 11.5, 0)), 42.0, 1.8)
		UiKit.play(self, "found", -2.0)

## The flame this hose is for: the nearest one sideways, the lower one first.
func _nearest(x: float) -> Flame:
	var best: Flame = null
	var best_d := INF
	for f in flames:
		if f.alive():
			var d := absf(f.at.x - x) + f.at.y * 0.12
			if d < best_d:
				best_d = d
				best = f
	return best

## A flame is out: pop, and a laughing cloud goes up to its place in the sky.
func _puff(f: Flame) -> void:
	f.node.visible = false
	var c := Cloud.new()
	c.size = 2.0 + f.size * 0.5
	c.node = model("steam", 0.2, f.heart())
	c.from = f.heart()
	var k := _clouds.size()
	var a := lerpf(PI * 0.96, PI * 0.04, (k * 5 % 6 + 0.5) / 6.0) if FLAMES.size() == 6 else lerpf(PI, 0.0, float(k) / FLAMES.size())
	c.to = Vector3(cos(a) * 15.5, 6.0 + sin(a) * 14.5, 0.0)
	_clouds.append(c)
	UiKit.play(self, "steam", -3.0)

# --- The wall --------------------------------------------------------------------------------

func _tick_bricks(delta: float) -> void:
	_next_brick_wait += delta
	var pressed := false
	for i in steer.size():
		var on := absf(steer[i]) > 0.4
		pressed = pressed or (on and not _was_steering[i])
		_was_steering[i] = on
	if _part_time < 1.0:
		return
	if bricks_left > 0 and ((pressed and _next_brick_wait > 0.12) or _next_brick_wait > BRICK_SECONDS):
		_next_brick_wait = 0.0
		_lay_brick(_next_brick)
		_next_brick += 1
		bricks_left -= 1
	if bricks_left == 0 and _next_brick_wait > 0.9:
		_party()

var _next_brick_wait := 0.0

func _lay_brick(k: int) -> void:
	var brick := _bricks[k]
	var from := brick.transform
	var home := _brick_home[k]
	var spin := from.basis.get_rotation_quaternion()
	var fly := func(s: float) -> void:
		var p := from.origin.lerp(home.origin, s) + Vector3(0, sin(s * PI) * 2.6, sin(s * PI) * 1.2)
		brick.transform = Transform3D(Basis(spin.slerp(home.basis.get_rotation_quaternion(), s)), p)
	var tween := create_tween()
	tween.tween_method(fly, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		brick.transform = home
		_plop(k))

## Each brick sounds a little higher than the last: a tune up the wall.
func _plop(k: int) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://assets/sfx/pop.wav")
	player.bus = &"Effects"
	player.volume_db = -3.0
	player.pitch_scale = pow(2.0, [0, 2, 4, 5, 7, 9, 11, 12][k % 8] / 12.0 + float(k / 8) * 0.35) * 0.7
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _party() -> void:
	_go(Part.PARTY)
	stage.move(to_scene(Vector3(-2.0, 7.4, 31.0)), to_scene(Vector3(-0.8, 7.2, 0)), 42.0, 1.3)
	_baker.be_happy()
	UiKit.play(self, "fanfare", -4.0)
	UiKit.play(self, "friend_happy", -3.0)
	for e in explorers:
		e.kart.honk()
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 44:
		var id: String = ["pretzel", "roll", "croissant", "cupcake"][k % 4]
		var node := model(id, rng.randf_range(0.9, 1.25), Vector3(0, 17.0, 0.5))
		node.visible = false
		_snacks.append({"node": node, "wait": k * 0.07, "p": Vector3(rng.randf_range(-1, 1), 17.5, 0.8),
			"v": Vector3(rng.randf_range(-6.5, 6.5), rng.randf_range(5, 10), rng.randf_range(1.5, 7.5)),
			"spin": Vector3(rng.randf_range(-6, 6), rng.randf_range(-6, 6), rng.randf_range(-6, 6)), "bounced": 0})

func _rain(delta: float) -> void:
	for s in _snacks:
		s["wait"] -= delta
		if s["wait"] > 0.0 or s["bounced"] >= 3:
			continue
		var node: Node3D = s["node"]
		if not node.visible:
			node.visible = true
			if randf() < 0.4:
				UiKit.play(self, "pop", -16.0)
		var v: Vector3 = s["v"]
		v.y -= 15.0 * delta
		var p: Vector3 = s["p"] + v * delta
		if p.y < 0.35 and v.y < 0.0:
			p.y = 0.35
			v = Vector3(v.x * 0.5, -v.y * 0.38, v.z * 0.5)
			s["bounced"] += 1
			s["spin"] = (s["spin"] as Vector3) * 0.4
		s["v"] = v
		s["p"] = p
		node.position = p
		node.rotation += (s["spin"] as Vector3) * delta

# --- Life ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	for k in flames.size():
		var f := flames[k]
		if not f.alive():
			continue
		f.wet = maxf(0.0, f.wet - delta)
		var t := _time * 3.0 + k * 1.7
		var wide := 1.0 + 0.06 * sin(t * 2.1)
		var high := 1.0 + 0.1 * sin(t * 1.3 + 0.6)
		var shake := sin(_time * 38.0) * 0.16 if f.wet > 0.0 else 0.0
		var size := f.size * lerpf(0.45, 1.0, f.life)
		f.node.scale = Vector3(size * wide, size * high, size * wide)
		f.node.position = f.at + Vector3(shake, 0, 0)
		f.node.rotation = Vector3(0, 0, sin(t) * 0.1 + shake * 0.6)
	for k in _clouds.size():
		var c := _clouds[k]
		c.time += delta
		var s := clampf(c.time / 2.6, 0.0, 1.0)
		s = s * s * (3.0 - 2.0 * s)
		c.node.position = c.from.lerp(c.to, s) + Vector3(sin(c.time * 1.1 + k) * 0.4, absf(sin(c.time * 5.0 + k)) * 0.35, lerpf(0.0, 1.6, s))
		var grow := c.size * minf(1.0, 0.25 + c.time * 2.2)
		var laugh := 1.0 + 0.07 * sin(c.time * 16.0) * (1.0 if fposmod(c.time + k * 0.4, 1.6) < 0.8 else 0.2)
		c.node.scale = Vector3(grow, grow * laugh, grow)
	_rain(delta)

func leave() -> void:
	for e in explorers:
		e.kart.visual.scale = Vector3.ONE
	for jet in _jets:
		jet.queue_free()
	_jets.clear()
	for c in _clouds:
		c.node.queue_free()
	_clouds.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()

## The little flames shine by themselves (seen from far, warm light on the wall).
func _glow(node: Node3D) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as BaseMaterial3D
			if mat:
				mat = mat.duplicate() as BaseMaterial3D
				mat.emission_enabled = true
				mat.emission = Color(1.0, 0.36, 0.05)
				mat.emission_energy_multiplier = 0.35
				mi.set_surface_override_material(i, mat)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 1.6
	light.omni_range = 5.0
	light.position = Vector3(0, 1.0, 1.2)
	node.add_child(light)

func _build_smoke() -> void:
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3(0.2, 1.0, 0.05)
	way.spread = 8.0
	way.initial_velocity_min = 3.0
	way.initial_velocity_max = 4.2
	way.gravity = Vector3(0.35, 0.1, 0.0)
	way.damping_min = 0.1
	way.damping_max = 0.2
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.angular_velocity_min = -10.0
	way.angular_velocity_max = 10.0
	way.scale_min = 2.0
	way.scale_max = 3.2
	var curve := Curve.new()
	curve.max_value = 4.0
	for p: Vector2 in [Vector2(0.0, 0.5), Vector2(0.3, 1.4), Vector2(1.0, 3.0)]:
		curve.add_point(p)
	var curve_tex := CurveTexture.new()
	curve_tex.curve = curve
	way.scale_curve = curve_tex
	way.anim_offset_max = 1.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.08, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(0.6, 0.6, 0.64, 0.0), Color(0.55, 0.55, 0.6, 0.9), Color(0.72, 0.72, 0.76, 0.6), Color(0.88, 0.88, 0.9, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	way.color_ramp = ramp
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = load("res://assets/fx/puffs.png")
	look.particles_anim_h_frames = 2
	look.particles_anim_v_frames = 2
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = look
	_smoke = GPUParticles3D.new()
	_smoke.name = "Smoke"
	_smoke.process_material = way
	_smoke.draw_pass_1 = quad
	_smoke.amount = 34
	_smoke.lifetime = 9.0
	_smoke.preprocess = 9.0
	_smoke.emitting = false
	_smoke.position = Vector3(2.5, 15.5, -3.0)
	_smoke.visibility_aabb = AABB(Vector3(-30, -10, -30), Vector3(80, 80, 60))
	add_child(_smoke)

func _build_rainbow() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(48, 24)
	quad.center_offset = Vector3(0, 12, 0)
	_rainbow.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/rainbow.gdshader")
	mat.set_shader_parameter("strength", 0.0)
	_rainbow.material_override = mat
	_rainbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rainbow.position = Vector3(0, 0, -7)
	add_child(_rainbow)
