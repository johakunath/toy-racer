class_name PlayLife extends Node3D
## What moves on the playground (Spielplatz-Runde; the still things come from tools/track_play.gd):
## toys on the swings above the road, the merry-go-round, spring rockers, the little seesaw, the
## tyre in the tree, the seesaw plank that bounces when a kart takes off, and the wobbly bridge's
## loose boards that dip and sway under the karts. No collision: the karts roll on the road floor.

@export var swings: Array[Transform3D] = []   ## where each swing hangs; x along the bar
@export var carousel := Vector3.INF
@export var springers: Array[Vector4] = []    ## x, ground, z, yaw
@export var seesaw := Transform3D()           ## the little seesaw's axle, x along its plank
@export var tyre := Vector3.INF               ## where the tyre's rope is tied
@export var bridge := Vector2.ZERO            ## s where the loose boards start and end
@export var plank_axis := Vector3.RIGHT       ## the big seesaw's axle
@export var plank_s := 0.0                    ## s of its end (the jump's lip)

const TOY := "res://assets/models/toys/%s.glb"
const SWING_LENGTH := 5.4
const SWING_SPEED := 1.35        ## radians per second (a 5 m swing takes its time)
const SWING_ANGLE := 0.62
const BOARD := 0.5               ## metres of road per board
const BOARD_GAP := 0.09
const DIP := 0.1                 ## how far a board gives under a kart
const RIDERS: Array[String] = ["hase", "baer", "katze"]
const COLORS: Array[Color] = [Color("e3241b"), Color("ffc400"), Color("1f6fe0"), Color("2fb84a"), Color("ff7412"), Color("8e44d8")]

var _track: Track
var _time := 0.0
var _swing_nodes: Array[Node3D] = []
var _disc: Node3D
var _rockers: Array[Node3D] = []
var _rocker_rest: Array[Basis] = []
var _little: Node3D
var _tyre: Node3D
var _plank: Node3D
var _plank_tilt := 0.0
var _plank_speed := 0.0
var _last_ahead := {}
var _boards: MultiMesh
var _board_at: Array[Transform3D] = []
var _board_dip := PackedFloat32Array()
var _board_speed := PackedFloat32Array()
var _karts: Array[Node3D] = []
var _scan_wait := 0.0

func _ready() -> void:
	_plank = get_parent().get_node_or_null("SeesawPlank") as Node3D
	for k in swings.size():
		_swing_nodes.append(_make_swing(k))
	if carousel != Vector3.INF:
		_make_carousel()
	for k in springers.size():
		_make_springer(k)
	_make_little_seesaw()
	if tyre != Vector3.INF:
		_make_tyre()
	if DisplayServer.get_name() != "headless":
		(get_parent() as Node).ready.connect(_lay_boards, CONNECT_ONE_SHOT)

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	_find_karts(delta)
	for k in _swing_nodes.size():
		var angle := SWING_ANGLE * (1.0 - 0.18 * k) * sin(_time * SWING_SPEED + k * 1.9)
		_swing_nodes[k].basis = swings[k].basis * Basis(Vector3.RIGHT, angle)
	if _disc:
		_disc.rotation.y = _time * 0.7
	for k in _rockers.size():
		_rockers[k].basis = _rocker_rest[k] * Basis(Vector3.RIGHT, 0.24 * sin(_time * 3.1 + k * 1.3)) * Basis(Vector3.BACK, 0.05 * sin(_time * 2.3 + k))
	if _little:
		_little.basis = seesaw.basis * Basis(Vector3.BACK, 0.27 * sin(_time * 1.5))
	if _tyre:
		_tyre.rotation = Vector3(0.22 * sin(_time * 1.2), _time * 0.4, 0.12 * sin(_time * 0.9 + 1.0))
	_bounce_plank(delta)
	_sway_bridge(delta)

func _find_karts(delta: float) -> void:
	_scan_wait -= delta
	if _scan_wait > 0.0:
		return
	_scan_wait = 1.0
	_karts.clear()
	for node in get_tree().root.find_children("*", "Kart", true, false):
		_karts.append(node as Node3D)

# --- The big seesaw and the bridge -----------------------------------------------------------

