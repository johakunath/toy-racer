class_name ParkLife extends AlpineLife
## What moves on the lawns of Spielplatz-Runde (the still things come from tools/track_park.gd):
## toys in the bouncy castle and on the trampolines, marbles in the marble run, water jets and the
## bucket that tips over, the football match, kites, balloons, the big ice cream, and the chime bars
## that play "Alle meine Entchen" when a player drives past them. Only to look at and to hear:
## nothing here has a collider, and nothing is built in the headless checks.

@export var castle := Transform3D()
@export var marble_frame := Transform3D()
@export var marble_way := PackedVector3Array()     ## in the frame's space, a closed round
@export var lift := Transform3D()
@export var pinwheels: Array[Transform3D] = []
@export var sprays: Array[Transform3D] = []        ## nozzles; y is the way the water goes
@export var jets := PackedVector3Array()           ## fountains out of the ground
@export var bucket := Vector3.ZERO                 ## its axle
@export var trampolines := PackedVector3Array()
@export var rocket := Vector3.ZERO                 ## its nozzle
@export var ice := Vector3.ZERO
@export var balloons := Vector3.ZERO
@export var pitch := Transform3D()
@export var pitch_half := Vector2.ZERO
@export var kites: Array[Vector4] = []             ## x, ground, z, height of the string
@export var flags: Array[Transform3D] = []
@export var wheel := Transform3D()                 ## the ship's
@export var song_at: Array[Transform3D] = []       ## under the rail; x along the road
@export var song_notes := PackedInt32Array()       ## semitones over C

const COLORS: Array[Color] = [Color("e3241b"), Color("ffc400"), Color("1f6fe0"), Color("2fb84a"), Color("ff7412"), Color("8e44d8")]
const JUMPERS := [["hase", -3.4, -0.4, 2.2, 0.0], ["elch", 0.2, -2.0, 2.4, 0.37], ["schnecke", 3.2, 0.6, 2.0, 0.71], ["dino", -0.8, 1.6, 2.1, 0.55]]
const BOUNCE := 1.25             ## seconds per jump in the castle
const FLIP := 1.9                ## seconds per jump on a trampoline
const MARBLES := 9
const MARBLE_SPEED := 5.2
const BUCKET_ROUND := 9.0
const PASS := 1.15               ## seconds a football pass takes
const SONG_REST := 6.0           ## the song may start again after this
const NOTE_COLOR := {0: Color("e3241b"), 2: Color("ff7a12"), 4: Color("ffc81e"), 5: Color("35b84a"), 7: Color("1f7fe8"), 9: Color("8e44d8")}

var _castle_body: Node3D
var _castle_rest := Transform3D()
var _jumpers: Array[Node3D] = []
var _flippers: Array[Node3D] = []
var _nets: Array[Node3D] = []
var _marbles: Array[Node3D] = []
var _marble_at := PackedFloat32Array()     ## metres along the way at every point
var _screw: Node3D
var _spinners: Array[Node3D] = []
var _pail: Node3D
var _pail_water: Node3D
var _gush: GPUParticles3D
var _spray_nodes: Array[GPUParticles3D] = []
var _cone: Node3D
var _bunch: Node3D
var _team: Array[Node3D] = []
var _spots: Array[Vector3] = []
var _ball: Node3D
var _kite_nodes: Array[Node3D] = []
var _tails: Array = []
var _flag_nodes: Array[Node3D] = []
var _helm: Node3D
var _bars: Array[Node3D] = []
var _bar_glow: Array[StandardMaterial3D] = []
var _bar_hit := PackedFloat32Array()
var _ducks: Array[Node3D] = []
var _last := {}                  ## kart -> how far it is past every bar's line
var _players: Array[Node3D] = []
var _bells: Array[AudioStreamPlayer] = []
var _next_bell := 0
var _singer: Node3D              ## whose drive plays the song
var _sung := 0.0
var _look_for_players := 0.0

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_fill_castle()
	_hang_trampolines()
	_start_marbles()
	_open_water()
	_put_ice_cream()
	_kick_off()
	for k in kites.size():
		_fly_kite(k)
	for k in flags.size():
		_flag_nodes.append(_holder(flags[k], _pennant(COLORS[k * 2 % 6])))
	_make_helm()
	_hang_chimes()
	_puffs(rocket, 10, 2.6, Vector3(0, -0.5, 0), 0.9, 0.5, Color(0.96, 0.96, 1.0, 0.7))
	set_process(true)

