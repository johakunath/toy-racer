class_name NeckJob extends RescueJob
## The fire engine's job: the ladder of the climbing tower is broken and the toys cannot get down. The
## fire engine fills a paddling pool, and the brachiosaurus lends his long neck: left and right walk
## him along the tower, whoever stands above his head hops on and slides down neck, back and tail,
## through the air and into the pool. A second player pushes the pool, otherwise it comes by itself;
## whoever misses it bounces off the grass into it. The last one is the T-Rex, and he splashes
## everybody out again. Left alone the brachiosaurus walks by himself.

enum Part { FILL, SLIDE, KING, SPLASH, PARTY, DONE }
enum Rider { WAITS, HOPS, SLIDES, FLIES, BOUNCES, SWIMS, OUT }

const BIG := 2.9
const SIZE := 0.4                ## of the brachiosaurus (15 m long)
const DECK := 8.2                ## as in tools/blender/build_dino_toys.py
const TOWER_Z := -9.4
const WALK_Z := 2.6              ## where his feet go
const REACH := 4.9               ## he walks this far to each side
const MOVE := 6.5                ## metres a second
const NEAR := 0.75
const EVERY := 0.95              ## seconds between two riders
const POOL_Z := 13.2
const POOL_R := 3.1
const WATER := 1.35              ## its height when full
const BOW := 0.74                ## radians his neck leans over to the deck
const TAIL_DOWN := -0.2
const TOYS := ["hase", "loewenjunges", "frog", "katze", "hedgehog", "schnecke", "duckling", "robbe"]
## The way down in the model's metres: the back of the neck (it moves with the neck) ...
const NAPE: Array[Vector3] = [Vector3(0, 27.4, 12.6), Vector3(0, 26.6, 11.4), Vector3(0, 23.8, 10.7), Vector3(0, 20.5, 9.9), Vector3(0, 18.4, 8.8)]
## ... his back ...
const BACK: Array[Vector3] = [Vector3(0, 16.9, 6.6), Vector3(0, 15.3, 4.0), Vector3(0, 14.3, 1.0), Vector3(0, 14.0, -2.6), Vector3(0, 13.7, -6.2)]
## ... and the tail, up to where they fly off.
const TAIL: Array[Vector3] = [Vector3(0, 13.4, -9.6), Vector3(0, 12.6, -12.4), Vector3(0, 11.6, -14.2)]

class Toy:
	var actor: RescueActor
	var state := Rider.WAITS
	var x := 0.0
	var time := 0.0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var seat := 0                ## its place in the pool
	var king := false

var part := Part.FILL

var _time := 0.0
var _part_time := 0.0
var _brachio: Node3D
var _body: Node3D
var _neck: Node3D
var _neck_rest: Transform3D
var _tail: Node3D
var _tail_rest: Transform3D
var _x := 0.0
var _speed := 0.0
var _bow := 0.0
var _sag := 0.0
var _dry := 0.0
var _rest := 0.0
var _toys: Array[Toy] = []
var _king: Toy
var _swimming := 0
var _slid := 0
var _pool: Node3D
var _pool_x := 0.0
var _pool_speed := 0.0
var _water: MeshInstance3D
var _wave := 0.0
var _jets: Array[WaterJet] = []
var _engines: Array[KartVisual] = []
var _done_up := false

