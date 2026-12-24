class_name FoamJob extends RescueJob
## The fire engine's fifth job: a bottle of car soap fell onto the car wash, and now foam swells out
## of its gate. Left and right swing the hoses; wherever the water lands the foam melts away, and in
## every heap sits a toy with a foam beard. As soon as it is free a soap bubble lifts it up into the
## air. Then every key pops a bubble, and its toy falls into the last soft heap with a squeal.
## Left alone the hoses find the foam and the bubbles pop by themselves.

enum Part { FOAM, FLOAT, POP, PARTY, DONE }

const HEAP_SECONDS := 2.5        ## of water until a heap is gone
const TURN := 11.0               ## metres a second the jet swings
const REACH := 13.0
const WET := 3.0                 ## this close to a heap's heart it melts
const DRY_HELP := 3.5
const BIG := 1.9
const BALLS := 30                ## in a heap
const ALONE := 1.7               ## seconds without a press until a bubble pops by itself
## x, z, radius of each heap, who sits in it and how tall.
const HEAPS := [[-10.4, 2.6, 2.7, "robbe", 2.5], [-6.3, 4.4, 2.9, "frog", 2.1], [-2.1, 3.2, 3.2, "cow", 3.1], [2.3, 4.6, 3.0, "schnecke", 2.2], [6.5, 3.0, 3.1, "loewenjunges", 2.5], [10.5, 4.2, 2.7, "hen", 2.3]]
const CUSHION := Vector3(0, 0, 4.4)
const FREE_BUBBLES := 34

class Heap:
	var at := Vector3.ZERO
	var radius := 1.0
	var life := 1.0
	var wet := 0.0
	var balls: MultiMesh
	var node: MultiMeshInstance3D
	var spots: Array[Vector4] = []       ## place and radius of each ball
	var gone: Array[float] = []          ## it melts when the life falls below this
	var toy: RescueActor
	var bubble: MeshInstance3D
	var up := -1.0                       ## the way up in its bubble, 0 .. 1
	var high := Vector3.ZERO
	var popped := false
	var fall := -1.0
	var land := Vector3.ZERO
	var from := Vector3.ZERO

	func heart() -> Vector3:
		return at + Vector3(0, radius * 0.75, radius * 0.5)

var part := Part.FOAM

var _time := 0.0
var _part_time := 0.0
var _foam: ShaderMaterial
var _ball: SphereMesh
var _bubble_mat: ShaderMaterial
var _heaps: Array[Heap] = []
var _gate: Heap                  ## the foam in the gate and on the roof: shrinks with the rest
var _cushion: Heap
var _soap: Node3D
var _hiccup := 0.0
var _pig: RescueActor
var _jets: Array[WaterJet] = []
var _aim: Array[Vector3] = []
var _dry := 0.0
var _rest: Array[float] = []
var _was_left: Array[bool] = [false, false]
var _was_right: Array[bool] = [false, false]
var _idle := 0.0
var _free: MultiMeshInstance3D
var _free_at: Array[Vector4] = []        ## place and size
var _hats: Array[Node3D] = []
var _squash := 0.0