func _process(delta: float) -> void:
	_mind_animals(delta)
	delta = minf(delta, 0.1)
	_bounce()
	_flip()
	_roll_marbles()
	_tip()
	_play_football()
	_blow()
	_cone.rotation.y = _time * 0.6
	_helm.basis = wheel.basis * Basis(Vector3.BACK, 0.9 * sin(_time * 0.5))
	_sing(delta)

# --- Bouncy castle, trampolines -----------------------------------------------------------------

func _buddy(id: String, height: float) -> Node3D:
	var node := (load(TOY % id) as PackedScene).instantiate() as Node3D
	var holder := Node3D.new()
	holder.add_child(node)
	node.scale = Vector3.ONE * height / 0.7
	add_child(holder)
	ToyLook.apply(holder, ToyLook.Kind.DRIVER)
	return holder

func _fill_castle() -> void:
	_castle_body = get_parent().get_node_or_null("BouncyCastle") as Node3D
	if _castle_body:
		_castle_rest = _castle_body.transform
	for j: Array in JUMPERS:
		_jumpers.append(_buddy(j[0], j[3]))

func _bounce() -> void:
	var press := 0.0
	for k in _jumpers.size():
		var j: Array = JUMPERS[k]
		var t := _time / BOUNCE + float(j[4])
		var u := fposmod(t, 1.0)
		var up := 4.0 * u * (1.0 - u)
		var squash := 1.0 - 0.28 * maxf(1.0 - up * 5.0, 0.0)
		var spin := TAU * smoothstep(0.1, 0.9, u) if int(t) % 4 == k else 0.0
		press += maxf(1.0 - up * 4.0, 0.0)
		var at := Vector3(j[1] + 0.8 * sin(_time * 0.4 + k * 2.0), 1.45 + 2.5 * up - 0.15 * (1.0 - squash), j[2] + 0.6 * cos(_time * 0.33 + k))
		_jumpers[k].transform = castle * Transform3D(Basis(Vector3.UP, 0.7 * sin(_time * 0.6 + k * 1.7) + spin) * Basis.from_scale(Vector3(2.0 - squash, squash, 2.0 - squash)), at)
	if _castle_body:
		var puff := 0.012 * sin(_time * 5.0) - 0.022 * press
		_castle_body.transform = _castle_rest * Transform3D(Basis.from_scale(Vector3(1.0 - puff * 0.4, 1.0 + puff, 1.0 - puff * 0.4)), Vector3.ZERO)

func _hang_trampolines() -> void:
	for k in trampolines.size():
		var disc := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.is_hemisphere = true
		mesh.radius = 2.55
		mesh.height = 1.0
		mesh.radial_segments = 32
		mesh.rings = 6
		disc.mesh = mesh
		disc.material_override = ToyParts.material(Color("262b38"), 0.7)
		disc.position = trampolines[k]
		add_child(disc)
		_nets.append(disc)
		_flippers.append(_buddy(["loewenjunges", "katze", "baer"][k % 3], 2.3))

## Up they go, with a somersault every other time; the mat gives under them.
func _flip() -> void:
	for k in _flippers.size():
		var t := _time / FLIP + k * 0.43
		var u := fposmod(t, 1.0)
		var on := 0.14                # this much of the round the feet are on the mat
		var dip := sin(PI * minf(u / on, 1.0))
		var v := clampf((u - on) / (1.0 - on), 0.0, 1.0)
		var up := 4.0 * v * (1.0 - v)
		var turn := TAU * smoothstep(0.15, 0.85, v) * (1.0 if int(t) % 2 == 0 else 0.0)
		var tall := 2.3 * 0.5
		var middle := Vector3(0, tall, 0)
		var basis := Basis(Vector3.UP, k * 1.3 + _time * 0.2) * Basis(Vector3.RIGHT, turn)
		_flippers[k].transform = Transform3D(basis * Basis.from_scale(Vector3(1.0 + 0.12 * dip, 1.0 - 0.2 * dip, 1.0 + 0.12 * dip)), trampolines[k] + Vector3(0, 5.2 * up - 0.75 * dip, 0) + middle - basis * middle)
		_nets[k].scale = Vector3(1.0, -(0.06 + 0.85 * dip + 0.05 * sin(u * 40.0) * exp(-(u - on) * 14.0) * float(u > on)), 1.0)

