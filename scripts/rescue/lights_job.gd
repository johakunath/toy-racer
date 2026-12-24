class_name LightsJob extends RescueJob
## The police's fourth job: the traffic light has pulled its own plug and blinks like mad, and at
## the crossing everybody stands and honks. The officers climb on their drums and wave the traffic
## through: left lets the next one from the left go, right the next one from the right (with two
## players each has his own side). Everybody honks as he passes the drum, and every horn is the
## next note of "Alle meine Entchen". Then the plug goes back in, and the light conducts the whole
## song: all horns together. Left alone the officers wave by themselves, there is never a crash.

enum Part { JAM, DIRECT, PLUG, SONG, DONE }

const CAR := 1.75                    ## how much bigger the vehicles are drawn
const LANE := 2.15                   ## metres from the middle of the street
const FIRST := 8.4                   ## where the first one of a row waits
const GAP := 7.0
const CROSS := 11.0                  ## metres a second over the crossing
const OUT := 38.0                    ## out of sight
const ALONE := 2.3                   ## seconds without a press: then an officer waves by himself
const HURRY := 0.75                  ## and never faster than this, one after the other
const LIGHT := Vector3(-10.6, 0, -6.6)
const SOCKET := Vector3(-7.2, 0, -6.8)
## The way out to the back: from the right-hand lane round the corner and through the fire station.
const BACK_WAY: Array[Vector2] = [Vector2(8.4, -2.35), Vector2(4.8, -2.5), Vector2(2.2, -3.8), Vector2(1.0, -6.6), Vector2(0.5, -9.5), Vector2(-0.4, -18.0), Vector2(-1.6, -30.0), Vector2(-2.4, -42.0)]
## The middle of the street: it bends a little (x, z in the scene's space).
const STREET: Array[Vector2] = [Vector2(-56.7, 13.6), Vector2(-50.6, 11.7), Vector2(-44.7, 9.8), Vector2(-39.0, 8.1), Vector2(-31.1, 5.9), Vector2(-25.0, 4.3), Vector2(-18.2, 2.8), Vector2(-12.2, 1.7), Vector2(-6.5, 0.9), Vector2(-1.0, 0.3), Vector2(5.3, -0.2), Vector2(12.6, -0.2), Vector2(19.4, 0.1), Vector2(26.7, 0.5), Vector2(40.0, 1.6)]
## Half tones above the lowest note: "Alle meine Entchen", and the length of each note.
const SONG := [0, 2, 4, 5, 7, 7, 9, 9, 9, 9, 7, 9, 9, 9, 9, 7, 5, 5, 5, 5, 4, 4, 7, 7, 7, 7, 0]
const BEATS := [1, 1, 1, 1, 2, 2, 1, 1, 1, 1, 4, 1, 1, 1, 1, 4, 1, 1, 1, 1, 2, 2, 1, 1, 1, 1, 4]
const BEAT := 0.27                   ## seconds
const NOTE := 0.84                   ## the horn's pitch for the lowest note
const LAMPS := ["lamp-red", "lamp-yellow", "lamp-green"]
const GLOW := [Color("ff3324"), Color("ffb612"), Color("35e06a")]
## Who is waiting: [vehicle or toy, driver, paint]; left and right in turns. "" as driver: it walks.
const QUEUE := [["oldtimer", 1, Color("ffb21e")], ["buggy", 5, Color("2fb84a")], ["badewanne", 9, Color("8e44d8")], ["trex", -1, Color.WHITE], ["feuerwehr", 3, Color.WHITE],
	["rennwagen", 7, Color("e3241b")], ["stego", -1, Color.WHITE], ["motorrad", 0, Color("ff7a14")], ["rakete", 4, Color.WHITE], ["muellauto", 2, Color.WHITE], ["schnecke", -1, Color.WHITE]]
const WALKERS := {"trex": 5.0, "stego": 4.0, "schnecke": 2.7}

