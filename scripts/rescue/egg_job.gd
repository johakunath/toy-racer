class_name EggJob extends RescueJob
## The ambulance's job: a stegosaurus' egg has rolled away and has to go home, on a cushion on the
## roof, over five speed bumps. It leans and wobbles; left and right hold it up. When it falls it
## flies high into the air, and the babies running behind with a jump sheet catch it and throw it
## back: that is the best part, and at the biggest bump it always happens. Left alone it stays up
## (nearly) by itself. In the nest it hatches, and the baby would like to ride on the roof again.

enum Part { WAIT, RIDE, NEST, HATCH, PARTY, DONE }
enum Egg { SITS, UP, BACK, HOME }

const BIG := 2.9
const EGG := 1.05                ## of the egg model
const ROOF := Vector3(0, 0.90, -0.24)            ## the cushion on the ambulance, in its own metres
const PACE := 2.5                ## metres a second
const END := 41.5                ## metres along the street, where the nest is
const NEST := Vector3(41.5, 0, -14.0)
const BUMPS := [1.0, 9.5, 18.0, 26.5, 34.5]
const LAUNCH := 2                ## at this bump it flies whatever he does
const FALL := 0.8                ## radians: then it is off
const BEHIND := 5.2              ## metres the babies run behind
const LANE := 0.9
const APART := 10.0              ## metres between two ambulances
## The middle of the street in the scene's space.
const STREET: Array[Vector2] = [Vector2(-38, 5.8), Vector2(-22.0, 3.4), Vector2(-15.3, 2.4), Vector2(-9.1, 1.5), Vector2(-2.1, 0.4), Vector2(5.3, -0.7), Vector2(12.4, -1.8), Vector2(18.8, -2.8), Vector2(24.0, -3.6), Vector2(29.1, -4.5), Vector2(33.3, -5.3), Vector2(36.9, -6.0), Vector2(42.1, -7.2), Vector2(50, -9.2)]
const TEAMS := [["baby_blue", "baby_pink"], ["duckling", "frog"]]
const TINTS := [Color("fff3d6"), Color("cfe9ff")]

class Van:
	var visual: KartVisual
	var s := 0.0                 ## metres along the street
	var speed := 0.0
	var hop := 0.0               ## the jolt of a bump, 1 .. 0
	var front := 0.0
	var egg: Node3D
	var top: Node3D
	var state := Egg.SITS
	var time := 0.0
	var lean := 0.0
	var lean_speed := 0.0
	var from := Vector3.ZERO
	var spin := 0.0
	var sheet: Node3D
	var team: Array[RescueActor] = []
	var sheet_x := 0.0
	var sheet_dip := 0.0
	var next_bump := 0
	var baby: RescueActor
	var resting := 0.0
	var side := 1.0

var part := Part.WAIT

var _time := 0.0
var _part_time := 0.0
var _vans: Array[Van] = []
var _mother: RescueActor
var _bumps: Array[Node3D] = []
var _nest: Node3D
var _lone: Node3D                ## the egg where it lies when the phone rings
var _friend: RescueActor
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _cracks := 0

func build() -> void:
	super()
	_mother = actor(mission.caller, mission.caller_height, NEST + Vector3(-1.6, 0, -4.2), 0.25)
	_nest = model("nest", 1.15, NEST)
	for x: float in BUMPS:
		var bump := model("bump", 1.0, _street(x))
		bump.rotation.y = _turn(x)
		bump.hide()
		_bumps.append(bump)
	_lone = model("egg", EGG, Vector3(2.6, 0.05, 5.4))
	_lone.rotation = Vector3(0.1, 0.4, 0.16)
	_friend = actor(mission.guest, mission.guest_height, Vector3(4.8, 0, 4.2), -0.5)

## Where the street is at x, and which way it goes there.
func _street(x: float, aside := 0.0) -> Vector3:
	for k in range(1, STREET.size()):
		if x <= STREET[k].x or k == STREET.size() - 1:
			var a := STREET[k - 1]
			var b := STREET[k]
			var u := clampf((x - a.x) / (b.x - a.x), 0.0, 1.0)
			return Vector3(x, 0.0, lerpf(a.y, b.y, smoothstep(0.0, 1.0, u) * 0.3 + u * 0.7) + aside)
	return Vector3(x, 0, aside)

