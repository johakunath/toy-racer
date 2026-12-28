class_name DucksJob extends RescueJob
## The police's second job: a mother duck and her four ducklings want to cross the busy street to
## their pond. Left puts up the stop paddle on the left, right the one on the right; the cars stop
## there and their drivers wave. Then the ducks waddle over. The last one stops in the middle to
## look at the audience until somebody calls it. In the pond they dance a water ballet.
## Paddles left alone go up by themselves.

enum Part { WAITING, CROSSING, BALLET, DONE }

const LANE := 1.75                       ## metres from the middle of the street
const LINE := 6.2                        ## where the first car stops
const FAR := 44.0                        ## cars come and go this far out
const CAR := 1.75                        ## how much bigger the cars are drawn
const CAR_GAP := 7.4
const CAR_SPEED := 11.0
const BRAKE := 9.0
const POND := Vector3(0, 0, 13.6)
const POND_RADIUS := 5.4
const KERB := -7.0                       ## where the ducks wait
const WADDLE := 2.5                      ## metres a second
const DUCK_GAP := 1.9
const LOOK_AT := 0.3                     ## where the last one stops
const HELP_AFTER := [4.0, 7.0]           ## seconds until a paddle goes up by itself
const RIDES := [["rennwagen", 0, Color("e3241b")], ["oldtimer", 1, Color("ffb21e")], ["buggy", 2, Color("2fb84a")], ["badewanne", 3, Color("8e44d8")]]

class Car:
	var visual: KartVisual
	var side := 0                ## 0 comes from the left, 1 from the right
	var at := 0.0                ## metres past the middle, in the way it drives
	var speed := CAR_SPEED
	var held := false

class Duck:
	var actor: RescueActor
	var legs: Array[Node3D] = []
	var z := KERB
	var state := 0               ## 0 waits, 1 waddles, 2 looks about, 3 jumps in, 4 swims
	var time := 0.0
	var size := 1.0

var part := Part.WAITING

var _time := 0.0
var _part_time := 0.0
var _cars: Array[Car] = []
var _driving := false
var _ducks: Array[Duck] = []
var _paddles: Array[Node3D] = []
var _officers: Array[RescueActor] = []
var _up: Array[float] = [0.0, 0.0]       ## how far each paddle is up
var _stopped: Array[bool] = [false, false]
var _was: Array[bool] = []
var _dawdled := false
var _ballet := 0.0
var _splash := GPUParticles3D.new()
var _fountains: Array[GPUParticles3D] = []
var _quack_wait := 1.5

func build() -> void:
	super()
	var pond := Pond.new()
	pond.radius = POND_RADIUS
	pond.shape_seed = 3
	pond.ducks = 0
	pond.lily_pads = 3
	pond.position = POND
	add_child(pond)
	var water := to_scene(POND)
	get_tree().call_group(&"turf", &"clear", Vector2(water.x, water.z), POND_RADIUS + 1.0)
	for k in 5:
		var duck := Duck.new()
		duck.actor = actor(mission.guest if k == 0 else "duckling", mission.guest_height if k == 0 else 1.75, Vector3(0, 0, KERB - k * DUCK_GAP))
		duck.size = duck.actor.tall
		duck.z = KERB - k * DUCK_GAP
		for id: String in ["leg_l", "leg_r"]:
			duck.legs.append(duck.actor.find_child(id, true, false) as Node3D)
		_ducks.append(duck)
	for side in 2:
		var x := -4.4 if side == 0 else 4.4
		var officer := actor("duplojunge" if side == 0 else mission.caller, 2.9, Vector3(x, 0, 4.9))
		_officers.append(officer)
		var paddle := model("paddle", 1.25, Vector3(x + (1.0 if side == 0 else -1.0), 0.75, 5.6))
		_paddles.append(paddle)
	_pose_paddles(0.0)
	if not Surf.unseen():
		_build_splash(_splash, 40, 0.9, 5.0)
		_splash.one_shot = true
		_splash.explosiveness = 0.9
		for k in 5:
			var jet := GPUParticles3D.new()
			_build_splash(jet, 60, 1.1, 8.5)
			var a := TAU * k / 5.0
			jet.position = POND + Vector3(cos(a), 0.0, sin(a)) * POND_RADIUS * 0.72
			_fountains.append(jet)
	else:
		add_child(_splash)

