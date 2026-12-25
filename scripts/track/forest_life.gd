class_name ForestLife extends AlpineLife
## What lives in the forest of the Waldkurs (the still things come from tools/track_forest.gd):
## deer, foxes, badgers and squirrels that look after the karts, squirrels on the rope bridges and
## one on the rope slide, woodpeckers, the bear who sleeps and opens an eye when somebody drives
## past, the old oak that blinks, smoke, fireflies, the waterfall's spray and its rainbow.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var decks := PackedVector3Array()          ## the tree houses' floors
@export var bridges: Array[PackedVector3Array] = []
@export var lamps := PackedVector3Array()
@export var zip_from := Vector3.ZERO
@export var zip_to := Vector3.ZERO
@export var bear := Transform3D()
@export var oak := NodePath()
@export var rainbow := Transform3D()

const FOREST := "res://assets/models/forest/%s.glb"
const RUN := 3.6                 ## m/s, a squirrel on a bridge
const PAUSE := 2.4
const ZIP_SECONDS := 4.2
const BEAR_WAKES := 17.0

var _runners: Array[Node3D] = []
var _way: Array[PackedVector3Array] = []
var _rider: Node3D
var _handle: Node3D
var _peckers: Array[Node3D] = []
var _bear: Node3D
var _bear_head: Node3D
var _eyes: Node3D
var _lids: Node3D
var _head_rest := Transform3D()
var _awake := 0.0
var _zzz: Array[Label3D] = []
var _snore: AudioStreamPlayer3D
var _next_snore := 1.0
var _oak_lids: Node3D
var _oak_pupils: Node3D
var _pupil_rest := Vector3.ZERO

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_paint_node("Brook", _material("brook"), [])
	_wake_animals()
	_put_bear_to_bed()
	_wake_oak()
	_send_squirrels()
	_hang_peckers()
	_light_lamps()
	_make_fireflies()
	for at in chimneys:
		_puffs(at, 9, 5.0, Vector3(0.25, 0.9, 0.1), 0.5, 0.12, Color(0.95, 0.9, 0.88, 0.6))
	if fall_foot != Vector3.ZERO:
		_puffs(fall_foot, 18, 2.4, Vector3(0, 1.1, 0), 1.3, 1.6, Color(0.95, 0.97, 1.0, 0.55)).name = "Spray"
		_make_rainbow()
	set_process(true)

func _process(delta: float) -> void:
	_mind_animals(delta)
	delta = minf(delta, 0.1)
	for k in _runners.size():
		_run(_runners[k], _way[k], k)
	_ride()
	for k in _peckers.size():
		_peck(_peckers[k], k)
	_sleep(delta)
	if _oak_lids:
		_oak_lids.visible = fmod(_time, 4.3) < 0.16
		var kart := _nearest(_oak_pupils.global_position, 60.0)
		var look := 0.6 * sin(_time * 0.4)
		if kart:
			look = clampf((_oak_pupils.get_parent() as Node3D).to_local(kart.global_position).x * 0.12, -1.0, 1.0)
		_oak_pupils.position.x = lerpf(_oak_pupils.position.x, _pupil_rest.x + look * 0.06, 1.0 - exp(-4.0 * delta))

# --- Animals ------------------------------------------------------------------------------------

func _make(kind: String, at: Transform3D, phase: float) -> Animal:
	var a := Animal.new()
	a.kind = kind
	a.phase = phase
	a.root = _forest(kind)
	a.root.transform = at
	a.home = at.origin
	a.head = a.root.find_child("head", true, false) as Node3D
	if a.head:
		a.rest = a.head.transform
	return a

func _forest(kind: String) -> Node3D:
	var node := (load(FOREST % kind) as PackedScene).instantiate() as Node3D
	add_child(node)
	ToyLook.apply(node, ToyLook.Kind.DRIVER)
	return node

func _live(a: Animal, delta: float) -> void:
	super(a, delta)
	var tail := a.root.find_child("tail", true, false) as Node3D
	var t := _time + a.phase
	match a.kind:
		"fox":
			tail.rotation.y = 0.22 * sin(t * (1.4 + 3.0 * a.excited))
		"squirrel":
			tail.rotation.x = 0.1 * sin(t * 2.6)
			a.root.position.y = a.home.y + 0.4 * absf(sin(t * 6.0)) * a.excited
		"beaver":
			tail.rotation.x = -0.35 * maxf(sin(t * 5.0), 0.0) * a.excited   # slaps the water
		"badger":
			a.root.rotation.z = 0.05 * sin(t * 1.2)

