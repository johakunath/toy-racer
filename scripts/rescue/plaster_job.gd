class_name PlasterJob extends RescueJob
## The ambulance's job. In the park somebody fell off the swing (little stars round the head, no
## tears): it hops into the ambulance and rides on its roof to the hospital. There it sits on the
## big bed and shows where it hurts; each player moves a plaster left and right until it sits.
## Then all is well: the bed is a trampoline, balloons go up.

enum Part { FALLEN, BOARDING, PLASTERS, BOUNCE, DONE }

const SPOTS := [Vector2(0.0, 0.73), Vector2(-0.2, 0.42), Vector2(0.2, 0.14)]   ## shares of its height: forehead, arm, foot
const HOPS := [Vector3(-0.4, 0, 5.6), Vector3(1.6, 0, 6.8), Vector3(3.6, 0, 7.6), Vector3(5.6, 0, 8.4)]
const BED := Vector3(0, 0, 7.6)
const MATTRESS := 1.78
const RIDER := 0.95              ## how tall the patient is on the ambulance's roof
const REACH := 3.4
const TURN := 4.6                ## metres a second
const BOUNCES := [[5.0, 1.3], [8.5, 1.6], [12.0, 1.9]]    ## [height, seconds]

var part := Part.FALLEN

var _part_time := 0.0
var _time := 0.0
var _patient: RescueActor
var _friend: RescueActor
var _doctor: RescueActor
var _bed: Node3D
var _mattress: Node3D
var _seats: Array[Node3D] = []
var _stars: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []
var _spots: Array[Vector3] = []      ## on the patient, in its own space
var _done: Array[bool] = []
var _held: Array[Node3D] = []        ## per player: the plaster in his hand
var _aim: Array[Vector3] = []
var _rest: Array[float] = []
var _still: Array[float] = []
var _was: Array[bool] = []
var _dry := 0.0
var _hop := 0
var _hop_wait := 0.0
var _bounce := -1
var _bounce_time := 0.0
var _balloons: Array[Dictionary] = []
var _rider: RescueActor
var _rider_hop: Tween

func stops() -> int:
	return 2

func build() -> void:
	super()
	var swing := landmark("swing")
	if swing:
		for id: String in ["seat-a", "seat-b"]:
			_seats.append(swing.find_child(id, true, false) as Node3D)
	_patient = actor(mission.guest, mission.guest_height, Vector3(-2.2, 0, 4.4), 0.25)
	_friend = actor(mission.caller, mission.caller_height, Vector3(3.2, 0, 1.6), -0.35)
	_bed = model("bed", 1.0, BED, there)
	_mattress = _bed.find_child("mattress", true, false) as Node3D
	_doctor = actor("duplojunge", 4.4, Vector3(-5.6, 0, 7.4), 0.55, there)
	for k in 5:
		var star := MeshInstance3D.new()
		star.mesh = _star_mesh()
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color("ffd21f")
		gold.emission_enabled = true
		gold.emission = Color("ffb300")
		gold.emission_energy_multiplier = 0.6
		star.material_override = gold
		star.visible = false
		_patient.add_child(star)
		_stars.append(star)
	for spot: Vector2 in SPOTS:
		_spots.append(_patient.front_at(spot.x, spot.y))
		_done.append(false)

func alarm() -> void:
	# Sat down hard: tipped back, feet up.
	_patient.body.rotation = Vector3(-0.62, 0, 0.22)
	_patient.body.position.y = _patient.tall * 0.06
	for star in _stars:
		star.visible = true

func picture() -> Array[Vector3]:
	return [Vector3(-0.5, 5.2, 19.0), Vector3(0.0, 4.2, 0.0)]

func parking(index: int, count: int) -> Transform3D:
	if stop == 0:
		return Transform3D(Basis(Vector3.UP, -0.9), Vector3(7.8 if index == 0 else -8.2, 0, 9.2 if index == 0 else 8.0))
	var side := 1.0 if index == 0 else -1.0
	return Transform3D(Basis(Vector3.UP, PI + side * 0.9), Vector3(side * 8.0, 0, 11.0 if count > 1 else 10.5))