func build() -> void:
	super()
	_foam = ShaderMaterial.new()
	_foam.shader = load("res://assets/shaders/foam.gdshader")
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_ball.radial_segments = 24
	_ball.rings = 12
	_ball.material = _foam
	_bubble_mat = ShaderMaterial.new()
	_bubble_mat.shader = load("res://assets/shaders/bubble.gdshader")
	_bubble_mat.set_shader_parameter("noise_tex", load("res://assets/surfaces/noise.webp"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for k in HEAPS.size():
		var spec: Array = HEAPS[k]
		var h := _heap(Vector3(spec[0], 0, spec[1]), spec[2], BALLS, rng)
		h.toy = actor(spec[3], spec[4], h.at, -h.at.x * 0.04)
		_beard(h.toy)
		h.bubble = MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = h.toy.tall * 0.78
		ball.height = ball.radius * 2.0
		ball.radial_segments = 48
		ball.rings = 24
		ball.material = _bubble_mat
		h.bubble.mesh = ball
		h.bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.bubble.hide()
		add_child(h.bubble)
		h.high = Vector3(lerpf(-10.5, 10.5, k / float(HEAPS.size() - 1)), 7.4 + (2.6 if k % 2 else 0.0) + 1.2 * (1.0 - absf(k - 2.5) / 2.5), 3.4)
		_heaps.append(h)
	# In the gate, over the frame and on the roof.
	_gate = Heap.new()
	for k in 46:
		var a := rng.randf()
		if k < 24:
			_gate.spots.append(Vector4(rng.randf_range(-5.6, 5.6), rng.randf_range(0.3, 6.2) * (0.55 + 0.45 * a), rng.randf_range(-2.6, 1.0), rng.randf_range(1.1, 1.9)))
		else:
			_gate.spots.append(Vector4(rng.randf_range(-6.9, 6.9), 8.0 + rng.randf_range(-0.7, 0.5), rng.randf_range(-3.2, 0.7), rng.randf_range(0.7, 1.35)))
		_gate.gone.append(rng.randf_range(0.0, 0.8))
	_finish_heap(_gate)
	_cushion = _heap(CUSHION, 3.6, 34, rng)
	_cushion.life = 0.0
	_draw_heap(_cushion)
	_soap = model("soap", 1.5, Vector3(3.4, 8.3, -1.6))
	_soap.rotation = Vector3(0.1, -0.35, 0.42)
	_pig = actor(mission.caller, mission.caller_height, Vector3(-14.2, 0, 7.4), 0.75)
	_beard(_pig)
	if DisplayServer.get_name() != "headless":
		_build_free(rng)

func _heap(at: Vector3, radius: float, count: int, rng: RandomNumberGenerator) -> Heap:
	var h := Heap.new()
	h.at = at
	h.radius = radius
	for k in count:
		# Evenly over a dome, big balls low, small ones on top.
		var u := (k + 0.5) / count
		var a := k * 2.39996
		var y := u * 0.95
		var out := sqrt(maxf(0.0, 1.0 - y * y))
		var r := radius * rng.randf_range(0.26, 0.4) * lerpf(1.15, 0.75, u)
		h.spots.append(Vector4(at.x + cos(a) * out * radius * 0.78, maxf(r * 0.45, y * radius * 0.92), at.z + sin(a) * out * radius * 0.78, r))
		h.gone.append(clampf(u * 0.75 + rng.randf_range(-0.05, 0.12), 0.0, 0.88))
	h.spots.append(Vector4(at.x, radius * 0.35, at.z, radius * 0.72))
	h.gone.append(0.3)
	_finish_heap(h)
	return h

func _finish_heap(h: Heap) -> void:
	h.balls = MultiMesh.new()
	h.balls.transform_format = MultiMesh.TRANSFORM_3D
	h.balls.mesh = _ball
	h.balls.instance_count = h.spots.size()
	h.node = MultiMeshInstance3D.new()
	h.node.multimesh = h.balls
	h.node.custom_aabb = AABB(Vector3(-16, -1, -8), Vector3(32, 14, 18))
	add_child(h.node)
	_draw_heap(h)

func _draw_heap(h: Heap) -> void:
	for k in h.spots.size():
		var s := h.spots[k]
		var left := smoothstep(h.gone[k], h.gone[k] + 0.12, h.life) if h.life < 0.999 else 1.0
		var r := s.w * left * (1.0 + 0.05 * sin(_time * 1.7 + k * 1.9) + h.wet * 0.09 * sin(_time * 31.0 + k * 2.3))
		h.balls.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(r, 0.001)), Vector3(s.x, s.y * lerpf(0.75, 1.0, h.life), s.z)))
	h.node.visible = h.life > 0.0

## A beard and a hat of foam.
func _beard(toy: RescueActor) -> void:
	var t := toy.tall
	var chin := toy.front_at(0.0, 0.5)
	var tufts := [[Vector3(0, 1.0, 0.0), 0.17], [Vector3(-0.13, 0.97, 0.02), 0.11], [Vector3(0.13, 0.98, 0.0), 0.12], [Vector3(0.03, 1.13, 0), 0.1],
		[Vector3(0, 0.46, 0), 0.11], [Vector3(-0.12, 0.5, -0.02), 0.09], [Vector3(0.12, 0.5, -0.02), 0.09], [Vector3(0.02, 0.36, 0.0), 0.085], [Vector3(0, 0.27, 0.0), 0.05]]
	for k in tufts.size():
		var tuft := MeshInstance3D.new()
		tuft.mesh = _ball
		tuft.scale = Vector3.ONE * float(tufts[k][1]) * t
		var at: Vector3 = tufts[k][0] * t
		if k >= 4:
			at.z += chin.z * 0.94
		tuft.position = at
		toy.body.add_child(tuft)

