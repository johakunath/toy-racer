class_name MixerJob extends RescueJob
## The building site's second job: the concrete mixer pours the floor of the house. Left and right
## swing the chute; where the grey rope lands the concrete rises, until the mould is full. Of course
## nobody can wait until it is dry: every key press now sends the next guest through the wet
## concrete, plop, and his print stays for ever; the last one is the foreman himself, flat on his
## belly. Left alone the chute finds the low spots and the guests jump by themselves.

enum Part { POUR, WAIT, PRINTS, PARTY, DONE }

const BIG := 2.9
const SWING := 6.5               ## metres a second
const LAND_Z := 0.9              ## where the concrete lands
const FILL_RATE := 1.05          ## of one column a second, under the middle of the stream
const WIDTH := 1.25              ## metres the stream spreads
const REACH := 5.3
const ALONE := 1.35              ## seconds until the next guest goes by himself
const DRUM_SPIN := 2.6
const HINGE := Vector3(0, 2.05, -0.92 * BIG)
const ASIDE := Vector3(9.4, 0, 6.6)      ## there the first mixer waits when the floor is full
## Who leaves a print: [toy, height, where (x, z), kind in concrete.gdshader]
const GUESTS := [["duckling", 1.7, Vector2(-4.4, 2.75), 1], ["frog", 1.7, Vector2(-2.75, 2.75), 4], ["hase", 2.1, Vector2(-1.1, 2.75), 2], ["baby_green", 2.1, Vector2(0.6, 2.75), 3],
	["pig", 2.1, Vector2(2.2, 2.75), 5], ["mole", 2.7, Vector2(4.1, 2.55), 6]]

class Mixer:
	var visual: KartVisual
	var drum: Node3D
	var trough: Node3D
	var hinge := Vector3.ZERO
	var x := 0.0
	var speed := 0.0
	var dry := 0.0
	var open := 0.0              ## the stream, 0 shut .. 1
	var fold := 0.0              ## the chute, 1 folded up
	var from := Vector3.ZERO     ## where it stood while pouring
	var away := 0.0              ## 1 = has driven aside
	var rope: MeshInstance3D

class Guest:
	var actor: RescueActor
	var state := 0               ## 0 waits, 1 flies in, 2 looks at it, 3 off it
	var time := 0.0
	var from := Vector3.ZERO

var part := Part.POUR

var _time := 0.0
var _part_time := 0.0
var _site: BuildingSite
var _mixers: Array[Mixer] = []
var _guests: Array[Guest] = []
var _next := 0
var _idle := 0.0
var _was: Array[bool] = [false, false]
var _glug := 0.0
var _sound: AudioStreamPlayer

func build() -> void:
	super()
	_site = BuildingSite.of(get_parent(), mission.scene_transform())
	for k in GUESTS.size():
		var g := Guest.new()
		if GUESTS[k][0] == "mole":
			g.actor = _site.mole
		else:
			g.actor = actor(GUESTS[k][0], GUESTS[k][1], _bench(k), 0.7)
			g.actor.hide()
		_guests.append(g)

## Where guest k waits: in a queue on the left, in front.
func _bench(k: int) -> Vector3:
	return Vector3(-7.8 - 1.5 * (k % 3), 0, 6.6 - 1.9 * (k / 3) + 0.5 * (k % 3))

func alarm() -> void:
	_site.become(BuildingSite.Stage.PIT)
	for g in _guests:
		g.actor.show()

func picture() -> Array[Vector3]:
	return [Vector3(-11.5, 3.6, 11.5), Vector3(-6.4, 1.5, 1.0)]

func parking(index: int, count: int) -> Transform3D:
	var x := 0.6 if count == 1 else (-2.9 if index == 0 else 3.1)
	return Transform3D(Basis(Vector3.UP, 0.0), Vector3(x, 0, 8.8))    # its back to the pit, its face to us

