class_name RocketJob extends RescueJob
## The fire engine's third job: the teddy astronaut wants to go to the moon. Every key press pumps a
## gulp of fuel through the hose and one more lamp on the tower lights up. Then the countdown: ten
## fat numbers, each press brings the next one. The rocket takes off, everybody steers his own left
## and right through the smiling stars up to the moon, and it comes home on a parachute.
## Left alone it pumps, counts and flies by itself; a star that was missed just stays where it is.

enum Part { FUEL, BOARD, COUNT, FLY, MOON, DOWN, PARTY, DONE }

const SIZE := 0.85               ## of the rocket model (13 m)
const PAD := 0.5                 ## height of the launch pad
const LAMPS := 8                 ## gulps until the tank is full
const GULP_ALONE := 1.25         ## seconds without a press: then it pumps by itself
const COUNT_SOON := 0.5          ## a number stays at least this long ...
const COUNT_ALONE := 1.35        ## ... and at most
const TOP := 205.0               ## metres up to the moon
const FLIGHT := 24.0             ## seconds
const WIDE := 11.0               ## how far a rocket flies to the side
const STEER := 9.0               ## metres a second
const NEAR := 3.4                ## a star this close comes along
const STARS := 17                ## for each rocket
const MOON := Vector3(0, TOP + 5.0, -15.0)
const HOME := 11.0               ## seconds back down
const SPACE := "res://assets/models/space/%s.glb"
const RAINBOW := [Color("ff4b3e"), Color("ff8a1f"), Color("ffc61a"), Color("a6d83a"), Color("46c35a"), Color("2fb9d8"), Color("2f7bf2"), Color("9a62ee")]
const CREW := ["astronaut", "alien_green"]

class Ship:
	var node: Node3D
	var fire: RocketFire
	var smoke: GPUParticles3D
	var home := Vector3.ZERO
	var at := Vector3.ZERO
	var speed := 0.0
	var chute: Node3D
	var arms: Array[Node3D] = []
	var lamps: Array[MeshInstance3D] = []
	var lit := 0
	var hose: PackedVector3Array
	var gulp: MeshInstance3D
	var gulp_time := -1.0
	var crew: RescueActor
	var stars: Array[Node3D] = []
	var tail: Array[Node3D] = []      ## stars that come along
	var dry := 0.0
	var spin := 0.0
	var hop := 0.0

var part := Part.FUEL
var caught := 0

var _time := 0.0
var _part_time := 0.0
var _idle := 0.0
var _was: Array[bool] = [false, false]
var _ships: Array[Ship] = []
var _number := 11
var _numbers: Array[Node3D] = []
var _pop := 1.0
var _shell: MeshInstance3D
var _dark: ShaderMaterial
var _sky: Node3D
var _moon: Node3D
var _saucer: Node3D
var _friends: Array[RescueActor] = []
var _rumble: AudioStreamPlayer
var _open := false

func build() -> void:
	super()
	# One rocket stands there from the start; the second one comes with a second player.
	_ships.append(_make_ship(0, 0.0, 1.0))
	_friends.append(actor("baer", 2.9, Vector3(7.4, 0, 1.8), -0.5))
	_friends.append(actor("schnecke", 1.9, Vector3(9.6, 0, 3.4), -0.6))

func _make_ship(i: int, x: float, side: float) -> Ship:
	var ship := Ship.new()
	ship.home = Vector3(x, PAD, 0)
	ship.at = ship.home
	model("pad", 1.0, Vector3(x, 0, 0))
	var tower := model("tower", 1.0, Vector3(x - side * 5.1, 0, -0.4))
	tower.rotation.y = 0.0 if side > 0.0 else PI
	for id: String in ["arm-low", "arm-high"]:
		ship.arms.append(tower.find_child(id, true, false) as Node3D)
	var ball := SphereMesh.new()
	ball.radius = 0.36
	ball.height = 0.72
	for k in LAMPS:
		var lamp := MeshInstance3D.new()
		lamp.mesh = ball
		lamp.material_override = _lamp_paint(k, false)
		lamp.position = Vector3(x - side * 5.1, 1.3 + k * 1.16, 0.62)
		add_child(lamp)
		ship.lamps.append(lamp)
	ship.node = (load(SPACE % "rocket") as PackedScene).instantiate() as Node3D
	ship.node.scale = Vector3.ONE * SIZE
	ship.node.position = ship.at
	add_child(ship.node)
	ToyLook.apply(ship.node, ToyLook.Kind.KART)
	ship.crew = actor(mission.caller if i == 0 else CREW[1], mission.caller_height, Vector3(x + side * 4.0, PAD, 3.0), 0.0)
	return ship