## Soap bubbles that drift up everywhere.
func _build_free(rng: RandomNumberGenerator) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 12
	ball.material = _bubble_mat
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = ball
	many.instance_count = FREE_BUBBLES
	_free = MultiMeshInstance3D.new()
	_free.multimesh = many
	_free.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_free.custom_aabb = AABB(Vector3(-20, -2, -10), Vector3(40, 26, 30))
	add_child(_free)
	for k in FREE_BUBBLES:
		_free_at.append(Vector4(rng.randf_range(-13, 13), rng.randf_range(0, 18), rng.randf_range(-2, 9), rng.randf_range(0.14, 0.48)))

func picture() -> Array[Vector3]:
	return [Vector3(-9.6, 4.8, 17.5), Vector3(-9.0, 3.4, 4.5)]

func parking(index: int, count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, PI - side * 0.5), Vector3(side * (9.6 if count == 1 else 9.8), 0, 13.6))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var spot := parking(i, explorers.size())
		var side := signf(spot.origin.x)
		explorers[i].kart.visual.scale = Vector3.ONE * BIG
		var jet := WaterJet.new()
		jet.position = spot.origin + Vector3(-side * 3.4, 0, -1.4)
		add_child(jet)
		var cannon := (load(MODEL % "cannon") as PackedScene).instantiate() as Node3D
		jet.setup(cannon, explorers[i].color)
		ToyLook.apply(cannon, ToyLook.Kind.KART)
		_jets.append(jet)
		_aim.append(Vector3(side * 5.0, 2.4, 5.0))
		_rest.append(0.0)
		jet.target = _aim[i]
	stage.open(to_scene(Vector3(0, 9.0, 36)), to_scene(Vector3(0, 4.6, 0)), 42.0)
	stage.move(to_scene(Vector3(0, 9.4, 30)), to_scene(Vector3(0, 4.3, 1.0)), 44.0, 1.7)

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.FOAM:
			_tick_foam(delta)
		Part.FLOAT:
			if _part_time > 2.2:
				_go(Part.POP)
				_idle = 0.4
		Part.POP:
			_tick_pop(delta)
		Part.PARTY:
			if _part_time > 6.2:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _tick_foam(delta: float) -> void:
	_dry += delta
	for i in _jets.size():
		_jets[i].set_open(_part_time > 0.9)
		var hold := hand(i, delta)
		_rest[i] = 0.0 if absf(hold) > 0.15 else _rest[i] + delta
		var aim := _aim[i]
		var goal := _nearest(aim.x)
		var pull := clampf((goal.at.x - aim.x) * 2.5, -1.0, 1.0) if goal else 0.0
		var help := 0.4 if _rest[i] > 0.5 else 0.0
		if _dry > DRY_HELP:
			help = minf(1.6, 0.4 + (_dry - DRY_HELP) * 0.4)
		aim.x = clampf(aim.x + (hold + pull * help) * TURN * delta, -REACH, REACH)
		var heart := goal.heart() if goal else Vector3(0, 3, 4)
		aim.y = lerpf(aim.y, heart.y * (goal.life * 0.6 + 0.4 if goal else 1.0), 1.0 - exp(-7.0 * delta))
		aim.z = lerpf(aim.z, heart.z + 0.6, 1.0 - exp(-7.0 * delta))
		_aim[i] = aim
		_jets[i].target = aim
		if not _jets[i].open or _part_time < 1.4:
			continue
		for h in _heaps:
			if h.life > 0.0 and absf(h.at.x - aim.x) < WET:
				h.wet = 1.0
				_dry = 0.0
				h.life -= delta / HEAP_SECONDS
				if h.life <= 0.0:
					_release(h)
	var left := 0.0
	for h in _heaps:
		left += maxf(h.life, 0.0) / _heaps.size()
	_gate.life = minf(_gate.life, 0.12 + left * 0.88)
	if _heaps.all(func(h: Heap) -> bool: return h.life <= 0.0):
		_go(Part.FLOAT)
		for jet in _jets:
			jet.set_open(false)
		say("found", -2.0)
		stage.move(to_scene(Vector3(0, 8.0, 33)), to_scene(Vector3(0, 6.6, 1.0)), 44.0, 1.8)

