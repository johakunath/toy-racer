class_name GardenLife extends Node3D
## What moves in Gartenrunde (the still things come from tools/track_garden.gd): the lawn
## sprinkler's water sweeping back and forth over the road, a splash and a "plitsch" when a kart
## drives through the puddle. The gnomes look after the karts and nod.
## Nothing here has collision: it can never touch, stop or block a kart.

@export var puddles: Array[Vector4] = []   ## x, y (road surface), z, radius
@export var sprinkler := Vector3.INF       ## foot of the sprinkler (INF: none)
@export var sprinkler_reach := 26.0        ## metres the water flies
@export var swing := Vector4.INF           ## x, y, z, yaw: a swing with two of his toys (INF: none)
@export var picnic := Vector4.INF          ## x, y, z, yaw: the blanket they sit round
@export var gnomes := 0                    ## how many children named Gnome0, Gnome1 ...

const C_WATER := Color(0.55, 0.8, 1.0, 0.75)
const DROPS := 72
const SPRINKLER_RATE := 30.0      ## drops per second
const SPRINKLER_SWEEP := 1.1      ## radians to each side of its middle direction
const SPRINKLER_SPEED := 0.45     ## sweeps per second (radians of phase)
const FLIGHT := 1.6               ## seconds a sprinkler drop flies
const GNOME_SEES := 24.0          ## metres from which the gnomes follow a kart
const SPLASH_SPEED := 3.0         ## a kart must be at least this fast (m/s) to splash
const SPLASH_GAP := 0.35          ## seconds between two splashes of one kart

var _drops: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _age := PackedFloat32Array()
var _next := 0
var _emit := 0.0
var _time := 0.0
var _aim := 0.0                   ## middle direction of the sweep (toward the nearest road)
var _head: MeshInstance3D         ## the sprinkler's turning nozzle
var _karts: Array[Node3D] = []
var _scan_wait := 0.0
var _splash_at := {}              ## kart -> time of its last splash
var _splash_sound: AudioStreamPlayer3D
var _seats: Array[Node3D] = []     ## the swing's seats
var _heads: Array[Node3D] = []     ## the gnomes' heads, and how far each is turned
var _gnome_turn := PackedFloat32Array()
var _floor_y := -1.0               ## drops vanish below this (the lawn)

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		_build_toys()
	_gnome_turn.resize(gnomes)
	for k in gnomes:
		_heads.append(get_node("Gnome%d" % k).find_child("head", true, false) as Node3D)
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = C_WATER
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.emission_enabled = true
	mat.emission = Color(0.45, 0.7, 1.0)
	mat.emission_energy_multiplier = 0.3
	for k in DROPS:
		var drop := MeshInstance3D.new()
		drop.mesh = mesh
		drop.material_override = mat
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.top_level = true
		drop.visible = false
		add_child(drop)
		_drops.append(drop)
		_vel.append(Vector3.ZERO)
	_age.resize(DROPS)
	_age.fill(99.0)
	if sprinkler != Vector3.INF:
		_head = MeshInstance3D.new()
		var nozzle := CylinderMesh.new()
		nozzle.top_radius = 0.12
		nozzle.bottom_radius = 0.22
		nozzle.height = 1.1
		_head.mesh = nozzle
		_head.material_override = ToyParts.material(Color("ffc81e"))
		_head.top_level = true
		add_child(_head)
	_splash_sound = AudioStreamPlayer3D.new()
	_splash_sound.stream = load("res://assets/sfx/splash.wav")
	_splash_sound.bus = &"Effects"
	_splash_sound.max_distance = 40.0
	add_child(_splash_sound)
	if sprinkler != Vector3.INF:
		_floor_y = sprinkler.y - 0.3

## His toys on the swing and round the picnic blanket.
func _build_toys() -> void:
	if swing != Vector4.INF:
		var frame := (load("res://assets/models/rescue/swing.glb") as PackedScene).instantiate() as Node3D
		frame.transform = Transform3D(Basis(Vector3.UP, swing.w), Vector3(swing.x, swing.y, swing.z))
		add_child(frame)
		ToyLook.apply(frame, ToyLook.Kind.KART)
		for k in 2:
			var seat := frame.find_child(["seat-a", "seat-b"][k], true, false) as Node3D
			var rider := RescueActor.new()
			rider.setup(["loewenjunges", "katze"][k], 2.7)
			rider.position = Vector3(0, -6.4, 0)
			seat.add_child(rider)
			_seats.append(seat)
	if picnic != Vector4.INF:
		var turn := Basis(Vector3.UP, picnic.w)
		for spec: Array in [["elch", 3.8, Vector3(-6.8, 0, 0)], ["hase", 3.2, Vector3(0.6, 0, -6.2)], ["loewe", 3.6, Vector3(6.9, 0, 1.0)], ["robbe", 2.2, Vector3(-2.6, 0, -6.0)]]:
			var guest := RescueActor.new()
			guest.setup(spec[0], spec[1])
			var off := turn * (spec[2] as Vector3)
			guest.position = Vector3(picnic.x, picnic.y, picnic.z) + off
			guest.rotation.y = atan2(-off.x, -off.z)
			guest.breath = 2.0
			add_child(guest)