func _lamp_paint(k: int, on: bool) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	var color: Color = RAINBOW[k % RAINBOW.size()]
	paint.albedo_color = color if on else color.lerp(Color("5a6172"), 0.75)
	paint.roughness = 0.2
	if on:
		paint.emission_enabled = true
		paint.emission = color
		paint.emission_energy_multiplier = 1.5
	return paint

func picture() -> Array[Vector3]:
	return [Vector3(7.5, 5.4, 19.0), Vector3(1.2, 5.4, 0.0)]

func parking(index: int, count: int) -> Transform3D:
	var side := 1.0 if index == 0 else -1.0
	var x := 5.6 if count == 1 else side * -12.0
	return Transform3D(Basis(Vector3.UP, PI + (0.8 if count == 1 else side * -0.8)), Vector3(x, 0, 10.0))

func start() -> void:
	super()
	_part_time = 0.0
	if explorers.size() > 1:
		_move_ship(_ships[0], -5.6)
		_ships.append(_make_ship(1, 5.6, -1.0))
		_friends[0].position.x = 1.6
		_friends[0].position.z = 4.6
		_friends[1].position = Vector3(-1.4, 0, 5.6)
	for i in _ships.size():
		_add_engine(_ships[i], i)
	_make_sky()
	_make_numbers()
	_rumble = AudioStreamPlayer.new()
	_rumble.stream = LoopSound.of("rumble")
	_rumble.bus = &"Effects"
	add_child(_rumble)
	stage.open(to_scene(Vector3(0, 9.0, 36)), to_scene(Vector3(0, 6.4, 0)), 42.0)
	stage.move(to_scene(Vector3(0, 7.4, 27.0 if explorers.size() == 1 else 32.0)), to_scene(Vector3(0, 5.7, 0)), 42.0, 1.6)

## Shifts the first rocket and what belongs to it aside.
func _move_ship(ship: Ship, x: float) -> void:
	var by := Vector3(x - ship.home.x, 0, 0)
	for child in get_children():
		if child is Node3D and not (child is RescueActor and _friends.has(child)):
			(child as Node3D).position += by
	ship.home += by
	ship.at = ship.home

func _add_engine(ship: Ship, i: int) -> void:
	var e := explorers[i]
	e.kart.visual.scale = Vector3.ONE * 2.0
	ship.fire = RocketFire.new()
	ship.fire.hide()
	ship.node.add_child(ship.fire)
	ship.smoke = RocketFire.smoke()
	ship.smoke.position = ship.home + Vector3(0, 0.4, 0)
	add_child(ship.smoke)
	ship.chute = model("parachute", 1.35, Vector3(0, 12.4, 0), ship.node)
	ship.chute.visible = false
	# The hose lies on the lawn from the engine's back to the rocket.
	var from := parking(i, explorers.size()).origin + Vector3(0, 1.2, 0)
	var to := ship.home + Vector3(signf(from.x - ship.home.x) * 1.0, 0.75, 1.1)
	var curve := Curve3D.new()
	var way := (to - from) * 0.33
	curve.add_point(from, Vector3.ZERO, Vector3(way.x * 0.4, -1.2, -0.6))
	curve.add_point(Vector3(lerpf(from.x, to.x, 0.35), 0.24, 7.4), Vector3(-way.x * 0.6, 0, 0.9), Vector3(way.x * 0.8, 0, -0.9))
	curve.add_point(to, Vector3(signf(from.x - to.x) * 1.2, -0.3, 1.8), Vector3.ZERO)
	ship.hose = curve.tessellate_even_length(5, 0.35)
	var parts := ToyParts.new(0.6)
	for k in ship.hose.size() - 1:
		var along := ship.hose[k + 1] - ship.hose[k]
		var up := along.normalized()
		var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		parts.cylinder((ship.hose[k] + ship.hose[k + 1]) * 0.5, 0.17, 0.17, along.length() * 1.12, Color("ffd02e"), Basis(side, up, side.cross(up)), 10)
	add_child(parts.build())
	ship.gulp = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ship.gulp.mesh = ball
	ship.gulp.visible = false
	add_child(ship.gulp)