class Guest:
	var visual: KartVisual       ## a vehicle ...
	var walker: RescueActor      ## ... or somebody on foot
	var side := 0                ## 0 comes from the left, 1 from the right
	var place := 0               ## how many are before it in its row
	var going := false
	var back := false            ## turns off to the back street
	var run := 0.0               ## metres since it started
	var speed := 0.0
	var honked := false
	var note := 0
	var hop := 0.0
	var x := 0.0                 ## where it stands or drives now
	var party := Vector3.ZERO    ## its place for the concert

var part := Part.JAM

var _time := 0.0
var _part_time := 0.0
var _guests: Array[Guest] = []
var _rows: Array = [[], []]
var _gone := 0
var _idle := 0.0
var _since := 9.0
var _next_side := 0
var _was_left: Array[bool] = [false, false]
var _was_right: Array[bool] = [false, false]
var _light: Node3D
var _lamps: Array[MeshInstance3D] = []
var _paints: Array[StandardMaterial3D] = []
var _bulbs: Array[OmniLight3D] = []
var _eyes: Array[Node3D] = []
var _bounce := 0.0
var _lean := 0.0
var _plug: Node3D
var _cable: MeshInstance3D
var _plug_from := Vector3.ZERO
var _in := 0.0
var _smoke: CPUParticles3D
var _officers: Array[RescueActor] = []
var _drums: Array[Node3D] = []
var _paddles: Array[Node3D] = []
var _wave: Array[float] = [0.0, 0.0]        ## -1 waves to the left, 1 to the right
var _worker: RescueActor
var _song := -1
var _song_wait := 0.0
var _ground := {}

func build() -> void:
	super()
	_light = model("lights", 1.35, LIGHT)
	_light.rotation.y = 0.32
	for k in 3:
		var lamp := _light.find_child(LAMPS[k], true, false) as MeshInstance3D
		var paint := StandardMaterial3D.new()
		paint.roughness = 0.2
		paint.emission_enabled = true
		lamp.material_override = paint
		_lamps.append(lamp)
		_paints.append(paint)
	var post := model("plug", 1.15, SOCKET + Vector3(0, 0.85, 0))
	post.rotation.y = 0.25
	_plug = post.find_child("plug", true, false) as Node3D
	_plug_from = Vector3(-1.5, -0.42, 0.9)
	_plug.position = _plug_from
	_plug.rotation = Vector3(0.25, 0.8, 0.5)
	var foot := MeshInstance3D.new()
	var stem := CylinderMesh.new()
	stem.top_radius = 0.14
	stem.bottom_radius = 0.2
	stem.height = 0.9
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("3d4252")
	stem.material = grey
	foot.mesh = stem
	foot.position = SOCKET + Vector3(0.18, 0.4, 0.7)
	add_child(foot)
	_cable = MeshInstance3D.new()
	_cable.material_override = grey
	add_child(_cable)
	_draw_cable()
	_worker = actor(mission.guest, mission.guest_height, SOCKET + Vector3(2.3, 0, 1.2), 0.2)
	_glow([0.0, 0.0, 0.0])

func alarm() -> void:
	# The jam can be seen (and heard) from afar.
	_make_guests()
	if DisplayServer.get_name() != "headless":
		_smoke = CPUParticles3D.new()
		_smoke.amount = 14
		_smoke.lifetime = 1.8
		_smoke.direction = Vector3.UP
		_smoke.spread = 16.0
		_smoke.gravity = Vector3(0, 1.0, 0)
		_smoke.initial_velocity_min = 1.0
		_smoke.initial_velocity_max = 2.0
		_smoke.scale_amount_min = 0.5
		_smoke.scale_amount_max = 1.4
		var puff := SphereMesh.new()
		puff.radius = 0.24
		puff.height = 0.48
		puff.radial_segments = 14
		puff.rings = 7
		var soft := StandardMaterial3D.new()
		soft.albedo_color = Color(0.82, 0.84, 0.9, 0.75)
		soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		soft.roughness = 1.0
		puff.material = soft
		_smoke.mesh = puff
		_smoke.position = LIGHT + Vector3(0, 7.5, 0)
		add_child(_smoke)

