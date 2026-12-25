class_name PumpJob extends RescueJob
## The flooded tunnel: water stands behind a wall of sandbags, ducks swim on it and a snorkel goes
## round. Left and right work the old hand pump; every stroke sends a fat lump through the hose into
## a balloon, which gets bigger than the fire engine. The water goes down, the snorkel turns out to
## be a moose. Then a hedgehog comes along, very curious ... Left alone the pump works by itself.

enum Part { PUMP, HUSH, SPLASH, PARTY, DONE }

const BIG := 2.5                 ## of the fire engines
const FULL := 2.05               ## metres of water
const STROKES := 22              ## to empty it
const ALONE := 1.15              ## seconds without a press: then it pumps by itself
const QUICK := 0.17              ## a stroke takes this long at least
const TRAVEL := 0.95             ## seconds a lump needs through the hose
const FAT := 3.0                 ## the balloon's radius at the end
const PUMP := Vector3(1.5, 0, 4.3)
const BANK := Vector2(8.9, 4.4)  ## the balloon lies up on the slope (x, z)
const TRAIN := Vector3(-4.0, 0, 9.0)
const ENGINES: Array[Vector2] = [Vector2(13.4, -3.6), Vector2(-8.8, 0.4)]
const RIDERS := [["hase", 1.75], ["baer", 1.6]]
const SWIMMERS := [["duck_mother", 1.5, Vector2(-0.6, -2.6)], ["duckling", 0.95, Vector2(1.0, -1.9)], ["duckling", 0.95, Vector2(2.1, -2.5)], ["frog", 1.15, Vector2(4.2, -1.8)]]
## In front of the pump, where the wave puts them down.
const LANDED: Array[Vector3] = [Vector3(-1.4, 0, 7.6), Vector3(-0.3, 0, 9.0), Vector3(3.2, 0, 9.2), Vector3(4.2, 0, 8.4)]
const DIVER := "elch"
const FLOWERS := ["tulip_red", "tulip_yellow", "tulip_pink", "daisy"]

var part := Part.PUMP

var _time := 0.0
var _part_time := 0.0
var _strokes := 0
var _since := 0.0
var _level := FULL
var _goal := FULL
var _side := 1.0                 ## which end of the lever goes down
var _lean := 0.0
var _was: Array[bool] = [false, false]
var _lumps := PackedFloat32Array([-9, -9, -9, -9, -9, -9, -9, -9])
var _next_lump := 0
var _arrived := 0
var _size := 0.4
var _jiggle := 0.0
var _water: MeshInstance3D
var _wall: Node3D
var _lever: Node3D
var _riders: Array[RescueActor] = []
var _swimmers: Array[RescueActor] = []
var _diver: RescueActor
var _mask: Node3D
var _diver_way := 0.0
var _hose: MeshInstance3D
var _hose_mat := ShaderMaterial.new()
var _balloon: MeshInstance3D
var _balloon_mat := ShaderMaterial.new()
var _knot: Node3D
var _at := Vector3.ZERO          ## where the balloon lies
var _pricker: RescueActor
var _train: TownTrain
var _engines: Array[KartVisual] = []
var _garden: Array[Node3D] = []

func build() -> void:
	super()
	_wall = model("sandwall")
	_water = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12.0, 26.0)
	plane.subdivide_width = 1
	_water.mesh = plane
	var wet := ShaderMaterial.new()
	wet.shader = preload("res://assets/shaders/pool.gdshader")
	_water.material_override = wet
	_water.position = Vector3(0, FULL, -13.0)
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	for spec: Array in SWIMMERS:
		var at: Vector2 = spec[2]
		_swimmers.append(actor(spec[0], spec[1], Vector3(at.x, FULL - 0.2, at.y), randf_range(-0.5, 0.5)))
	_diver = actor(DIVER, 1.95, Vector3(3.0, 0, -3.6), 0.0)
	_mask = model("divemask", 0.86, _diver.front_at(0.0, 0.56), _diver.body)
	var pump := model("handpump", 1.0, PUMP)
	_lever = pump.find_child("lever", true, false) as Node3D
	for k in RIDERS.size():
		_riders.append(actor(RIDERS[k][0], RIDERS[k][1], Vector3((k * 2 - 1) * 1.95, 0.18, 0), 0.0, _lever))

func alarm() -> void:
	_train = get_parent().find_child("TownTrain", true, false) as TownTrain
	if _train:
		_train.wait_near(to_scene(TRAIN), 30.0)

