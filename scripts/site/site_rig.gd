class_name SiteRig extends Node3D
## The working part of a vehicle on the Baustelle: the digger's arm, the lorry's tray and what lies in
## it, the bulldozer's blade, the mixer's chute, the crane's arm with its load, the fire engine's jet.
## It sits on the kart and only shows; what happens to the earth is the business of a SiteWork.

const SIZE := 1.7                ## the site's vehicles are this much bigger than on a race track
const ROOM := 18.0               ## m³ in a full tray
const BLADE_ROOM := 9.0
const ARM := 0.72                ## size of the digger's arm (made for a bigger vehicle)
const BOOM := 3.9 * ARM
const STICK := 3.0 * ARM
const TOUCHED := 3.0             ## seconds a driving tool goes on working after his last key
const EARTH := Color("8a4f22")
const SAND := Color("f2c25c")
const GREY := Color("b9bcc2")

var e: Explorer
var kart: Kart
var world: SiteWorld
var kind := ""
var cargo := 0.0                  ## m³ in the tray or before the blade
var bringing := false            ## the tray is full (or there is no more to fetch): off to tip it
var piece: SiteBuild.Piece       ## on the hook
var wait := 0.0                  ## until the next stroke
var pressed := false             ## a work key went down in this tick ...
var held := false                ## ... or is still down
var idle := 100.0                  ## seconds since his last key of any kind
var quiet := 0.0                 ## seconds since he last got something done
var busy := false                ## something to do within reach: a key is wanted here
var strokes := 0                 ## for the checks

var _gas := false
var _arm: Node3D
var _boom: Node3D
var _stick: Node3D
var _scoop: Node3D
var _reach := Vector3(0, 1.4, 2.6)   ## the bucket's (or hook's) place, in the kart's space
var _want := Vector3(0, 1.4, 2.6)
var _tilt := 0.4
var _tray: Node3D
var _tray_up := 0.0
var _heap: MeshInstance3D
var _blade: Node3D
var _drum: Node3D
var _crane: Array[MeshInstance3D] = []
var _cable: MeshInstance3D
var _hook: Node3D
var _ring: MeshInstance3D        ## it swims
var _stream: MeshInstance3D
var _stream_to := Vector3.INF
var _jet: CPUParticles3D
var _hum: AudioStreamPlayer3D
var _time := 0.0

func _init(p_e: Explorer, p_world: SiteWorld, p_kind: String) -> void:
	e = p_e
	kart = e.kart
	world = p_world
	kind = p_kind
	name = "Rig"

func _ready() -> void:
	kart.visual.scale = Vector3.ONE * SIZE
	match kind:
		"bagger":
			_hide("on-arm")
			_arm = (load_model("digarm")).instantiate() as Node3D
			_arm.scale = Vector3.ONE * ARM
			_arm.position = Vector3(0, 0.62, 0.72) * SIZE * 0.8
			ToyLook.apply(_arm, ToyLook.Kind.KART)
			add_child(_arm)
			_boom = _arm.find_child("arm-a", true, false) as Node3D
			_stick = _arm.find_child("arm-b", true, false) as Node3D
			_scoop = _arm.find_child("arm-c", true, false) as Node3D
		"kipper":
			_tray = kart.visual.find_child("on-tray", true, false) as Node3D
			_heap = _lump(EARTH)
			_tray.add_child(_heap)
			_heap.position = Vector3(0, 0.12, 0.40)
			_heap.visible = false
		"raupe":
			_blade = kart.visual.find_child("on-blade", true, false) as Node3D
			_heap = _lump(EARTH)
			add_child(_heap)
			_heap.visible = false
		"betonmischer":
			_drum = kart.visual.find_child("drum", true, false) as Node3D
			_stream = _beam(0.17, GREY)
		"kran":
			_hide("on-boom")
			for k in 3:
				_crane.append(_beam(0.2 - k * 0.045, Color("ffc21e") if k % 2 == 0 else Color("fff6e4")))
			_cable = _beam(0.045, Color("2b2f3c"))
			_hook = load_model("hook").instantiate() as Node3D
			_hook.scale = Vector3.ONE * 0.7
			add_child(_hook)
			_reach = Vector3(0, 4.4, 2.7)
			_want = _reach
		"feuerwehr":
			_jet = _make_jet()
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.6
	_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ff5a3c")
	mat.roughness = 0.3
	_ring.material_override = mat
	_ring.position.y = 0.35
	_ring.scale = Vector3(1, 1, 1.35)
	_ring.visible = false
	add_child(_ring)