# --- Marble run -------------------------------------------------------------------------------------

func _start_marbles() -> void:
	var long := 0.0
	_marble_at.append(0.0)
	for k in marble_way.size():
		long += marble_way[k].distance_to(marble_way[(k + 1) % marble_way.size()])
		_marble_at.append(long)
	for k in MARBLES:
		var ball := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.64
		mesh.height = 1.28
		mesh.radial_segments = 24
		mesh.rings = 12
		ball.mesh = mesh
		ball.material_override = ToyParts.material(COLORS[k % 6].lightened(0.1), 0.08, 1.0)
		add_child(ball)
		_marbles.append(ball)
	var parts := ToyParts.new(0.4, 0.4)
	parts.cylinder(Vector3(0, 5.0, 0), 0.42, 0.42, 10.0, _paint(Color("fff4e0")), Basis.IDENTITY, 20)
	for k in 90:      # a screw that carries them up
		var a := TAU * k / 12.0
		parts.ball(Vector3(cos(a) * 0.55, k * 0.11, sin(a) * 0.55), Vector3(0.3, 0.09, 0.3), _paint(Color("e3241b")), Basis.IDENTITY, 0)
	_screw = _holder(lift, parts)
	for at in pinwheels:
		var sail := ToyParts.new(0.4, 0.4)
		for k in 8:
			var a := TAU * k / 8.0
			sail.ball(Vector3(cos(a), sin(a), 0) * 0.85, Vector3(0.75, 0.3, 0.1), _paint(COLORS[k % 6]), Basis(Vector3.BACK, a + 0.4))
		sail.ball(Vector3(0, 0, 0.08), Vector3.ONE * 0.26, _paint(Color("ffc400")))
		_spinners.append(_holder(at, sail))

func _roll_marbles() -> void:
	var n := marble_way.size()
	var long := _marble_at[n]
	for k in _marbles.size():
		var s := fposmod(_time * MARBLE_SPEED + long * k / _marbles.size(), long)
		var i := 0
		while i < n - 1 and _marble_at[i + 1] < s:
			i += 1
		var a := marble_way[i]
		var b := marble_way[(i + 1) % n]
		var at := a.lerp(b, (s - _marble_at[i]) / maxf(_marble_at[i + 1] - _marble_at[i], 0.001))
		_marbles[k].position = marble_frame * at
		_marbles[k].basis = marble_frame.basis * Basis(Vector3.BACK, -at.x / 0.64)
	_screw.rotation.y = lift.basis.get_euler().y - _time * 2.4
	for k in _spinners.size():
		_spinners[k].basis = pinwheels[k].basis * Basis(Vector3.BACK, _time * (1.4 if k else -1.1))

# --- Water --------------------------------------------------------------------------------------------

func _spray(at: Vector3, way: Vector3, speed: float, amount: int, life: float, spread := 6.0, size := 0.16) -> GPUParticles3D:
	var flight := ParticleProcessMaterial.new()
	flight.direction = way
	flight.spread = spread
	flight.initial_velocity_min = speed * 0.9
	flight.initial_velocity_max = speed * 1.08
	flight.gravity = Vector3(0, -9.0, 0)
	flight.scale_min = 0.6
	flight.scale_max = 1.5
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.86, 0.96, 1.0, 0.75)
	look.albedo_texture = _dot()
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = look
	var node := GPUParticles3D.new()
	node.process_material = flight
	node.draw_pass_1 = quad
	node.amount = amount
	node.lifetime = life
	node.preprocess = life
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_aabb = AABB(Vector3(-8, -7, -8), Vector3(16, 18, 16))
	node.visibility_range_end = 90.0
	add_child(node)
	return node

