class_name HidePlace extends Node3D
## A hiding place of "Verstecken": a box, a barrel, a bush ... with a lid. Shut it looks like all the
## others. Whoever sits in it looks out now and then: the lid lifts a little and two eyes blink.
## Opened, the hider jumps out, or a surprise: nobody opens one in vain.

const MODEL := "res://assets/models/rescue/%s.glb"
const SIZE := 1.35
## Per kind: where the eyes look out, how far the lid lifts for them (radians), where a guest stands.
const KINDS := {
	"hide_box": {"eyes": Vector3(0, 1.98, 0.92), "gap": 0.34, "top": 1.0},
	"hide_barrel": {"eyes": Vector3(0, 2.42, 0.55), "gap": 0.36, "top": 1.7},
	"hide_log": {"eyes": Vector3(0, 1.84, 0.62), "gap": 0.34, "top": 1.3},
	"hide_bucket": {"eyes": Vector3(0, 0.42, 0.98), "gap": 0.4, "top": 0.1},
	"hide_bush": {"eyes": Vector3(0.05, 1.2, 1.36), "gap": 0.05, "top": 0.4},
	"hide_gift": {"eyes": Vector3(0, 1.86, 0.72), "gap": 0.34, "top": 1.0},
	"hide_basket": {"eyes": Vector3(0, 1.8, 0.9), "gap": 0.36, "top": 0.9},
}
## Who may live in an empty one: [toy, height, sound, pitch], or something that flies up.
const GUESTS := [["frog", 1.7, "boing", 1.5], ["balloons"], ["duckling", 1.7, "quack", 1.35], ["bubbles"],
	["hedgehog", 1.6, "giggle", 1.4], ["hen", 2.0, "cluck", 1.1], ["butterflies"], ["pig", 2.1, "oink", 1.2],
	["stars"], ["sheep", 2.2, "baa", 1.2], ["alien_green", 1.9, "chime", 1.3], ["gnome_wave", 2.2, "whistle", 1.1]]
const OPEN_ANGLE := -1.85
const ROOM := 2.9                 ## metres a kart keeps from the middle of an opened one

var kind := "hide_box"
var guest := 0                    ## which of GUESTS lives here while nobody hides in it
var open := -1.0                  ## seconds since it opened, below 0 = shut
var looking := 0.0                ## 0..1: how far the eyes are out
var look_to := 0.0                ## -1..1: where they look (the hider's stick)
var taken := false                ## somebody hides in here

var _model: Node3D
var _lid: Node3D
var _eyes: Node3D
var _pupils: Array[Node3D] = []
var _peep := 0.0
var _time := randf() * 10.0
var _shake := 0.0
var _hop: Tween
var _one: RescueActor
var _flying: Array[Node3D] = []
var _pushed := Vector3.ZERO       ## a kart has shoved it aside (own space)
var _guest_hop := 0.0

func setup(p_kind: String, p_guest: int) -> void:
	kind = p_kind
	guest = p_guest
	name = "HidePlace"
	_model = (load(MODEL % kind) as PackedScene).instantiate() as Node3D
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	_lid = _model.find_child("lid", true, false) as Node3D
	ToyLook.apply(_model, ToyLook.Kind.KART)
	_make_eyes()

func _make_eyes() -> void:
	_eyes = Node3D.new()
	_eyes.name = "Eyes"
	_eyes.position = KINDS[kind]["eyes"]
	_model.add_child(_eyes)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color.WHITE
	white.roughness = 0.15
	white.emission_enabled = true          # seen in a dark box too
	white.emission = Color.WHITE
	white.emission_energy_multiplier = 0.35
	var black := StandardMaterial3D.new()
	black.albedo_color = Color("15151c")
	black.roughness = 0.1
	for side: float in [-1.0, 1.0]:
		var ball := _ball(0.25, white)
		ball.position = Vector3(side * 0.29, 0, 0)
		_eyes.add_child(ball)
		var pupil := _ball(0.135, black)
		pupil.position = Vector3(side * 0.29, 0.0, 0.16)
		_eyes.add_child(pupil)
		_pupils.append(pupil)
	_eyes.visible = false

