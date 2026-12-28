class_name CatchJob extends RescueJob
## The bin lorry's job: the big green container is so full that it has the hiccups. Each "hick" throws
## something out: banana peels, fish bones, an old boot. Each player drives his lorry left and right
## and catches it with the mouth on its roof. What falls beside it bounces and hops in after all.
## The last hiccup is a baby dinosaur with a banana peel for a hat. And then the lorry burps.

enum Part { CATCH, SURPRISE, BURP, DONE }

const BIG := 2.9
const LANE := 4.6                ## z the lorries drive on
const SIDE := 9.5                ## as far as they go
const SPEED := 9.5               ## metres a second
const MOUTH := Vector3(0, 2.7, -1.16)    ## of the lorry's own space, already big
const NEAR := 1.7                ## caught within this
const FLIGHT := 2.1              ## seconds in the air
const HIGH := 7.5
const BIN := 1.2                 ## of the container model
const LID := 3.9                 ## where things leave the container
const BOX := Vector3(0, 0, -4.2)
const PIECES := ["banana", "carton", "fish", "core", "paper", "boot", "sock", "can"]
const PER_PLAYER := 9
const FIND_MODEL := "res://assets/models/finds/%s.glb"

class Piece:
	var node: Node3D
	var from: Vector3
	var to: Vector3
	var time := 0.0
	var flight := FLIGHT
	var high := HIGH
	var who := 0
	var second := false
	var spin := Vector3.ZERO
	var ring: MeshInstance3D

class Lorry:
	var visual: KartVisual
	var x := 0.0
	var speed := 0.0
	var facing := 1.0
	var gulp := 0.0
	var eaten := 0
	var lo := -SIDE
	var hi := SIDE

var part := Part.CATCH

var _time := 0.0
var _part_time := 0.0
var _dry := 0.0
var _box: Node3D
var _lids: Array[Node3D] = []
var _hick := 0.0                 ## the container's jump, 1 .. 0
var _swell := 0.0                ## it takes a breath before
var _wait := 1.6
var _thrown := 0
var _pieces: Array[Piece] = []
var _lorries: Array[Lorry] = []
var _friends: Array[RescueActor] = []
var _guest: RescueActor
var _burped := 0
var _rng := RandomNumberGenerator.new()

func build() -> void:
	super()
	_rng.seed = 77
	_box = Node3D.new()
	_box.position = BOX
	add_child(_box)
	var bin := model("container", BIN, Vector3.ZERO, _box)
	for id: String in ["lid-left", "lid-right"]:
		_lids.append(bin.find_child(id, true, false) as Node3D)
	_friends.append(actor(mission.caller, mission.caller_height, BOX + Vector3(-6.0, 0, 1.2), 0.5))
	_friends.append(actor("schnecke", 2.2, BOX + Vector3(5.2, 0, 1.6), -0.6))
	_friends.append(actor("hase", 3.2, BOX + Vector3(7.8, 0, 0.4), -0.7))
	_guest = actor(mission.guest, mission.guest_height, Vector3.ZERO)
	_guest.visible = false
	# What it has thrown out already.
	for k in 5:
		var one := _make(PIECES[k])
		one.position = Vector3([-4.2, -2.9, 3.3, 4.6, 2.2][k], 0.1, BOX.z + [2.6, 3.4, 3.0, 2.4, 3.8][k])
		one.rotation = Vector3([1.3, 0, 1.5, 0.4, 0][k], k * 1.7, 0)

func _make(id: String) -> Node3D:
	if ResourceLoader.exists(MODEL % id):
		return model(id, 1.75)
	var found := (load(FIND_MODEL % id) as PackedScene).instantiate() as Node3D
	var holder := Node3D.new()
	holder.add_child(found)
	add_child(holder)
	ToyLook.apply(holder, ToyLook.Kind.KART)
	var box := AABB()
	for mi: MeshInstance3D in found.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(RescueActor._chain(mi, holder) * mi.get_aabb())
	found.scale *= 1.7 / maxf(0.01, box.get_longest_axis_size())
	return holder

func picture() -> Array[Vector3]:
	return [Vector3(-1.8, 5.2, 11.5), Vector3(-0.6, 2.2, BOX.z)]

func parking(index: int, count: int) -> Transform3D:
	var x := 0.0 if count == 1 else (-4.4 if index == 0 else 4.4)
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, LANE))