func build() -> void:
	super()
	model("climbtower", 1.0, Vector3(0, 0, TOWER_Z))
	_brachio = Node3D.new()
	add_child(_brachio)
	_body = (load("res://assets/models/dinos/brachio.glb") as PackedScene).instantiate() as Node3D
	_body.scale = Vector3.ONE * SIZE
	_brachio.add_child(_body)
	ToyLook.apply(_body, ToyLook.Kind.DRIVER)
	_neck = _body.find_child("neck", true, false) as Node3D
	_neck_rest = _neck.transform
	_tail = _body.find_child("tail", true, false) as Node3D
	_tail_rest = _tail.transform
	_brachio.position = Vector3(0, 0, WALK_Z)
	_brachio.rotation.y = PI
	for k in TOYS.size():
		var toy := Toy.new()
		toy.x = -REACH + 2.0 * REACH * k / (TOYS.size() - 1)
		toy.actor = actor(TOYS[k], 1.55, Vector3(toy.x, DECK, TOWER_Z + 0.75), 0.0)
		toy.seat = k
		_toys.append(toy)
	_king = Toy.new()
	_king.king = true
	_king.actor = actor("trex", 3.5, Vector3(0, -8, TOWER_Z - 4.0), 0.0)
	_king.actor.hide()
	_pool = Node3D.new()
	add_child(_pool)
	_pool.position = Vector3(0, 0, POOL_Z)
	model("pool", 0.95, Vector3.ZERO, _pool)
	_water = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = POOL_R
	disc.bottom_radius = POOL_R
	disc.height = 0.04
	disc.radial_segments = 48
	_water.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.68, 0.95, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic_specular = 0.8
	_water.material_override = mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.add_child(_water)
	_water.position.y = 0.15

func picture() -> Array[Vector3]:
	return [Vector3(-10.5, 8.2, 9.5), Vector3(-0.2, 7.9, -5.0)]