func _nearest(x: float) -> Heap:
	var best: Heap = null
	for h in _heaps:
		if h.life > 0.0 and (best == null or absf(h.at.x - x) < absf(best.at.x - x)):
			best = h
	return best

## The foam is gone: the toy shakes itself, and a bubble takes it up.
func _release(h: Heap) -> void:
	h.life = 0.0
	h.up = 0.0
	h.bubble.show()
	h.from = h.at
	h.toy.wiggle()
	say("fizz", -4.0, randf_range(0.9, 1.2))
	say("giggle", -7.0, randf_range(0.95, 1.4))
	burst(h.heart(), Color.WHITE, 16, 0.3, 6.0, 0.7, -5.0)

## Every key pops one: left the leftmost, right the rightmost.
func _tick_pop(delta: float) -> void:
	_idle += delta
	_cushion.life = move_toward(_cushion.life, 1.0, delta * 1.4)
	var want := 0
	for i in steer.size():
		var left := steer[i] < -0.4
		var right := steer[i] > 0.4
		if left and not _was_left[i]:
			want = -1
		elif right and not _was_right[i]:
			want = 1
		_was_left[i] = left
		_was_right[i] = right
	if want == 0 and _idle > ALONE:
		want = -1 if randf() < 0.5 else 1
	var hanging := _heaps.filter(func(h: Heap) -> bool: return not h.popped)
	if want != 0 and not hanging.is_empty() and _part_time > 0.6:
		_idle = 0.0
		var h: Heap = hanging[0] if want < 0 else hanging[-1]
		h.popped = true
		h.fall = 0.0
		h.from = h.toy.position
		var n := _heaps.size() - hanging.size()
		var a := PI * (0.12 + 0.76 * n / float(_heaps.size() - 1))
		h.land = CUSHION + Vector3(-cos(a) * 9.6, 0, 1.2 + sin(a) * 2.6)
		h.bubble.hide()
		say("pop", 1.0, 0.8 + 0.1 * n)
		burst(h.toy.position + Vector3(0, h.toy.tall * 0.5, 0), Color("cfeeff"), 20, 0.16, 8.0, 0.6, -6.0)
	if hanging.is_empty() and _heaps.all(func(h: Heap) -> bool: return h.fall >= 1.0):
		_party()