static func _ball(radius: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func is_shut() -> bool:
	return open < 0.0

## How high the middle of the opening is (whoever jumps out starts here).
func mouth() -> Vector3:
	return global_position + Vector3(0, float(KINDS[kind]["top"]) * SIZE, 0)

## A little jump on the spot: "here I am!"
func hop(high := 0.7) -> void:
	if _hop and _hop.is_running():
		return
	_hop = create_tween()
	_hop.tween_method(func(s: float) -> void:
		_model.position.y = sin(s * PI) * high
		var squash := 0.12 * sin(s * TAU)
		_model.scale = Vector3(1.0 - squash, 1.0 + squash, 1.0 - squash) * SIZE, 0.0, 1.0, 0.42)

## "Hihi!": it is heard, and seen over the lid.
func giggle(db: float, pitch: float) -> void:
	say(self, "giggle", db, pitch)
	var word := Label3D.new()
	word.text = "hihi!"
	word.font = UiKit.bold_font()
	word.font_size = 150
	word.outline_size = 44
	word.pixel_size = 0.011
	word.modulate = Color.WHITE
	word.outline_modulate = UiKit.INK
	word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(word)
	var side := randf_range(-1.0, 1.0)
	var tween := word.create_tween()
	tween.tween_method(func(s: float) -> void:
		word.position = Vector3(side * (0.6 + s), 3.6 + s * 2.4, 0)
		word.scale = Vector3.ONE * maxf(0.01, minf(s * 5.0, 1.0))
		word.modulate.a = 1.0 - smoothstep(0.7, 1.0, s)
		word.outline_modulate.a = word.modulate.a, 0.0, 1.0, 1.7)
	tween.tween_callback(word.queue_free)

func shake(seconds := 0.7) -> void:
	_shake = maxf(_shake, seconds)

## A kart comes too close: the thing is light and slides aside, its guest jumps over the kart.
func make_way(kart_at: Vector3, delta: float) -> void:
	var off := to_local(kart_at)
	if absf(off.y) > 3.0:
		return
	off.y = 0.0
	var away := _pushed - off
	if away.length() < ROOM:
		var way := away.normalized() if away.length() > 0.2 else Vector3.RIGHT
		_pushed += way * (ROOM - away.length()) * minf(1.0, 14.0 * delta)
		_pushed = _pushed.limit_length(4.5)
	if _one and _one.dancing and _guest_hop <= 0.0 and Vector2(_one.position.x - off.x, _one.position.z - off.z).length() < 2.6:
		_guest_hop = 1.0
		_one.stop_dancing()
		say(self, "boing", -6.0, 1.4)
		var one := _one
		_one.hop_to(_one.position, 3.4, 0.8, false).tween_callback(func() -> void: one.dancing = true)

## The lid flies up. An empty one lets its surprise out.
func reveal() -> void:
	open = 0.0
	looking = 0.0
	puff(self, Vector3(0, float(KINDS[kind]["top"]) * SIZE + 1.0, 0.6), Color("ffe37a"), 14)
	if not taken:
		_surprise()

func shut() -> void:
	open = -1.0
	taken = false
	_pushed = Vector3.ZERO
	looking = 0.0
	if _one:
		_one.queue_free()
		_one = null
	for thing in _flying:
		if is_instance_valid(thing):
			thing.queue_free()
	_flying.clear()

func _surprise() -> void:
	var what: Array = GUESTS[guest % GUESTS.size()]
	var top := float(KINDS[kind]["top"]) * SIZE
	if what.size() == 1:
		UiKit.play(self, {"balloons": "pop", "bubbles": "plop", "butterflies": "chime", "stars": "star"}[what[0]], -2.0)
		if DisplayServer.get_name() != "headless":
			call("_let_" + str(what[0]), top)
		return
	say(self, what[2], -1.0, what[3])
	_one = RescueActor.new()
	_one.setup(what[0], what[1])
	_one.position = Vector3(0, top - 0.6, 0)
	add_child(_one)
	var up := _one.hop_to(Vector3(0, top + 0.1, 0.1), 1.9, 0.6, false)
	up.tween_interval(0.5)
	up.tween_callback(func() -> void:
		var down := _one.hop_to(Vector3(2.7 if guest % 2 else -2.7, 0, 1.6), 2.0, 0.7, false)
		down.tween_callback(func() -> void: _one.dancing = true))

func _let_balloons(top: float) -> void:
	for k in 5:
		var parts := ToyParts.new(0.35, 0.3)
		var color: Color = Game.PLAYER_COLORS[k % Game.PLAYER_COLORS.size()]
		parts.ball(Vector3(0, 0, 0), Vector3(0.62, 0.76, 0.62), color)
		parts.ball(Vector3(0, -0.8, 0), Vector3(0.12, 0.1, 0.12), color)
		parts.cylinder(Vector3(0, -1.55, 0), 0.025, 0.025, 1.4, Color("f6f3ea"), Basis.IDENTITY, 6)
		_float_up(parts.build(), Vector3((k - 2) * 0.35, top - 0.6, 0.0), Vector3((k - 2) * 1.1, 13.0 + k * 1.3, (k % 3 - 1) * 1.2), 5.0 + k * 0.4, k * 0.12)

func _let_bubbles(top: float) -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/bubble.gdshader")
	look.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	for k in 16:
		var ball := _ball(randf_range(0.25, 0.6), look)
		_float_up(ball, Vector3(randf_range(-0.6, 0.6), top, randf_range(-0.4, 0.4)), Vector3(randf_range(-3.5, 3.5), randf_range(6.0, 12.0), randf_range(-2.5, 3.5)), randf_range(3.0, 5.5), k * 0.09)

func _let_butterflies(top: float) -> void:
	for k in 6:
		var color: Color = [Color("ff8fc4"), Color("ffd23f"), Color("7ac7ff")][k % 3]
		var fly := Node3D.new()
		var body := ToyParts.new(0.2, 0.3)
		body.ball(Vector3.ZERO, Vector3(0.07, 0.07, 0.32), Color("3a2b3f"))
		fly.add_child(body.build())
		for side: float in [-1.0, 1.0]:
			var wing := ToyParts.new(0.2, 0.3)
			wing.ball(Vector3(side * 0.4, 0, 0.16), Vector3(0.4, 0.03, 0.32), color)
			wing.ball(Vector3(side * 0.32, 0, -0.24), Vector3(0.3, 0.03, 0.24), color.lightened(0.35))
			var node := wing.build()
			fly.add_child(node)
			var flap := node.create_tween().set_loops()
			flap.tween_property(node, "rotation:z", side * 1.1, 0.12).set_trans(Tween.TRANS_SINE)
			flap.tween_property(node, "rotation:z", side * -0.3, 0.12).set_trans(Tween.TRANS_SINE)
		fly.rotation.y = randf() * TAU
		_float_up(fly, Vector3(0, top, 0), Vector3(randf_range(-6.0, 6.0), randf_range(4.0, 8.0), randf_range(-3.0, 6.0)), randf_range(4.0, 6.5), k * 0.14)

func _let_stars(top: float) -> void:
	for k in 7:
		var parts := ToyParts.new(0.2, 0.3)
		for ray in 5:
			var a := ray * TAU / 5.0 + PI * 0.5
			parts.ball(Vector3(cos(a), sin(a), 0) * 0.3, Vector3(0.2, 0.2, 0.12), Surf.of(Color("ffd23f"), Surf.GLOW))
		parts.ball(Vector3.ZERO, Vector3(0.3, 0.3, 0.16), Surf.of(Color("ffe27a"), Surf.GLOW))
		var star := parts.build()
		SurfaceLook.dress_things(star)
		var turn := star.create_tween().set_loops()
		turn.tween_property(star, "rotation:y", TAU, 1.4).from(0.0)
		_float_up(star, Vector3(0, top, 0), Vector3(cos(k * 0.9) * 4.0, 5.0 + k * 1.1, sin(k * 0.9) * 3.0), 3.2 + k * 0.25, k * 0.1)

## Something light leaves the box: up it goes, swaying, and it gets small at the end.
func _float_up(thing: Node3D, from: Vector3, way: Vector3, seconds: float, late: float) -> void:
	add_child(thing)
	_flying.append(thing)
	thing.position = from
	thing.scale = Vector3.ONE * 0.01
	var sway := randf() * TAU
	var tween := thing.create_tween()
	tween.tween_interval(late)
	tween.tween_method(func(s: float) -> void:
		thing.position = from + way * (1.0 - pow(1.0 - s, 1.7)) + Vector3(sin(s * 7.0 + sway), 0, cos(s * 6.0 + sway)) * 0.45 * s
		thing.scale = Vector3.ONE * maxf(0.01, minf(s * 9.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, s))), 0.0, 1.0, seconds)
	tween.tween_callback(thing.queue_free)

