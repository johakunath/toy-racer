class_name CoveLife extends ParkLife
## What moves in the dunes and the water of Sandburg-Strand (the still things: tools/track_cove.gd):
## the octopus on the wreck and its parrot, the treasure chest that opens for the karts, dancers,
## drummer and limbo at the tiki party, beach volleyball, a whale that jumps, fish that leap over
## the pier, the galleon at sea, ducks and a shark in the castle's moat. No colliders, and nothing
## in the headless checks.

@export var octopus := Transform3D()
@export var parrot := Transform3D()
@export var chest := Transform3D()              ## the hinge of its lid
@export var torches := PackedVector3Array()
@export var drummer := Transform3D()
@export var dance := Transform3D()
@export var limbo := Transform3D()              ## under the pole; z is the way through
@export var leaps: Array[Transform3D] = []      ## on the pier; x across the road
@export var whale_from := Vector2.ZERO
@export var whale_to := Vector2.ZERO
@export var moat_ducks := PackedVector3Array()
@export var shark_way := PackedVector3Array()

const DANCERS: Array[String] = ["hase", "katze", "elch", "dino", "loewenjunges", "schnecke"]
const BEAT := 0.52              ## seconds per step of the dance
const WHALE_ROUND := 8.0
const WHALE_AIR := 2.3
const LEAP_ROUND := 5.0
const LEAP_AIR := 1.5
const SERVE := 1.25             ## seconds per volley

var _king: Node3D
var _bird: Node3D
var _lid: Node3D
var _open := 0.0
var _glitter: GPUParticles3D
var _dancers: Array[Node3D] = []
var _drum: Node3D
var _bender: Node3D
var _whale: Node3D
var _splashes: Array[GPUParticles3D] = []
var _fish: Array[Node3D] = []
var _galleon: Node3D
var _galleon_rest := Transform3D()
var _floats: Array[Node3D] = []
var _shark: Node3D
var _flames: Array[Node3D] = []

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_king = _creature("octopus", 1.0)
	_bird = _creature("parrot", 0.6)
	_make_lid()
	for id in DANCERS:
		_dancers.append(_buddy(id, 2.2))
	_drum = _buddy("baer", 2.4)
	_bender = _buddy("maehnenloewe", 2.3)
	_team_up()
	_whale = _creature("whale", 0.95)
	for at in [whale_from, whale_to]:
		var splash := _spray(Vector3(at.x, Shore.SEA_Y, at.y), Vector3.UP, 8.0, 420, 1.5, 32.0, 0.55)
		splash.emitting = false
		_splashes.append(splash)
	for k in leaps.size():
		_fish.append(_holder(Transform3D.IDENTITY, _small_fish(COLORS[(k * 2 + 1) % 6])))
	_galleon = get_parent().get_node_or_null("Galleon") as Node3D
	if _galleon:
		_galleon_rest = _galleon.transform
		for g: Array in [["loewe", Vector3(0, 4.6, -10.0)], ["katze", Vector3(-1.2, 2.5, 4.5)], ["robbe", Vector3(1.0, 2.5, -2.0)]]:
			var mate := _buddy(g[0], 3.0)
			mate.reparent(_galleon, false)
			mate.position = g[1]
	for k in moat_ducks.size():
		_floats.append(_creature("duck", 0.42))
	_shark = _creature("shark", 0.5)
	for at in torches:
		_flames.append(_holder(Transform3D(Basis.IDENTITY, at), _flame()))
	for k in kites.size():
		_fly_kite(k)
	for k in flags.size():
		_flag_nodes.append(_holder(flags[k], _pennant(Color("23262e"))))
	_bunch = Node3D.new()        # no balloons here
	add_child(_bunch)
	set_process(true)

func _process(delta: float) -> void:
	_mind_animals(delta)
	delta = minf(delta, 0.1)
	_blow()
	var sway := sin(_time * 1.3)
	_king.transform = octopus * Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.35 * sin(_time * 0.5)) * Basis(Vector3.BACK, 0.09 * sway) * Basis.from_scale(Vector3.ONE * Vector3(1.0 - 0.03 * sway, 1.0 + 0.05 * sway, 1.0 - 0.03 * sway)), Vector3(0, 0.1 + 0.1 * sway, 0))
	var hop := maxf(0.0, sin(_time * 1.1)) ** 6
	_bird.transform = parrot * Transform3D(Basis(Vector3.UP, 0.8 * sin(_time * 0.7)) * Basis(Vector3.BACK, 0.16 * sin(_time * 7.0) * hop), Vector3(0, 0.5 * absf(sin(_time * 7.0)) * hop, 0)) * Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3.ZERO)
	_guard_treasure(delta)
	_dance()
	_volley()
	_jump()
	_sail_by()
	for k in _flames.size():
		_flames[k].scale = Vector3(1.0 + 0.12 * sin(_time * 11.0 + k), 1.0 + 0.24 * sin(_time * 8.3 + k * 1.9), 1.0 + 0.12 * cos(_time * 9.7 + k))
		_flames[k].rotation = Vector3(0.14 * sin(_time * 3.1 + k), 0, 0.16 * sin(_time * 2.6 + k * 1.3))