func _turn(x: float) -> float:
	var way := _street(x + 0.8) - _street(x - 0.8)
	return PI * 0.5 - atan2(way.z, way.x) - PI * 0.5

func picture() -> Array[Vector3]:
	return [Vector3(1.4, 2.3, 10.2), Vector3(3.7, 1.15, 4.6)]

func parking(index: int, count: int) -> Transform3D:
	var x := (-6.5 if count == 1 else 3.5) - index * APART
	return Transform3D(Basis(Vector3.UP, PI * 0.5 + _turn(x)), _street(x, LANE))

func siren(_leg: int) -> bool:
	return true

func start() -> void:
	super()
	_part_time = 0.0
	_lone.hide()
	for bump in _bumps:
		bump.show()
	for i in explorers.size():
		var v := Van.new()
		v.visual = double(i, BIG)
		v.s = parking(i, explorers.size()).origin.x
		model("cushion", 0.98 / BIG, ROOF - Vector3(0, 0.02, 0), v.visual)
		v.egg = Node3D.new()
		add_child(v.egg)
		var shell := model("egg", EGG, Vector3.ZERO, v.egg)
		if i == 1:
			tint(shell, TINTS[1])
		v.top = shell.find_child("egg-top", true, false) as Node3D
		v.from = Vector3(2.6 - i * 2.0, 0.05, 5.4)
		v.egg.position = v.from
		v.state = Egg.BACK
		v.time = -1.6 - 0.5 * i        # it is put on the cushion first
		v.sheet = model("jumpsheet", 0.62, Vector3.ZERO)
		for k in 2:
			v.team.append(actor(TEAMS[i][k], 2.0 if i == 0 else 1.7, Vector3.ZERO))
		v.sheet_x = v.s - BEHIND
		while v.next_bump < BUMPS.size() and v.s > float(BUMPS[v.next_bump]) - 1.2:
			v.next_bump += 1
		_vans.append(v)
		_place(v, 0.0)
	_eye = Vector3(_middle() + 1.0, 6.4, 17.0)
	_look = Vector3(_middle() + 1.2, 2.7, 0.0)
	stage.open(to_scene(Vector3(6, 9.0, 27)), to_scene(Vector3(0, 2.2, 0)), 42.0)

func _middle() -> float:
	var sum := 0.0
	for v in _vans:
		sum += v.s
	return sum / maxi(1, _vans.size())

## The middle of the cushion, for an egg standing on it.
func _seat(v: Van) -> Vector3:
	return v.visual.transform * (ROOF + Vector3(0, 0.10, 0))

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.WAIT:
			if _vans.all(func(v: Van) -> bool: return v.state == Egg.SITS) and _part_time > 2.4:
				_go(Part.RIDE)
				for e in explorers:
					e.kart.honk()
		Part.RIDE:
			var home := true
			for i in _vans.size():
				_tick_van(i, _vans[i], delta)
				home = home and _vans[i].state == Egg.HOME
			if home:
				_go(Part.NEST)
				_mother.wiggle(0.8)
				say("dino", -5.0, 0.9)
		Part.NEST:
			# A crack with every press.
			if press(_held) and _part_time > 1.2:
				_cracks += 1
				say("crack", -2.0, 0.9 + 0.1 * _cracks)
				for v in _vans:
					v.top.rotation.z = 0.05 * _cracks * (1.0 if _cracks % 2 else -1.0)
				if _cracks >= 4:
					_hatch()
		Part.HATCH:
			if _part_time > 3.4:
				_party()
		Part.PARTY:
			if _part_time > 5.0:
				_go(Part.DONE)
				finished = true

var _held: Array[bool] = [false, false]

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _tick_van(i: int, v: Van, delta: float) -> void:
	var stop_at := END - i * 6.8
	var pace := PACE
	if v.state in [Egg.UP, Egg.BACK]:
		pace = 1.2                # it waits for its egg, nearly
	if v.state == Egg.SITS and not busy(i):
		pace = 0.0                # it drives only while he holds the egg
	v.speed = lerpf(v.speed, clampf((stop_at - v.s) * 1.2, 0.0, pace), 1.0 - exp(-4.0 * delta))
	v.s += v.speed * delta
	if v.next_bump < BUMPS.size() and v.s > float(BUMPS[v.next_bump]) - 1.2:
		_jolt(v)
	if stop_at - v.s < 0.25 and v.state == Egg.SITS:
		v.state = Egg.HOME
		v.time = 0.0
		v.from = v.egg.position
		say("boing", -5.0, 0.9)
		return
	if v.state != Egg.SITS:
		return
	# It wants to fall over; he holds it. Standing still it calms down.
	var hold := hand(i)
	v.resting = 0.0 if absf(hold) > 0.15 else v.resting + delta
	var pull := v.lean * 5.5 + 0.9 * sin(_time * 1.7 + i) + 0.5 * sin(_time * 2.9)
	pull += hold * 8.0 - v.lean_speed * 1.9
	if v.resting > 0.5:
		pull -= v.lean * 13.0 + v.lean_speed * 2.6
	v.lean_speed += pull * delta
	v.lean += v.lean_speed * delta
	if absf(v.lean) > FALL:
		_fly(v, 5.0)