func start() -> void:
	super()
	_part_time = 0.0
	_hop_wait = 0.0
	_was.resize(explorers.size())
	_was.fill(false)
	for e in explorers:
		e.kart.visual.scale = Vector3.ONE * 2.0
	if stop == 0:
		part = Part.BOARDING
		var ambulance := explorers[0].kart.visual
		ambulance.roof_locked = true
		ambulance.roof_open = false
		ambulance.set_roof_open(0.0)
		var up := create_tween().set_parallel(true)
		up.tween_property(_patient.body, "rotation", Vector3.ZERO, 0.5).set_delay(0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		up.tween_property(_patient.body, "position:y", 0.0, 0.5).set_delay(0.7)
		stage.open(to_scene(Vector3(1.0, 6.6, 27)), to_scene(Vector3(0.8, 4.4, 0)), 42.0)
		stage.move(to_scene(Vector3(1.0, 5.4, 23)), to_scene(Vector3(0.8, 3.9, 0)), 42.0, 1.4)
		return
	part = Part.PLASTERS
	if _rider:
		explorers[0].kart.honked.disconnect(_hop_on_roof)
		explorers[0].kart.visual.roof_locked = false
		_rider.queue_free()
		_rider = null
	_patient.reparent(there, false)
	_patient.visible = true
	_patient.scale = Vector3.ONE
	_patient.position = BED + Vector3(0, MATTRESS, 0)
	_patient.rotation = Vector3.ZERO
	for k in _spots.size():
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.34
		torus.outer_radius = 0.46
		ring.mesh = torus
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color("ff5a6e")
		paint.no_depth_test = true
		ring.material_override = paint
		ring.rotation.x = PI * 0.5
		ring.position = _spots[k] + Vector3(0, 0, 0.12)
		_patient.add_child(ring)
		_rings.append(ring)
	for i in explorers.size():
		var side := 1.0 if i == 0 else -1.0
		_aim.append(BED + Vector3(side * 3.0, MATTRESS + 2.0, 3.4))
		_rest.append(0.0)
		_still.append(0.0)
		_held.append(null)
		_take_plaster(i)
	stage.open(to_scene(Vector3(0, 7.0, 29)), to_scene(Vector3(0, 5.4, 2)), 42.0)
	stage.move(to_scene(Vector3(0, 5.0, 19.5)), to_scene(Vector3(0, 3.7, 6)), 40.0, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.BOARDING:
			_tick_boarding(delta)
		Part.PLASTERS:
			_tick_plasters(delta)
		Part.BOUNCE:
			_tick_bounce(delta)

# --- In the park -----------------------------------------------------------------------------

## Hop, hop, hop into the ambulance: one hop per press, or by itself.
func _tick_boarding(delta: float) -> void:
	_hop_wait += delta
	var pressed := press(_was)
	if _part_time < 1.2:
		return
	if (pressed and _hop_wait > 0.4) or _hop_wait > 1.1:
		_hop_wait = 0.0
		if _hop < HOPS.size():
			_patient.hop_to(HOPS[_hop], 1.7, 0.42)
			UiKit.play(self, "boing", -8.0)
			_hop += 1
		elif _hop == HOPS.size():
			_hop += 1
			_climb_in()
		else:
			part = Part.DONE
			finished = true

## The last hop: onto the ambulance's roof, small enough to ride there.
func _climb_in() -> void:
	var kart := explorers[0].kart
	var top := kart.visual.outline().end.y
	var to := transform.affine_inverse() * (kart.visual.global_transform * Vector3(0, top, 0))
	_patient.hop_to(to, 3.0, 0.7, false)
	var tween := create_tween()
	tween.tween_property(_patient, "scale", Vector3.ONE * (RIDER * 2.0 / _patient.tall), 0.7)
	tween.tween_callback(func() -> void:
		_patient.visible = false
		_rider = RescueActor.new()
		_rider.setup(mission.guest, RIDER)
		kart.visual.add_child(_rider)
		_rider.position = Vector3(0, top, 0)
		UiKit.play(self, "giggle", -4.0)
		kart.honked.connect(_hop_on_roof)
		kart.honk())

## The horn makes the patient on the roof hop (the roof itself stays shut under it).
func _hop_on_roof() -> void:
	if _rider and not (_rider_hop and _rider_hop.is_running()):
		_rider_hop = _rider.hop_to(_rider.position, 0.7, 0.4, false)

# --- On the bed ------------------------------------------------------------------------------

func _take_plaster(i: int) -> void:
	if _done.count(false) <= _busy(i):
		return
	var node := model("plaster", 0.8, _aim[i] + Vector3(0, 5.0, 0), there)
	_held[i] = node
	UiKit.play(self, "select", -6.0)

## How many plasters the other players hold.
func _busy(i: int) -> int:
	var n := 0
	for k in _held.size():
		if k != i and _held[k] != null:
			n += 1
	return n

## The spot for player i: the nearest one still open that no other plaster is nearer to.
func _goal(i: int) -> int:
	var best := -1
	var best_d := INF
	for k in _spots.size():
		if _done[k]:
			continue
		var d := absf(_spot(k).x - _aim[i].x)
		for other in _held.size():
			if other != i and _held[other] != null and _done.count(false) > 1 and absf(_spot(k).x - _aim[other].x) < d:
				d += 4.0
		if d < best_d:
			best_d = d
			best = k
	return best

## A sore spot in the hospital scene's space.
func _spot(k: int) -> Vector3:
	return _patient.position + _spots[k]

func _tick_plasters(delta: float) -> void:
	_dry += delta
	for i in explorers.size():
		if _held[i] == null:
			continue
		var hold := hand(i, delta)
		_rest[i] = 0.0 if absf(hold) > 0.15 else _rest[i] + delta
		var k := _goal(i)
		if k < 0:
			_held[i].visible = false
			continue
		var goal := _spot(k)
		var help := 0.5 if _rest[i] > 0.6 else 0.0
		if _dry > 3.0:
			help = minf(1.6, 0.4 + (_dry - 3.0) * 0.4)
		var aim := _aim[i]
		var pull := clampf((goal.x - aim.x) * 2.5, -1.0, 1.0)
		aim.x = clampf(aim.x + (hold + pull * help) * TURN * delta, -REACH, REACH)
		var soft := 1.0 - exp(-6.0 * delta)
		aim.y = lerpf(aim.y, goal.y, soft)
		aim.z = lerpf(aim.z, goal.z + 1.5, soft)
		_aim[i] = aim
		var node := _held[i]
		node.position = node.position.lerp(aim, 1.0 - exp(-14.0 * delta))
		node.rotation = Vector3(0, 0, -hold * 0.25 + sin(_time * 5.0) * 0.06)
		var on := absf(goal.x - aim.x) < 0.42 and absf(goal.y - aim.y) < 0.4 and _part_time > 1.6
		_still[i] = _still[i] + delta if on else 0.0
		if _still[i] > 0.3:
			_stick(i, k)
	if not _done.has(false) and _dry > 1.5:
		part = Part.BOUNCE
		_part_time = 0.0
		stage.move(to_scene(Vector3(0, 8.4, 33)), to_scene(Vector3(0, 8.0, 0)), 42.0, 1.4)

func _stick(i: int, k: int) -> void:
	_done[k] = true
	_dry = 0.0
	_still[i] = 0.0
	var node := _held[i]
	_held[i] = null
	_rings[k].visible = false
	node.reparent(_patient.body, true)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(node, "position", _spots[k] + Vector3(0, 0, 0.02), 0.18).set_ease(Tween.EASE_IN)
	tween.tween_property(node, "rotation:z", [0.35, -0.4, 0.15][k % 3], 0.18)
	tween.chain().tween_callback(func() -> void:
		UiKit.play(self, "pop", 0.0)
		UiKit.play(self, "giggle", -3.0)
		_patient.wiggle())
	_stars[k].visible = false
	if _done.count(false) == 0:
		for star in _stars:
			star.visible = false
	else:
		_take_plaster(i)

# --- All well --------------------------------------------------------------------------------

func _tick_bounce(delta: float) -> void:
	if _part_time < 0.5:
		return
	if _bounce < 0:
		_next_bounce()
		UiKit.play(self, "fanfare", -4.0)
		_doctor.dancing = true
		_release_balloons()
		for e in explorers:
			e.kart.honk()
			if e.kart.visual.driver:
				e.kart.visual.driver.set_cheering(true)
	_bounce_time += delta
	if _bounce < BOUNCES.size():
		var spec: Array = BOUNCES[_bounce]
		var s := clampf(_bounce_time / float(spec[1]), 0.0, 1.0)
		_patient.position = BED + Vector3(0, MATTRESS + 4.0 * s * (1.0 - s) * float(spec[0]), 0)
		_patient.body.rotation = Vector3(TAU * s if _bounce == 1 else 0.0, TAU * s * (1 if _bounce != 1 else 0) * (_bounce + 1), 0)
		if s >= 1.0:
			_next_bounce()
	elif _bounce_time > 1.8:
		_patient.dancing = false
		part = Part.DONE
		finished = true

func _next_bounce() -> void:
	_bounce += 1
	_bounce_time = 0.0
	UiKit.play(self, "boing", -1.0)
	_mattress.scale = Vector3(1.06, 0.55, 1.06)
	create_tween().tween_property(_mattress, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _bounce >= BOUNCES.size():
		_patient.position = BED + Vector3(0, MATTRESS, 0)
		_patient.body.rotation = Vector3.ZERO
		_patient.dancing = true

func _release_balloons() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 22:
		var node := model("balloon", rng.randf_range(0.9, 1.5), Vector3.ZERO, there)
		tint(node, Game.PLAYER_COLORS[k % Game.PLAYER_COLORS.size()])
		node.position = Vector3(rng.randf_range(-14, 14), -2.0, rng.randf_range(1.0, 8.0))
		_balloons.append({"node": node, "wait": rng.randf_range(0.0, 3.0), "speed": rng.randf_range(2.6, 4.4), "phase": rng.randf() * TAU})

func _process(delta: float) -> void:
	_time += delta
	for k in _seats.size():
		if _seats[k]:
			_seats[k].rotation.x = sin(_time * 1.15 + k * 1.3) * (0.28 if k == 0 else 0.1)
	for k in _stars.size():
		if _stars[k].visible:
			var a := _time * 2.4 + TAU * k / _stars.size()
			var r := _patient.tall * 0.3
			_stars[k].position = Vector3(cos(a) * r, _patient.tall * 1.08 + sin(_time * 3.0 + k) * 0.12, sin(a) * r)
			_stars[k].rotation = Vector3(0, sin(a) * 0.5, sin(_time * 3.0 + k) * 0.3)
			_stars[k].scale = Vector3.ONE * 1.7
	for k in _rings.size():
		_rings[k].scale = Vector3.ONE * (1.0 + 0.16 * sin(_time * 6.0 + k))
	for b in _balloons:
		b["wait"] -= delta
		if b["wait"] <= 0.0:
			var node: Node3D = b["node"]
			node.position += Vector3(sin(_time * 1.2 + b["phase"]) * 0.5, b["speed"], 0) * delta
			node.rotation.z = sin(_time * 1.6 + b["phase"]) * 0.12

func leave() -> void:
	super()
	if stop == 1:
		for b in _balloons:
			(b["node"] as Node3D).queue_free()
		_balloons.clear()

func moment() -> String:
	return "jump" if part == Part.BOUNCE else String(Part.keys()[part]).to_lower()

## A plump five-pointed star.
static func _star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: float in [1.0, -1.0]:
		for k in 10:
			var a := PI * 0.5 + k * PI / 5.0
			var b := a + PI / 5.0
			var p := Vector3(cos(a), sin(a), 0) * (0.3 if k % 2 == 0 else 0.14)
			var q := Vector3(cos(b), sin(b), 0) * (0.14 if k % 2 == 0 else 0.3)
			var tip := Vector3(0, 0, 0.1 * face)
			for v: Vector3 in ([tip, q, p] if face > 0.0 else [tip, p, q]):
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()
