class_name FarmLife extends Node3D
## What lives on the farm round the Kurvenkurs (the still things come from tools/track_farm.gd): cows,
## sheep, pigs, hens and horses that graze, look after the karts and say hello, the windmill's sails,
## a tractor ploughing its field, the corn and the crow on the scarecrow's arm.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var ground := 0.0
@export var names := PackedStringArray()       ## which animal stands at each of `places`
@export var places: Array[Transform3D] = []
@export var mill := Transform3D()              ## the sails' axle, z along it
@export var cock := Vector3.ZERO               ## foot of the weathercock
@export var crow := Transform3D()
@export var corn := Vector4()                  ## middle x, z, half size x, z
@export var field := Vector4()                 ## the tractor's round: middle x, z, half length, radius
@export var mud := Vector4()                   ## x, surface, z, radius

const MODEL := "res://assets/models/farm/%s.glb"
const TRACTOR := "res://assets/models/toys/traktor.glb"
const NOTICE := 20.0             ## metres: an animal looks at a kart this near
const SAIL := 7.6
const VOICE := {"cow": "moo", "sheep": "baa", "pig": "oink", "hen": "cluck", "horse": "neigh"}
const TRACTOR_SPEED := 2.6

class Animal:
	var kind := ""
	var root: Node3D
	var head: Node3D
	var rest := Transform3D()
	var home := Vector3.ZERO
	var phase := 0.0
	var look := 0.0
	var excited := 0.0

var _time := 0.0
var _animals: Array[Animal] = []
var _karts: Array[Node3D] = []
var _scan := 0.0
var _voices := {}                 ## kind -> AudioStreamPlayer3D
var _wait := {}                   ## kind -> seconds until it may call again
var _sails: Node3D
var _cock: Node3D
var _crow: Node3D
var _tractor: Node3D
var _plough: Node3D
var _along := 0.0

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_wake_animals()
	_make_sails()
	_make_cock()
	_make_crow()
	_make_tractor()
	_make_mud()
	_grow_corn()
	set_process(true)

func _wake_animals() -> void:
	for k in places.size():
		_animals.append(_make(names[k], places[k], k * 1.37))
	for kind: String in VOICE:
		var file := "res://assets/sfx/%s.wav" % VOICE[kind]
		if ResourceLoader.exists(file):
			var voice := AudioStreamPlayer3D.new()
			voice.stream = load(file)
			voice.bus = &"Effects"
			voice.unit_size = 9.0
			voice.max_distance = 45.0
			add_child(voice)
			_voices[kind] = voice
		_wait[kind] = randf() * 3.0

func _process(delta: float) -> void:
	_mind_animals(delta)
	delta = minf(delta, 0.1)
	_sails.rotation.z = -_time * 0.55
	_cock.rotation.y = 0.8 + 0.5 * sin(_time * 0.23) + 0.12 * sin(_time * 1.1)
	_crow.transform = crow * Transform3D(Basis(Vector3.UP, 0.7 * signf(sin(_time * 0.6)) * smoothstep(0.2, 0.4, absf(sin(_time * 0.6)))) * Basis(Vector3.RIGHT, 0.12 * absf(sin(_time * 2.2))), Vector3(0, 0.12 * absf(sin(_time * 5.0)) * smoothstep(0.6, 0.9, sin(_time * 0.37)), 0))
	_drive(delta)