func start() -> void:
	super()
	_part_time = 0.0
	for i in explorers.size():
		var lorry := Lorry.new()
		lorry.visual = double(i, BIG)
		lorry.x = parking(i, explorers.size()).origin.x
		if explorers.size() > 1:
			lorry.lo = -SIDE if i == 0 else 1.6
			lorry.hi = -1.6 if i == 0 else SIDE
		_lorries.append(lorry)
	# Close and wide: from 20 m on the camera would stand in the toy shop across the street.
	stage.open(to_scene(Vector3(-5.0, 8.6, 17.0)), to_scene(Vector3(-1.0, 4.4, 0)), 54.0)
	stage.move(to_scene(Vector3(0, 6.2, 17.6)), to_scene(Vector3(0, 3.9, 0.5)), 54.5, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.CATCH:
			_dry += delta
			_tick_box(delta)
			for i in _lorries.size():
				_steer(i, delta)
			for piece: Piece in _pieces.duplicate():
				_fly(piece, delta)
			if _thrown >= _goal() and _pieces.is_empty():
				_surprise()
		Part.SURPRISE:
			if _part_time > 4.2:
				_burp()
		Part.BURP:
			if _burped < _lorries.size() and _part_time > _burped * 1.1:
				_burp_one(_lorries[_burped])
				_burped += 1
			if _part_time > 6.4:
				part = Part.DONE
				finished = true

func _goal() -> int:
	return PER_PLAYER * _lorries.size()

# --- The container ---------------------------------------------------------------------------

func _tick_box(delta: float) -> void:
	if _thrown >= _goal():
		return
	_wait -= delta
	_swell = clampf(1.0 - _wait / 0.55, 0.0, 1.0)
	if _wait > 0.0:
		return
	_wait = 2.35 if _lorries.size() < 2 else 1.35
	_hick = 1.0
	_swell = 0.0
	say("boing", -7.0, 1.7)
	var piece := Piece.new()
	piece.who = _thrown % _lorries.size()
	var lorry := _lorries[piece.who]
	piece.node = _make(PIECES[_thrown % PIECES.size()])
	piece.from = BOX + Vector3(0, LID, 0)
	# Not where the lorry stands, but never far.
	var x := _mouth(lorry).x + _rng.randf_range(2.8, 6.2) * (1.0 if _rng.randf() < 0.5 else -1.0)
	if x < lorry.lo + 0.6 or x > lorry.hi - 0.6:
		x = 2.0 * _mouth(lorry).x - x
	piece.to = Vector3(clampf(x, lorry.lo + 0.6, lorry.hi - 0.6), MOUTH.y, LANE)
	piece.spin = Vector3(_rng.randf_range(2, 5), _rng.randf_range(-3, 3), _rng.randf_range(2, 5))
	piece.ring = _ring(explorers[piece.who].color)
	piece.ring.position = Vector3(piece.to.x, 0.4, LANE)
	_pieces.append(piece)
	_thrown += 1

## Where it will come down: a ring on the ground in the player's colour.
func _ring(color: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.25
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = paint
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return ring

# --- Catching --------------------------------------------------------------------------------

func _mouth(lorry: Lorry) -> Vector3:
	return Vector3(lorry.x + MOUTH.z * lorry.facing, MOUTH.y, LANE)

func _steer(i: int, delta: float) -> void:
	var lorry := _lorries[i]
	var off := 0.0
	for piece in _pieces:
		if piece.who == i:
			off = piece.to.x - _mouth(lorry).x
			break
	# Kids get a good share of help: the pull starts at once and grows when nothing was caught.
	var want := helped(i, off * 0.45, maxf(_dry, 3.6 if explorers[i].assist.kid and absf(off) > 0.8 else 0.0), delta)
	lorry.speed = lerpf(lorry.speed, clampf(want, -1.0, 1.0) * SPEED, 1.0 - exp(-7.0 * delta))
	var before := lorry.x
	lorry.x = clampf(lorry.x + lorry.speed * delta, lorry.lo - MOUTH.z * lorry.facing * 0.0, lorry.hi)
	if lorry.x == before:
		lorry.speed = 0.0

func _fly(piece: Piece, delta: float) -> void:
	piece.time += delta
	var s := clampf(piece.time / piece.flight, 0.0, 1.0)
	var lorry := _lorries[piece.who]
	if piece.second:       # it comes to the lorry now, wherever that is
		piece.to = _mouth(lorry)
	piece.node.position = piece.from.lerp(piece.to, s) + Vector3.UP * 4.0 * s * (1.0 - s) * piece.high
	piece.node.rotation += piece.spin * delta
	if piece.ring:
		piece.ring.scale = Vector3.ONE * (1.5 - 0.6 * s + 0.06 * sin(_time * 12.0))
	if s < 1.0:
		return
	if piece.ring:
		piece.ring.queue_free()
		piece.ring = null
	if piece.second or absf(_mouth(lorry).x - piece.to.x) < NEAR:
		_dry = 0.0
		lorry.gulp = 1.0
		lorry.eaten += 1
		say("munch", 0.0, randf_range(0.9, 1.15))
		UiKit.play(self, "star", -14.0)
		burst(_mouth(lorry), Color("ffe08a"), 9, 0.14, 4.0, 0.6)
		piece.node.queue_free()
		_pieces.erase(piece)
	else:
		# Beside it: a bounce on the ground, and in after all.
		say("boing", -5.0, 1.2)
		burst(Vector3(piece.to.x, 0.3, LANE), Color("d9cba5"), 6, 0.16, 3.0, 0.5)
		piece.second = true
		piece.from = piece.node.position
		piece.time = 0.0
		piece.flight = 0.95
		piece.high = 3.4

# --- The end ---------------------------------------------------------------------------------

func _surprise() -> void:
	part = Part.SURPRISE
	_part_time = 0.0
	stage.move(to_scene(Vector3(0, 5.8, 17.0)), to_scene(Vector3(0, 3.3, 0.5)), 50.5, 1.2)
	get_tree().create_timer(1.0, false).timeout.connect(func() -> void:
		_hick = 1.6
		say("boing", 0.0, 0.8)
		say("dino", -5.0, 2.0)
		_guest.visible = true
		_guest.position = BOX + Vector3(0, LID, 0)
		var hat := model("banana", 1.5, Vector3(0, _guest.tall * 0.84, _guest.tall * 0.1), _guest.body)
		hat.rotation.z = 0.15
		_guest.hop_to(Vector3(0, 0, 1.4), 4.6, 1.1, false)
		get_tree().create_timer(1.15, false).timeout.connect(func() -> void:
			say("giggle", 0.0)
			say("pop", -4.0)
			_guest.dancing = true
			for friend in _friends:
				friend.wiggle(1.2)))

func _burp() -> void:
	part = Part.BURP
	_part_time = 0.0

func _burp_one(lorry: Lorry) -> void:
	say("burp", 3.0, 1.0 if _burped == 0 else 0.8)
	lorry.gulp = 2.2
	for k in 4:
		get_tree().create_timer(0.12 + k * 0.17, false).timeout.connect(func() -> void:
			burst(_mouth(lorry), Color("a8e05a"), 9, 0.42, 6.0, 1.5, 1.5))
	get_tree().create_timer(1.25, false).timeout.connect(func() -> void:
		say("giggle", 0.0, 0.9)
		for friend in _friends:
			friend.dancing = true
		if _burped >= _lorries.size() and _confetti.is_empty():
			UiKit.play(self, "fanfare", -5.0)
			rain_confetti(self)
			for one in _lorries:
				if one.visual.driver:
					one.visual.driver.set_cheering(true))

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	_hick = maxf(0.0, _hick - delta * 2.4)
	var up := sin(minf(_hick, 1.0) * PI)
	_box.position = BOX + Vector3(0, up * 0.7, 0)
	_box.scale = Vector3(1.0 + 0.07 * _swell - 0.05 * up, 1.0 - 0.12 * _swell + 0.12 * up, 1.0 + 0.07 * _swell - 0.05 * up)
	var flap := maxf(up, 0.1 + 0.06 * sin(_time * 5.0))
	for lid in _lids:
		lid.rotation.x = -1.15 * flap
	for k in _lorries.size():
		var lorry := _lorries[k]
		if part >= Part.SURPRISE:      # they come together beside the container for the finale
			var goal := (-7.0 if k == 0 else 7.6) if _lorries.size() == 2 else 6.0
			lorry.speed = lerpf(lorry.speed, clampf((goal - lorry.x) * 1.2, -1.0, 1.0) * SPEED * 0.7, 1.0 - exp(-6.0 * delta))
			lorry.x += lorry.speed * delta
		_draw_lorry(lorry, delta)

func _draw_lorry(lorry: Lorry, delta: float) -> void:
	lorry.gulp = maxf(0.0, lorry.gulp - delta * 2.4)
	var twin := lorry.visual
	var bump := sin(minf(lorry.gulp, 1.0) * PI) * (1.6 if part == Part.BURP else 1.0)
	var full := 1.0 + 0.012 * lorry.eaten
	twin.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(BIG * Vector3(full + 0.1 * bump, full - 0.14 * bump, 1.0 + 0.04 * bump)), Vector3(lorry.x, 0, LANE))
	twin.rotate_object_local(Vector3.RIGHT, -clampf(lorry.speed / SPEED, -1, 1) * 0.05)
	roll(twin, lorry.speed * delta)
	if twin.driver:
		twin.driver.animate(delta, 0.0, absf(lorry.speed) / SPEED * 0.6, 0.0)

func leave() -> void:
	super()
	sweep_confetti()
	_lorries.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