func _open_water() -> void:
	for x in sprays:
		_spray(x.origin, x.basis.y, 3.4, 70, 0.75, 9.0, 0.2)
	for at in jets:
		_spray_nodes.append(_spray(at, Vector3.UP, 7.0, 110, 1.45, 3.0, 0.24))
	_spray(spout, Vector3.UP, 6.5, 200, 1.5, 14.0, 0.26)
	var parts := ToyParts.new(0.35, 0.5)
	var red := _paint(Color("e3241b"))
	parts.turned(Vector3(0, -1.5, 0), PackedVector2Array([Vector2(0.9, 0.0), Vector2(1.45, 2.5), Vector2(1.55, 2.6), Vector2(1.55, 2.8), Vector2(1.4, 2.8), Vector2(0.86, 0.1), Vector2(0.02, 0.1)]), [red, _paint(Color("ffc400"))] as Array[Color], 10, true)
	parts.cylinder(Vector3(0, -1.5, 0), 0.9, 0.9, 0.1, red, Basis.IDENTITY, 24)
	for s: float in [-1.0, 1.0]:
		_bar(parts, Vector3(0, 0, s * 1.2), Vector3(0, 0, s * 1.8), 0.14, _paint(Color("c3ccd8")))
	_pail = _holder(Transform3D(Basis.IDENTITY, bucket), parts)
	var water := ToyParts.new(0.1, 1.0)
	water.cylinder(Vector3.ZERO, 1.36, 1.3, 0.08, Surf.of(Color("5cc4f4"), Surf.CERAMIC), Basis.IDENTITY, 24)
	_pail_water = water.build()
	_pail.add_child(_pail_water)
	_gush = _spray(bucket + Vector3(-1.5, 0.2, 0), Vector3(-0.8, -0.2, 0), 2.4, 420, 1.1, 22.0, 0.42)
	_gush.emitting = false

## The bucket fills, leans, tips over, swings back.
func _tip() -> void:
	var t := fmod(_time, BUCKET_ROUND)
	var fill := clampf(t / 6.4, 0.0, 1.0)
	var lean := 0.05 * sin(_time * 3.0) * fill
	if t > 6.4:
		lean = 2.0 * smoothstep(6.4, 7.0, t) * (1.0 - smoothstep(7.8, 8.6, t)) + 0.16 * sin((t - 8.4) * 9.0) * float(t > 8.4) * exp(-(t - 8.4) * 3.0)
	_pail.basis = Basis(Vector3.BACK, lean)
	_pail_water.visible = t < 6.9
	_pail_water.position.y = lerpf(-1.2, 1.1, fill)
	_gush.emitting = t > 6.7 and t < 7.5
	for k in _spray_nodes.size():     # the fountains take turns
		_spray_nodes[k].emitting = sin(_time * 1.3 - k * TAU / _spray_nodes.size()) > -0.35

# --- Kiosk, football, kites -----------------------------------------------------------------------------

func _put_ice_cream() -> void:
	_cone = (load("res://assets/models/fair/ice_cream.glb") as PackedScene).instantiate() as Node3D
	ToyLook.apply(_cone, ToyLook.Kind.DRIVER)
	add_child(_cone)
	_cone.position = ice
	_cone.scale = Vector3.ONE * 0.62
	_sell_balloons()

func _sell_balloons() -> void:
	_bunch = Node3D.new()
	_bunch.position = balloons
	add_child(_bunch)
	var parts := ToyParts.new(0.2, 0.8)
	for k in 11:
		var a := k * 2.4
		var r := 0.42 * sqrt(float(k))
		var top := Vector3(cos(a) * r, 5.6 + 0.9 * cos(r * 1.4), sin(a) * r)
		parts.ball(top, Vector3(0.52, 0.64, 0.52), _paint(COLORS[k % 6].lightened(0.12)))
		parts.cylinder(top - Vector3(0, 0.68, 0), 0.03, 0.09, 0.1, _paint(COLORS[k % 6]), Basis.IDENTITY, 8)
		_bar(parts, top - Vector3(0, 0.7, 0), Vector3(0, 1.6, 0), 0.018, Color("fbfbf6"))
	_bunch.add_child(parts.build())
	var seller := _buddy("elch", 2.4)
	seller.position = balloons + Vector3(0.5, 0.05, 0)