## Looks for the karts once a second; every animal does what it does.
func _mind_animals(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	for kind: String in _wait:
		_wait[kind] -= delta
	for a in _animals:
		_live(a, delta)

# --- Animals ----------------------------------------------------------------------------------

func _make(kind: String, at: Transform3D, phase: float) -> Animal:
	var a := Animal.new()
	a.kind = kind
	a.phase = phase
	a.root = (load(MODEL % kind) as PackedScene).instantiate() as Node3D
	a.root.transform = at
	a.home = at.origin
	add_child(a.root)
	ToyLook.apply(a.root, ToyLook.Kind.DRIVER)
	a.head = a.root.find_child("head", true, false) as Node3D
	if a.head:
		a.rest = a.head.transform
	return a

func _nearest(at: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var ball := kart.get("sphere") as Node3D
		var d := (ball if ball else kart).global_position.distance_to(at)
		if d < reach:
			reach = d
			best = ball if ball else kart
	return best

func _live(a: Animal, delta: float) -> void:
	var t := _time + a.phase
	var want := 0.45 * sin(t * 0.33) * smoothstep(0.1, 0.6, absf(sin(t * 0.19)))
	var kart := _nearest(a.home, NOTICE)
	var near := 0.0
	if kart:
		var to := a.root.global_transform.affine_inverse() * kart.global_position
		near = 1.0
		want = clampf(atan2(to.x, to.z), -1.0, 1.0)
		if a.excited > 0.6 and float(_wait[a.kind]) <= 0.0 and _voices.has(a.kind):
			_wait[a.kind] = randf_range(5.0, 9.0)
			var voice: AudioStreamPlayer3D = _voices[a.kind]
			voice.global_position = a.home + Vector3(0, 1.5, 0)
			voice.pitch_scale = randf_range(0.92, 1.1)
			voice.play()
	a.look = lerpf(a.look, want, 1.0 - exp(-delta * 3.5))
	a.excited = move_toward(a.excited, near, delta * (1.8 if near > 0.0 else 0.4))
	# Heads down to the grass and up again; everybody looks up when a kart comes.
	var graze := smoothstep(-0.1, 0.5, sin(t * 0.5)) * (1.0 - a.excited)
	var nod := 0.05 * sin(t * (1.6 + 4.0 * a.excited))
	var down := 0.42
	var hop := 0.0
	match a.kind:
		"hen":
			down = 0.95 * absf(sin(t * 4.0))   # picking
			hop = 0.16 * absf(sin(t * 8.0)) * a.excited
		"pig":
			down = 0.2
			hop = 0.1 * absf(sin(t * 6.0)) * a.excited
			a.root.rotation.z = 0.06 * sin(t * 1.3)
		"sheep":
			hop = 0.22 * maxf(sin(t * 5.0), 0.0) * a.excited
		"horse":
			down = 0.55
	if a.head:
		a.head.transform = Transform3D(a.rest.basis * Basis(Vector3.UP, a.look * 0.8) * Basis(Vector3.RIGHT, down * graze - 0.08 * a.excited + nod), a.rest.origin)
	a.root.position.y = a.home.y + hop * a.root.scale.y

# --- Windmill, weathercock, crow ----------------------------------------------------------------

static func _paint(color: Color) -> Color:
	return Surf.of(color, Surf.PAINTED)

static func _bar(parts: ToyParts, a: Vector3, b: Vector3, r: float, color: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	parts.cylinder((a + b) * 0.5, r, r, a.distance_to(b), color, Basis(x, y, x.cross(y)), 10)

func _holder(at: Transform3D, parts: ToyParts) -> Node3D:
	var node := Node3D.new()
	node.transform = at
	add_child(node)
	if parts:
		node.add_child(parts.build())
	return node

func _make_sails() -> void:
	var parts := ToyParts.new(0.5, 0.3)
	var wood := Surf.of(Color("a8703c"), Surf.WOOD_X)
	var cloth: Array[Color] = [Surf.of(Color("e3241b"), Surf.LINEN), Surf.of(Color("fff6e0"), Surf.LINEN)]
	parts.cylinder(Vector3(0, 0, 0.2), 0.55, 0.7, 0.7, _paint(Color("ffbf1f")), Basis(Vector3.RIGHT, PI * 0.5), 20)
	for k in 4:
		var turn := Basis(Vector3.BACK, k * PI * 0.5)
		_bar(parts, turn * Vector3(0, 0, 0.1), turn * Vector3(0, SAIL, 0.1), 0.17, wood)
		for q in 7:
			var y := 1.9 + q * 0.92
			_bar(parts, turn * Vector3(0, y, 0.1), turn * Vector3(1.9, y, 0.1 - 0.25), 0.07, wood)
		_bar(parts, turn * Vector3(1.9, 1.9, -0.15), turn * Vector3(1.9, 1.9 + 6 * 0.92, -0.15), 0.08, wood)
		for q in 6:
			parts.box(turn * Vector3(0.98, 2.36 + q * 0.92, 0.06), Vector3(1.75, 0.8, 0.05), cloth[(k + q) % 2], turn * Basis(Vector3.UP, 0.13))
	_sails = Node3D.new()
	var axle := _holder(mill, null)
	axle.add_child(_sails)
	_sails.add_child(parts.build())

func _make_cock() -> void:
	var parts := ToyParts.new(0.35, 0.5)
	var gold := Surf.of(Color("ffbf1f"), Surf.METAL)
	_bar(parts, Vector3(-1.1, 0.1, 0), Vector3(1.1, 0.1, 0), 0.06, gold)
	parts.cylinder(Vector3(1.3, 0.1, 0), 0.01, 0.24, 0.5, gold, Basis(Vector3.BACK, -PI * 0.5), 12)
	parts.ball(Vector3(0, 0.75, 0), Vector3(0.55, 0.42, 0.14), gold)
	parts.ball(Vector3(0.45, 1.25, 0), Vector3(0.24, 0.3, 0.13), gold)
	parts.ball(Vector3(0.48, 1.6, 0), Vector3(0.18, 0.14, 0.08), Color("e3241b"))
	for k in 4:
		parts.ball(Vector3(-0.6 - 0.07 * k, 0.85 + 0.2 * k, 0), Vector3(0.36, 0.13, 0.08), gold, Basis(Vector3.BACK, -0.5 - 0.25 * k))
	_cock = _holder(Transform3D(Basis.IDENTITY, cock), parts)

func _make_crow() -> void:
	var parts := ToyParts.new(0.4, 0.4)
	var black := Color("2a2c3a")
	parts.ball(Vector3(0, 0.42, 0), Vector3(0.3, 0.32, 0.46), black, Basis(Vector3.RIGHT, -0.35))
	parts.ball(Vector3(0, 0.82, 0.28), Vector3.ONE * 0.26, black)
	parts.cylinder(Vector3(0, 0.78, 0.6), 0.02, 0.1, 0.34, Color("ffae1a"), Basis(Vector3.RIGHT, PI * 0.5), 10)
	parts.ball(Vector3(0, 0.25, -0.5), Vector3(0.16, 0.06, 0.34), black, Basis(Vector3.RIGHT, 0.4))
	for s: float in [-1.0, 1.0]:
		parts.ball(Vector3(s * 0.14, 0.9, 0.44), Vector3.ONE * 0.09, Color("fffdf6"))
		parts.ball(Vector3(s * 0.16, 0.91, 0.51), Vector3.ONE * 0.05, Color("101018"))
		_bar(parts, Vector3(s * 0.1, 0, 0.02), Vector3(s * 0.1, 0.18, 0.02), 0.03, Color("ffae1a"))
	_crow = _holder(crow, parts)

# --- Tractor ------------------------------------------------------------------------------------

func _make_tractor() -> void:
	_tractor = Node3D.new()
	add_child(_tractor)
	var model := (load(TRACTOR) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * 4.6
	_tractor.add_child(model)
	ToyLook.apply(_tractor, ToyLook.Kind.DRIVER)
	var parts := ToyParts.new(0.45, 0.4)
	var red := _paint(Color("e3241b"))
	_bar(parts, Vector3(0, 0.7, 0), Vector3(0, 0.7, -1.4), 0.1, red)
	parts.box(Vector3(0, 0.75, -1.5), Vector3(3.4, 0.24, 0.3), red)
	for k in 5:
		_bar(parts, Vector3(-1.4 + k * 0.7, 0.75, -1.5), Vector3(-1.4 + k * 0.7, 0.3, -1.8), 0.07, red)
		parts.cylinder(Vector3(-1.4 + k * 0.7, 0.34, -1.85), 0.36, 0.36, 0.08, Surf.of(Color("c3ccd8"), Surf.METAL), Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, PI * 0.5), 16)
	_plough = _holder(Transform3D.IDENTITY, parts)
	_drive(0.0)

## A place on the tractor's round (two straights and two half circles), `s` metres along it.
func _round(s: float) -> Vector3:
	var straight := (field.z - field.w) * 2.0
	var arc := PI * field.w
	s = fposmod(s, 2.0 * (straight + arc))
	var x := field.z - field.w
	var p: Vector2
	if s < straight:
		p = Vector2(-x + s, field.w)
	elif s < straight + arc:
		var a := (s - straight) / field.w
		p = Vector2(x + sin(a) * field.w, cos(a) * field.w)
	elif s < straight * 2.0 + arc:
		p = Vector2(x - (s - straight - arc), -field.w)
	else:
		var a := (s - straight * 2.0 - arc) / field.w
		p = Vector2(-x - sin(a) * field.w, -cos(a) * field.w)
	return Vector3(field.x + p.x, ground + 0.3, field.y + p.y)

func _drive(delta: float) -> void:
	_along += delta * TRACTOR_SPEED
	var at := _round(_along)
	var ahead := (_round(_along + 1.0) - _round(_along - 1.0)).normalized()
	_tractor.transform = Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)) * Basis(Vector3.RIGHT, 0.025 * sin(_time * 5.0)) * Basis(Vector3.BACK, 0.02 * sin(_time * 3.7)), at + Vector3(0, 0.04 * absf(sin(_time * 7.0)), 0))
	var back := _round(_along - 3.1)
	var pull := (_round(_along - 2.2) - _round(_along - 4.0)).normalized()
	_plough.transform = Transform3D(Basis(Vector3.UP, atan2(pull.x, pull.z)), back)