static func load_model(id: String) -> PackedScene:
	return load("res://assets/models/rescue/%s.glb" % id) as PackedScene

func _hide(part: String) -> void:
	var node := kart.visual.find_child(part, true, false) as Node3D
	if node:
		node.hide()

static func _lump(color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	node.mesh = ball
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	if not Surf.unseen():
		mat.normal_enabled = true
		mat.normal_texture = SurfaceLook.texture("soil_normal")
		mat.uv1_scale = Vector3(2, 1, 1)
	node.material_override = mat
	return node

func _beam(thick: float, color: Color) -> MeshInstance3D:
	var node := CraneRig.make_cable(thick, color)
	add_child(node)
	node.visible = false
	return node

func _make_jet() -> CPUParticles3D:
	var jet := CPUParticles3D.new()
	jet.emitting = false
	jet.amount = 70
	jet.lifetime = 0.85
	jet.local_coords = false
	jet.direction = Vector3(0, 0.55, 1)
	jet.spread = 4.0
	jet.initial_velocity_min = 11.0
	jet.initial_velocity_max = 12.5
	jet.gravity = Vector3(0, -14, 0)
	jet.mesh = SiteWorld.lump_mesh(0.16, Color("6fd0ff"))
	jet.position = Vector3(0, 1.9, 0.8)
	add_child(jet)
	return jet

# --- Keys ------------------------------------------------------------------------------------------------

## Reads what his hands do. In kid mode the gas key works too: small hands do not look for a button.
var one_way := 0.0               ## seconds the same key left or right has been held
var _side := 0.0

func listen(delta: float) -> void:
	var raw := e.source.latest()
	var gas := e.assist.kid and raw.accelerate > 0.5
	# A small hand hits whatever key there is: at work a fresh tap on left or right counts too.
	var side := signf(raw.steer) if absf(raw.steer) > 0.5 else 0.0
	var tap := e.assist.kid and busy and side != 0.0 and side != _side
	one_way = one_way + delta if side != 0.0 and side == _side else 0.0
	_side = side
	pressed = raw.use or raw.horn or (gas and not _gas) or tap
	held = e.source.holding() or gas or (e.assist.kid and one_way > 2.5)
	_gas = gas
	idle = 0.0 if held or pressed or absf(raw.steer) > 0.2 or raw.accelerate > 0.3 or raw.drift else idle + delta
	quiet += delta
	wait = maxf(0.0, wait - delta)

func at_it() -> bool:
	return idle < TOUCHED

## One stroke of work begins now if he wants it.
func strikes(every: float) -> bool:
	if wait > 0.0 or not (pressed or held):
		return false
	wait = every
	strokes += 1
	return true

## `worth`: seconds of "nothing gets done" it makes up for. Scraping a little while he drives in circles
## is not much.
func did_something(worth := 1000.0) -> void:
	quiet = maxf(0.0, quiet - worth)

func spot(ahead: float) -> Vector3:
	return kart.ground_position() + _flat_way() * ahead

func _flat_way() -> Vector3:
	var way := kart.forward()
	way.y = 0.0
	return way.normalized() if way.length() > 0.01 else Vector3.FORWARD

# --- What it shows ---------------------------------------------------------------------------------------

## The bucket goes down at `at` (world), and comes up again by itself.
func dig_at(at: Vector3) -> void:
	_want = to_local(at)
	_tilt = -0.5
	get_tree().create_timer(0.34, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			_want = Vector3(signf(_want.x) * 1.0, 3.2, 2.2)
			_tilt = 0.9)

func bucket() -> Vector3:
	return to_global(_reach)

func tray_top() -> Vector3:
	return to_global(Vector3(0, 1.35, -0.7))

func tip() -> void:
	_tray_up = 1.15

## The chute or the hose reaches to there now; INF: off.
func stream(to: Vector3) -> void:
	_stream_to = to
	if _jet:
		_jet.emitting = to != Vector3.INF
	var sound := "hose" if kind == "feuerwehr" else "rumble"
	if to == Vector3.INF:
		if _hum:
			_hum.stop()
	elif _hum == null or not _hum.playing:
		if _hum == null:
			_hum = AudioStreamPlayer3D.new()
			_hum.stream = LoopSound.of(sound)
			_hum.bus = &"Effects"
			_hum.max_distance = 40.0
			_hum.volume_db = -8.0
			add_child(_hum)
		_hum.play()

func hook_place() -> Vector3:
	return to_global(Vector3(0, 2.6, 2.7))

func point_crane(at: Vector3) -> void:
	_want = to_local(at)

func rest_crane() -> void:
	_want = Vector3(0, 4.4, 2.7)

func swims(on: bool) -> void:
	if _ring.visible != on:
		_ring.visible = on
		if on:
			world.burst(kart.ground_position(), Color("9fe0ff"), 22, 0.2, 7.0)
			say("splash", -4.0)

func say(sound: String, db := 0.0, pitch := 1.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://assets/sfx/%s.wav" % sound)
	player.volume_db = db
	player.pitch_scale = pitch * randf_range(0.93, 1.07)
	player.bus = &"Effects"
	player.max_distance = 60.0
	player.unit_size = 14.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _process(delta: float) -> void:
	_time += delta
	var ease := 1.0 - exp(-delta * 13.0)
	_reach = _reach.lerp(_want, ease)
	match kind:
		"bagger":
			_draw_arm(delta)
		"kipper":
			_tray_up = maxf(0.0, _tray_up - delta)
			var up := smoothstep(0.0, 0.35, _tray_up) * 0.95
			_tray.rotation.x = lerp_angle(_tray.rotation.x, -up, 1.0 - exp(-delta * 10.0))
			_show_load(Vector3(0.66, 0.62, 0.95), ROOM)
		"raupe":
			_blade.rotation.x = 0.03 * sin(_time * 21.0) if cargo > 0.2 else lerpf(_blade.rotation.x, -0.12, ease)
			_show_load(Vector3(3.1, 1.7, 1.5), BLADE_ROOM)
			_heap.position = Vector3(0, 0.12, 1.95)
		"betonmischer":
			if _drum:
				_drum.rotate_object_local(Vector3.BACK, delta * (5.0 if _stream_to != Vector3.INF else 1.4))
			_stream.visible = _stream_to != Vector3.INF
			if _stream.visible:
				CraneRig.stretch(_stream, Vector3(0, 1.75, 1.5), to_local(_stream_to))
		"kran":
			_draw_crane()

func _show_load(full: Vector3, room: float) -> void:
	var u := clampf(cargo / room, 0.0, 1.0)
	_heap.visible = u > 0.03
	var s := pow(u, 0.45)
	_heap.scale = _heap.scale.lerp(Vector3(full.x * minf(1.0, s * 1.2), full.y * s, full.z * minf(1.0, s * 1.1)).max(Vector3.ONE * 0.01), 0.25)

func _draw_arm(delta: float) -> void:
	var p := _reach - _arm.position
	_arm.rotation.y = lerp_angle(_arm.rotation.y, atan2(p.x, p.z), 1.0 - exp(-delta * 16.0))
	var out := Vector2(p.x, p.z).length()
	var far := clampf(Vector2(out, p.y).length(), 1.0, BOOM + STICK - 0.03)
	var base := atan2(p.y, out)
	var first := base + acos(clampf((BOOM * BOOM + far * far - STICK * STICK) / (2.0 * BOOM * far), -1.0, 1.0))
	var elbow := Vector2(cos(first), sin(first)) * BOOM / ARM
	var end := Vector2(cos(base), sin(base)) * far / ARM
	var second := (end - elbow).angle()
	_boom.transform = Transform3D(Basis(Vector3.RIGHT, -first), Vector3.ZERO)
	_stick.transform = Transform3D(Basis(Vector3.RIGHT, -second), Vector3(0, elbow.y, elbow.x))
	_scoop.transform = Transform3D(Basis(Vector3.RIGHT, lerpf(_scoop.rotation.x, _tilt, 1.0 - exp(-delta * 12.0))), Vector3(0, end.y, end.x))

## Hinge behind the cab, three pieces one in the other, the cable straight down to the hook.
func _draw_crane() -> void:
	var hinge := Vector3(0, 1.5, -0.6)
	var tip := _reach
	for k in 3:
		_crane[k].visible = true
		CraneRig.stretch(_crane[k], hinge.lerp(tip, maxf(0.0, k / 3.0 - 0.05)), hinge.lerp(tip, (k + 1) / 3.0))
	var low := tip - global_basis.inverse() * Vector3(0, 1.0, 0)
	if piece and is_instance_valid(piece.node):
		low = to_local(piece.node.global_position + Vector3.UP * (piece.tall * piece.node.global_basis.y.length() + 0.5))
	_cable.visible = true
	CraneRig.stretch(_cable, tip, low)
	_hook.position = low + Vector3(0, 0.25, 0)