func _kick_off() -> void:
	var h := pitch_half
	for p: Array in [["loewe", -0.72, 0.0, 2.4], ["hase", -0.25, -0.55, 2.1], ["katze", 0.12, 0.5, 2.1], ["dino", 0.45, -0.4, 2.2], ["baer", 0.93, 0.0, 2.6]]:
		var node := _buddy(p[0], p[3])
		var at := pitch * Vector3(float(p[1]) * h.x, 0.0, float(p[2]) * h.y)
		_team.append(node)
		_spots.append(at)
	var parts := ToyParts.new(0.3, 0.6)
	parts.ball(Vector3.ZERO, Vector3.ONE * 0.5, Color("ffffff"), Basis.IDENTITY, 2)
	for d: Vector3 in [Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0.9, 0.45, 0), Vector3(-0.9, -0.45, 0), Vector3(0.28, 0.45, 0.85), Vector3(-0.28, -0.45, -0.85), Vector3(-0.72, 0.45, 0.53), Vector3(0.72, -0.45, -0.53), Vector3(-0.72, 0.45, -0.53), Vector3(0.72, -0.45, 0.53), Vector3(0.28, 0.45, -0.85), Vector3(-0.28, -0.45, 0.85)]:
		parts.ball(d.normalized() * 0.42, Vector3(0.17, 0.17, 0.17), Color("23262e"))
	_ball = _holder(Transform3D.IDENTITY, parts)

## The ball goes from one to the next and at last at the goal; the keeper catches it and throws it back.
func _play_football() -> void:
	var n := _spots.size()
	var t := _time / PASS
	var from := int(t) % n
	var to := (from + 1) % n
	var u := fposmod(t, 1.0)
	var v := clampf(u / 0.82, 0.0, 1.0)
	var a := _spots[from]
	var b := _spots[to]
	var high := 3.6 if from == n - 1 else (2.2 if from == n - 2 else 0.9)
	_ball.position = a.lerp(b, v) + Vector3(0, 0.55 + high * 4.0 * v * (1.0 - v), 0)
	_ball.basis = Basis((b - a).normalized().cross(Vector3.DOWN).normalized(), _time * 9.0)
	for k in n:
		var to_ball := _ball.position - _spots[k]
		var yaw := atan2(to_ball.x, to_ball.z)
		var hop := 0.0
		var tip := 0.0
		if k == from:         # kicked it
			hop = 0.7 * sin(PI * minf(u * 2.2, 1.0))
			tip = -0.35 * sin(PI * minf(u * 2.2, 1.0))
		elif k == to:
			hop = (1.5 if k == n - 1 else 0.3) * sin(PI * smoothstep(0.5, 1.0, u))
		else:
			hop = 0.12 * absf(sin(_time * 5.0 + k))
		_team[k].transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tip), _spots[k] + Vector3(0, hop, 0))

func _pennant(color: Color) -> ToyParts:
	var parts := ToyParts.new(0.7, 0.0)
	var cloth := Surf.of(color, Surf.LINEN)
	for k in 5:
		var u := k / 5.0
		parts.box(Vector3(0.25 + u * 2.2, 0.0, 0.12 * sin(u * 5.0)), Vector3(0.52, 1.1 * (1.0 - u * 0.75), 0.05), cloth, Basis(Vector3.UP, -0.25 * cos(u * 5.0)))
	return parts