func _make_guests() -> void:
	var plush: Array[DriverDef] = []
	for driver in Game.drivers:
		if not driver.is_vehicle:
			plush.append(driver)
	for k in QUEUE.size():
		var spec: Array = QUEUE[k]
		var g := Guest.new()
		g.side = k % 2
		g.place = _rows[g.side].size()
		if WALKERS.has(spec[0]):
			g.walker = actor(spec[0], WALKERS[spec[0]], Vector3.ZERO)
		else:
			g.visual = KartVisual.new()
			add_child(g.visual)
			g.visual.build(Game.kart_by_id(spec[0]), plush[int(spec[1]) % plush.size()] if not plush.is_empty() else null, spec[2])
			g.visual.scale = Vector3.ONE * CAR
		g.back = g.side == 1 and k % 4 == 1
		_rows[g.side].append(g)
		_guests.append(g)
		_stand(g, 0.0)

func picture() -> Array[Vector3]:
	return [Vector3(-4.2, 5.2, 8.2), Vector3(-8.8, 4.3, -6.8)]

func parking(index: int, _count: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI + 0.7), Vector3(8.6 + index * 4.6, 0, 7.4 - index * 1.6))

## On the way there the crossing belongs to the players: the jam is painted small, off the street.
func set_off() -> void:
	for g in _guests:
		_node(g).hide()

func start() -> void:
	super()
	_part_time = 0.0
	for g in _guests:
		_node(g).show()
	for e in explorers:
		e.kart.visual.scale = Vector3.ONE * 1.7
	for i in explorers.size():
		var x := 0.0 if explorers.size() == 1 else (-2.0 if i == 0 else 2.0)
		var drum := model("podium", 0.72, Vector3(x, 0, 0.0))
		drum.scale.y = 0.95
		_drums.append(drum)
		var who := "duplojunge" if i == 0 else mission.caller
		var officer := actor(who, 2.9, Vector3(5.0 + i * 4.6, 0, 6.6))
		officer.hop_to(Vector3(x, 1.5, 0), 2.6, 0.9, false)
		_officers.append(officer)
		var paddle := model("paddle", 1.05, Vector3(0.95, 1.35, 0.35), officer)
		_paddles.append(paddle)
	stage.open(to_scene(Vector3(2, 12.5, 34)), to_scene(Vector3(0, 2.6, 0)), 42.0)
	stage.move(to_scene(Vector3(0.2, 7.4, 21.5)), to_scene(Vector3(-0.6, 3.3, -1.0)), 42.0, 1.8)

func _node(g: Guest) -> Node3D:
	return g.visual if g.visual else g.walker

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	if _ground.is_empty():
		_survey()
	_part_time += delta
	match part:
		Part.JAM:
			if fmod(_part_time, 0.42) < delta and _part_time > 0.2:
				var g := _guests[randi() % _guests.size()]
				g.hop = 1.0
				say("horn", -13.0, randf_range(0.8, 1.3))
			if _part_time > 2.7:
				_go(Part.DIRECT)
				say("whistle", -2.0)
		Part.DIRECT:
			_direct(delta)
			if _gone >= _guests.size() and _guests.all(func(g: Guest) -> bool: return g.run > 24.0):
				_go(Part.PLUG)
				_worker.hop_to(SOCKET + Vector3(-0.6, 0, 2.6), 1.6, 0.7)
				say("boing", -6.0, 1.2)
		Part.PLUG:
			if _part_time > 1.0:
				var before := _in
				_in = minf(1.0, _in + delta / 0.8)
				if before < 1.0 and _in >= 1.0:
					_plugged()
			if _part_time > 3.6:
				_go(Part.SONG)
				_song = -1
				_song_wait = 0.6
		Part.SONG:
			_sing(delta)
		Part.DONE:
			pass

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