## The plank snaps down behind a kart that just jumped off it, and rings out like a spring board.
func _bounce_plank(delta: float) -> void:
	if _plank == null:
		return
	if _track == null:
		_track = get_parent() as Track
	var lip := _track.pos_at(plank_s)
	var fwd := _track.tangent_at(plank_s)
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var at: Vector3 = kart.call("ground_position")
		var ahead := (at - lip).dot(fwd)
		var before: float = _last_ahead.get(kart, ahead)
		_last_ahead[kart] = ahead
		if before < 0.0 and ahead >= 0.0 and ahead < 4.0 and at.distance_to(lip) < 6.0:
			_plank_speed -= 1.5
	_plank_speed += (-_plank_tilt * 190.0 - _plank_speed * 5.0) * delta
	_plank_tilt = clampf(_plank_tilt + _plank_speed * delta, -0.09, 0.05)
	_plank.basis = Basis(plank_axis, _plank_tilt)

func _lay_boards() -> void:
	_track = get_parent() as Track
	if _track == null or bridge == Vector2.ZERO:
		return
	var count := int((bridge.y - bridge.x) / BOARD)
	_boards = MultiMesh.new()
	_boards.transform_format = MultiMesh.TRANSFORM_3D
	_boards.use_colors = true
	_boards.mesh = BevelBox.mesh(Vector3(7.7, 0.2, BOARD - BOARD_GAP), 0.05)
	_boards.instance_count = count
	for k in count:
		var s := bridge.x + (k + 0.5) * BOARD
		var fwd := (_track.pos_at(s + 0.4) - _track.pos_at(s - 0.4)).normalized()
		var right := _track.right_at(s)
		var turn := Basis(right, right.cross(fwd).normalized(), -fwd).orthonormalized() * Basis(Vector3.UP, 0.012 * sin(k * 2.7))
		_board_at.append(Transform3D(turn, _track.pos_at(s) + Vector3(0.05 * sin(k * 5.1), -0.26, 0)))
		_boards.set_instance_transform(k, _board_at[k])
		var tone := 0.86 + 0.26 * fposmod(sin(k * 12.9898) * 43758.5453, 1.0)
		_boards.set_instance_color(k, Color(0.78 * tone, 0.52 * tone, 0.28 * tone, (255.0 - Surf.WOOD_X * Surf.STEP) / 255.0))
	_board_dip.resize(count)
	_board_speed.resize(count)
	var node := MultiMeshInstance3D.new()
	node.name = "BridgeBoards"
	node.multimesh = _boards
	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.roughness = 0.7
	node.material_override = plain
	add_child(node)

## Every board hangs on a spring of its own and is pulled along by its neighbours: a kart presses a
## dent into the bridge and waves run away from it.
func _sway_bridge(delta: float) -> void:
	if _boards == null:
		return
	var count := _board_at.size()
	var load_on := PackedFloat32Array()
	load_on.resize(count)
	var busy := false
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var at: Vector3 = kart.call("ground_position")
		var middle := _board_at[count / 2].origin
		if at.distance_squared_to(middle) > pow((bridge.y - bridge.x) * 0.5 + 3.0, 2.0) or not bool(kart.get("colliding")):
			continue
		busy = true
		var fwd := (_board_at[count - 1].origin - _board_at[0].origin).normalized()
		var on := (at - _board_at[0].origin).dot(fwd) / BOARD
		for k in range(maxi(int(on) - 4, 0), mini(int(on) + 5, count)):
			load_on[k] += exp(-pow((k - on) / 2.0, 2.0))
	var moving := busy
	for k in count:
		var left := _board_dip[k - 1] if k > 0 else 0.0
		var right := _board_dip[k + 1] if k < count - 1 else 0.0
		var pull := (left + right) * 0.5 - _board_dip[k]
		_board_speed[k] += (pull * 900.0 - _board_dip[k] * 60.0 - load_on[k] * DIP * 160.0 - _board_speed[k] * 4.0) * delta
		if absf(_board_speed[k]) > 0.01:
			moving = true
	if not moving:
		return
	for k in count:
		_board_dip[k] = clampf(_board_dip[k] + _board_speed[k] * delta, -DIP * 1.6, DIP * 0.5)
		var x := _board_at[k]
		var roll := _board_dip[k] * 0.35 * sin(k * 1.7)
		_boards.set_instance_transform(k, Transform3D(x.basis * Basis(Vector3.BACK, roll), x.origin + Vector3(0, _board_dip[k], 0)))