func _jolt(v: Van) -> void:
	v.hop = 1.0
	v.side = -v.side
	say("rock", -7.0, 1.3)
	if v.next_bump == LAUNCH:
		if v.state == Egg.SITS:
			_fly(v, 8.5)
	else:
		v.lean_speed += 1.5 * v.side
	v.next_bump += 1

## Off it goes, high up; the babies run.
func _fly(v: Van, high: float) -> void:
	v.state = Egg.UP
	v.time = 0.0
	v.from = v.egg.position
	v.front = high
	v.spin = signf(v.lean) if absf(v.lean) > 0.05 else 1.0
	say("whistle", -7.0, 1.2)
	say("giggle", -8.0, 1.3)
	for toy in v.team:
		toy.wiggle(0.3)

func _hatch() -> void:
	_go(Part.HATCH)
	say("pop", 0.0, 0.9)
	for i in _vans.size():
		var v := _vans[i]
		burst(v.egg.position + Vector3(0, 1.4, 0), TINTS[i], 20, 0.15, 7.0, 1.0)
		v.top.hide()
		v.baby = actor("baby_green" if i == 0 else "baby_blue", 1.9, v.egg.position + Vector3(0, 0.4, 0))
		var cap := model("egg", EGG * 0.62, Vector3(0, 1.36, 0.2), v.baby.body)
		(cap.find_child("egg-low", true, false) as Node3D).hide()
		if i == 1:
			tint(cap, TINTS[1])
		v.baby.hop_to(NEST + Vector3(0.6 + i * 1.9, 0, 3.2), 3.2, 0.9, false)
		say("dino", -5.0, 2.0 + 0.2 * i)
		# Where is the cushion? Up again!
		var way := v.baby.create_tween()
		way.tween_interval(2.0)
		way.tween_callback(func() -> void:
			say("boing", -3.0, 1.2)
			v.baby.hop_to(_seat(v) + Vector3(0, 0.1, 0), 4.6, 0.95))
		way.tween_interval(1.0)
		way.tween_callback(func() -> void:
			v.baby.rotation.y = 0.0
			v.hop = 0.8
			say("friend_happy", -4.0, 1.4))

func _party() -> void:
	_go(Part.PARTY)
	UiKit.play(self, "fanfare", -3.0)
	rain_confetti(_nest)
	_mother.dancing = true
	for v in _vans:
		v.baby.dancing = true
		for toy in v.team:
			toy.dancing = true
		if v.visual.driver:
			v.visual.driver.set_cheering(true)
	for e in explorers:
		e.kart.honk()

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	if _vans.is_empty():
		return
	for v in _vans:
		_place(v, delta)
	var wide := 4.6 if _vans.size() > 1 else 0.0
	var mid := _middle()
	var eye := Vector3(mid + 0.6, 6.0 + wide * 0.5, _street(mid).z + 16.2 + wide)
	var look := Vector3(mid + 0.8, 3.3, _street(mid).z)
	var high := 0.0
	for v in _vans:
		high = maxf(high, v.egg.position.y - 5.0)
	look.y += high * 0.35
	eye.z += high * 0.5
	if part >= Part.NEST:
		eye = Vector3(38.6, 5.4, 8.5 + wide)
		look = Vector3(39.6, 2.5, -10.0)
	var ease := 1.0 - exp(-(2.2 if part >= Part.RIDE else 1.4) * delta)
	_eye = _eye.lerp(eye, ease)
	_look = _look.lerp(look, ease)
	stage.look(to_scene(_eye), to_scene(_look), 42.0)