## Left and right wave the next one through.
func _direct(delta: float) -> void:
	_idle += delta
	_since += delta
	var want := -1
	for i in steer.size():
		var left := steer[i] < -0.4
		var right := steer[i] > 0.4
		var pressed := (left and not _was_left[i]) or (right and not _was_right[i])
		if pressed:
			# One player: the key says which side. Two: each has his own.
			want = i if steer.size() > 1 else (0 if left else 1)
		_was_left[i] = left
		_was_right[i] = right
	if want >= 0 and _rows[want].is_empty():
		want = 1 - want
	if want < 0 and _idle > ALONE:
		want = _next_side if not _rows[_next_side].is_empty() else 1 - _next_side
	if want < 0 or _since < HURRY or _rows[want].is_empty():
		return
	_idle = 0.0
	_since = 0.0
	_next_side = 1 - want
	var g: Guest = _rows[want].pop_front()
	for other: Guest in _rows[want]:
		other.place -= 1
	g.going = true
	g.note = _gone
	_gone += 1
	var officer := want if _officers.size() > 1 else 0
	_wave[officer] = -1.0 if want == 0 else 1.0
	say("whistle", -9.0, 1.15)

func _honk(g: Guest, note: int, db := -3.0) -> void:
	g.hop = 1.0
	say("horn", db, NOTE * pow(2.0, SONG[note % SONG.size()] / 12.0))

func _plugged() -> void:
	say("click", 2.0, 0.7)
	say("found", -2.0)
	_bounce = 1.0
	if _smoke:
		_smoke.emitting = false
	_worker.wiggle()
	burst(SOCKET + Vector3(0.2, 1.2, 0.5), Color("ffe37a"), 16, 0.12, 6.0, 0.6, 0.0)
	# Everybody comes back for the concert.
	for k in _guests.size():
		var g := _guests[k]
		var seats := (_guests.size() + 1) / 2
		if k < seats:
			g.party = Vector3(lerpf(-11.5, 11.5, k / float(seats - 1)), 0, -2.4)
		else:
			g.party = Vector3(lerpf(-9.4, 9.4, (k - seats) / float(maxi(1, _guests.size() - seats - 1))), 0, 3.4)
	for i in _drums.size():
		_drums[i].hide()
		_officers[i].hop_to(Vector3(12.2 + i * 2.3, 0, 5.6 - i * 1.8), 2.0, 0.8, false)
	stage.move(to_scene(Vector3(-0.4, 8.6, 24.0)), to_scene(Vector3(-0.8, 3.4, -2.0)), 42.0, 2.0)

## The song: one horn after the other, the lamp jumps, everybody hops on his own note.
func _sing(delta: float) -> void:
	_song_wait -= delta
	if _song_wait > 0.0:
		return
	_song += 1
	if _song >= SONG.size():
		if _song == SONG.size():
			UiKit.play(self, "fanfare", -4.0)
			rain_confetti(self)
			for officer in _officers:
				officer.dancing = true
			_worker.dancing = true
		_song_wait = 1.0
		for g in _guests:
			g.hop = 1.0
		if _song > SONG.size() + 3:
			_go(Part.DONE)
			finished = true
		return
	var g := _guests[_song % _guests.size()]
	_honk(g, _song, -1.0)
	if SONG[_song] == 0 or BEATS[_song] > 1:
		var other := _guests[(_song * 5 + 3) % _guests.size()]
		other.hop = 1.0
	_bounce = 1.0
	_song_wait = BEATS[_song] * BEAT

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_draw_light(delta)
	if _guests.is_empty():
		return
	for g in _guests:
		g.hop = maxf(0.0, g.hop - delta * 3.2)
		if part >= Part.PLUG and _in >= 1.0:
			_gather(g, delta)
		elif g.going:
			_drive(g, delta)
		else:
			_stand(g, delta)
	for i in _officers.size():
		_wave[i] = move_toward(_wave[i], 0.0, delta * 0.9)
		if _officers[i].dancing:
			continue
		if part == Part.DIRECT:
			_officers[i].rotation.y = lerp_angle(_officers[i].rotation.y, _wave[i] * 0.85, 1.0 - exp(-9.0 * delta))
		_paddles[i].rotation = Vector3(0, 0, sin(_time * 14.0) * 0.55 * absf(_wave[i]) - 0.15)