func _party() -> void:
	_go(Part.PARTY)
	UiKit.play(self, "fanfare", -3.0)
	rain_confetti(self)
	for h in _heaps:
		h.toy.dancing = true
	_pig.dancing = true
	_gate.life = 0.0
	for e in explorers:
		e.kart.honk()
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	# The bottle slides down from the roof, one last hiccup.
	var from := _soap.position
	var tween := _soap.create_tween()
	tween.tween_method(func(s: float) -> void:
		_soap.position = from.lerp(Vector3(0.0, 0.0, 1.4), s) + Vector3(0, sin(s * PI) * 3.4, 0)
		_soap.rotation = Vector3(0.1, -0.35, 0.42).lerp(Vector3(TAU, 0, 0), s), 0.0, 1.0, 1.1)
	tween.tween_callback(func() -> void:
		say("boing", -2.0, 0.9)
		_hiccup = 0.6)
	stage.move(to_scene(Vector3(0, 6.6, 27)), to_scene(Vector3(0, 3.6, 1.5)), 44.0, 1.8)

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	for h in _heaps:
		h.wet = move_toward(h.wet, 0.0, delta * 4.0)
		if h.life > 0.0:
			_draw_heap(h)
		elif h.node.visible:
			h.node.hide()
		_draw_toy(h, delta)
	if _gate.life > 0.0 or _gate.node.visible:
		_draw_heap(_gate)
	if _cushion.life > 0.0:
		_squash = move_toward(_squash, 0.0, delta * 2.5)
		_draw_heap(_cushion)
		_cushion.node.scale = Vector3(1.0 + _squash * 0.12, 1.0 - _squash * 0.3, 1.0 + _squash * 0.12)
	_hiccup -= delta
	if _hiccup <= 0.0 and part != Part.DONE and is_inside_tree():
		_hiccup = randf_range(1.2, 2.2) if part != Part.PARTY else 1.3
		var tween := _soap.create_tween()
		tween.tween_property(_soap, "scale", Vector3(1.62, 1.36, 1.62), 0.09)
		tween.tween_property(_soap, "scale", Vector3(1.38, 1.7, 1.38), 0.12)
		tween.tween_property(_soap, "scale", Vector3.ONE * 1.5, 0.16)
		if not _jets.is_empty():
			say("pop", -13.0, 1.5)
		burst(_soap.position + _soap.basis.orthonormalized() * Vector3(0, 3.6, 0), Color("dff4ff"), 7, 0.2, 5.0, 1.1, 1.5)
	if _free:
		for k in _free_at.size():
			var s := _free_at[k]
			s.y += delta * (0.9 + s.w * 1.4)
			if s.y > 19.0:
				s.y = 0.3
			_free_at[k] = s
			var r := s.w * smoothstep(0.0, 2.0, s.y) * smoothstep(19.0, 17.5, s.y)
			_free.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(r, 0.001)), Vector3(s.x + sin(_time * 0.8 + k) * 0.9, s.y, s.z + cos(_time * 0.6 + k * 2.0) * 0.6)))

func _draw_toy(h: Heap, delta: float) -> void:
	var toy := h.toy
	if h.life > 0.0:
		# Only its hat looks out, now and then its eyes.
		toy.position = h.at + Vector3(0, minf(0.0, h.radius * 0.95 - toy.tall) + 0.25 * maxf(0.0, sin(_time * 1.3 + h.at.x)), 0)
		return
	if h.fall >= 1.0:
		return
	if h.popped:
		var before := h.fall
		h.fall = minf(1.0, h.fall + delta / 1.35)
		var s := h.fall
		if s < 0.52:
			# Down into the cushion ...
			var t := s / 0.52
			toy.position = h.from.lerp(CUSHION + Vector3(0, 2.4, 0), t) + Vector3(0, sin(t * PI) * 1.2 - 0.0, 0)
			toy.body.rotation.x = -t * TAU
		else:
			# ... and off it with a bounce to its place.
			if before < 0.52:
				_squash = 1.0
				toy.body.rotation.x = 0.0
				say("plop", 0.0, randf_range(0.8, 1.1))
				say("giggle", -5.0, randf_range(1.0, 1.4))
				burst(CUSHION + Vector3(0, 2.6, 0.6), Color.WHITE, 18, 0.32, 7.5, 0.8, -8.0)
			var t := (s - 0.52) / 0.48
			toy.position = (CUSHION + Vector3(0, 2.4, 0)).lerp(h.land, t) + Vector3(0, sin(t * PI) * 2.6, 0)
			toy.rotation.y = -h.land.x * 0.04
		if s >= 1.0:
			toy.position = h.land
		return
	if h.up >= 0.0:
		h.up = minf(1.0, h.up + delta / 2.4)
		var s := smoothstep(0.0, 1.0, h.up)
		var grow := smoothstep(0.0, 0.3, h.up)
		toy.position = h.at.lerp(h.high, s) + Vector3(sin(_time * 0.9 + h.at.x) * 0.35, sin(_time * 1.4 + h.at.x * 2.0) * 0.3, 0) * s
		toy.body.rotation.z = sin(_time * 1.1 + h.at.x) * 0.22 * s
		h.bubble.position = toy.position + Vector3(0, toy.tall * 0.52, 0)
		h.bubble.scale = Vector3.ONE * maxf(0.01, grow) * (1.0 + 0.02 * sin(_time * 5.0 + h.at.x))

func leave() -> void:
	super()
	sweep_confetti()
	for jet in _jets:
		jet.queue_free()
	_jets.clear()
	for h in _heaps:
		h.toy.stop_dancing()
	_pig.stop_dancing()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