## To and fro over a bridge in little leaps, with a rest on each deck.
func _run(node: Node3D, way: PackedVector3Array, k: int) -> void:
	var long := 0.0
	for i in way.size() - 1:
		long += way[i].distance_to(way[i + 1])
	var lap := long / RUN + PAUSE
	var t := fmod(_time + k * 3.7, lap * 2.0)
	var back := t > lap
	var u := clampf(fmod(t, lap) / (long / RUN), 0.0, 1.0)
	var at := (1.0 - u if back else u) * (way.size() - 1)
	var i := mini(int(at), way.size() - 2)
	var ahead := (way[i + 1] - way[i]).normalized() * (-1.0 if back else 1.0)
	var hop := absf(sin(_time * 7.5 + k)) if u < 1.0 else 0.0
	var turn := smoothstep(0.55, 0.9, (fmod(t, lap) - long / RUN) / PAUSE) if u >= 1.0 else 0.0
	node.transform = Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z) + turn * PI) * Basis(Vector3.RIGHT, 0.25 * hop), way[i].lerp(way[i + 1], at - i) + Vector3(0, 0.45 * hop, 0))

func _send_squirrels() -> void:
	for way in bridges:
		_runners.append(_forest("squirrel"))
		_way.append(way)
	_rider = _forest("squirrel")
	var parts := ToyParts.new(0.4, 0.4)
	_bar(parts, Vector3(-0.6, 0, 0), Vector3(0.6, 0, 0), 0.06, _paint(Color("e3241b")))
	_bar(parts, Vector3(0, 0, 0), Vector3(0, 0.55, 0), 0.04, _paint(Color("6b6f7a")))
	parts.cylinder(Vector3(0, 0.6, 0), 0.16, 0.16, 0.1, _paint(Color("ffc81e")), Basis(Vector3.BACK, PI * 0.5), 14)
	_handle = _holder(Transform3D.IDENTITY, parts)

## Down the rope with a swing of the legs; then the handle runs back up and it waits its turn.
func _ride() -> void:
	var t := fmod(_time, ZIP_SECONDS * 2.0 + 3.0)
	var u := smoothstep(0.0, 1.0, clampf(t / ZIP_SECONDS, 0.0, 1.0))
	if t > ZIP_SECONDS + 1.5:
		u = 1.0 - smoothstep(0.0, 1.0, clampf((t - ZIP_SECONDS - 1.5) / ZIP_SECONDS, 0.0, 1.0))
	var at := zip_from.lerp(zip_to, u) - Vector3(0, 0.9 * 4.0 * u * (1.0 - u) + 0.62, 0)
	var d := zip_to - zip_from
	var swing := 0.5 * sin(PI * u) * sin(_time * 4.0)
	_handle.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), at)
	_rider.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -0.3 * sin(PI * u) + 0.4 * swing), at - Vector3(0, 1.35, 0))

func _hang_peckers() -> void:
	for k: int in [0, 2, 3]:
		if k >= decks.size():
			continue
		var bird := _forest("woodpecker")
		var a := 2.1 + k * 1.9
		var out := Vector3(cos(a), 0, sin(a))
		bird.transform = Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)).scaled(Vector3.ONE * 1.25), decks[k] + out * 1.55 - Vector3(0, 2.9, 0))
		_peckers.append(bird)

## A quick burst of knocks, a look round, the next burst.
func _peck(bird: Node3D, k: int) -> void:
	var head := bird.find_child("head", true, false) as Node3D
	var t := fmod(_time + k * 1.3, 3.4)
	if t < 1.1:
		head.rotation = Vector3(0.5 * absf(sin(t * 34.0)) - 0.15, 0, 0)
	else:
		head.rotation = Vector3(-0.1, 0.9 * sin((t - 1.1) * 2.7), 0)

# --- Bear and oak -------------------------------------------------------------------------------

func _put_bear_to_bed() -> void:
	_bear = _forest("bear")
	_bear.transform = bear
	_bear_head = _bear.find_child("head", true, false) as Node3D
	_head_rest = _bear_head.transform
	_eyes = _bear.find_child("eyes", true, false) as Node3D
	_lids = _bear.find_child("lids", true, false) as Node3D
	_eyes.hide()
	for k in 3:
		var z := Label3D.new()
		z.text = "Z"
		z.font_size = 160
		z.outline_size = 40
		z.modulate = Color("fff6e0")
		z.outline_modulate = Color("5a3f8a")
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.pixel_size = 0.006
		add_child(z)
		_zzz.append(z)
	if ResourceLoader.exists("res://assets/sfx/sleepy.wav"):
		_snore = AudioStreamPlayer3D.new()
		_snore.stream = load("res://assets/sfx/sleepy.wav")
		_snore.bus = &"Effects"
		_snore.unit_size = 7.0
		_snore.max_distance = 40.0
		_snore.pitch_scale = 0.62
		add_child(_snore)
		_snore.global_position = bear.origin + Vector3(0, 2, 0)
	# Somebody small sleeps in the warm fur.
	var friend := (load("res://assets/models/garden/hedgehog.glb") as PackedScene).instantiate() as Node3D
	ToyLook.apply(friend, ToyLook.Kind.DRIVER)
	_bear.add_child(friend)
	friend.transform = Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 0.42), Vector3(0.1, 2.72, -1.5))

