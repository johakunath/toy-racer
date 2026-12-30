class_name CrashJob extends RescueJob
## Two cars have bumped into each other and stick together, noses up. Nobody is badly hurt: the two
## drivers sit on the grass and see stars. Here everybody helps, one after the other, and all of it is
## his work: the police put cones round the place (a press each), the fire engine comes and he sprays
## the little flames off the bonnets, the cars are tugged apart (a press each), the ambulance comes
## and he puts plasters where it hurts. Then the two shake hands, get in and drive off.

enum Part { STUCK, CONES, FIRE_COMES, WATER, PULL, POP, HELP_COMES, PLASTERS, PARTY, DONE }

const CAR := 2.5                 ## the two cars are drawn this much bigger
const BIG := 2.0                 ## the helpers
const NOSE_UP := 0.24            ## radians, while they are stuck
const LEFT := 0
const RIGHT := 1
## Where the cones go: left and right of the cars, from the front to the back.
const CONES := [Vector3(-7.0, 0, 3.4), Vector3(-7.6, 0, 0.6), Vector3(-7.0, 0, -2.6), Vector3(7.0, 0, 3.4), Vector3(7.6, 0, 0.6), Vector3(7.0, 0, -2.6)]
## The flames: which car, how far from the middle, how high, how far to the front, size.
const FLAMES := [[Vector3(-3.7, 1.5, 0.5), 0.75], [Vector3(-1.3, 1.9, 0.6), 0.95], [Vector3(1.4, 1.9, 0.6), 0.95], [Vector3(3.8, 1.5, 0.5), 0.75]]
const REACH := 6.4
const TURN := 5.2                ## metres a second: the water
const WET := 1.3
const FLAME_SECONDS := 1.3       ## of water until one is out
const TUGS := 8
const HAND := 4.2                ## metres a second: the plasters
const ENGINE_AT := Vector3(-8.2, 0, 6.6)
const AMBULANCE_AT := Vector3(8.2, 0, 6.6)
const SEATS := [Vector3(-2.7, 0, 5.4), Vector3(2.7, 0, 5.4)]
const SPOTS := [Vector2(0.0, 0.74), Vector2(0.0, 0.34)]   ## shares of the height: forehead, tummy
const COME := 2.6                ## seconds a helper takes to arrive
const PATIENT := 2.7

class Wreck:
	var visual: KartVisual
	var side := -1.0             ## -1 left, 1 right
	var length := 0.0            ## from its middle to its nose
	var patient: RescueActor
	var stars: Array[Node3D] = []

class Flame:
	var node: Node3D
	var at := Vector3.ZERO
	var size := 1.0
	var life := 1.0
	var wet := 0.0

class Sore:
	var who := 0
	var at := Vector3.ZERO       ## in the scene's space
	var ring: MeshInstance3D
	var done := false

var part := Part.STUCK

var _time := 0.0
var _part_time := 0.0
var _since := 0.0
var _was: Array[bool] = [false, false]
var _last_way := 0.0
var _wrecks: Array[Wreck] = []
var _apart := 0.0                ## metres between the two noses ...
var _apart_goal := 0.0
var _tugs := 0
var _jerk := 0.0
var _cones: Array[Node3D] = []
var _set := 0                    ## cones put down
var _flames: Array[Flame] = []
var _smokes: Array[CPUParticles3D] = []
var _engine: KartVisual
var _ambulance: KartVisual
var _jets: Array[WaterJet] = []
var _aim: Array[Vector3] = []
var _sores: Array[Sore] = []
var _held: Array[Node3D] = []    ## each player's plaster
var _hand: Array[Vector3] = []
var _still: Array[float] = []
var _caller: RescueActor
var _tipped := NOSE_UP

func build() -> void:
	super()
	_caller = actor(mission.caller, mission.caller_height, Vector3(-4.6, 0, -5.4), 0.2)
	_caller.hide()