func _process(delta: float) -> void:
	_time += delta
	for k in _seats.size():
		_seats[k].rotation.x = sin(_time * (1.5 + 0.12 * k) + k * 1.7) * 0.55
	_scan(delta)
	_turn_gnomes(delta)
	if sprinkler != Vector3.INF:
		_sprinkle(delta)
	for kart in _karts:
		if is_instance_valid(kart):
			_check_puddles(kart)
	for k in DROPS:
		if _age[k] > 50.0:
			continue
		_age[k] += delta
		var drop := _drops[k]
		_vel[k].y -= 9.8 * delta
		drop.global_position += _vel[k] * delta
		if drop.global_position.y < _floor_y or _age[k] > FLIGHT * 1.4:
			_age[k] = 99.0
			drop.visible = false

## Each gnome turns its head after the nearest kart (as far as a neck goes) and nods to it.
func _turn_gnomes(delta: float) -> void:
	for k in _heads.size():
		var head := _heads[k]
		var stand := head.get_parent() as Node3D
		var turn := 0.0
		var nod := 0.0
		var reach := GNOME_SEES
		for kart in _karts:
			var ball := kart.get("sphere") as Node3D if is_instance_valid(kart) else null
			if ball == null:
				continue
			var to := stand.global_basis.inverse() * (ball.global_position - head.global_position)
			if to.length() < reach:
				reach = to.length()
				turn = clampf(atan2(to.x, to.z), -1.3, 1.3)
				nod = 0.05 + 0.09 * sin(_time * 7.0 + k)
		_gnome_turn[k] = lerpf(_gnome_turn[k], turn, 1.0 - exp(-delta * 7.0))
		head.basis = Basis(Vector3.UP, _gnome_turn[k]) * Basis(Vector3.RIGHT, nod) * Basis(Vector3.BACK, 0.05 * sin(_time * 1.6 + k * 2.0))

func _scan(delta: float) -> void:
	_scan_wait -= delta
	if _scan_wait > 0.0:
		return
	_scan_wait = 1.0
	_karts.clear()
	for node in get_tree().root.find_children("*", "Kart", true, false):
		_karts.append(node as Node3D)
	if sprinkler != Vector3.INF and _aim == 0.0 and not _karts.is_empty():
		_aim = _nearest_road_yaw()

## The direction from the sprinkler to the nearest bit of road, from the track's racing line.
func _nearest_road_yaw() -> float:
	var track := get_parent() as Node3D
	var line := track.get_node_or_null("RacingLine") as Path3D if track else null
	if line == null or line.curve == null:
		return 0.001
	var best := Vector3.ZERO
	var best_d := INF
	for p in line.curve.get_baked_points():
		var d := Vector2(p.x - sprinkler.x, p.z - sprinkler.z).length()
		if d < best_d:
			best_d = d
			best = p
	return atan2(best.x - sprinkler.x, best.z - sprinkler.z) + 0.001

func _sprinkle(delta: float) -> void:
	var yaw := _aim + sin(_time * SPRINKLER_SPEED * TAU / 2.0) * SPRINKLER_SWEEP
	var dir := Vector3(sin(yaw), 0.0, cos(yaw))
	if _head:
		_head.global_transform = Transform3D(Basis.looking_at(dir + Vector3.UP * 0.8).rotated(dir.cross(Vector3.UP).normalized(), PI * 0.5),
			sprinkler + Vector3(0, 1.3, 0))
	_emit += delta * SPRINKLER_RATE
	while _emit >= 1.0:
		_emit -= 1.0
		var reach := sprinkler_reach * randf_range(0.8, 1.05)
		# A drop that lands `reach` metres away after FLIGHT seconds.
		var v := dir * (reach / FLIGHT) + Vector3.UP * (0.5 * 9.8 * FLIGHT)
		v += Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), randf_range(-0.4, 0.4))
		_spawn(sprinkler + Vector3(0, 1.6, 0), v, randf_range(0.18, 0.28))

func _spawn(at: Vector3, v: Vector3, size: float) -> void:
	var k := _next
	_next = (_next + 1) % DROPS
	_age[k] = 0.0
	_vel[k] = v
	var drop := _drops[k]
	drop.visible = true
	drop.global_position = at
	drop.scale = Vector3(size, size * 1.4, size)

func _check_puddles(kart: Node3D) -> void:
	var ball := kart.get("sphere") as Node3D
	if ball == null:
		return
	var at := ball.global_position
	for p in puddles:
		var d := Vector2(at.x - p.x, at.z - p.z).length()
		if d > p.w or at.y > p.y + 1.6:
			continue
		var speed := (ball as RigidBody3D).linear_velocity.length() if ball is RigidBody3D else 5.0
		if speed < SPLASH_SPEED or _time - float(_splash_at.get(kart, -9.0)) < SPLASH_GAP:
			continue
		_splash_at[kart] = _time
		for k in 10:
			var a := randf() * TAU
			var out := Vector3(cos(a), 0, sin(a))
			_spawn(Vector3(at.x, p.y + 0.2, at.z) + out * 0.6, out * randf_range(1.5, 3.5) + Vector3.UP * randf_range(3.0, 5.5), randf_range(0.14, 0.24))
		if _splash_sound.stream and (not _splash_sound.playing or _splash_sound.get_playback_position() > 0.25):
			_splash_sound.global_position = at
			_splash_sound.pitch_scale = randf_range(0.9, 1.15)
			_splash_sound.play()