func _build_splash(p: GPUParticles3D, amount: int, life: float, speed: float) -> void:
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	var how := ParticleProcessMaterial.new()
	how.direction = Vector3.UP
	how.spread = 24.0
	how.initial_velocity_min = speed * 0.6
	how.initial_velocity_max = speed
	how.gravity = Vector3(0, -13.0, 0)
	how.scale_min = 0.5
	how.scale_max = 1.2
	p.process_material = how
	var ball := SphereMesh.new()
	ball.radius = 0.14
	ball.height = 0.28
	ball.radial_segments = 8
	ball.rings = 4
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("dff4ff")
	water.roughness = 0.1
	ball.material = water
	p.draw_pass_1 = ball
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -2, -6), Vector3(12, 14, 12))
	add_child(p)

func alarm() -> void:
	var plush: Array[DriverDef] = []
	for driver in Game.drivers:
		if not driver.is_vehicle:
			plush.append(driver)
	for ride: Array in RIDES:
		var n: int = ride[1]
		var car := Car.new()
		car.visual = KartVisual.new()
		add_child(car.visual)
		car.visual.build(Game.kart_by_id(ride[0]), plush[(n * 3 + 1) % plush.size()] if not plush.is_empty() else null, ride[2])
		car.visual.scale = Vector3.ONE * CAR
		car.side = n % 2
		car.at = -14.0 - 19.0 * n
		_cars.append(car)
	_driving = true

## On the way there the street belongs to the players.
func set_off() -> void:
	_driving = false
	for car in _cars:
		car.visual.visible = false

func picture() -> Array[Vector3]:
	return [Vector3(-3.8, 3.4, 2.6), Vector3(0.7, 1.7, -8.0)]  # away from the house behind them

func parking(index: int, count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, side * 0.75 + PI), Vector3(side * (10.2 if count == 1 else 10.6), 0, 10.0))

func start() -> void:
	super()
	_part_time = 0.0
	_was.resize(explorers.size())
	_was.fill(true)
	for e in explorers:
		e.kart.visual.scale = Vector3.ONE * 1.6
	_driving = true
	for car in _cars:
		car.visual.visible = true
	stage.open(to_scene(Vector3(0, 11.0, 37)), to_scene(Vector3(0, 2.0, 2)), 40.0)
	stage.move(to_scene(Vector3(0, 9.6, 30)), to_scene(Vector3(0, 1.8, 2.0)), 40.0, 1.5)

func tick(delta: float) -> void:
	_part_time += delta
	var pressed := press(_was)
	match part:
		Part.WAITING:
			_tick_paddles(delta)
			if _all_stand():
				part = Part.CROSSING
				_part_time = 0.0
				for k in _ducks.size():
					_ducks[k].state = 1
				say("quack", -1.0, 0.9)
				for officer in _officers:
					officer.wiggle()
		Part.CROSSING:
			_tick_crossing(delta, pressed)
		Part.BALLET:
			_tick_ballet()

# --- Stopping the cars -----------------------------------------------------------------------

func _tick_paddles(delta: float) -> void:
	for side in 2:
		if _stopped[side]:
			_up[side] = move_toward(_up[side], 1.0, delta * 4.0)
			continue
		var held := false
		for s in steer:
			held = held or (s < -0.4 if side == 0 else s > 0.4)
		var help: bool = _part_time > float(HELP_AFTER[side])
		_up[side] = move_toward(_up[side], 1.0 if held or help else 0.0, delta * (3.5 if held or help else 1.2))
		if _up[side] >= 1.0:
			_stopped[side] = true
			say("found", -6.0, 1.0 + 0.2 * _stopped.count(true))
			_officers[side].hop_to(_officers[side].position, 0.7, 0.35, false)

func _pose_paddles(time: float) -> void:
	for side in 2:
		var way := 1.0 if side == 0 else -1.0
		var up := _up[side]
		# Lying aside at rest; up it wags to be seen.
		_paddles[side].rotation = Vector3(0.0, 0.0, way * lerpf(1.35, 0.0, up * up * (3.0 - 2.0 * up)) + sin(time * 5.0 + side) * 0.07 * up)