func alarm() -> void:
	_caller.show()
	for k in 2:
		var w := Wreck.new()
		w.side = -1.0 if k == 0 else 1.0
		w.visual = _vehicle("oldtimer" if k == 0 else "buggy", "paper_hase" if k == 0 else "paper_katze", Color("e3241b") if k == 0 else Color("2f7fe8"), CAR)
		w.length = w.visual.outline().end.z * CAR
		if w.visual.driver:
			w.visual.driver.hide()
		w.patient = actor("hase" if k == 0 else "katze", PATIENT, SEATS[k])
		for s in 3:
			var star := MeshInstance3D.new()
			star.mesh = PlasterJob._star_mesh()
			star.material_override = _gold()
			star.scale = Vector3.ONE * 0.8
			add_child(star)
			w.stars.append(star)
		_wrecks.append(w)
		_smokes.append(_smoke(Vector3(w.side * 1.6, 2.0, 0.0)))
	for spec: Array in FLAMES:
		var f := Flame.new()
		f.at = spec[0]
		f.size = spec[1]
		f.node = model("flame", f.size, f.at)
		_flames.append(f)
	_place_wrecks()

func picture() -> Array[Vector3]:
	return [Vector3(-3.0, 4.4, 15.5), Vector3(0, 1.5, 0)]

func parking(index: int, _count: int) -> Transform3D:
	# Up the street, looking at the accident; a second one on the other side.
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, -side * 1.15), Vector3(side * 10.6, 0, -1.6))

func start() -> void:
	super()
	_go(Part.CONES)
	_was.fill(true)
	for e in explorers:
		e.kart.visual.scale = Vector3.ONE * BIG
	for at: Vector3 in CONES:
		_cones.append(_cone())
		_cones.back().hide()
	stage.open(to_scene(Vector3(0, 8.4, 27)), to_scene(Vector3(0, 1.8, 0)), 42.0)
	stage.move(to_scene(Vector3(0, 7.0, 20.5)), to_scene(Vector3(0, 1.7, 0.6)), 42.0, 1.6)

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	_since += delta
	match part:
		Part.CONES:
			_tick_cones()
		Part.FIRE_COMES:
			_roll_in(_engine, ENGINE_AT, delta)
			if _part_time > COME + 0.3:
				_open_hoses()
		Part.WATER:
			_tick_water(delta)
		Part.PULL:
			_tick_pull()
		Part.POP:
			if _part_time > 1.5:
				_call_ambulance()
		Part.HELP_COMES:
			_roll_in(_ambulance, AMBULANCE_AT, delta)
			if _part_time > COME + 0.2:
				_lay_out_plasters()
		Part.PLASTERS:
			_tick_plasters(delta)
		Part.PARTY:
			_tick_party(delta)
			if _part_time > 7.4:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0
	_since = 0.0

# --- The police: cones -----------------------------------------------------------------------