func _fly_kite(k: int) -> void:
	var parts := ToyParts.new(0.5, 0.1)
	var a := Surf.of(COLORS[k * 2 % 6], Surf.SATIN)
	var b := Surf.of(COLORS[(k * 2 + 1) % 6], Surf.SATIN)
	var p := [Vector3(0, 2.0, 0), Vector3(1.4, 0.5, 0), Vector3(0, -2.2, 0), Vector3(-1.4, 0.5, 0)]
	for q in 4:
		var n := Vector3(0, 0, 1)
		parts.patch([Vector3(0, 0.5, 0.25), p[q], p[(q + 1) % 4], Vector3(0, 0.5, 0.25)] as Array[Vector3], [n, n, n, n] as Array[Vector3], a if q % 2 else b, true)
	parts.ball(Vector3(-0.42, 0.75, 0.2), Vector3(0.16, 0.22, 0.06), Color("1c1d24"))
	parts.ball(Vector3(0.42, 0.75, 0.2), Vector3(0.16, 0.22, 0.06), Color("1c1d24"))
	parts.ball(Vector3(0, 0.1, 0.24), Vector3(0.42, 0.12, 0.05), Color("7a1420"))
	_kite_nodes.append(_holder(Transform3D.IDENTITY, parts))
	var tail: Array[Node3D] = []
	for q in 6:
		var bow := ToyParts.new(0.6, 0.1)
		for s: float in [-1.0, 1.0]:
			bow.ball(Vector3(s * 0.26, 0, 0), Vector3(0.28, 0.17, 0.06), Surf.of(COLORS[(q + k) % 6], Surf.SATIN), Basis(Vector3.BACK, s * 0.3))
		tail.append(_holder(Transform3D.IDENTITY, bow))
	var cord := MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = 0.025
	line.bottom_radius = 0.025
	line.height = 1.0
	line.radial_segments = 4
	line.rings = 0
	cord.mesh = line
	cord.material_override = ToyParts.material(Color("fbfbf6"))
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cord)
	tail.append(cord)
	_tails.append(tail)
	var flyer := _buddy(["schnecke", "robbe", "loewe"][k % 3], 2.3)
	flyer.position = Vector3(kites[k].x, kites[k].y, kites[k].z)

func _blow() -> void:
	for k in kites.size():
		var foot := Vector3(kites[k].x, kites[k].y + 1.4, kites[k].z)
		var t := _time * 0.5 + k * 2.2
		var at := foot + Vector3(6.0 + 3.0 * sin(t), kites[k].w + 1.6 * sin(t * 1.7), -5.0 + 2.5 * cos(t * 0.8))
		var node := _kite_nodes[k]
		var face := (foot - at).normalized()
		var side := Vector3.UP.cross(face).normalized()
		node.transform = Transform3D(Basis(side, face.cross(side), face) * Basis(Vector3.BACK, 0.35 * sin(t * 2.3)), at)
		var tail: Array[Node3D] = _tails[k]
		for q in 6:
			var back := node.transform * Vector3(0.35 * sin(_time * 4.0 - q * 0.9), -2.6 - q * 0.75, 0.0)
			tail[q].transform = Transform3D(node.basis * Basis(Vector3.BACK, 0.4 * cos(_time * 4.0 - q * 0.9)), back)
		var knot := node.transform * Vector3(0, 0.4, 0.25)
		var d := knot - foot
		var y := d.normalized()
		var x := y.cross(Vector3.FORWARD).normalized()
		tail[6].transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), (knot + foot) * 0.5)
	for k in _flag_nodes.size():
		_flag_nodes[k].basis = flags[k].basis * Basis(Vector3.UP, 0.35 * sin(_time * 1.7 + k) + 0.6)
	_bunch.basis = Basis(Vector3.BACK, 0.06 * sin(_time * 1.1)) * Basis(Vector3.RIGHT, 0.05 * sin(_time * 0.9))

func _make_helm() -> void:
	var parts := ToyParts.new(0.4, 0.3)
	var wood := Surf.of(Color("8f5a2a"), Surf.WOOD_X)
	for k in 8:
		var a := TAU * k / 8.0
		var b := TAU * (k + 1) / 8.0
		_bar(parts, Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 1.0, 0.06, wood)
		_bar(parts, Vector3(cos(a), sin(a), 0) * 0.72, Vector3(cos(b), sin(b), 0) * 0.72, 0.09, wood)
	parts.ball(Vector3.ZERO, Vector3(0.18, 0.18, 0.14), _paint(Color("ffc400")))
	_helm = _holder(wheel, parts)

# --- The song ---------------------------------------------------------------------------------------------