func _all_stand() -> bool:
	if _stopped.has(false):
		return false
	for car in _cars:
		if car.held and car.speed > 0.2 or not car.held and car.at > -LINE - 1.0 and car.at < 11.0:
			return false
	return true

func _drive_cars(delta: float) -> void:
	for side in 2:
		var line := -LINE
		var row := _cars.filter(func(c: Car) -> bool: return c.side == side)
		row.sort_custom(func(a: Car, b: Car) -> bool: return a.at > b.at)
		for car: Car in row:
			var room := line - car.at
			car.held = _stopped[side] and room > -0.4 and part != Part.DONE and not (part == Part.BALLET and _part_time > 1.5)
			var top := CAR_SPEED
			if car.held:
				top = minf(CAR_SPEED, sqrt(2.0 * BRAKE * maxf(room - 0.1, 0.0)))
				line -= CAR_GAP
			var before := car.speed
			car.speed = move_toward(car.speed, top, delta * (BRAKE * 2.5 if top < car.speed else 7.0))
			if before > 0.3 and car.speed <= 0.3:
				car.speed = 0.0
				say("horn", -12.0, 1.0 + 0.12 * _cars.find(car))
				if car.visual.driver:
					car.visual.driver.hop(1.2)
			car.at += car.speed * delta
			if car.at > FAR:
				# Round again from the other end, behind whoever is last.
				var last := -FAR
				for other: Car in row:
					last = minf(last, other.at - CAR_GAP * 1.6)
				car.at = last
			var way := 1.0 if side == 0 else -1.0
			car.visual.transform = Transform3D(Basis(Vector3.UP, way * PI * 0.5).scaled(Vector3.ONE * CAR), Vector3(car.at * way, 0.05, LANE * way))
			for wheel in car.visual.wheels:
				wheel.rotate_object_local(Vector3.RIGHT, car.speed / (0.3 * CAR) * delta * car.visual.wheel_spin_sign)
			if car.visual.driver:
				car.visual.driver.animate(delta, 0.0, car.speed / CAR_SPEED, 0.0)

# --- The ducks -------------------------------------------------------------------------------

func _tick_crossing(delta: float, pressed: bool) -> void:
	var there_yet := true
	for k in _ducks.size():
		var duck := _ducks[k]
		duck.time += delta
		var last := k == _ducks.size() - 1
		match duck.state:
			1:
				var fast := 1.9 if last and _dawdled else 1.0
				duck.z += WADDLE * fast * delta
				_waddle(duck, fast)
				if last and not _dawdled and duck.z > LOOK_AT:
					duck.state = 2
					duck.time = 0.0
					say("quack", -5.0, 1.7)
				elif duck.z > POND.z - POND_RADIUS - 0.9:
					_jump_in(k)
			2:
				# Look, people! It turns to the audience, first this way, then that.
				var t := duck.time
				duck.actor.rotation.y = sin(t * 1.7) * 0.7
				duck.actor.body.rotation.z = sin(t * 5.0) * 0.12
				duck.actor.position.y = absf(sin(t * 5.0)) * 0.25
				if (pressed and t > 0.7) or t > 3.6:
					_dawdled = true
					duck.state = 1
					explorers[0].kart.honk()
					duck.actor.rotation.y = 0.0
					say("quack", -2.0, 1.9)
		there_yet = there_yet and duck.state == 4
	if there_yet:
		part = Part.BALLET
		_part_time = 0.0
		UiKit.play(self, "fanfare", -5.0)
		for officer in _officers:
			officer.dancing = true
		for e in explorers:
			e.kart.honk()
			if e.kart.visual.driver:
				e.kart.visual.driver.set_cheering(true)
		for car in _cars:
			if car.visual.driver:
				car.visual.driver.set_cheering(true)
		for jet in _fountains:
			jet.emitting = true
		stage.move(to_scene(Vector3(0, 7.2, 27.5)), to_scene(Vector3(0, 1.4, 12.0)), 40.0, 1.5)