func picture() -> Array[Vector3]:
	return [Vector3(3.4, 4.6, 6.6), Vector3(1.4, 2.0, -2.4)]

func parking(index: int, _count: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI - 0.35 - 0.25 * index), Vector3(5.4 - 3.6 * index, 0, 9.6 + 1.6 * index))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var engine := double(i, BIG)
		# On the grass beside the road, where they do not hide the pump.
		var at: Vector2 = ENGINES[i]
		engine.transform = Transform3D(Basis(Vector3.UP, 0.5 if at.x < 0.0 else -0.5).scaled(Vector3.ONE * BIG), Vector3(at.x, _ground(at), at.y))
		_engines.append(engine)
	_at = Vector3(BANK.x, _ground(BANK), BANK.y)
	_build_hose()
	_balloon = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 48
	ball.rings = 28
	_balloon.mesh = ball
	_balloon_mat.shader = preload("res://assets/shaders/water_balloon.gdshader")
	_balloon.material_override = _balloon_mat
	add_child(_balloon)
	_draw_balloon()
	stage.open(to_scene(Vector3(-1.0, 7.6, 20.0)), to_scene(Vector3(0.6, 1.6, 0)), 46.0)
	stage.move(to_scene(Vector3(1.4, 7.6, 18.0)), to_scene(Vector3(2.4, 2.2, 0)), 47.0, 1.8)

## The ground's height at a place of the scene: the slope beside the road.
func _ground(at: Vector2) -> float:
	var from := to_global(Vector3(at.x, 14.0, at.y))
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return to_local(hit["position"]).y if not hit.is_empty() else 0.0

## A tube from the pump up to the balloon, lying on the ground in a loop.
func _build_hose() -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.15
	var points: Array[Vector3] = [PUMP + Vector3(0, 0.9, 0.7), PUMP + Vector3(0.3, 0.16, 1.7), PUMP + Vector3(2.0, 0.16, 2.4), PUMP + Vector3(3.6, 0.16, 1.6)]
	for t: float in [0.45, 0.75]:
		var flat := Vector2(PUMP.x + 3.6, PUMP.z + 1.6).lerp(BANK, t)
		points.append(Vector3(flat.x, _ground(flat) + 0.3, flat.y))
	points.append(_at + Vector3(-0.5, 0.22, 0.2))
	for k in points.size():
		var way := (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]) * 0.18
		curve.add_point(points[k], -way, way)
	var long := curve.get_baked_length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 90
	var sides := 12
	for r in rings + 1:
		var s := long * r / rings
		var at := curve.sample_baked(s, true)
		var way := (curve.sample_baked(minf(s + 0.1, long), true) - curve.sample_baked(maxf(s - 0.1, 0.0), true)).normalized()
		var side := way.cross(Vector3.UP).normalized()
		var up := side.cross(way)
		for q in sides + 1:
			var a := TAU * q / sides
			var out := side * cos(a) + up * sin(a)
			st.set_normal(out)
			st.set_uv(Vector2(float(r) / rings, float(q) / sides))
			st.add_vertex(at + out * 0.16)
	for r in rings:
		for q in sides:
			var a := r * (sides + 1) + q
			var b := a + sides + 1
			for i: int in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(i)
	_hose = MeshInstance3D.new()
	_hose.mesh = st.commit()
	_hose_mat.shader = preload("res://assets/shaders/hose.gdshader")
	_hose_mat.set_shader_parameter("metres", long)
	_hose.material_override = _hose_mat
	_hose.extra_cull_margin = 1.0
	add_child(_hose)

# --- Pumping ---------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.PUMP:
			_since += delta
			var pressed := press(_was)
			if _part_time > 1.4 and _strokes < STROKES and ((pressed and _since > QUICK) or _since > ALONE):
				_stroke()
			if _arrived >= STROKES:
				_hush()
		Part.HUSH:
			_tick_hush()
		Part.SPLASH:
			if _part_time > 3.6:
				_party()
		Part.PARTY:
			if press(_was):
				say("quack" if randf() < 0.5 else "boing", -8.0, randf_range(0.8, 1.3))
				_riders.pick_random().wiggle()
			if _part_time > 7.5:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _stroke() -> void:
	_since = 0.0
	_strokes += 1
	_side = -_side
	_goal = FULL * (1.0 - float(_strokes) / STROKES)
	_lumps[_next_lump] = 0.0
	_next_lump = (_next_lump + 1) % _lumps.size()
	say("squelch", -11.0, randf_range(0.9, 1.1))
	say("boing", -17.0, 1.2 if _side > 0.0 else 0.9)
	_riders[0 if _side < 0.0 else 1].wiggle(0.3)