func start() -> void:
	super()
	_part_time = 0.0
	for g in _guests:
		g.actor.show()
	for i in explorers.size():
		var m := Mixer.new()
		m.visual = double(i, BIG)
		m.visual.transform = parking(i, explorers.size()) * Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3.ZERO)
		m.drum = m.visual.find_child("drum", true, false) as Node3D
		m.from = m.visual.position
		m.hinge = m.from + HINGE
		m.trough = model("chute", 1.0, m.hinge)
		(m.trough.find_child("hinge", true, false) as Node3D).hide()
		m.x = m.hinge.x
		m.rope = MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.34
		cylinder.bottom_radius = 0.3
		cylinder.height = 1.0
		cylinder.radial_segments = 20
		cylinder.rings = 14
		m.rope.mesh = cylinder
		var slurry := ShaderMaterial.new()
		slurry.shader = load("res://assets/shaders/slurry.gdshader")
		slurry.set_shader_parameter("noise_tex", load("res://assets/surfaces/noise.webp"))
		m.rope.material_override = slurry
		m.rope.hide()
		add_child(m.rope)
		_mixers.append(m)
	_sound = AudioStreamPlayer.new()
	var loop := (load("res://assets/sfx/rumble.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_sound.stream = loop
	_sound.bus = &"Effects"
	_sound.volume_db = -16.0
	_sound.pitch_scale = 1.3
	add_child(_sound)
	_sound.play()
	stage.open(to_scene(Vector3(-4, 11.0, 27)), to_scene(Vector3(0, 1.5, 1)), 42.0)
	stage.move(to_scene(Vector3(0, 11.6, 19.5)), to_scene(Vector3(0, 1.1, 2.2)), 44.0, 1.8)

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.POUR:
			_tick_pour(delta)
		Part.WAIT:
			if _part_time > 1.7:
				_go(Part.PRINTS)
		Part.PRINTS:
			_tick_prints(delta)
		Part.PARTY:
			if _part_time > 5.6:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _tick_pour(delta: float) -> void:
	var fill := _site.fill
	var n := fill.size()
	for i in _mixers.size():
		var m := _mixers[i]
		m.dry += delta
		# The lowest place near by; a spot it is already filling is left only when it is full.
		var goal := m.x
		var best := INF
		for k in n:
			var x := _column(k)
			if fill[k] < 0.96:
				var worth := absf(x - m.x) * 0.16 + fill[k]
				if _mixers.size() > 1 and signf(x) != (-1.0 if i == 0 else 1.0):
					worth += 0.8
				if worth < best:
					best = worth
					goal = x
		var want := helped(i, (goal - m.x) * 0.9, maxf(m.dry - 0.8, 0.0), delta)
		m.speed = lerpf(m.speed, clampf(want, -1.0, 1.0) * SWING, 1.0 - exp(-6.0 * delta))
		m.x = clampf(m.x + m.speed * delta, -REACH, REACH)
		m.open = move_toward(m.open, 1.0 if _part_time > 1.6 else 0.0, delta * 2.0)
		if m.open < 1.0:
			continue
		var gave := 0.0
		for k in n:
			var d := (_column(k) - m.x) / WIDTH
			var add := minf(FILL_RATE * exp(-d * d) * delta, maxf(1.0 - fill[k], 0.0))
			fill[k] += add
			gave += add
		if gave > delta * 0.9:
			m.dry = 0.0
	# It flows apart, slowly.
	var before := fill.duplicate()
	for k in n:
		var side := (before[maxi(k - 1, 0)] + before[mini(k + 1, n - 1)]) * 0.5
		fill[k] = lerpf(before[k], side, minf(1.0, delta * 1.6))
	_site.fill = fill
	var low := 1.0
	for f in fill:
		low = minf(low, f)
	if low > 0.955:
		for k in n:
			fill[k] = 1.0
		_site.fill = fill
		_go(Part.WAIT)
		say("found", -2.0)
		_sound.stop()
		stage.move(to_scene(Vector3(-2.2, 9.0, 15.6)), to_scene(Vector3(-1.9, 0.9, 1.6)), 46.0, 1.5)

func _column(k: int) -> float:
	return ((k + 0.5) / BuildingSite.COLUMNS * 2.0 - 1.0) * BuildingSite.HALF.x

## Each press: the next one jumps.
func _tick_prints(delta: float) -> void:
	_idle += delta
	var pressed := press(_was)
	if _next < _guests.size() and _idle > 0.55 and (pressed or _idle > ALONE):
		_idle = 0.0
		var g := _guests[_next]
		g.state = 1
		g.time = 0.0
		g.from = g.actor.position
		_next += 1
		say("boing", -6.0, 1.5 - 0.12 * _next)
	if _next >= _guests.size() and _guests.all(func(g: Guest) -> bool: return g.state == 3 and g.time > 1.0):
		_go(Part.PARTY)
		stage.move(to_scene(Vector3(1.6, 9.6, 20.0)), to_scene(Vector3(1.4, 1.2, 1.4)), 44.0, 1.6)
		UiKit.play(self, "fanfare", -3.0)
		rain_confetti(self)
		for g in _guests:
			g.actor.dancing = true
		_site.cheer(true)
		for m in _mixers:
			if m.visual.driver:
				m.visual.driver.set_cheering(true)
		for e in explorers:
			e.kart.honk()

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	if _mixers.is_empty():
		return
	for i in _mixers.size():
		_draw_mixer(i, _mixers[i], delta)
	_site.update_floor()
	for k in _guests.size():
		_draw_guest(k, _guests[k], delta)
	if part == Part.PARTY:
		_site.dry(1.0 - 0.75 * smoothstep(1.0, 5.0, _part_time))

func _draw_mixer(i: int, m: Mixer, delta: float) -> void:
	if m.drum:
		m.drum.rotate_object_local(Vector3(0, 0.323, -0.946).normalized(), DRUM_SPIN * delta * (1.0 if part == Part.POUR else 0.4))
	if m.visual.driver:
		m.visual.driver.animate(delta, 0.0, 0.0, 0.0)
	if part != Part.POUR:
		m.open = move_toward(m.open, 0.0, delta * 3.0)
	# When it is empty the chute folds up, out of the picture.
	m.fold = move_toward(m.fold, 0.0 if part == Part.POUR or m.open > 0.02 else 1.0, delta * 1.1)
	if m.fold > 0.6 and m.away < 1.0:
		# It makes room for the guests: a bend to the right, the last one goes first.
		m.away = minf(1.0, m.away + delta / 1.7)
		var s := smoothstep(0.0, 1.0, m.away)
		var goal := ASIDE + Vector3(3.8, 0, -0.6) * i
		var before := m.visual.position
		m.visual.position = m.from.lerp(goal, s) + Vector3(0, 0, sin(s * PI) * 1.2)
		m.visual.rotation.y = sin(s * PI) * PI * 0.5 - 0.35 * s
		m.visual.scale = Vector3.ONE * BIG
		roll(m.visual, m.visual.position.distance_to(before))
		m.hinge = m.visual.position + Basis(Vector3.UP, m.visual.rotation.y) * HINGE
	var turned := Basis(Vector3.UP, m.visual.rotation.y)
	var end := Vector3(m.x, 1.75, LAND_Z).lerp(m.hinge + turned * Vector3(0, 1.7, -0.5), smoothstep(0.0, 1.0, m.fold))
	var way := end - m.hinge
	var forward := way.normalized()
	var side := Vector3.UP.cross(forward).normalized()
	m.trough.position = m.hinge
	m.trough.basis = Basis(side, forward.cross(side), forward * way.length())
	var top := end + Vector3(0, 0.15, 0)
	var ground := _site.level(m.x) + 0.12
	m.rope.visible = m.open > 0.02
	var long := maxf(0.05, (top.y - ground) * m.open)
	m.rope.position = Vector3(end.x, top.y - long * 0.5, end.z - 0.12)
	m.rope.scale = Vector3(1.0, long, 1.0)
	_site.pour(i, Vector2(end.x, end.z - 0.12), 0.34 * m.open * (0.85 + 0.15 * sin(_time * 5.0 + i)))
	_glug -= delta
	if m.open >= 1.0 and _glug <= 0.0:
		_glug = randf_range(0.25, 0.5)
		say("plop", -13.0, randf_range(0.5, 0.8))

func _draw_guest(k: int, g: Guest, delta: float) -> void:
	g.time += delta
	var spec: Array = GUESTS[k]
	var spot := Vector3(spec[2].x, BuildingSite.FLOOR_Y, spec[2].y)
	var last := k == _guests.size() - 1
	match g.state:
		0:
			if part >= Part.WAIT:
				g.actor.position.y = absf(sin(_time * 5.0 + k * 1.3)) * 0.35 if not last else 0.0
		1:
			var s := minf(1.0, g.time / 0.75)
			g.actor.position = g.from.lerp(spot - Vector3(0, 0.12, 0), s) + Vector3(0, sin(s * PI) * 3.0, 0)
			g.actor.rotation.y = lerp_angle(g.actor.rotation.y, 0.0, s)
			if last:      # flat on his belly
				g.actor.body.rotation.x = PI * 0.5 * smoothstep(0.3, 1.0, s)
				g.actor.position.z = lerpf(g.from.z, spot.z - 1.3, s)
			if s >= 1.0:
				g.state = 2
				g.time = 0.0
				say("plop", 1.0, 1.1 - 0.09 * k)
				say("giggle", -7.0, 1.5 - 0.12 * k)
				burst(spot, Color("8a8c90"), 18 if not last else 34, 0.2, 5.0 if not last else 8.0, 0.8)
				if last:
					stage.move(to_scene(Vector3(0.6, 7.6, 12.6)), to_scene(Vector3(0.6, 0.7, 1.8)), 46.0, 1.2)
		2:
			_site.set_print(k, smoothstep(0.0, 0.3, g.time))
			if last:
				g.actor.position.y = BuildingSite.FLOOR_Y - 0.55
			if g.time > (0.5 if not last else 1.7):
				g.state = 3
				g.time = 0.0
				g.from = g.actor.position
				if last:
					say("friend_happy", -3.0, 0.8)
		3:
			var s := minf(1.0, g.time / 0.8)
			var home := Vector3(-3.6 + 1.9 * k, 0, 5.3 + 0.35 * (k % 2)) if not last else Vector3(6.7, 0, 5.4)
			g.actor.position = g.from.lerp(home, s) + Vector3(0, sin(s * PI) * 1.8, 0) if s < 1.0 else home
			if last:
				g.actor.body.rotation.x = PI * 0.5 * (1.0 - smoothstep(0.0, 0.6, s))
			if part == Part.PARTY and not g.actor.dancing:
				g.actor.dancing = true

func leave() -> void:
	super()
	sweep_confetti()
	for m in _mixers:
		m.trough.queue_free()
		m.rope.queue_free()
	_mixers.clear()
	_site.cheer(false)
	for g in _guests:
		g.actor.stop_dancing()
		if g.actor != _site.mole:
			g.actor.hide()
	_site.become(BuildingSite.Stage.FLOOR)
	_site.mole.position = Vector3(-8.6, 0, 2.4)
	_site.mole.rotation.y = 0.5

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