# --- Mud, corn ------------------------------------------------------------------------------------

func _make_mud() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = mud.w
	disc.bottom_radius = mud.w
	disc.height = 0.06
	disc.radial_segments = 40
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("6b4222")
	mat.roughness = 0.34
	mat.normal_enabled = true
	mat.normal_texture = SurfaceLook.texture("soil_normal")
	mat.normal_scale = 0.5
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.16
	var node := MeshInstance3D.new()
	node.mesh = disc
	node.material_override = mat
	node.position = Vector3(mud.x, mud.y, mud.z)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## Rows of corn, 4 m tall, swaying in the wind.
func _grow_corn() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/corn.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots: Array[Transform3D] = []
	var rows := int(corn.w * 2.0 / 1.45)
	var many := int(corn.z * 2.0 / 0.95)
	for i in rows:
		for k in many:
			var x := corn.x - corn.z + (k + 0.5) * 0.95 + rng.randf_range(-0.2, 0.2)
			var z := corn.y - corn.w + (i + 0.5) * 1.45 + rng.randf_range(-0.14, 0.14)
			var s := rng.randf_range(0.85, 1.12)
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.1), s)), Vector3(x, ground, z)))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _stalk()
	multi.instance_count = spots.size()
	for k in spots.size():
		multi.set_instance_transform(k, spots[k])
	var node := MultiMeshInstance3D.new()
	node.name = "Corn"
	node.multimesh = multi
	node.material_override = mat
	add_child(node)