func _gulp() -> void:
	_arrived += 1
	_jiggle = 1.0
	say("gargle" if _arrived % 5 == 0 else "plop", -9.0, 1.3 - 0.8 * _arrived / STROKES)
	burst(_at + Vector3(-0.6, 0.3, 0.3), Color("a9e4ff"), 6, 0.1, 3.0, 0.5)

## Everybody holds their breath: here comes the hedgehog.
func _hush() -> void:
	_go(Part.HUSH)
	say("gargle", -8.0, 0.55)
	var far := BANK + Vector2(FAT + 6.0, 1.6)
	_pricker = actor("hedgehog", 1.7, Vector3(far.x, _ground(far), far.y), -PI * 0.5 - 0.2)
	stage.move(to_scene(Vector3(3.6, 7.6, 18.0)), to_scene(Vector3(6.6, 3.6, 2.0)), 44.0, 1.6)
	for toy in _swimmers + _riders:
		var way := to_local(toy.global_position)
		toy.rotation.y = atan2(_at.x - way.x, _at.z - way.z)

const STEPS := 4

func _tick_hush() -> void:
	# Four steps, a sniff ... and one more.
	var t := _part_time - 0.7
	var near := BANK.x + FAT + 0.75
	var far := BANK.x + FAT + 6.0
	var step := clampi(int(floorf(t / 0.55)), 0, STEPS)
	var s := clampf(t / 0.55 - step, 0.0, 1.0) if step < STEPS else 0.0
	var x := lerpf(far, near, minf(1.0, (step + s) / STEPS)) if t > 0.0 else far
	var hop := absf(sin(s * PI)) * 0.35 if t > 0.0 and step < STEPS else 0.0
	if t > STEPS * 0.55 + 1.1:
		x = lerpf(near, near - 0.7, smoothstep(0.0, 0.16, t - STEPS * 0.55 - 1.1))
	elif step >= STEPS:
		_pricker.body.rotation.x = 0.16 * sin(_time * 14.0)
	var z := BANK.y + 1.2
	_pricker.position = Vector3(x, _ground(Vector2(x, z)) + hop, z)
	var said := int(_pricker.get_meta("steps", -1))
	if t > 0.0 and step != said and step <= STEPS:
		_pricker.set_meta("steps", step)
		say("click" if step < STEPS else "giggle", -8.0, 1.0 + 0.1 * step)
	if t > STEPS * 0.55 + 1.26:
		_splash()