func _hang_chimes() -> void:
	_bar_hit.resize(song_at.size())
	_bar_hit.fill(-100.0)
	for k in song_at.size():
		var tone := song_notes[k]
		var long := 2.35 - tone * 0.1
		var color: Color = NOTE_COLOR[tone]
		var bar := Node3D.new()
		bar.transform = song_at[k]
		add_child(bar)
		var plate := MeshInstance3D.new()
		plate.mesh = BevelBox.mesh(Vector3(1.35, long, 0.14), 0.06)
		plate.position = Vector3(0, -0.35 - long * 0.5, 0)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 0.22
		paint.metallic = 0.35
		paint.emission_enabled = true
		paint.emission = color
		paint.emission_energy_multiplier = 0.0
		plate.material_override = paint
		bar.add_child(plate)
		_bars.append(bar)
		_bar_glow.append(paint)
		var parts := ToyParts.new(0.4, 0.4)
		for s: float in [-1.0, 1.0]:
			_bar(parts, Vector3(s * 0.45, 0.02, 0), Vector3(s * 0.45, -0.5, 0), 0.035, Color("fbfbf6"))
			parts.ball(Vector3(s * 0.45, -0.55, 0.08), Vector3(0.08, 0.08, 0.06), Surf.of(Color("c3ccd8"), Surf.METAL))
		bar.add_child(parts.build())
		var duck := (load("res://assets/models/bath/duck.glb") as PackedScene).instantiate() as Node3D
		ToyLook.apply(duck, ToyLook.Kind.DRIVER)
		add_child(duck)
		_ducks.append(duck)
	for k in 4:
		var bell := AudioStreamPlayer.new()
		bell.stream = load("res://assets/sfx/chime.wav")
		bell.bus = &"Effects"
		bell.volume_db = -5.0
		add_child(bell)
		_bells.append(bell)

## Every kart makes the bars swing. The sound belongs to one player at a time, or it would be a muddle.
func _sing(delta: float) -> void:
	_sung -= delta
	_look_for_players -= delta
	if _look_for_players <= 0.0:
		_look_for_players = 1.0
		_players.clear()
		var racers: Variant = get_tree().current_scene.get("racers") if get_tree().current_scene else null
		if racers is Array:
			for racer: Object in racers:
				if racer.get("is_human"):
					_players.append(racer.get("kart") as Node3D)
	if _sung <= 0.0 and _singer:
		_singer = null
		_hush(false)
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var at: Vector3 = kart.call("ground_position")
		var was: Vector3 = _last.get(kart, at)
		_last[kart] = at
		if at.distance_squared_to(was) > 25.0:
			continue
		for k in song_at.size():
			var x := song_at[k]
			var now := (at - x.origin).dot(x.basis.x)
			if now < 0.0 or now > 4.0 or (was - x.origin).dot(x.basis.x) >= 0.0 or absf((at - x.origin).dot(x.basis.z)) > 11.0:
				continue
			_bar_hit[k] = _time
			if kart in _players:
				_ring(k, kart)
	for k in _bars.size():
		var since := _time - _bar_hit[k]
		var ring := exp(-since * 1.6)
		_bars[k].basis = song_at[k].basis * Basis(Vector3.RIGHT, 0.42 * sin(since * 7.0) * ring)
		_bar_glow[k].emission_energy_multiplier = 1.4 * exp(-since * 3.0)
		# Heads under, tails up: that is how the song goes on.
		var dive := smoothstep(0.0, 0.15, since) * (1.0 - smoothstep(0.7, 1.1, since))
		_ducks[k].transform = Transform3D(song_at[k].basis * Basis(Vector3.UP, PI * 0.5 + 0.2 * sin(_time * 0.8 + k)) * Basis(Vector3.RIGHT, 1.15 * dive + 0.05 * sin(_time * 2.0 + k)), song_at[k].origin + Vector3(0, 0.2 + 0.35 * dive, 0))
		_ducks[k].scale = Vector3.ONE * 0.38

func _ring(k: int, kart: Node3D) -> void:
	if _singer == null:
		_singer = kart
		_hush(true)
	if kart != _singer:
		return
	_sung = SONG_REST if k < song_at.size() - 1 else 1.6
	var bell := _bells[_next_bell]
	_next_bell = (_next_bell + 1) % _bells.size()
	bell.pitch_scale = pow(2.0, song_notes[k] / 12.0)
	bell.play()

## The autoload by its path: the track builder loads this script before autoloads exist.
func _hush(on: bool) -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.call("hush", on)

func _exit_tree() -> void:
	if _singer:
		_hush(false)