static func _stalk() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem := Color("6fa838")
	var ring := func(y: float, r: float, color: Color, c := Vector3.ZERO) -> Array:
		var out := []
		for k in 6:
			var a := TAU * k / 6.0
			out.append([c + Vector3(cos(a) * r, y, sin(a) * r), Vector3(cos(a), 0.15, sin(a)).normalized(), color])
		return out
	var skin := func(rings: Array) -> void:
		for j in rings.size() - 1:
			for k in 6:
				var q := (k + 1) % 6
				for v: Array in [rings[j][k], rings[j + 1][k], rings[j][q], rings[j][q], rings[j + 1][k], rings[j + 1][q]]:
					st.set_normal(v[1])
					st.set_color(v[2])
					st.add_vertex(v[0])
	skin.call([ring.call(0.0, 0.09, stem), ring.call(3.4, 0.045, stem)])
	# Two cobs, half in their green husks, and the tassel.
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 0.17, 0, 0.06 * s)
		var y := 1.7 if s > 0.0 else 2.15
		skin.call([ring.call(y, 0.05, Color("9ccb4a"), c), ring.call(y + 0.18, 0.16, Color("9ccb4a"), c), ring.call(y + 0.34, 0.15, Color("ffd02e"), c), ring.call(y + 0.62, 0.12, Color("ffc41a"), c), ring.call(y + 0.78, 0.02, Color("ffb400"), c)])
	for k in 5:
		var a := TAU * k / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		skin.call([ring.call(3.35, 0.03, Color("d9b45a")), ring.call(3.85, 0.02, Color("e6c878"), out * 0.24)])
	# Long leaves that rise and fall over; both sides are drawn.
	for k in 8:
		var a := k * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var y := 0.5 + k * 0.33
		var long := 1.15 - 0.04 * k
		var before: Array = []
		for j in 6:
			var u := j / 5.0
			var mid := out * long * u + Vector3(0, y + 0.95 * u - 1.35 * u * u, 0)
			var w := 0.15 * sin(PI * minf(u * 0.8 + 0.2, 1.0))
			var n := (Vector3.UP + out * (1.6 * u - 0.7)).normalized()
			var tone := Color("4f9a2c").lerp(Color("a4cf4c"), u * 0.8)
			var now := [[mid - side * w, n, tone], [mid + side * w, n, tone]]
			if j > 0:
				for v: Array in [before[0], now[0], before[1], before[1], now[0], now[1]]:
					st.set_normal(v[1])
					st.set_color(v[2])
					st.add_vertex(v[0])
			before = now
	st.index()
	return st.commit()