func _creature(model: String, size: float) -> Node3D:
	var node := (load("res://assets/models/bath/%s.glb" % model) as PackedScene).instantiate() as Node3D
	var holder := Node3D.new()
	holder.add_child(node)
	node.scale = Vector3.ONE * size
	add_child(holder)
	ToyLook.apply(holder, ToyLook.Kind.DRIVER)
	return holder

# --- Treasure ---------------------------------------------------------------------------------------

func _make_lid() -> void:
	var parts := ToyParts.new(0.4, 0.4)
	var wood := Surf.of(Color("a8642c"), Surf.WOOD_X)
	var gold := Surf.of(Color("ffcf3a"), Surf.METAL)
	for k in 7:         # a round lid of boards, hinge at the back
		var a := PI * (k + 0.5) / 7.0
		var at := Vector3(0, sin(a) * 0.95, 1.1 - cos(a) * 1.1)
		parts.box(at, Vector3(3.6, 0.18, 0.56), wood, Basis(Vector3.RIGHT, a - PI * 0.5))
		for s in 3:
			parts.box(at, Vector3(0.3, 0.26, 0.58), gold, Basis(Vector3.RIGHT, a - PI * 0.5))
			if s != 1:
				parts.box(at + Vector3((s - 1) * 1.6, 0, 0), Vector3(0.3, 0.26, 0.58), gold, Basis(Vector3.RIGHT, a - PI * 0.5))
	for s: float in [-1.0, 1.0]:
		parts.cylinder(Vector3(s * 1.72, 0.0, 1.1), 0.98, 0.98, 0.12, wood, Basis(Vector3.BACK, PI * 0.5), 24)
	parts.box(Vector3(0, 0.0, 2.24), Vector3(0.7, 0.8, 0.16), gold)
	parts.ball(Vector3(0, -0.08, 2.34), Vector3(0.12, 0.16, 0.06), Color("3a2410"))
	_lid = _holder(chest, parts)
	_glitter = _spray(chest * Vector3(0, 0.4, 1.1), Vector3.UP, 5.2, 60, 1.6, 24.0, 0.2)
	var coin := CylinderMesh.new()
	coin.top_radius = 0.17
	coin.bottom_radius = 0.17
	coin.height = 0.05
	coin.radial_segments = 14
	coin.rings = 0
	var shine := ToyParts.material(Color("ffc531"), 0.3)
	shine.metallic = 0.6
	shine.emission_enabled = true
	shine.emission = Color(0.5, 0.32, 0.02)
	coin.material = shine
	_glitter.draw_pass_1 = coin
	var flight := _glitter.process_material as ParticleProcessMaterial
	flight.color_ramp = null
	flight.particle_flag_rotate_y = true
	flight.angle_min = -180.0
	flight.angle_max = 180.0
	_glitter.emitting = false

## Closed it rattles now and then; near a kart it flies open and throws coins.
func _guard_treasure(delta: float) -> void:
	var near := _nearest(chest.origin, 30.0) != null
	_open = move_toward(_open, 1.0 if near else 0.0, delta * (2.4 if near else 0.7))
	var rattle := 0.05 * absf(sin(_time * 21.0)) * maxf(0.0, sin(_time * 0.9)) ** 8 * (1.0 - _open)
	_lid.basis = chest.basis * Basis(Vector3.RIGHT, -1.75 * ease(_open, 0.35) - rattle)
	_glitter.emitting = near and _open > 0.6

func _flame() -> ToyParts:
	var parts := ToyParts.new(0.4, 0.0)
	parts.ball(Vector3(0, 0.3, 0), Vector3(0.26, 0.42, 0.26), Surf.of(Color("ff8a1e"), Surf.GLOW))
	parts.ball(Vector3(0, 0.62, 0), Vector3(0.14, 0.34, 0.14), Surf.of(Color("ffd95a"), Surf.GLOW))
	return parts