func _sleep(delta: float) -> void:
	var kart := _nearest(bear.origin, BEAR_WAKES)
	_awake = move_toward(_awake, 1.0 if kart else 0.0, delta * (2.5 if kart else 0.5))
	var breath := sin(_time * 1.5) * (1.0 - _awake * 0.6)
	_bear.transform = bear * Transform3D(Basis.from_scale(Vector3(1.0 + 0.02 * breath, 1.0 + 0.045 * breath, 1.0)), Vector3.ZERO)
	var blink := _awake > 0.5 and fmod(_time, 2.7) > 0.14
	_eyes.visible = blink
	_lids.visible = not blink
	var look := 0.0
	if kart:
		var to := bear.affine_inverse() * kart.global_position
		look = clampf(atan2(to.x, to.z), -0.7, 0.7) * 0.6
	var lift := smoothstep(0.2, 1.0, _awake)
	_bear_head.transform = _head_rest * Transform3D(Basis(Vector3.UP, look * lift) * Basis(Vector3.RIGHT, 0.04 * breath - 0.2 * lift), Vector3(0, 0.25 * lift, 0))
	for k in _zzz.size():
		var u := fmod(_time * 0.33 + k / 3.0, 1.0)
		var z := _zzz[k]
		z.global_position = bear * Vector3(0.9 + 0.5 * sin(u * 7.0), 2.7 + u * 3.4, 1.8)
		z.scale = Vector3.ONE * (0.6 + 1.6 * u)
		z.visible = _awake < 0.3
		z.modulate.a = sin(PI * u)
		z.outline_modulate.a = z.modulate.a
	_next_snore -= delta
	if _snore and _next_snore <= 0.0 and _awake < 0.2:
		_next_snore = 6.5
		if _nearest(bear.origin, 38.0):
			_snore.play()

func _wake_oak() -> void:
	var tree := get_node_or_null(oak) as Node3D
	if tree == null:
		return
	ToyLook.apply(tree, ToyLook.Kind.DRIVER)
	_oak_lids = tree.find_child("lids", true, false) as Node3D
	_oak_pupils = tree.find_child("pupils", true, false) as Node3D
	_pupil_rest = _oak_pupils.position
	for title: String in ["blossom", "leaves"]:     # its crown is real autumn leaves here
		var part := tree.find_child(title, true, false) as Node3D
		if part:
			part.hide()

# --- Light and air --------------------------------------------------------------------------------

func _light_lamps() -> void:
	for at in lamps:
		var light := OmniLight3D.new()
		light.position = at
		light.light_color = Color(1.0, 0.72, 0.36)
		light.light_energy = 1.6
		light.omni_range = 6.5
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
		light.distance_fade_length = 15.0
		add_child(light)

func _make_fireflies() -> void:
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(40, 1.7, 32)
	way.gravity = Vector3.ZERO
	way.initial_velocity_min = 0.1
	way.initial_velocity_max = 0.5
	way.spread = 180.0
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.8
	way.turbulence_noise_scale = 3.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.25), Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	way.color_ramp = ramp
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.vertex_color_use_as_albedo = true
	glow.albedo_color = Color(1.9, 1.7, 0.5)
	glow.albedo_texture = _dot()
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.13
	quad.material = glow
	var flies := GPUParticles3D.new()
	flies.name = "Fireflies"
	flies.process_material = way
	flies.draw_pass_1 = quad
	flies.amount = 420
	flies.lifetime = 7.0
	flies.preprocess = 7.0
	flies.position = Vector3(34, 1.9, 24)
	flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flies.visibility_aabb = AABB(Vector3(-42, -4, -34), Vector3(84, 9, 68))
	add_child(flies)

func _make_rainbow() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(17.0, 8.5)
	quad.center_offset = Vector3(0, 4.2, 0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/rainbow.gdshader")
	mat.set_shader_parameter("strength", 0.22)
	var node := MeshInstance3D.new()
	node.name = "Rainbow"
	node.mesh = quad
	node.material_override = mat
	node.position = rainbow.origin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