func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(_shake - delta, 0.0)
	_guest_hop -= delta
	_model.position.x = _pushed.x
	_model.position.z = _pushed.z
	_model.rotation.z = sin(_time * 34.0) * 0.06 * minf(_shake * 3.0, 1.0)
	_peep = move_toward(_peep, looking if is_shut() else 0.0, delta * 4.0)
	if open >= 0.0:
		open += delta
		var t := minf(open / 0.55, 1.0)
		_lid.rotation.x = OPEN_ANGLE * (1.0 - pow(1.0 - t, 3.0)) - 0.12 * sin(minf(open, 1.4) * 14.0) * maxf(0.0, 1.0 - open)
	else:
		var gap := -float(KINDS[kind]["gap"]) * _peep
		_lid.rotation.x = lerpf(_lid.rotation.x, gap, 1.0 - exp(-14.0 * delta))
	_eyes.visible = _peep > 0.05
	if _eyes.visible:
		var blink := 0.12 if fposmod(_time, 2.6) < 0.13 else 1.0
		_eyes.scale = Vector3(1.0, blink, 1.0) * lerpf(0.6, 1.0, _peep)
		var at: Vector3 = KINDS[kind]["eyes"]
		_eyes.position = at - Vector3(0, 0.3 * (1.0 - _peep), 0)
		for k in 2:
			_pupils[k].position.x = (-0.29 if k == 0 else 0.29) + look_to * 0.1