# --- The sky ---------------------------------------------------------------------------------

func _make_sky() -> void:
	_sky = Node3D.new()
	add_child(_sky)
	_dark = ShaderMaterial.new()
	_dark.shader = preload("res://assets/shaders/space_shell.gdshader")
	_shell = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 165.0
	ball.height = 330.0
	_shell.mesh = ball
	_dark.render_priority = -100     # before flames and sparks, which would vanish behind it
	_shell.material_override = _dark
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.extra_cull_margin = 400.0
	_shell.visible = false
	_sky.add_child(_shell)
	_moon = _heavenly("moon", 0.62, MOON)
	var saturn := _heavenly("saturn", 0.5, Vector3(26, 158, -34))
	saturn.rotation = Vector3(0.25, -0.3, 0.3)
	for k in 2:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 18.0 + k * 5.2
		torus.outer_radius = 22.6 + k * 4.4
		torus.rings = 72
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("ffd98c") if k == 0 else Color("f39ac0")
		paint.roughness = 0.5
		torus.material = paint
		ring.mesh = torus
		ring.scale.y = 0.16
		saturn.add_child(ring)
	_heavenly("mars", 0.5, Vector3(-27, 122, -34)).rotation.y = 0.35
	_heavenly("earth", 0.8, Vector3(-23, TOP - 13.0, -26)).rotation.y = 0.3
	_saucer = _heavenly("ufo", 0.9, Vector3(-30, 140, -7))
	var pilot := (load(SPACE % "alien_purple") as PackedScene).instantiate() as Node3D
	pilot.scale = Vector3.ONE * 1.15
	pilot.position.y = 1.0
	_saucer.add_child(pilot)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# Clouds to fly through: heaps of soft puffs.
	var fluff := StandardMaterial3D.new()
	fluff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fluff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fluff.albedo_texture = load("res://assets/fx/puffs.png")
	fluff.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fluff.billboard_keep_scale = true
	fluff.uv1_scale = Vector3(0.5, 0.5, 1.0)
	fluff.disable_fog = true
	fluff.proximity_fade_enabled = true
	fluff.proximity_fade_distance = 1.5
	fluff.albedo_color = Color(1.12, 1.18, 1.26, 0.95)     # over 1: the puffs in the picture are grey
	var fluffs: Array[StandardMaterial3D] = []
	for k in 4:
		var one := fluff.duplicate() as StandardMaterial3D
		one.uv1_offset = Vector3(0.5 * (k % 2), 0.5 * (k / 2), 0)
		one.albedo_color = fluff.albedo_color.lerp(Color(1.3, 1.3, 1.3, 0.95), k / 3.0)
		fluffs.append(one)
	for k in 8:
		var mid := Vector3([-13.0, 12.0, -3.0, 16.0, -17.0, 5.0, -9.0, 14.0][k], 27.0 + k * 5.5, [-6.0, -8.0, -5.0, -12.0, -11.0, -7.0, 3.5, 4.0][k])
		for j in 11:
			var puff := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE * rng.randf_range(5.0, 8.0) * (1.25 - absf(j - 5) * 0.12)
			puff.mesh = quad
			puff.material_override = fluffs[rng.randi() % 4]
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			puff.position = mid + Vector3((j - 5) * 1.35, rng.randf_range(-0.5, 0.6) + (5 - absf(j - 5)) * 0.35, rng.randf_range(-0.8, 0.8))
			_sky.add_child(puff)
	for i in _ships.size():
		var lo := -WIDE + 1.0 if _ships.size() == 1 or i == 0 else 1.5
		var hi := WIDE - 1.0 if _ships.size() == 1 or i == 1 else -1.5
		for k in STARS:
			var star := (load(SPACE % "star") as PackedScene).instantiate() as Node3D
			star.scale = Vector3.ONE * 1.25
			star.position = Vector3(rng.randf_range(lo, hi), 34.0 + k * (TOP - 58.0) / (STARS - 1), 0.4)
			_sky.add_child(star)
			ToyLook.apply(star, ToyLook.Kind.KART)
			_ships[i].stars.append(star)