func _draw_light(delta: float) -> void:
	_bounce = maxf(0.0, _bounce - delta * 3.0)
	if part < Part.PLUG or _in < 1.0:
		# Out of its mind: every lamp as it likes, and it shakes.
		var mad: Array[float] = [0.0, 0.0, 0.0]
		for k in 3:
			mad[k] = 1.0 if sin(_time * (13.0 + k * 4.7) + k * 2.0) > 0.25 else 0.0
		_glow(mad)
		_light.rotation = Vector3(sin(_time * 23.0) * 0.02, 0.32 + sin(_time * 5.0) * 0.12, sin(_time * 31.0) * 0.035)
	elif part == Part.PLUG:
		_glow([0.0, 0.0, 1.0])
	else:
		var on: Array[float] = [0.0, 0.0, 0.0]
		var tone: int = SONG[clampi(_song, 0, SONG.size() - 1)]
		on[2 if tone < 5 else (1 if tone < 8 else 0)] = 1.0
		if _song >= SONG.size():
			on = [1.0, 1.0, 1.0]
		_glow(on)
	if part >= Part.PLUG and _in >= 1.0:
		var s := sin(_bounce * PI) * 0.09
		_light.scale = Vector3(1.0 - s * 0.6, 1.0 + s, 1.0 - s * 0.6) * 1.35
		_light.rotation = Vector3(0, 0.32, sin(_time * 5.8) * (0.09 if part == Part.SONG else 0.02))
	if part >= Part.PLUG:
		var s := _in * _in * (3.0 - 2.0 * _in)
		_plug.position = _plug_from.lerp(Vector3(0, 0, 0.0), s) + Vector3(0, sin(s * PI) * 0.7, 0)
		_plug.rotation = Vector3(0.25, 0.8, 0.5) * (1.0 - s)
		if _in < 1.0 and _in > 0.0:
			_draw_cable()

func _glow(on: Array) -> void:
	for k in 3:
		_paints[k].albedo_color = (GLOW[k] as Color).darkened(0.0 if on[k] > 0.5 else 0.6)
		_paints[k].emission = GLOW[k]
		_paints[k].emission_energy_multiplier = 2.2 * float(on[k])

## The cable from the light's foot to the plug, lying on the lawn.
func _draw_cable() -> void:
	var from := LIGHT + Vector3(0.6, 0.12, 0.5)
	var to := to_local(_plug.global_transform * Vector3(0, 0, -0.5)) if is_inside_tree() else SOCKET
	var curve := Curve3D.new()
	curve.add_point(from, Vector3.ZERO, Vector3(0.9, 0, 1.6))
	curve.add_point(to, Vector3(-1.0, -0.3, 0.5), Vector3.ZERO)
	var parts := ToyParts.new(0.6)
	var line := curve.tessellate_even_length(4, 0.3)
	for k in line.size() - 1:
		var along := line[k + 1] - line[k]
		if along.length() < 0.01:
			continue
		var up := along.normalized()
		var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		parts.cylinder((line[k] + line[k + 1]) * 0.5, 0.085, 0.085, along.length() + 0.08, Color("3d4252"), Basis(side, up, side.cross(up)), 8)
	var made := parts.build()
	_cable.mesh = made.mesh
	made.free()

## The lane of those who come from that side, at x; and the way they look there.
func _lane(side: int, x: float) -> Vector2:
	return Vector2(x, _middle(x) + (LANE if side == 0 else -LANE))

func _along(side: int, x: float) -> float:
	var slope := (_middle(x + 1.0) - _middle(x - 1.0)) * 0.5
	return atan2(1.0, slope) if side == 0 else atan2(-1.0, -slope)

func _middle(x: float) -> float:
	for k in range(1, STREET.size()):
		if x < STREET[k].x or k == STREET.size() - 1:
			return lerpf(STREET[k - 1].y, STREET[k].y, (x - STREET[k - 1].x) / (STREET[k].x - STREET[k - 1].x))
	return 0.0

func _way_x(g: Guest) -> float:
	return -1.0 if g.side == 0 else 1.0

## Waiting in its row; the row closes up.
func _stand(g: Guest, delta: float) -> void:
	var goal := _way_x(g) * (FIRST + g.place * GAP)
	if delta <= 0.0:
		g.x = goal
	var step := move_toward(g.x, goal, delta * 5.0)
	var moved := absf(step - g.x)
	g.x = step
	_put(g, _lane(g.side, g.x), _along(g.side, g.x), moved)