## Left foot, right foot: the whole duck leans over each one.
func _waddle(duck: Duck, fast: float) -> void:
	var t := duck.time * 7.5 * fast / sqrt(duck.size / 1.75)
	duck.actor.position = Vector3(sin(duck.z * 0.55) * 0.5, absf(sin(t)) * 0.06 * duck.size, duck.z)
	duck.actor.rotation.y = cos(duck.z * 0.55) * 0.25 + sin(t) * 0.12
	duck.actor.body.rotation.z = sin(t) * 0.17
	for side in duck.legs.size():
		if duck.legs[side]:
			duck.legs[side].rotation.x = sin(t + PI * side) * 0.65

func _seat(k: int, time: float) -> Vector3:
	if k == 0:
		return POND
	var a := TAU * (k - 1) / 4.0 + time * 0.9 + PI * 0.25
	return POND + Vector3(cos(a), 0, sin(a)) * 2.7

func _jump_in(k: int) -> void:
	var duck := _ducks[k]
	duck.state = 3
	for leg in duck.legs:
		if leg:
			leg.rotation.x = 0.5
	var to := _seat(k, 0.0) + Vector3(0, -duck.size * 0.24, 0)
	duck.actor.hop_to(to, 2.2, 0.75).tween_callback(func() -> void:
		duck.state = 4
		duck.actor.body.rotation = Vector3.ZERO
		say("splash", -5.0 if k == 0 else -9.0, 0.9 if k == 0 else 1.4)
		say("quack", -6.0, 1.0 if k == 0 else 1.6)
		_splash.position = to
		_splash.restart())

## All together: round and round, heads under and tails up, a pirouette, and a bow.
func _tick_ballet() -> void:
	var t := _part_time
	for k in _ducks.size():
		var duck := _ducks[k]
		var spin := t if t < 6.0 else 6.0 + (t - 6.0) * 0.2
		var at := _seat(k, spin)
		var dive := 0.0
		if t > 1.8 and t < 4.2:
			dive = clampf(sin((t - 1.8) / 2.4 * PI) * 1.6, 0.0, 1.0)
		var leap := absf(sin((t - 4.6) * 3.6)) * 0.9 if t > 4.6 and t < 7.2 and (k > 0) else 0.0
		duck.actor.position = at + Vector3(0, -duck.size * 0.24 + leap + sin(_time * 2.6 + k) * 0.05, 0)
		var a := TAU * (k - 1) / 4.0 + spin * 0.9 + PI * 0.25
		duck.actor.rotation.y = t * 2.4 if k == 0 and t < 7.2 else (lerp_angle(duck.actor.rotation.y, 0.0, 0.08) if t >= 7.2 else -a)
		duck.actor.body.rotation.x = 1.75 * dive
		duck.actor.body.position.y = -0.1 * duck.size * dive
		for side in duck.legs.size():
			if duck.legs[side]:
				duck.legs[side].rotation.x = sin(_time * 16.0 + side * PI) * 0.6 if dive > 0.3 else 0.5
	if t > 8.6:
		part = Part.DONE
		finished = true

func _process(delta: float) -> void:
	_time += delta
	if _driving:
		_drive_cars(delta)
	_pose_paddles(_time)
	if part != Part.WAITING:
		return
	# They want to go, and hop back each time a car rushes by.
	for k in _ducks.size():
		var duck := _ducks[k]
		var step := maxf(0.0, sin(_time * 0.9 - k * 0.18)) * 1.1
		duck.actor.position = Vector3(0.0, absf(sin(_time * 6.0 + k)) * 0.05, KERB - k * DUCK_GAP + step)
		duck.z = duck.actor.position.z
		duck.actor.body.rotation.z = sin(_time * 6.0 + k) * 0.08
		duck.actor.rotation.y = sin(_time * 1.6 + k * 0.4) * 0.35
	if _driving:
		_quack_wait -= delta
		if _quack_wait <= 0.0:
			_quack_wait = randf_range(1.6, 2.8)
			say("quack", -9.0, [1.0, 1.6, 1.75][randi() % 3])

func _exit_tree() -> void:
	get_tree().call_group(&"turf", &"regrow")

func leave() -> void:
	super()
	_driving = false
	for car in _cars:
		car.visual.queue_free()
	_cars.clear()
	for jet in _fountains:
		jet.emitting = false

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