# --- Small helpers ---------------------------------------------------------------------------

## A sound from one place in the room: louder when the seeker is near, from the side it is on.
static func say(from: Node3D, sound: String, db := 0.0, pitch := 1.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://assets/sfx/%s.wav" % sound)
	player.pitch_scale = pitch
	player.volume_db = db + 6.0
	player.unit_size = 14.0
	player.max_distance = 130.0
	player.bus = &"Effects"
	from.add_child(player)
	player.position.y = 1.5
	player.finished.connect(player.queue_free)
	player.play()

## Little balls flying out of the lid.
static func puff(into: Node3D, at: Vector3, color: Color, count: int, size := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.emitting = false
	bits.amount = count
	bits.lifetime = 0.8
	bits.explosiveness = 0.95
	bits.direction = Vector3.UP
	bits.spread = 65.0
	bits.initial_velocity_min = 3.5 * size
	bits.initial_velocity_max = 7.0 * size
	bits.gravity = Vector3(0, -9.0, 0)
	var ball := SphereMesh.new()
	ball.radius = 0.2 * size
	ball.height = 0.34 * size
	ball.radial_segments = 10
	ball.rings = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	ball.material = mat
	bits.mesh = ball
	into.add_child(bits)
	bits.position = at
	bits.emitting = true
	into.get_tree().create_timer(1.2, false).timeout.connect(bits.queue_free)

## Coloured paper bits shooting up and fluttering down.
static func confetti(into: Node3D, at: Vector3, count := 90, size := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.emitting = false
	bits.amount = count
	bits.lifetime = 3.4
	bits.explosiveness = 0.92
	bits.direction = Vector3.UP
	bits.spread = 48.0
	bits.initial_velocity_min = 9.0
	bits.initial_velocity_max = 17.0
	bits.gravity = Vector3(0, -7.5, 0)
	bits.damping_min = 2.0
	bits.damping_max = 4.5
	bits.angular_velocity_min = -420.0
	bits.angular_velocity_max = 420.0
	bits.particle_flag_rotate_y = true
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	colors.colors = PackedColorArray([Color("e8483f"), Color("f2b90f"), Color("3b8beb"), Color("3fbf5f"), Color("ec4f98")])
	bits.color_initial_ramp = colors
	var card := BoxMesh.new()
	card.size = Vector3(0.36, 0.26, 0.03) * size
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.7
	card.material = mat
	bits.mesh = card
	into.add_child(bits)
	bits.global_position = at
	bits.emitting = true
	into.get_tree().create_timer(4.2, false).timeout.connect(bits.queue_free)