# --- Party ------------------------------------------------------------------------------------------

## One behind the other round the bar, a hop on every beat, a turn now and then.
func _dance() -> void:
	var step := _time / BEAT
	var u := fposmod(step, 1.0)
	var hop := absf(sin(PI * u))
	for k in _dancers.size():
		var a := -_time * 0.34 + k * 0.42
		var out := Vector3(cos(a), 0, sin(a)) * 5.0
		var spin := TAU * smoothstep(0.0, 1.0, u) if int(step) % 8 == k else 0.0
		var lean := 0.17 * (1.0 if int(step) % 2 == 0 else -1.0) * sin(PI * u)
		_dancers[k].transform = dance * Transform3D(Basis(Vector3.UP, PI - a + spin) * Basis(Vector3.BACK, lean), out + Vector3(0, 0.45 * hop, 0))
	_drum.transform = drummer * Transform3D(Basis(Vector3.BACK, 0.13 * sin(PI * step)) * Basis(Vector3.RIGHT, 0.12 * hop), Vector3(0.6 * sin(PI * step * 0.5), 0.16 * hop, 0))
	# Under the pole, leaning back further and further, and round again.
	var t := fmod(_time, 7.0)
	var z := lerpf(-3.4, 3.4, smoothstep(0.0, 4.2, t))
	var back := -1.15 * exp(-pow(z / 1.3, 2.0))
	var cheer := absf(sin((t - 4.2) * 6.0)) * 0.7 if t > 4.4 and t < 6.0 else 0.0
	_bender.transform = limbo * Transform3D(Basis(Vector3.UP, 0.12 * sin(_time * 12.0)) * Basis(Vector3.RIGHT, back), Vector3(0, 0.05 * absf(sin(_time * 12.0)) + cheer, z))
	_bender.visible = t < 6.7

func _team_up() -> void:
	for p: Array in [["loewe", -0.72, -0.4, 2.4], ["hase", 0.66, 0.45, 2.2], ["dino", -0.32, 0.5, 2.2], ["katze", 0.3, -0.45, 2.2]]:
		_team.append(_buddy(p[0], p[3]))
		_spots.append(pitch * Vector3(float(p[1]) * pitch_half.x, 0.0, float(p[2]) * pitch_half.y))
	var parts := ToyParts.new(0.3, 0.6)
	for k in 6:
		var a := TAU * k / 6.0
		parts.ball(Vector3(cos(a), 0, sin(a)) * 0.16, Vector3(0.4, 0.5, 0.4), _paint([Color("e3241b"), Color("fffaf0"), Color("1f7fe8"), Color("fffaf0"), Color("ffc81e"), Color("fffaf0")][k]), Basis.IDENTITY, 2)
	_ball = _holder(Transform3D.IDENTITY, parts)

## Over the net and back for ever; whoever hits it jumps.
func _volley() -> void:
	var n := _spots.size()
	var t := _time / SERVE
	var from := int(t) % n
	var to := (from + 1) % n
	var u := fposmod(t, 1.0)
	var a := _spots[from] + Vector3(0, 2.7, 0)
	var b := _spots[to] + Vector3(0, 2.7, 0)
	_ball.position = a.lerp(b, u) + Vector3(0, 3.4 * 4.0 * u * (1.0 - u), 0)
	_ball.basis = Basis((b - a).normalized().cross(Vector3.DOWN).normalized(), _time * 5.0)
	for k in n:
		var to_ball := _ball.position - _spots[k]
		var hit := 0.0
		if k == from:
			hit = cos(PI * minf(u * 3.0, 1.0) * 0.5)
		elif k == to:
			hit = smoothstep(0.75, 1.0, u)
		_team[k].transform = Transform3D(Basis(Vector3.UP, atan2(to_ball.x, to_ball.z)) * Basis(Vector3.RIGHT, -0.3 * hit), _spots[k] + Vector3(0, 0.8 * hit + 0.08 * absf(sin(_time * 5.0 + k)), 0))

# --- Water ------------------------------------------------------------------------------------------