## Puts the ambulance, its egg and the babies where they are now.
func _place(v: Van, delta: float) -> void:
	v.hop = maxf(0.0, v.hop - delta * 2.4)
	var before := v.visual.position
	var lift := sin(v.hop * PI) * 0.55
	v.visual.position = _street(v.s, LANE) + Vector3(0, lift, 0)
	v.visual.rotation = Vector3(-0.16 * sin(v.hop * TAU), PI * 0.5 + _turn(v.s), 0)
	v.visual.scale = Vector3.ONE * BIG
	roll(v.visual, v.visual.position.x - before.x)
	if v.visual.driver:
		v.visual.driver.animate(delta, 0.0, 0.0, 0.0)
	var seat := _seat(v)
	var tilt := Basis(Vector3(0, 0, 1), -v.lean)
	var catch_at := Vector3(v.sheet_x, 1.15, _street(v.sheet_x, LANE + 0.2).z)
	match v.state:
		Egg.SITS:
			v.egg.transform = Transform3D(tilt, seat)
		Egg.UP:
			# From the roof up and down into the sheet.
			v.time += delta
			var s := minf(1.0, v.time / 1.35)
			v.egg.position = v.from.lerp(catch_at, s) + Vector3(0, sin(s * PI) * v.front, 0)
			v.egg.rotation = Vector3(0, 0, -v.spin * s * TAU * 1.5 - v.lean * (1.0 - s))
			if s >= 1.0:
				v.state = Egg.BACK
				v.time = 0.0
				v.from = catch_at
				v.sheet_dip = 1.0
				say("boing", 0.0, 0.8)
				say("giggle", -7.0, 1.5)
		Egg.BACK:
			v.time += delta
			if v.time >= 0.0:
				var s := minf(1.0, v.time / 1.0)
				v.egg.position = v.from.lerp(seat, s) + Vector3(0, sin(s * PI) * 4.4, 0)
				v.egg.rotation = Vector3(0, 0, -s * TAU)
				if s >= 1.0:
					v.state = Egg.SITS
					v.lean = 0.0
					v.lean_speed = 0.0
					v.hop = maxf(v.hop, 0.45)
					say("pop", -3.0, 0.7)
		Egg.HOME:
			v.time += delta
			var s := minf(1.0, v.time / 1.1)
			var place := NEST + Vector3((_vans.find(v) - (_vans.size() - 1) * 0.5) * 1.5, 0.35, 0)
			v.egg.position = v.from.lerp(place, s) + Vector3(0, sin(s * PI) * 4.0, 0)
			v.egg.rotation = Vector3(0, 0, -s * TAU + (0.08 * sin(_time * 26.0) if part == Part.NEST and fposmod(_part_time, 0.55) < 0.25 else 0.0))
	if v.baby and part >= Part.HATCH and _part_time > (3.0 if part == Part.HATCH else 0.0):
		v.baby.position = seat
	# The two with the jump sheet: always under the egg when it comes.
	var target := v.s - BEHIND
	if v.state == Egg.UP:
		target = v.s - BEHIND + 0.8
	v.sheet_x = lerpf(v.sheet_x, target, 1.0 - exp(-5.0 * delta))
	v.sheet_dip = maxf(0.0, v.sheet_dip - delta * 1.8)
	var runs := v.speed > 0.4
	v.sheet.position = Vector3(v.sheet_x, 1.15 - 0.45 * sin(v.sheet_dip * PI), catch_at.z)
	for k in v.team.size():
		var toy := v.team[k]
		if toy.dancing:
			continue
		var way := -1.0 if k == 0 else 1.0
		toy.position = Vector3(v.sheet_x + way * 0.35, absf(sin(_time * 9.0 + k * 1.6)) * (0.32 if runs else 0.05), catch_at.z + way * 2.2)
		toy.rotation.y = PI * 0.5 if runs else (0.0 if k == 0 else PI) + way * 0.2

func leave() -> void:
	super()
	sweep_confetti()
	_mother.stop_dancing()
	for bump in _bumps:
		bump.hide()
	for v in _vans:
		v.sheet.queue_free()
		v.egg.queue_free()
		if v.baby:
			v.baby.stop_dancing()
			v.baby.position = NEST + Vector3(0.6, 0.2, 0.4)
		for toy in v.team:
			toy.stop_dancing()
			toy.position = NEST + Vector3(-4.0 + 1.6 * v.team.find(toy), 0, 2.6)
	_vans.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