func _heavenly(id: String, size: float, at: Vector3) -> Node3D:
	var node := (load(SPACE % id) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * size
	node.position = at
	_sky.add_child(node)
	ToyLook.apply(node, ToyLook.Kind.KART)
	return node

func _make_numbers() -> void:
	var all := (load(MODEL % "numbers") as PackedScene).instantiate() as Node3D
	add_child(all)
	ToyLook.apply(all, ToyLook.Kind.KART)
	for n in 11:
		var figure := all.find_child("n%d" % n, true, false) as Node3D
		figure.visible = false
		_numbers.append(figure)

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.FUEL:
			if _part_time > 1.4:
				_tick_fuel(delta)
		Part.BOARD:
			if _part_time > 2.3:
				_go(Part.COUNT)
				_idle = COUNT_ALONE
		Part.COUNT:
			_idle += delta
			var pressed := press(_was)
			if (pressed and _idle > COUNT_SOON) or _idle > COUNT_ALONE:
				_count()
		Part.FLY:
			for i in _ships.size():
				_fly(i, delta)
			if _part_time >= FLIGHT:
				_go(Part.MOON)
				_rumble.stop()          # nobody hears an engine on the moon
				say("giggle", 1.0, 0.7)
				UiKit.play(self, "fanfare", -6.0)
				for ship in _ships:
					ship.speed = 0.0
		Part.MOON:
			if press(_was):
				for ship in _ships:
					ship.spin += 1.0
				say("giggle", -4.0, randf_range(0.65, 0.8))
			if _part_time > 6.2:
				_go(Part.DOWN)
				_open = false
		Part.DOWN:
			_come_down()
		Part.PARTY:
			if _part_time > 5.2:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _tick_fuel(delta: float) -> void:
	_idle += delta
	var full := true
	for i in _ships.size():
		var ship := _ships[i]
		var on := i < steer.size() and absf(steer[i]) > 0.4
		var pressed := on and not _was[i]
		_was[i] = on
		if ship.gulp_time >= 0.0:
			ship.gulp_time += delta / 0.55
			if ship.gulp_time >= 1.0:
				ship.gulp_time = -1.0
				_light(ship)
		if ship.lit < LAMPS:
			full = false
			if ship.gulp_time < 0.0 and (pressed or _part_time - 1.4 > (ship.lit + 1) * GULP_ALONE):
				ship.gulp_time = 0.0
				say("plop", -13.0, 1.5 + ship.lit * 0.08)
	if full:
		_go(Part.BOARD)
		say("found", -4.0)
		for ship in _ships:
			var hatch := ship.home + Vector3(0, 6.0, 1.6)
			var jump := ship.crew.hop_to(hatch, 3.4, 1.0, false)
			jump.tween_callback(func() -> void:
				ship.crew.visible = false
				say("pop", -3.0))

func _light(ship: Ship) -> void:
	if ship.lit >= LAMPS:
		return
	ship.lamps[ship.lit].material_override = _lamp_paint(ship.lit, true)
	say("star", -5.0, 0.7 * pow(2.0, [0, 2, 4, 5, 7, 9, 11, 12][ship.lit] / 12.0))
	ship.lit += 1
	ship.hop = 1.0

func _count() -> void:
	_idle = 0.0
	if _number <= 10:
		_numbers[_number].visible = false
	_number -= 1
	if _number < 0:
		_lift_off()
		return
	_numbers[_number].visible = true
	_pop = 0.0
	say("beep_high" if _number == 0 else "beep_low", 0.0, 1.0 + (10 - _number) * 0.05)
	if _number == 3:
		_rumble.play()
		for ship in _ships:
			ship.smoke.emitting = true
			ship.fire.show()
			ship.fire.power = 0.12

func _lift_off() -> void:
	_go(Part.FLY)
	say("turbo", -2.0, 0.7)
	_rumble.play()
	for friend in _friends:
		friend.dancing = true
	for ship in _ships:
		ship.fire.power = 1.0

## How high the rockets are after `t` seconds: slow at first, slow again below the moon.
static func height(t: float) -> float:
	var s := clampf(t / FLIGHT, 0.0, 1.0)
	return TOP * (s * s * (1.7 - 0.7 * s) * 0.55 + smoothstep(0.0, 1.0, s) * 0.45)

func _fly(i: int, delta: float) -> void:
	var ship := _ships[i]
	ship.dry += delta
	var y := height(_part_time)
	var off := 0.0
	for star in ship.stars:
		if star.position.y > ship.at.y + 1.0:
			off = star.position.x - ship.at.x
			break
	var want := helped(i, off * 0.35, maxf(ship.dry - 1.0, 0.0), delta)
	if y < 12.0:
		want = 0.0
	ship.speed = lerpf(ship.speed, clampf(want, -1.0, 1.0) * STEER, 1.0 - exp(-4.0 * delta))
	ship.at.x = clampf(ship.at.x + ship.speed * delta, -WIDE, WIDE)
	ship.at.y = PAD + y
	if absf(ship.at.x) >= WIDE:
		ship.speed = 0.0
	ship.smoke.emitting = _part_time < 2.6
	var heart := ship.at + Vector3(0, 6.0, 0)
	for star: Node3D in ship.stars.duplicate():
		if star.position.distance_to(heart) < NEAR + 1.6 or (absf(star.position.x - ship.at.x) < NEAR and absf(star.position.y - heart.y) < 5.5):
			ship.stars.erase(star)
			ship.tail.append(star)
			ship.dry = 0.0
			caught += 1
			say("star", -3.0, 1.0 + 0.05 * minf(ship.tail.size(), 12.0))
			burst(star.position, Color("ffe37a"), 12, 0.2, 7.0, 0.7, 0.0)

func _come_down() -> void:
	var s := clampf(_part_time / HOME, 0.0, 1.0)
	if s > 0.42 and not _open:
		_open = true
		say("pop", 2.0, 0.7)
		for ship in _ships:
			ship.chute.visible = true
			ship.chute.scale = Vector3.ONE * 0.1
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(ship.chute, "scale", Vector3.ONE * 1.35, 0.7)
	for ship in _ships:
		ship.fire.hide()
		# Falls fast at first, then hangs on the parachute.
		var y := lerpf(TOP, 46.0, smoothstep(0.0, 0.46, s)) if s < 0.46 else lerpf(46.0, 0.0, 1.0 - pow(1.0 - (s - 0.46) / 0.54, 1.5))
		ship.at = Vector3(lerpf(ship.at.x, ship.home.x, smoothstep(0.1, 0.9, s) * 0.2), ship.home.y + y, ship.home.z)
	if s >= 1.0:
		_land()

func _land() -> void:
	_go(Part.PARTY)
	say("boing", -4.0, 0.8)
	UiKit.play(self, "fanfare", -3.0)
	rain_confetti(self)
	for i in _ships.size():
		var ship := _ships[i]
		ship.at = ship.home
		var tween := create_tween()
		tween.tween_property(ship.chute, "scale", Vector3(1.6, 0.05, 1.6), 1.2).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(ship.chute.hide)
		ship.crew.visible = true
		ship.crew.position = ship.home + Vector3(0, 6.0, 1.8)
		var side := 1.0 if i == 0 and _ships.size() == 1 else (1.0 if i == 0 else -1.0)
		ship.crew.hop_to(Vector3(ship.home.x + side * 2.6, PAD if absf(side) < 0.0 else 0.0, 6.2), 2.4, 1.1, false)
		get_tree().create_timer(1.15, false).timeout.connect(func() -> void:
			ship.crew.dancing = true
			say("giggle", -2.0))
		explorers[i].kart.honk()

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	for i in _ships.size():
		_draw_ship(_ships[i], i, delta)
	if _sky == null:
		return
	_draw_number(delta)
	_draw_sky()
	if part in [Part.FLY, Part.MOON, Part.DOWN]:
		_follow()

func _draw_ship(ship: Ship, i: int, delta: float) -> void:
	ship.hop = maxf(0.0, ship.hop - delta * 3.0)
	var shake := Vector3.ZERO
	var tilt := Vector3.ZERO
	var at := ship.at
	match part:
		Part.FUEL, Part.BOARD:
			pass
		Part.COUNT:
			if _number <= 3:
				shake = Vector3(sin(_time * 47.0), 0, cos(_time * 41.0)) * 0.03 * (4 - _number)
		Part.FLY:
			tilt.z = -ship.speed * 0.045
			tilt.y = sin(_time * 0.8 + i) * 0.4
		Part.MOON:
			# Once round the moon, one behind the other.
			var s := smoothstep(0.0, 1.0, clampf((_part_time - 0.2) / 5.4, 0.0, 1.0))
			var a := s * TAU + PI * 0.5
			var r := 15.5 + i * 3.0
			var ring := MOON + Vector3(cos(a) * r * (1.0 if i == 0 else -1.0), sin(a * 2.0) * 1.5 - 2.0, sin(a) * r)
			var join := smoothstep(0.0, 0.16, s) * (1.0 - smoothstep(0.84, 1.0, s))
			at = ship.at.lerp(ring, join)
			tilt.z = -0.5 * join * (1.0 if i == 0 else -1.0) * cos(a + PI * 0.5)
			ship.spin = move_toward(ship.spin, 0.0, delta * 1.6)
			tilt.y = smoothstep(0.0, 1.0, fposmod(ship.spin, 1.0)) * TAU
		Part.DOWN:
			tilt.z = sin(_time * 1.9 + i) * (0.16 if _open else 0.05) * (1.0 - smoothstep(0.85, 1.0, _part_time / HOME))
			at.x += sin(_time * 1.9 + i) * 0.7 * (1.0 - smoothstep(0.8, 1.0, _part_time / HOME))
	var squash := sin(ship.hop * PI) * 0.045
	ship.node.transform = Transform3D(Basis.from_euler(tilt).scaled(Vector3(1.0 + squash, 1.0 - squash, 1.0 + squash) * SIZE), at + shake)
	# The arms swing away before the countdown and come back at the end.
	var away := 0.0
	if part >= Part.COUNT:
		away = 1.0
	if part == Part.BOARD:
		away = smoothstep(1.3, 2.2, _part_time)
	for arm in ship.arms:
		arm.rotation.y = lerpf(arm.rotation.y, away * 1.7, 1.0 - exp(-5.0 * delta))
	if ship.gulp:
		ship.gulp.visible = ship.gulp_time >= 0.0
		if ship.gulp.visible:
			var k := ship.gulp_time * (ship.hose.size() - 1)
			var n := mini(int(k), ship.hose.size() - 2)
			ship.gulp.position = ship.hose[n].lerp(ship.hose[n + 1], k - n)
			if ship.gulp.material_override == null or ship.gulp_time < 0.1:
				ship.gulp.material_override = _lamp_paint(ship.lit, true)
	# Caught stars follow in a wavy row.
	for k in ship.tail.size():
		var star := ship.tail[k]
		var goal := at + Vector3(sin(_time * 3.0 - k * 0.6) * 0.9, -3.4 - k * 1.7, 0.6)
		if part == Part.MOON:
			var a := TAU * k / maxf(1.0, ship.tail.size()) + _time * 0.7
			goal = MOON + Vector3(cos(a) * 14.0, sin(a) * 14.0 , 3.0 + i)
		elif part == Part.DOWN:
			goal = MOON + Vector3(cos(TAU * k / ship.tail.size()) * 14.0, sin(TAU * k / ship.tail.size()) * 14.0, 3.0)
		elif part >= Part.PARTY:
			star.visible = false
		star.position = star.position.lerp(goal, 1.0 - exp(-(5.0 - minf(3.0, k * 0.15)) * delta))
		star.rotation.y = sin(_time * 2.0 + k) * 0.5
	for star in ship.stars:
		star.rotation = Vector3(0, sin(_time * 1.7 + star.position.y) * 0.6, sin(_time * 2.3 + star.position.y) * 0.15)

func _draw_number(delta: float) -> void:
	if part != Part.COUNT or _number > 10:
		return
	_pop = minf(1.0, _pop + delta * 3.2)
	var s := 1.0 - pow(1.0 - _pop, 3.0) + 0.35 * sin(_pop * PI)
	var figure := _numbers[_number]
	figure.transform = Transform3D(Basis(Vector3.UP, sin(_time * 3.0) * 0.12).scaled(Vector3.ONE * maxf(0.01, 2.9 * s)), Vector3(0 if _ships.size() > 1 else 6.4, 3.4 if _ships.size() > 1 else 2.7, 8.0))

func _draw_sky() -> void:
	_shell.visible = part in [Part.FLY, Part.MOON, Part.DOWN]
	if not _shell.visible:
		return
	_shell.global_position = stage.camera.global_position
	_dark.set_shader_parameter("dark", smoothstep(62.0, 118.0, _ships[0].at.y))
	_moon.rotation = Vector3(0, sin(_time * 0.9) * 0.12, sin(_time * 5.0) * (0.05 if part == Part.MOON else 0.0))
	_saucer.position.x = -30.0 + fposmod(_part_time * 6.0, 70.0) if part == Part.FLY else -60.0
	_saucer.position.y = 128.0 + sin(_time * 1.6) * 2.0
	_saucer.rotation = Vector3(0, sin(_time) * 0.4, sin(_time * 2.0) * 0.12)

func _follow() -> void:
	var at := Vector3.ZERO
	for ship in _ships:
		at += ship.at / _ships.size()
	var away := 27.0 if _ships.size() == 1 else 32.0
	var eye := Vector3(at.x * 0.25, at.y + 7.0, away)
	var to := Vector3(at.x * 0.3, at.y + 6.2, 0)
	if part == Part.FLY:
		# The camera stays on the ground for a moment and looks after them.
		var late := smoothstep(0.0, 5.0, _part_time)
		eye = Vector3(0, 7.4, away).lerp(Vector3(eye.x, eye.y - 3.0, away + 5.0), late)
		to = Vector3(0, 5.7, 0).lerp(to + Vector3(0, 3.0, 0), smoothstep(0.0, 1.6, _part_time))
	elif part == Part.MOON:
		var s := smoothstep(0.0, 1.0, minf(_part_time / 1.6, 1.0)) * (1.0 - smoothstep(5.2, 6.2, _part_time))
		eye = Vector3(at.x * 0.3, at.y + 4.0, away + 5.0).lerp(Vector3(0, TOP + 7.0, 34.0), s)
		to = Vector3(at.x * 0.3, at.y + 9.2, 0).lerp(MOON, s)
	elif part == Part.DOWN:
		var s := smoothstep(0.0, 1.0, _part_time / HOME)
		eye = Vector3(eye.x, at.y + lerpf(4.0, 7.0, s), away + 5.0 * (1.0 - s))
		to = Vector3(to.x, at.y + lerpf(9.2, 6.2, s) + 3.0 * sin(s * PI), 0)
	stage.look(to_scene(eye), to_scene(to), 42.0)

func leave() -> void:
	super()
	sweep_confetti()
	_rumble.stop()
	_sky.queue_free()
	_sky = null
	for ship in _ships:
		ship.tail.clear()
		ship.stars.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