func _small_fish(color: Color) -> ToyParts:
	var parts := ToyParts.new(0.3, 0.8)
	var c := _paint(color)
	var fin := _paint(color.lightened(0.35))
	parts.ball(Vector3.ZERO, Vector3(0.42, 0.6, 1.05), c, Basis.IDENTITY, 2)
	parts.ball(Vector3(0, -0.12, 0.1), Vector3(0.36, 0.48, 0.85), _paint(Color("fff4e0")), Basis.IDENTITY, 2)
	for s: float in [-1.0, 1.0]:
		parts.ball(Vector3(0, s * 0.3, -1.1), Vector3(0.12, 0.5, 0.3), fin, Basis(Vector3.RIGHT, s * 0.6))
		parts.ball(Vector3(s * 0.45, -0.1, 0.1), Vector3(0.08, 0.2, 0.36), fin, Basis(Vector3.UP, s * 0.5) * Basis(Vector3.BACK, s * 0.6))
		parts.ball(Vector3(s * 0.33, 0.16, 0.66), Vector3(0.13, 0.17, 0.17), Color("ffffff"))
		parts.ball(Vector3(s * 0.42, 0.17, 0.72), Vector3(0.07, 0.1, 0.1), Color("1c1d24"))
	parts.ball(Vector3(0, 0.6, -0.1), Vector3(0.08, 0.3, 0.5), fin, Basis(Vector3.RIGHT, -0.3))
	parts.ball(Vector3(0, -0.1, 1.05), Vector3(0.2, 0.12, 0.12), Surf.of(Color("ff6f61"), Surf.CERAMIC))
	return parts

func _jump() -> void:
	for k in _fish.size():
		var t := fposmod(_time - k * 0.45, LEAP_ROUND)
		var u := t / LEAP_AIR
		_fish[k].visible = u < 1.0
		if u < 1.0:
			var side := 1.0 if int((_time - k * 0.45) / LEAP_ROUND) % 2 == 0 else -1.0
			var high := func(v: float) -> float: return Shore.SEA_Y - 0.8 + 7.6 * 4.0 * v * (1.0 - v)
			var x := leaps[k].basis.x * side
			var at := Vector3(leaps[k].origin.x, 0, leaps[k].origin.z) + x * lerpf(9.5, -9.5, u) + Vector3(0, high.call(u), 0)
			var way := (-x * 19.0 + Vector3(0, 7.6 * 4.0 * (1.0 - 2.0 * u), 0)).normalized()
			_fish[k].transform = Transform3D(Basis.looking_at(way, Vector3.UP, true) * Basis(Vector3.UP, 0.3 * sin(_time * 22.0)), at)
	var t := fmod(_time, WHALE_ROUND)
	var u := t / WHALE_AIR
	_whale.visible = u < 1.0
	if u < 1.0:
		var at := whale_from.lerp(whale_to, u)
		var way := Vector3(whale_to.x - whale_from.x, 0, whale_to.y - whale_from.y)
		var rise := 9.5
		_whale.transform = Transform3D(Basis.looking_at((way + Vector3(0, rise * 4.0 * (1.0 - 2.0 * u), 0)).normalized(), Vector3.UP, true), Vector3(at.x, Shore.SEA_Y - 3.2 + rise * 4.0 * u * (1.0 - u), at.y))
	_splashes[0].emitting = u > 0.04 and u < 0.3
	_splashes[1].emitting = u > 0.86 and u < 1.12

func _sail_by() -> void:
	if _galleon:
		_galleon.transform = _galleon_rest * Transform3D(Basis(Vector3.BACK, 0.06 * sin(_time * 0.7)) * Basis(Vector3.RIGHT, 0.045 * sin(_time * 0.55 + 1.0)), Vector3(0, 0.35 * sin(_time * 0.8), 9.0 * sin(_time * 0.06)))
	for k in _floats.size():
		var at := moat_ducks[k]
		_floats[k].transform = Transform3D(Basis(Vector3.UP, _time * 0.25 + k * 1.9) * Basis(Vector3.BACK, 0.1 * sin(_time * 1.6 + k)), at + Vector3(0.7 * sin(_time * 0.3 + k), 0.1 + 0.08 * sin(_time * 1.4 + k * 2.0), 0.7 * cos(_time * 0.26 + k)))
	# Only his fin and his grin above the water, there and back.
	var u := _time * 0.05
	var there := fposmod(u, 2.0) < 1.0
	var s := fposmod(u, 1.0)
	var a := shark_way[0] if there else shark_way[1]
	var b := shark_way[1] if there else shark_way[0]
	var turn := atan2((b - a).x, (b - a).z) + PI * (1.0 - smoothstep(0.0, 0.05, s))
	_shark.transform = Transform3D(Basis(Vector3.UP, turn + 0.14 * sin(_time * 3.0)), a.lerp(b, s) + Vector3(0, -0.35 + 0.12 * sin(_time * 1.2), 0))