## Left puts one on the left, right one on the right.
func _tick_cones() -> void:
	var way := 0.0
	for i in steer.size():
		if absf(steer[i]) > 0.4 and not _was[i]:
			way = steer[i]
	press(_was)
	if way == 0.0 or _part_time < 1.2 or _since < 0.25:
		if _set == CONES.size() and _since > 1.0:
			_call_engine()
		return
	var first := 0 if way < 0.0 else 3
	var k := _free_cone(first)
	if k < 0:
		k = _free_cone(3 - first)
	if k < 0:
		return
	_since = 0.0
	_set += 1
	var cone := _cones[k]
	var to: Vector3 = CONES[k]
	var from := Vector3(signf(to.x) * 10.4, 2.2, -0.8)
	cone.show()
	cone.position = from
	var fly := cone.create_tween()
	fly.tween_method(func(s: float) -> void:
		cone.position = from.lerp(to, s) + Vector3.UP * sin(s * PI) * 2.6
		cone.rotation = Vector3(s * TAU, 0, 0), 0.0, 1.0, 0.5)
	fly.tween_callback(func() -> void:
		say("plop", -2.0, 0.8 + 0.08 * _set)
		cone.scale = Vector3(1.25, 0.6, 1.25)
		cone.create_tween().tween_property(cone, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	say("boing", -12.0, 1.3)

func _free_cone(first: int) -> int:
	for k in range(first, first + 3):
		if not _cones[k].visible:
			return k
	return -1

func _cone() -> Node3D:
	var parts := ToyParts.new(0.4)
	var orange := Color("ff6a13")
	parts.box(Vector3(0, 0.07, 0), Vector3(1.1, 0.14, 1.1), orange)
	for band: Array in [[0.14, 0.42, 0.36, orange], [0.5, 0.36, 0.27, Color.WHITE], [0.86, 0.27, 0.18, orange], [1.22, 0.18, 0.1, Color.WHITE]]:
		parts.cylinder(Vector3(0, band[0] + 0.18, 0), band[2], band[1], 0.36, band[3], Basis.IDENTITY, 20)
	var node := Node3D.new()
	node.add_child(parts.build())
	add_child(node)
	return node

# --- The fire engine: water ------------------------------------------------------------------

func _call_engine() -> void:
	_go(Part.FIRE_COMES)
	_engine = _helper("feuerwehr", "paper_loewe", -1.0)

func _open_hoses() -> void:
	_go(Part.WATER)
	for i in explorers.size():
		var side := -1.0 if i == 0 else 1.0
		var jet := WaterJet.new()
		jet.position = Vector3(side * 6.0, 0, 7.0)
		add_child(jet)
		var cannon := (load(MODEL % "cannon") as PackedScene).instantiate() as Node3D
		jet.setup(cannon, explorers[i].color)
		ToyLook.apply(cannon, ToyLook.Kind.KART)
		_jets.append(jet)
		_aim.append(Vector3(side * REACH, 1.8, 1.0))   # beside the cars: he has to bring it there
		jet.target = _aim[i]

func _tick_water(delta: float) -> void:
	for i in _jets.size():
		_jets[i].set_open(busy(i) and _part_time > 0.4)
		var aim := _aim[i]
		var goal := _nearest(aim.x)
		aim.x = clampf(aim.x + helped(i, goal.at.x - aim.x if goal else 0.0) * TURN * delta, -REACH, REACH)
		aim.y = lerpf(aim.y, goal.at.y + goal.size * 0.7 if goal else 1.8, 1.0 - exp(-7.0 * delta))
		_aim[i] = aim
		_jets[i].target = aim
		if not _jets[i].open:
			continue
		for f in _flames:
			if f.life > 0.0 and absf(f.at.x - aim.x) < WET:
				if f.wet <= 0.0:
					say("giggle", -10.0, 1.3)
				f.wet = 0.6
				f.life -= delta / FLAME_SECONDS
				if f.life <= 0.0:
					f.node.hide()
					say("steam", -4.0, 1.2)
					burst(f.at + Vector3(0, 0.6, 0.4), Color("f2f6ff"), 14, 0.32, 3.5, 1.2, 2.0)
	if _flames.all(func(f: Flame) -> bool: return f.life <= 0.0):
		for jet in _jets:
			jet.set_open(false)
		for smoke in _smokes:
			smoke.emitting = false
		say("found", -3.0)
		_go(Part.PULL)
		_was.fill(true)

func _nearest(x: float) -> Flame:
	var best: Flame = null
	for f in _flames:
		if f.life > 0.0 and (best == null or absf(f.at.x - x) < absf(best.at.x - x)):
			best = f
	return best

# --- Apart again -----------------------------------------------------------------------------

## Every press is a tug; left and right in turns pulls harder.
func _tick_pull() -> void:
	var way := 0.0
	for i in steer.size():
		if absf(steer[i]) > 0.4 and not _was[i]:
			way = signf(steer[i])
	press(_was)
	if way == 0.0 or _part_time < 0.7 or _since < 0.15:
		return
	_since = 0.0
	_tugs += 2 if way != _last_way and _last_way != 0.0 else 1
	_last_way = way
	_jerk = 1.0
	_apart_goal = 0.35 * minf(1.0, float(_tugs) / TUGS)
	say("squelch", -4.0, 0.8 + 0.05 * _tugs)
	say("rock", -13.0, 1.5)
	burst(Vector3(way * 0.6, 1.4, 1.2), Color("ffe37a"), 8, 0.1, 5.0, 0.5)
	if _tugs >= TUGS:
		_go(Part.POP)
		_apart_goal = 3.4
		say("pop", 2.0, 0.6)
		say("boing", -1.0, 0.8)
		for w in _wrecks:
			w.patient.wiggle()
		burst(Vector3(0, 1.4, 0.8), Color("ffe37a"), 26, 0.14, 8.0, 0.9)

# --- The ambulance: plasters -----------------------------------------------------------------

func _call_ambulance() -> void:
	_go(Part.HELP_COMES)
	_ambulance = _helper("krankenwagen", "paper_baer", 1.0)
	stage.move(to_scene(Vector3(0, 4.6, 17.0)), to_scene(Vector3(0, 1.7, 3.0)), 42.0, 2.0)

func _lay_out_plasters() -> void:
	_go(Part.PLASTERS)
	for k in _wrecks.size():
		for spot: Vector2 in SPOTS:
			var sore := Sore.new()
			sore.who = k
			sore.at = _wrecks[k].patient.position + _wrecks[k].patient.front_at(spot.x, spot.y)
			sore.ring = _ring(sore.at + Vector3(0, 0, 0.12))
			_sores.append(sore)
	for i in explorers.size():
		_hand.append(Vector3(0.0 if explorers.size() == 1 else (-0.6 if i == 0 else 0.6), 2.0, 7.4))
		_still.append(0.0)
		_held.append(null)
		_take(i)

func _take(i: int) -> void:
	var left := _sores.filter(func(s: Sore) -> bool: return not s.done).size()
	var others := _held.filter(func(n: Node3D) -> bool: return n != null).size()
	if left <= others:
		return
	# Back to the middle for the next one.
	_hand[i].x = 0.0 if explorers.size() == 1 else (-0.6 if i == 0 else 0.6)
	_held[i] = model("plaster", 0.56, _hand[i] + Vector3(0, 4.0, 0))
	say("select", -8.0)

func _goal(i: int) -> Sore:
	var best: Sore = null
	var best_d := INF
	for s in _sores:
		if s.done:
			continue
		# Those who are dizzy take turns; with two players each has the patient on his side first.
		var d := absf(s.at.x - _hand[i].x) - s.at.y * 0.2
		if explorers.size() > 1 and (s.who == LEFT) != (i == 0):
			d += 20.0
		if d < best_d:
			best_d = d
			best = s
	return best

func _tick_plasters(delta: float) -> void:
	for i in _held.size():
		if _held[i] == null:
			continue
		var goal := _goal(i)
		if goal == null:
			_held[i].queue_free()
			_held[i] = null
			continue
		var hand_at := _hand[i]
		var push := helped(i, goal.at.x - hand_at.x)
		hand_at.x = clampf(hand_at.x + push * HAND * delta, -4.6, 4.6)
		hand_at.y = lerpf(hand_at.y, goal.at.y, 1.0 - exp(-6.0 * delta))
		hand_at.z = goal.at.z + 0.9
		_hand[i] = hand_at
		_held[i].position = _held[i].position.lerp(hand_at, 1.0 - exp(-14.0 * delta))
		_held[i].rotation.z = -push * 0.25 + sin(_time * 5.0) * 0.06
		var on := absf(goal.at.x - hand_at.x) < 0.42 and absf(goal.at.y - hand_at.y) < 0.4 and _part_time > 0.8 and busy(i)
		_still[i] = _still[i] + delta if on else 0.0
		if _still[i] > 0.25:
			_stick(i, goal)
	if _sores.all(func(s: Sore) -> bool: return s.done) and _since > 1.3:
		_party()

func _stick(i: int, sore: Sore) -> void:
	sore.done = true
	sore.ring.hide()
	_since = 0.0
	_still[i] = 0.0
	var node := _held[i]
	_held[i] = null
	var patient := _wrecks[sore.who].patient
	node.reparent(patient.body, true)
	var to := patient.body.to_local(to_global(sore.at)) + Vector3(0, 0, 0.03)
	var tween := node.create_tween().set_parallel(true)
	tween.tween_property(node, "position", to, 0.16)
	tween.tween_property(node, "rotation:z", 0.35 if sore.at.y > 1.4 else -0.3, 0.16)
	say("pop", 0.0)
	say("giggle", -4.0, 1.0 if sore.who == LEFT else 1.3)
	patient.wiggle()
	if _sores.all(func(s: Sore) -> bool: return s.done or s.who != sore.who):
		for star in _wrecks[sore.who].stars:
			star.hide()
	_take(i)

# --- Friends again ---------------------------------------------------------------------------

func _party() -> void:
	_go(Part.PARTY)
	stage.move(to_scene(Vector3(0, 6.4, 20.5)), to_scene(Vector3(0, 1.9, 1.0)), 42.0, 1.2)
	UiKit.play(self, "fanfare", -4.0)
	rain_confetti(self)
	_caller.dancing = true
	for w in _wrecks:
		var patient := w.patient
		patient.hop_to(Vector3(w.side * 1.1, 0, 5.4), 1.4, 0.7)
		var tween := patient.create_tween()
		tween.tween_interval(0.8)
		tween.tween_callback(func() -> void:
			patient.rotation.y = -w.side * PI * 0.4
			patient.dancing = true
			say("friend_happy", -5.0, 1.0 if w.side < 0.0 else 1.25))
		tween.tween_interval(1.9)
		tween.tween_callback(func() -> void:
			patient.stop_dancing()
			patient.hop_to(w.visual.position + Vector3(0, 1.4, 0), 2.6, 0.7, false))
		tween.tween_interval(0.7)
		tween.tween_callback(func() -> void:
			patient.hide()
			say("horn", -4.0, 0.9 if w.side < 0.0 else 1.3)
			if w.visual.driver:
				w.visual.driver.show()
				w.visual.driver.set_cheering(true))
	for e in explorers:
		e.kart.honk()
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	for helper: KartVisual in [_engine, _ambulance]:
		if helper.driver:
			helper.driver.set_cheering(true)

## In the end the two back out and drive round each other's cones, off to both sides.
func _tick_party(delta: float) -> void:
	if _part_time < 4.6:
		return
	var speed := minf(9.0, (_part_time - 4.6) * 8.0)
	for w in _wrecks:
		w.visual.position.x += w.side * speed * delta
		w.visual.position.z = lerpf(w.visual.position.z, -0.6, delta)
		w.visual.rotation.y = lerp_angle(w.visual.rotation.y, w.side * PI * 0.5, 1.0 - exp(-7.0 * delta))
		roll(w.visual, speed * delta)
	for cone in _cones:
		for w in _wrecks:
			if cone.visible and signf(cone.position.x) == w.side and absf(cone.position.x - w.visual.position.x) < 1.8:
				cone.hide()
				burst(cone.position + Vector3(0, 0.8, 0), Color("ff6a13"), 8, 0.14, 6.0, 0.6)
				say("pop", -6.0, 1.3)

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	if _wrecks.is_empty() or part == Part.DONE:
		return
	_jerk = maxf(0.0, _jerk - delta * 3.0)
	_apart = lerpf(_apart, _apart_goal, 1.0 - exp(-6.0 * delta))
	_tipped = lerpf(_tipped, NOSE_UP if part < Part.POP else 0.0, 1.0 - exp(-7.0 * delta))
	if part != Part.PARTY:
		_place_wrecks()
	for w in _wrecks:
		for k in w.stars.size():
			var a := _time * 2.6 + TAU * k / w.stars.size()
			w.stars[k].position = w.patient.position + Vector3(cos(a) * 0.9, PATIENT + 0.35 + 0.1 * sin(_time * 4.0 + k), sin(a) * 0.9)
			w.stars[k].rotation.y = a * 1.6
		if part < Part.PARTY:
			w.patient.body.rotation.z = 0.09 * sin(_time * 1.8 + w.side)      # still a bit dizzy
	for k in _flames.size():
		var f := _flames[k]
		if f.life <= 0.0:
			continue
		f.wet = maxf(0.0, f.wet - delta)
		var size := f.size * lerpf(0.45, 1.0, f.life)
		f.node.scale = Vector3(size, size * (1.0 + 0.1 * sin(_time * 4.0 + k)), size)
		f.node.position = f.at + Vector3(sin(_time * 38.0) * 0.12 if f.wet > 0.35 else 0.0, 0, 0)
	for sore in _sores:
		sore.ring.scale = Vector3.ONE * (1.0 + 0.14 * sin(_time * 6.0))

## Nose to nose, tipped up while they stick; every tug shakes them.
func _place_wrecks() -> void:
	for w in _wrecks:
		var shake := sin(_time * 45.0) * 0.05 * _jerk
		var away := w.length * cos(_tipped) + _apart * 0.5 + 0.12 * _jerk
		w.visual.transform = Transform3D(Basis(Vector3.UP, -w.side * PI * 0.5) * Basis(Vector3.RIGHT, -_tipped + shake) * Basis.from_scale(Vector3.ONE * CAR),
			Vector3(w.side * away, sin(_tipped) * w.length * 0.35, 0))

# --- Helpers ---------------------------------------------------------------------------------

func _vehicle(kart: String, driver: String, paint: Color, size: float) -> KartVisual:
	var who: DriverDef = null
	for def in Game.drivers:
		if def.id == driver:
			who = def
	var visual := KartVisual.new()
	add_child(visual)
	visual.build(Game.kart_by_id(kart), who, paint)
	visual.scale = Vector3.ONE * size
	return visual

## The next vehicle comes with blue lights, from the side it will park on.
func _helper(kart: String, driver: String, side: float) -> KartVisual:
	var visual := _vehicle(kart, driver, Color(0, 0, 0, 0), BIG)
	var box := visual.outline()
	visual.add_child(BlueLight.new(box.end.y, box.size.x, true))
	visual.position = Vector3(side * 30.0, 0, 8.0)
	visual.rotation.y = -side * PI * 0.5
	return visual

func _roll_in(visual: KartVisual, to: Vector3, delta: float) -> void:
	var side := signf(to.x)
	var s := clampf(_part_time / COME, 0.0, 1.0)
	s = 1.0 - (1.0 - s) * (1.0 - s)
	var before := visual.position
	visual.position = Vector3(side * 30.0, 0, 8.0).lerp(to, s)
	visual.rotation.y = lerp_angle(-side * PI * 0.5, -side * PI * 0.72, smoothstep(0.7, 1.0, s))
	roll(visual, before.distance_to(visual.position))
	if visual.driver:
		visual.driver.animate(delta, 0.0, 1.0 - s, 0.0)
	if s >= 1.0:
		var light := visual.get_node_or_null("BlueLight") as BlueLight
		if light:
			light.sound(false)

func _ring(at: Vector3) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.42
	ring.mesh = torus
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("ff5a6e")
	paint.no_depth_test = true
	ring.material_override = paint
	ring.rotation.x = PI * 0.5
	ring.position = at
	add_child(ring)
	return ring

func _gold() -> StandardMaterial3D:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffd21f")
	gold.emission_enabled = true
	gold.emission = Color("ffb300")
	gold.emission_energy_multiplier = 0.6
	return gold

func _smoke(at: Vector3) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.amount = 16
	smoke.lifetime = 2.2
	smoke.direction = Vector3.UP
	smoke.spread = 14.0
	smoke.gravity = Vector3(0.2, 0.8, 0)
	smoke.initial_velocity_min = 1.2
	smoke.initial_velocity_max = 2.2
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.7
	var puff := SphereMesh.new()
	puff.radius = 0.26
	puff.height = 0.52
	puff.radial_segments = 14
	puff.rings = 7
	var soft := StandardMaterial3D.new()
	soft.albedo_color = Color(0.66, 0.68, 0.74, 0.7)
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.roughness = 1.0
	puff.material = soft
	smoke.mesh = puff
	smoke.position = at
	add_child(smoke)
	return smoke

## The street is free again.
func leave() -> void:
	super()
	sweep_confetti()
	for jet in _jets:
		jet.queue_free()
	_jets.clear()
	for cone in _cones:
		cone.queue_free()
	_cones.clear()
	for helper: KartVisual in [_engine, _ambulance]:
		helper.queue_free()
	for w in _wrecks:
		w.visual.queue_free()
		w.patient.queue_free()
		for star in w.stars:
			star.queue_free()
	_wrecks.clear()
	_caller.stop_dancing()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