# --- Building --------------------------------------------------------------------------------

func _toy(parent: Node3D, id: String, at: Vector3, height: float, yaw: float) -> void:
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height / 0.7), at)
	parent.add_child(holder)
	holder.add_child((load(TOY % id) as PackedScene).instantiate())
	ToyLook.apply(holder, ToyLook.Kind.DRIVER)

func _make_swing(k: int) -> Node3D:
	var node := Node3D.new()
	node.transform = swings[k]
	var parts := ToyParts.new(0.4, 0.4)
	var chain := Surf.of(Color("c3ccd8"), Surf.METAL)
	for side: float in [-1.0, 1.0]:
		parts.cylinder(Vector3(side * 1.05, -SWING_LENGTH * 0.5, 0), 0.055, 0.055, SWING_LENGTH, chain, Basis.IDENTITY, 8)
		parts.ball(Vector3(side * 1.05, 0, 0), Vector3.ONE * 0.2, COLORS[0])
	parts.box(Vector3(0, -SWING_LENGTH, 0), Vector3(2.4, 0.22, 1.1), COLORS[k % COLORS.size()])
	node.add_child(parts.build())
	add_child(node)
	_toy(node, RIDERS[k % RIDERS.size()], Vector3(0, -SWING_LENGTH + 0.1, 0), 2.3, PI)
	return node

func _make_carousel() -> void:
	_disc = Node3D.new()
	_disc.position = carousel
	add_child(_disc)
	var parts := ToyParts.new(0.4, 0.4)
	var r := 5.0
	parts.cylinder(Vector3(0, 0.55, 0), r, r - 0.25, 0.35, COLORS[2], Basis.IDENTITY, 48)
	parts.cylinder(Vector3(0, 0.75, 0), r * 0.66, r * 0.66, 0.08, COLORS[1], Basis.IDENTITY, 40)
	parts.cylinder(Vector3(0, 0.2, 0), 1.2, 1.5, 0.5, Surf.of(Color("7d8794"), Surf.METAL), Basis.IDENTITY, 24)
	parts.cylinder(Vector3(0, 1.9, 0), 0.3, 0.3, 2.6, COLORS[0], Basis.IDENTITY, 20)
	parts.cylinder(Vector3(0, 2.6, 0), 1.7, 1.7, 0.2, COLORS[0], Basis.IDENTITY, 32)
	var steel := Surf.of(Color("c3ccd8"), Surf.METAL)
	for k in 6:
		var a := TAU * k / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		var mid := out * r * 0.72 + Vector3(0, 1.45, 0)
		for e: float in [0.42, 0.95]:
			parts.cylinder(out * r * e + Vector3(0, 1.4, 0), 0.09, 0.09, 1.4, steel, Basis.IDENTITY, 10)
		parts.cylinder(mid + Vector3(0, 0.65, 0), 0.1, 0.1, r * 0.55, COLORS[k], _lying(out), 10)
	_disc.add_child(parts.build())
	var riders: Array[String] = ["dino", "schnecke", "loewenjunges"]
	for k in riders.size():
		var a := TAU * (k * 2 + 1) / 6.0
		_toy(_disc, riders[k], Vector3(cos(a) * r * 0.66, 0.75, sin(a) * r * 0.66), 2.5, -a + PI * 0.5)

static func _lying(dir: Vector3) -> Basis:
	var side := dir.cross(Vector3.UP).normalized()
	return Basis(side, dir, side.cross(dir))