func parking(index: int, count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	assert(count > 0)
	return Transform3D(Basis(Vector3.UP, -side * 0.55), Vector3(side * 11.0, 0, 9.5))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var spot := parking(i, explorers.size())
		var engine := double(i, BIG)
		engine.transform = Transform3D(spot.basis.scaled(Vector3.ONE * BIG), spot.origin)
		_engines.append(engine)
		var side := signf(spot.origin.x)
		var jet := WaterJet.new()
		jet.position = spot.origin + Vector3(-side * 2.6, 0, 1.6)
		add_child(jet)
		var cannon := (load(MODEL % "cannon") as PackedScene).instantiate() as Node3D
		jet.setup(cannon, explorers[i].color)
		jet.target = Vector3(-side * -0.6, 0.6, POOL_Z)
		_jets.append(jet)
	stage.open(to_scene(Vector3(-13, 9.0, 28)), to_scene(Vector3(0, 3.6, 4)), 42.0)
	stage.move(to_scene(Vector3(0, 13.0, 33.5)), to_scene(Vector3(0, 5.0, 0.5)), 38.0, 2.6)

# --- The slide -------------------------------------------------------------------------------

## The point at a share of the way down, in this scene's space.
func _way_down(s: float) -> Vector3:
	var pts := PackedVector3Array()
	var neck := _neck.transform * _neck_rest.affine_inverse()
	for p in NAPE:
		pts.append(neck * p)
	pts.append_array(PackedVector3Array(BACK))
	var tail := _tail.transform * _tail_rest.affine_inverse()
	for p in TAIL:
		pts.append(tail * p)
	var at := clampf(s, 0.0, 1.0) * (pts.size() - 1)
	var k := mini(int(at), pts.size() - 2)
	var before := pts[maxi(0, k - 1)]
	var after := pts[mini(pts.size() - 1, k + 2)]
	return _brachio.transform * (_body.transform * pts[k].cubic_interpolate(pts[k + 1], before, after, at - k))

func _seat_in(toy: Toy) -> Vector3:
	if toy.king:
		return Vector3(0, WATER - 1.1, 0)
	var a := TAU * toy.seat / TOYS.size() + 0.3
	return Vector3(cos(a) * 2.05, WATER - 0.62, sin(a) * 1.9)

# --- What happens ----------------------------------------------------------------------------

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.FILL:
			for jet in _jets:
				jet.set_open(_part_time > 0.5 and _part_time < 3.4)
			_water.position.y = lerpf(0.15, WATER, smoothstep(0.8, 3.4, _part_time))
			if _part_time > 3.6:
				_go(Part.SLIDE)
				say("dino", -5.0, 0.8)
		Part.SLIDE:
			_walk(delta)
			_push(delta)
			_invite(delta)
			if _swimming >= TOYS.size() and _toys.all(func(t: Toy) -> bool: return t.state == Rider.SWIMS):
				_go(Part.KING)
				_king_comes()
		Part.KING:
			_walk(delta)
			_push(delta)
			if _part_time > 2.2:
				_invite(delta)
			if _king.state == Rider.SWIMS:
				_big_splash()
		Part.SPLASH:
			if _part_time > 2.4:
				_party()
		Part.PARTY:
			if _part_time > 5.2:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

## Who is nearest to his head and still up there?
func _next_toy() -> Toy:
	if part == Part.KING:
		return _king if _king.state == Rider.WAITS else null
	var best: Toy = null
	for toy in _toys:
		if toy.state == Rider.WAITS and (best == null or absf(toy.x - _x) < absf(best.x - _x)):
			best = toy
	return best

func _walk(delta: float) -> void:
	_dry += delta
	var toy := _next_toy()
	var off := (toy.x - _x) * 0.6 if toy else 0.0
	var want := helped(0, off, maxf(_dry - 1.0, 0.0), delta)
	_speed = lerpf(_speed, clampf(want, -1.0, 1.0) * MOVE, 1.0 - exp(-6.0 * delta))
	var before := _x
	_x = clampf(_x + _speed * delta, -REACH - 0.6, REACH + 0.6)
	if int(floorf(before / 1.6)) != int(floorf(_x / 1.6)):
		say("rock", -15.0, 0.7)

## The second player has the pool; alone it follows the tail.
func _push(delta: float) -> void:
	var goal := _x
	if explorers.size() < 2:
		_pool_x = lerpf(_pool_x, goal, 1.0 - exp(-4.0 * delta))
		return
	var want := helped(1, (goal - _pool_x) * 0.7, 0.0, delta)
	_pool_speed = lerpf(_pool_speed, clampf(want, -1.0, 1.0) * MOVE * 1.15, 1.0 - exp(-7.0 * delta))
	_pool_x = clampf(_pool_x + _pool_speed * delta, -REACH - 2.0, REACH + 2.0)

func _invite(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	var toy := _next_toy()
	if toy == null or _rest > 0.0 or absf(toy.x - _x) > (1.2 if toy.king else NEAR):
		return
	_rest = EVERY
	_dry = 0.0
	toy.state = Rider.HOPS
	toy.time = 0.0
	toy.from = toy.actor.position
	say("whistle", -12.0, 1.3)

func _king_comes() -> void:
	_king.x = clampf(-_x * 0.6, -2.5, 2.5)
	_king.actor.show()
	_king.actor.position = Vector3(_king.x, 0.5, TOWER_Z - 4.5)
	_king.actor.hop_to(Vector3(_king.x, DECK, TOWER_Z + 0.55), 6.0, 1.3, false)
	say("boing", -2.0, 0.6)
	var land := create_tween()
	land.tween_interval(1.3)
	land.tween_callback(func() -> void:
		say("dino", 0.0, 0.7)
		say("rock", -2.0, 0.6)
		_sag = 0.5)

func _tick_toy(toy: Toy, delta: float) -> void:
	var a := toy.actor
	toy.time += delta
	match toy.state:
		Rider.WAITS:
			if not toy.king:
				# They wave: here!
				a.position.y = DECK + maxf(0.0, sin(_time * 5.0 + toy.x * 2.0)) * 0.22
		Rider.HOPS:
			var s := minf(1.0, toy.time / 0.5)
			a.position = toy.from.lerp(_way_down(0.0), s) + Vector3(0, sin(s * PI) * (1.6 if toy.king else 1.1), 0)
			if s >= 1.0:
				toy.state = Rider.SLIDES
				toy.time = 0.0
				if toy.king:
					_sag = 1.0
					say("boing", -1.0, 0.6)
				else:
					say("slide", -6.0, 1.0 + 0.05 * _slid)
				_slid += 1
		Rider.SLIDES:
			var long := 2.3 if toy.king else 1.75
			var s := minf(1.0, toy.time / long)
			s = lerpf(s, s * s, 0.45)
			var at := _way_down(s)
			var ahead := _way_down(minf(1.0, s + 0.04)) - _way_down(maxf(0.0, s - 0.04))
			a.position = at
			a.rotation = Vector3(-atan2(ahead.y, Vector2(ahead.x, ahead.z).length()) * 0.7 - 0.25, atan2(ahead.x, ahead.z), 0.22 * sin(toy.time * 9.0))
			if s >= 1.0:
				toy.state = Rider.FLIES
				toy.time = 0.0
				toy.from = at
				toy.to = Vector3(_x, WATER, POOL_Z)
				say("giggle", -7.0, 1.0 + 0.06 * (toy.seat % 4))
		Rider.FLIES:
			var s := minf(1.0, toy.time / 0.75)
			a.position = toy.from.lerp(toy.to, s) + Vector3(0, sin(s * PI) * 2.6, 0)
			a.rotation = Vector3(-TAU * s, 0, 0)
			if s >= 1.0:
				if absf(toy.to.x - _pool_x) < POOL_R - 0.3:
					_plop(toy)
				else:
					# Beside it: the grass is soft, and up again.
					toy.state = Rider.BOUNCES
					toy.time = 0.0
					toy.from = toy.to
					say("boing", -2.0, 1.1)
					burst(toy.to, Color("6cc04a"), 10, 0.12, 4.0, 0.6)
		Rider.BOUNCES:
			var s := minf(1.0, toy.time / 0.8)
			a.position = toy.from.lerp(Vector3(_pool_x, WATER, POOL_Z), s) + Vector3(0, sin(s * PI) * 4.2, 0)
			a.rotation = Vector3(0, 0, TAU * s)
			if s >= 1.0:
				_plop(toy)
		Rider.SWIMS:
			var seat := _seat_in(toy)
			var s := minf(1.0, toy.time / 0.6)
			var dive := -0.9 * sin(s * PI) * (1.0 - s)
			a.position = _pool.position + (toy.from - _pool.position).lerp(seat, s) + Vector3(0, dive + 0.09 * sin(_time * 3.0 + toy.seat * 1.7) + _wave * 0.4 * sin(_time * 11.0 + toy.seat), 0)
			a.rotation = Vector3(0, atan2(seat.x, seat.z + 3.0) if not toy.king else 0.0, 0.08 * sin(_time * 2.4 + toy.seat))

func _plop(toy: Toy) -> void:
	toy.state = Rider.SWIMS
	toy.time = 0.0
	toy.from = Vector3(clampf(toy.to.x, _pool_x - 2.0, _pool_x + 2.0), WATER - 0.4, POOL_Z)
	_wave = 1.0
	say("splash", -3.0, 0.8 if toy.king else 1.15)
	burst(Vector3(toy.from.x, WATER + 0.1, POOL_Z), Color("9bdcff"), 26, 0.16, 8.0, 1.0)
	burst(Vector3(toy.from.x, WATER + 0.1, POOL_Z), Color("ffffff"), 14, 0.11, 10.0, 1.0)
	if not toy.king:
		_swimming += 1
		say("star", -8.0, 0.8 + 0.08 * _swimming)

## The T-Rex is in: everybody else is out, high through the air.
func _big_splash() -> void:
	_go(Part.SPLASH)
	_wave = 1.6
	say("splash", 2.0, 0.6)
	say("found", -4.0)
	for k in 5:
		var a := TAU * k / 5.0
		burst(Vector3(_pool_x + cos(a) * 1.8, WATER, POOL_Z + sin(a) * 1.8), Color("9bdcff") if k % 2 else Color("ffffff"), 40, 0.24, 14.0, 1.6)
	create_tween().tween_property(_water, "position:y", 0.55, 0.5)
	for toy in _toys:
		toy.state = Rider.OUT
		var k := toy.seat
		var side := -1.0 if k % 2 else 1.0
		var to := Vector3(_pool_x + side * (4.6 + 1.7 * (k / 4)) , 0, POOL_Z - 2.2 + 2.6 * (k / 2 % 2))
		toy.actor.rotation = Vector3.ZERO
		toy.actor.hop_to(to, 7.0 + 0.5 * k, 1.3 + 0.05 * k, false)
		var turn := toy.actor.create_tween()
		turn.tween_property(toy.actor.body, "rotation:x", TAU, 1.3).from(0.0)
	stage.move(to_scene(Vector3(_pool_x * 0.6, 8.6, 30.0)), to_scene(Vector3(_pool_x * 0.7, 4.4, 4.0)), 40.0, 1.6)

func _party() -> void:
	_go(Part.PARTY)
	UiKit.play(self, "fanfare", -3.0)
	rain_confetti(self)
	for toy in _toys:
		toy.actor.body.rotation = Vector3.ZERO
		toy.actor.dancing = true
	for e in explorers:
		e.kart.honk()
	for engine in _engines:
		if engine.driver:
			engine.driver.set_cheering(true)
	_done_up = true

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_wave = maxf(0.0, _wave - delta * 0.9)
	_sag = maxf(0.0, _sag - delta * 0.45)
	# He bows his neck to the deck, and looks up when nobody comes.
	var busy := part == Part.SLIDE or (part == Part.KING and _part_time > 1.2)
	var riding := _toys.any(func(t: Toy) -> bool: return t.state in [Rider.HOPS, Rider.SLIDES]) or _king.state in [Rider.HOPS, Rider.SLIDES]
	var bow := BOW + 0.03 * sin(_time * 2.2) if busy or riding else (0.30 if part == Part.FILL else 0.05)
	if busy and not riding and _next_toy() and absf(_next_toy().x - _x) > 2.2:
		bow = BOW * 0.72
	_bow = lerpf(_bow, bow + 0.07 * _sag, 1.0 - exp(-4.0 * delta))
	var nod := 0.10 * sin(_time * 7.0) if _done_up else 0.0
	var look := 0.0 if busy or riding else 0.35 * sin(_time * 0.7)
	_neck.transform = _neck_rest * Transform3D(Basis.from_euler(Vector3(_bow + nod, look, 0.03 * sin(_time * 3.0))), Vector3.ZERO)
	_tail.transform = _tail_rest * Transform3D(Basis.from_euler(Vector3(TAIL_DOWN, 0.05 * sin(_time * 1.6) if not riding else 0.0, 0)), Vector3.ZERO)
	var step := absf(sin(_x * 2.2)) * 0.22 * minf(1.0, absf(_speed) / 2.0)
	_body.scale = Vector3(1.0 + 0.05 * _sag, 1.0 - 0.09 * _sag * (0.6 + 0.4 * sin(_time * 14.0)) + 0.006 * sin(_time * 1.8), 1.0) * SIZE
	_brachio.position = Vector3(_x, step + (absf(sin(_time * 4.4)) * 0.5 if _done_up else 0.0), WALK_Z)
	_brachio.rotation.z = 0.035 * sin(_x * 2.2) * minf(1.0, absf(_speed) / 2.0)
	if part >= Part.SPLASH:
		# He turns round to see what that was.
		_brachio.rotation.y = lerp_angle(_brachio.rotation.y, 0.5, 1.0 - exp(-1.8 * delta))
	_pool.position = Vector3(_pool_x, 0, POOL_Z)
	_water.rotation = Vector3(0.03 * _wave * sin(_time * 9.0), 0, 0.03 * _wave * cos(_time * 8.0))
	for toy in _toys:
		if toy.state != Rider.OUT:
			_tick_toy(toy, delta)
	if _king.actor.visible and (_king.state != Rider.WAITS or part >= Part.SPLASH):
		_tick_toy(_king, delta)
	if _done_up:
		_king.actor.position.y += absf(sin(_time * 5.0)) * 0.5

func leave() -> void:
	super()
	sweep_confetti()
	_done_up = false
	for jet in _jets:
		jet.queue_free()
	_jets.clear()
	_engines.clear()
	for toy in _toys:
		toy.actor.stop_dancing()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