func _splash() -> void:
	_go(Part.SPLASH)
	_balloon.hide()
	_hose.hide()
	say("pop", 2.0, 0.55)
	say("splash", 3.0, 0.7)
	say("splash", 0.0, 1.0)
	for k in 5:
		burst(_at + Vector3(randf_range(-1.6, 1.6), 1.0 + k * 0.7, randf_range(-1, 1.5)), [Color("7fd6ff"), Color("c9f1ff"), Color("ffffff")][k % 3], 60, 0.32 - 0.03 * k, 11.0 + 2.0 * k, 1.9)
	if DisplayServer.get_name() != "headless":
		stage.add_child(MudSplat.new(9, Color(0.45, 0.78, 0.96, 0.30), Color(0.82, 0.95, 1.0, 0.34)))
	stage.move(to_scene(Vector3(1.0, 7.4, 18.6)), to_scene(Vector3(2.0, 2.2, 0)), 47.0, 0.9)
	# The wave lifts everybody and takes the sandbags with it.
	for k in _swimmers.size():
		_swimmers[k].hop_to(LANDED[k], 6.5 - 0.6 * k, 1.5)
	_diver.hop_to(Vector3(1.5, 0, 8.2), 5.6, 1.4)
	_pricker.hop_to(Vector3(5.2, 0, 6.6), 6.5, 1.7)
	for toy in _riders:
		toy.wiggle(1.4)
	var sink := _wall.create_tween()
	sink.tween_property(_wall, "position:y", -3.4, 1.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	sink.tween_callback(_wall.hide)
	get_tree().create_timer(1.5, false).timeout.connect(func() -> void:
		say("giggle", -3.0)
		say("quack", -5.0, 1.2))
	_grow_garden()

## Where the water ran, flowers come up.
func _grow_garden() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 26:
		var at := Vector2(rng.randf_range(6.8, 13.0), rng.randf_range(0.0, 9.5)) if k < 19 else Vector2(rng.randf_range(-11.0, -7.0), rng.randf_range(2.0, 9.0))
		var flower := (load("res://assets/models/garden/%s.glb" % FLOWERS[k % FLOWERS.size()]) as PackedScene).instantiate() as Node3D
		add_child(flower)
		ToyLook.apply(flower, ToyLook.Kind.KART)
		var box := _bounds(flower)
		var size := rng.randf_range(1.1, 1.8) / maxf(box.size.y, 0.01)
		flower.position = Vector3(at.x, _ground(at) - 0.03, at.y)
		flower.rotation.y = rng.randf_range(-0.6, 0.6)
		flower.scale = Vector3.ONE * 0.001
		var tween := flower.create_tween()
		tween.tween_interval(1.7 + 0.09 * k)
		tween.tween_property(flower, "scale", Vector3.ONE * size, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if k % 4 == 0:
			tween.parallel().tween_callback(func() -> void: say("pop", -13.0, 1.2 + 0.02 * k))
		_garden.append(flower)

static func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(mi.get_aabb()) if box.has_volume() else mi.get_aabb()
	return box

func _party() -> void:
	_go(Part.PARTY)
	UiKit.play(self, "fanfare", -3.0)
	rain_confetti(self)
	if _train:
		_train.go_on()
	for toy in _swimmers:
		toy.dancing = true
	_diver.dancing = true
	_pricker.dancing = true
	for engine in _engines:
		if engine.driver:
			engine.driver.set_cheering(true)
	for e in explorers:
		e.kart.honk()

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_level = lerpf(_level, _goal, 1.0 - exp(-2.2 * delta))
	if part != Part.PUMP:
		_level = move_toward(_level, 0.0, delta * 0.5)
	_water.position.y = _level
	_water.visible = _level > 0.05
	_lean = lerpf(_lean, _side * 0.24 if _strokes > 0 else 0.0, 1.0 - exp(-16.0 * delta))
	_lever.rotation.z = -_lean
	for toy in _riders:
		toy.rotation.z = _lean * 0.7
	if part < Part.SPLASH:
		for k in _swimmers.size():
			var toy := _swimmers[k]
			toy.position.y = maxf(0.0, _level - toy.tall * 0.18 + 0.06 * sin(_time * 1.9 + k * 1.3))
			toy.rotation.z = 0.08 * sin(_time * 1.6 + k) if toy.position.y > 0.05 else 0.0
		_draw_diver(delta)
	if _balloon == null:
		return
	_jiggle = maxf(0.0, _jiggle - delta * 1.5)
	for k in _lumps.size():
		if _lumps[k] > -1.0:
			_lumps[k] += delta / TRAVEL
			if _lumps[k] >= 1.0:
				_lumps[k] = -9.0
				_gulp()
	_hose_mat.set_shader_parameter("lumps", _lumps)
	_size = lerpf(_size, 0.4 + (FAT - 0.4) * pow(float(_arrived) / STROKES, 0.7), 1.0 - exp(-9.0 * delta))
	_draw_balloon()
	for engine in _engines:
		if engine.driver:
			engine.driver.animate(delta, 0.0, 0.0, 0.0)

func _draw_balloon() -> void:
	_balloon.position = _at + Vector3(0, _size * 0.9, 0)
	_balloon.scale = Vector3.ONE * _size
	_balloon_mat.set_shader_parameter("jiggle", _jiggle * 0.8 + (0.35 if part == Part.HUSH else 0.0))

## Round and round under water; only the snorkel looks out. When it gets shallow he stops, puzzled.
func _draw_diver(delta: float) -> void:
	var wet := clampf((_level - 0.7) / 0.6, 0.0, 1.0)
	_diver_way += delta * 0.8 * wet
	var at := Vector3(1.9 + cos(_diver_way) * 2.3, 0.0, -3.4 + sin(_diver_way) * 1.3)
	var before := _diver.position
	_diver.position = at
	var way := at - before
	var goal := atan2(way.x, way.z) if wet > 0.05 else 0.0
	_diver.rotation.y = lerp_angle(_diver.rotation.y, goal, 1.0 - exp(-4.0 * delta))
	if _level < 0.35 and not _diver.has_meta("seen") and part == Part.PUMP:
		_diver.set_meta("seen", true)
		_diver.wiggle(0.9)
		say("dino", -12.0, 1.7)

func leave() -> void:
	super()
	sweep_confetti()
	for toy in _swimmers + [_diver, _pricker]:
		if toy:
			toy.stop_dancing()
	_engines.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