func _make_springer(k: int) -> void:
	var at := springers[k]
	var base := Node3D.new()
	base.position = Vector3(at.x, at.y, at.z)
	add_child(base)
	var foot := ToyParts.new(0.4, 0.3)
	var steel := Surf.of(Color("8a93a0"), Surf.METAL)
	foot.cylinder(Vector3(0, 0.1, 0), 0.8, 0.9, 0.2, steel, Basis.IDENTITY, 20)
	base.add_child(foot.build())
	var top := Node3D.new()
	top.basis = Basis(Vector3.UP, at.w)
	base.add_child(top)
	var parts := ToyParts.new(0.4, 0.5)
	for c in 6:
		parts.cylinder(Vector3(0, 0.3 + c * 0.17, 0), 0.42, 0.42, 0.1, steel, Basis.IDENTITY, 16)
	# A rocking animal cut from two boards: a duck, a horse or a ladybird.
	var color: Color = [Color("ffc400"), Color("e3241b"), Color("1f6fe0")][k % 3]
	var paint := Surf.of(color, Surf.PAINTED)
	parts.box(Vector3(0, 1.45, 0), Vector3(0.9, 0.2, 2.2), Surf.of(Color("c08040"), Surf.WOOD_X))
	for side: float in [-1.0, 1.0]:
		parts.ball(Vector3(side * 0.62, 2.0, 0.0), Vector3(0.11, 0.85, 1.45), paint)
		parts.ball(Vector3(side * 0.62, 3.0, 1.15), Vector3(0.12, 0.62, 0.68), paint)
		parts.ball(Vector3(side * 0.62, 2.85, 1.85), Vector3(0.1, 0.16, 0.36), Color("ff7412"))
		parts.ball(Vector3(side * 0.74, 3.15, 1.3), Vector3(0.05, 0.13, 0.13), Color("1c1d24"))
		parts.ball(Vector3(side * 0.62, 2.45, -1.35), Vector3(0.1, 0.45, 0.4), paint)
	parts.cylinder(Vector3(0, 2.85, 0.85), 0.09, 0.09, 1.9, Color("f6f2e6"), Basis(Vector3.BACK, PI * 0.5), 10)
	parts.box(Vector3(0, 1.95, -0.25), Vector3(1.1, 0.16, 0.9), Color("f6f2e6"))
	top.add_child(parts.build())
	_toy(top, ["schnecke", "elch", "maehnenloewe"][k % 3], Vector3(0, 2.0, -0.25), 2.0, 0.0)
	_rockers.append(top)
	_rocker_rest.append(top.basis)

func _make_little_seesaw() -> void:
	if seesaw == Transform3D():
		return
	_little = Node3D.new()
	_little.transform = seesaw
	add_child(_little)
	var parts := ToyParts.new(0.4, 0.4)
	parts.box(Vector3(0, 0.1, 0), Vector3(11.5, 0.3, 0.9), Surf.of(Color("c08040"), Surf.WOOD_X))
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(side * 5.0, 0.35, 0), Vector3(1.7, 0.22, 1.5), COLORS[0] if side > 0.0 else COLORS[2])
		parts.cylinder(Vector3(side * 3.8, 0.95, 0), 0.1, 0.1, 1.5, COLORS[1], Basis.IDENTITY, 10)
		parts.cylinder(Vector3(side * 3.8, 1.6, 0), 0.1, 0.1, 1.4, COLORS[1], Basis(Vector3.RIGHT, PI * 0.5), 10)
	_little.add_child(parts.build())
	_toy(_little, "baer", Vector3(5.0, 0.4, 0), 2.7, -PI * 0.5)
	_toy(_little, "robbe", Vector3(-5.0, 0.4, 0), 2.5, PI * 0.5)

func _make_tyre() -> void:
	_tyre = Node3D.new()
	_tyre.position = tyre
	add_child(_tyre)
	var parts := ToyParts.new(0.7)
	var length := 4.6
	parts.cylinder(Vector3(0, -length * 0.5, 0), 0.07, 0.07, length, Surf.of(Color("d9b071"), Surf.WOOL), Basis.IDENTITY, 8)
	var rubber := Color("2b2d34")
	var hub := Vector3(0, -length - 0.95, 0)
	for k in 20:
		var a := TAU * k / 20.0
		parts.ball(hub + Vector3(cos(a), sin(a), 0) * 1.0, Vector3(0.36, 0.36, 0.42), rubber)
	_tyre.add_child(parts.build())