func _drive(g: Guest, delta: float) -> void:
	var slow := 0.72 if g.walker else 1.0
	g.speed = move_toward(g.speed, CROSS * slow, delta * 11.0)
	g.run += g.speed * delta
	if not g.honked and g.run > FIRST - 1.2:
		g.honked = true
		_honk(g, g.note)
	var x := -_way_x(g) * (g.run - FIRST)
	var at := _lane(g.side, x)
	var yaw := _along(g.side, x)
	if g.side == 1:
		if g.back:
			var left := g.run
			for k in BACK_WAY.size() - 1:
				var long := BACK_WAY[k].distance_to(BACK_WAY[k + 1])
				if left <= long or k == BACK_WAY.size() - 2:
					var d := (BACK_WAY[k + 1] - BACK_WAY[k]).normalized()
					at = BACK_WAY[k] + d * left
					yaw = lerp_angle(_node(g).rotation.y, atan2(d.x, d.y), 1.0 - exp(-7.0 * delta))
					break
				left -= long
	_node(g).visible = g.run < OUT
	_put(g, at, yaw, g.speed * delta)

## Back for the concert: from both ends of the street to its place, then it looks at us.
func _gather(g: Guest, delta: float) -> void:
	if not g.going:
		g.going = true
	if g.honked:
		g.honked = false
		g.x = signf(g.party.x + 0.01) * 26.0
		g.speed = 0.0
		_node(g).show()
	var s := smoothstep(0.0, 1.0, clampf((_part_time - 1.8) / 1.9, 0.0, 1.0)) if part == Part.PLUG else 1.0
	var x := lerpf(signf(g.party.x + 0.01) * 30.0, g.party.x, s)
	var yaw := lerp_angle(-signf(g.party.x + 0.01) * PI * 0.5, -g.party.x * 0.03, smoothstep(0.75, 1.0, s))
	_put(g, Vector2(x, g.party.z), yaw, absf(x - g.x))
	g.x = x

func _put(g: Guest, at: Vector2, yaw: float, moved: float) -> void:
	var node := _node(g)
	var high := _height(at)
	var hop := sin(g.hop * PI) * 0.9
	node.position = Vector3(at.x, high + hop, at.y)
	node.rotation = Vector3(0, yaw, 0)
	if at.x < -13.0:
		node.rotation.x = -atan2(_height(at + Vector2(0.8, 0)) - _height(at - Vector2(0.8, 0)), 1.6) * signf(sin(yaw))
	if g.visual:
		if moved > 0.0:
			roll(g.visual, moved)
		var s := sin(g.hop * PI) * 0.12
		g.visual.scale = Vector3(1.0 - s * 0.5, 1.0 + s, 1.0 - s * 0.5) * CAR
		if g.hop > 0.9 and g.visual.driver:
			g.visual.driver.hop(1.0)
	elif moved > 0.001:
		g.walker.body.rotation.z = sin(_time * 11.0) * 0.07
		g.walker.body.position.y = absf(sin(_time * 11.0)) * 0.16
	else:
		g.walker.body.rotation.z = 0.0
		g.walker.body.position.y = 0.0

## The street's height there: the bridge on the left is humped.
func _height(at: Vector2) -> float:
	var x := floori(at.x)
	return lerpf(_ground.get(x, 0.0), _ground.get(x + 1, 0.0), at.x - x) if absf(at.y - _middle(at.x)) < 3.2 else 0.0

func _survey() -> void:
	for x in range(-58, 40):
		var top := global_transform * Vector3(x, 6.0, _middle(x))
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 8.0, 1))
		_ground[x] = maxf(0.0, hit["position"].y) if hit and hit["position"].y < 3.2 else 0.0

func leave() -> void:
	super()
	sweep_confetti()
	for g in _guests:
		_node(g).queue_free()
	_guests.clear()
	for drum in _drums:
		drum.queue_free()
	for officer in _officers:
		officer.queue_free()
	_drums.clear()
	_officers.clear()
	_paddles.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
