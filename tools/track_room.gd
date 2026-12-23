class_name TrackRoom extends TrackPlay
## The living room of the track Wohnzimmer, called by tools/build_round_track.gd when a track's
## config has "room": a ramp made of a giant ruler on stacks of books, the sofa the road runs over,
## the heap of cushions it lands in, a wooden bridge onto the coffee table, the play-rug town, a
## castle of wooden blocks, a toy railway, shelves, windows and a television. One metre in the game
## is about 5 cm in the real room. Still things go into <id>_room.res; what moves or glows is a
## RoomLife node. No collision anywhere: the karts stay between the track's own walls. Only the
## chase camera feels the table top (group camera_ceiling) and ducks under it.

const LO := Vector2(-114, -128)          ## the walls
const HI := Vector2(128, 30)
const HIGH := 74.0
const PANEL := 13.0                      ## height of the panelling round the room
const SEAT := 5.62                       ## top of the sofa's seat
const TABLE := Rect2(-16, -64, 64, 36)
const TABLE_TOP := 5.08
const TABLE_THICK := 1.0

const TOYS: Array[Color] = [Color("e8483f"), Color("3b8beb"), Color("f2b90f"), Color("3fbf5f"), Color("a55de0"), Color("f08a24")]
const PILLOWS: Array[Color] = [Color("ffb400"), Color("1f9ea8"), Color("e8476a"), Color("6a4fc8"), Color("ff7a2a"), Color("4aa84a")]

static var C_WALL := Surf.of(Color("f6ecd8"), Surf.PLASTER)
static var C_STRIPE := Surf.of(Color("f1e4cb"), Surf.PLASTER)
static var C_PANEL := Surf.of(Color("ece3d2"), Surf.PAINTED)
static var C_PANEL_LIGHT := Surf.of(Color("f5eee0"), Surf.PAINTED)
static var C_TRIM := Surf.of(Color("fbf7ee"), Surf.PAINTED)
static var C_SOFA := Surf.of(Color("505256"), Surf.LINEN)      ## our dark grey sofa
static var C_SOFA_LIGHT := Surf.of(Color("5e6166"), Surf.LINEN)
static var C_CURTAIN := Surf.of(Color("1f5a62"), Surf.LINEN)   ## our dark teal curtains
static var C_OAK := Surf.of(Color("d8b183"), Surf.VENEER_X)      ## light oak shelves
static var C_TABLE := Surf.of(Color("4a2c1a"), Surf.VENEER_X)
static var C_PAPER := Surf.of(Color("fbf3dc"), Surf.PAPER)
static var C_BEECH := Surf.of(Color("e6b878"), Surf.WOOD_X)
static var C_BEECH_DARK := Surf.of(Color("b98246"), Surf.WOOD_X)
static var C_GOLD := Surf.of(Color("e2b13c"), Surf.METAL)

var _root: Node3D
var _moving: RoomLife
var _rng := RandomNumberGenerator.new()

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	var room := TrackRoom.new()
	room._setup(builder)
	room._build(root, cfg)

func _build(root: Node3D, cfg: Dictionary) -> void:
	var r: Dictionary = cfg["room"]
	_root = root
	_rng.seed = 2026
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_toys = Node3D.new()
	_toys.name = "RoomToys"
	root.add_child(_toys)
	_toys.owner = root
	_leaves = Node3D.new()
	_leaves.name = "RoomLeaves"
	root.add_child(_leaves)
	_leaves.owner = root
	_moving = RoomLife.new()
	_moving.name = "RoomLife"
	_shell()
	_book_ramp(float(r["ruler"][0]), float(r["ruler"][1]))
	_sofa()
	_cushion_heap(float(r["lip"]))
	_teddy(float(r["lip"]))
	_table()
	_rug_town()
	_foam_mats()
	_railway(Vector2(58, -76), Vector2(31, 9.6))
	_castle(Vector2(-47, -72))
	_infield()
	_east_side()
	_south_side()
	_overhead()
	_cave()
	_scatter()
	var path := "res://scenes/tracks/%s_room.res" % cfg["id"]
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "RoomThings"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	root.add_child(_moving)
	_moving.owner = root

# --- Helpers -------------------------------------------------------------------------------

func _spot(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, _ground + y, z)

func _node(title: String, at := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_root.add_child(node)
	node.owner = _root
	return node

## A plain box as its own node: for walls and other big things that throw no shadow.
func _slab(parent: Node3D, title: String, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	node.material_override = ToyParts.material(color, 0.9)
	node.position = center
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node, true)
	node.owner = _root
	return node

## A fat cushion lying flat, turned by `turn`.
func _cushion(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY, soft := 0.46) -> void:
	var thin := minf(size.x, minf(size.y, size.z))
	_parts.add(BevelBox.arrays(size, thin * soft, 4, thin * 0.16), Transform3D(turn, at), Surf.of(color, Surf.LINEN))

## A flat picture on the floor: a polygon with y up.
func _flat_poly(points: PackedVector2Array, y: float, color: Color) -> void:
	var ids := Geometry2D.triangulate_polygon(points)
	for k in range(0, ids.size(), 3):
		var a := points[ids[k]]
		var b := points[ids[k + 1]]
		var c := points[ids[k + 2]]
		_tri(_spot(a.x, a.y, y), _spot(b.x, b.y, y), _spot(c.x, c.y, y), Vector3.UP, color)

func _flat_rect(r: Rect2, y: float, color: Color) -> void:
	_quad_into(_parts, _spot(r.position.x, r.position.y, y), _spot(r.end.x, r.position.y, y), _spot(r.end.x, r.end.y, y), _spot(r.position.x, r.end.y, y), Vector3.UP, color)

## A closed book lying flat, `size` = width, thickness, depth; its spine looks to -x.
func _book(at: Vector3, size: Vector3, yaw: float, color: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var cloth := Surf.of(color, Surf.PAINTED)
	var cover := minf(0.16, size.y * 0.16)
	_parts.box(at + Vector3(0, size.y - cover * 0.5, 0), Vector3(size.x, cover, size.z), cloth, turn)
	_parts.box(at + Vector3(0, cover * 0.5, 0), Vector3(size.x, cover, size.z), cloth, turn)
	_parts.box(at + turn * Vector3(-size.x * 0.5 + 0.12, size.y * 0.5, 0), Vector3(0.24, size.y, size.z), cloth, turn)
	_parts.box(at + turn * Vector3(0.05, size.y * 0.5, 0), Vector3(size.x - 0.5, size.y - cover * 2.0, size.z - 0.5), C_PAPER, turn)
	for z: float in [-0.36, 0.36]:
		_parts.box(at + turn * Vector3(-size.x * 0.5 - 0.01, size.y * 0.5, z * size.z), Vector3(0.06, size.y * 0.96, 0.3), C_GOLD, turn)
	_parts.box(at + turn * Vector3(-size.x * 0.5 - 0.01, size.y * 0.5, 0), Vector3(0.06, size.y * 0.5, size.z * 0.36), C_PAPER, turn)

## A raised letter or number; `turn` puts its reading side to +z.
func _letter(text: String, at: Vector3, size: float, color: Color, turn: Basis, deep := 0.12) -> void:
	var mesh := TextMesh.new()
	mesh.text = text
	mesh.font_size = 64
	mesh.pixel_size = 0.0156 * size
	mesh.depth = deep
	mesh.curve_step = 2.0
	_parts.add(mesh.get_mesh_arrays(), Transform3D(turn, at), color)

## A wooden block with a letter on every side.
func _letter_block(at: Vector3, size: float, yaw: float, k: int) -> void:
	var color := TOYS[k % 6]
	var turn := Basis(Vector3.UP, yaw)
	_parts.box(at + Vector3(0, size * 0.5, 0), Vector3.ONE * size, C_BEECH, turn)
	for side in 4:
		var face := turn * Basis(Vector3.UP, side * PI * 0.5)
		_parts.box(at + Vector3(0, size * 0.5, 0) + face * Vector3(0, 0, size * 0.5), Vector3(size * 0.8, size * 0.8, 0.1), Surf.of(color, Surf.PAINTED), face)
		_letter("KOBADEFGH123"[(k * 5 + side) % 12], at + Vector3(0, size * 0.5, 0) + face * Vector3(0, 0, size * 0.5 + 0.06), size * 0.72, C_TRIM, face)

func _prism(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	var mesh := PrismMesh.new()
	mesh.size = size
	_parts.add(mesh.get_mesh_arrays(), Transform3D(turn, at + Vector3(0, size.y * 0.5, 0)), color)

func _light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.name = "Lamp"
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.3
	light.shadow_enabled = false
	_root.add_child(light, true)
	light.owner = _root

## A lamp shade that glows (its own node: glowing things keep their material).
func _shade(at: Vector3, mesh: PrimitiveMesh, color: Color, glow: float) -> void:
	var node := MeshInstance3D.new()
	node.name = "Shade"
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = glow
	mat.roughness = 0.9
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node, true)
	node.owner = _root

## Fairy lights along a sagging wire.
func _bulb_line(a: Vector3, b: Vector3, drop: float, every := 1.5) -> void:
	_sag(a, b, 0.05, drop, Color("2c3a33"), 10)
	var n := maxi(int(a.distance_to(b) / every), 2)
	for k in n + 1:
		var u := float(k) / n
		_moving.bulbs.append(a.lerp(b, u) + Vector3(0, -drop * 4.0 * u * (1.0 - u) - 0.22, 0))

# --- Walls, floor, windows -----------------------------------------------------------------

func _shell() -> void:
	var walls := _node("Walls")
	var c := (LO + HI) * 0.5
	var w := HI - LO
	# [middle of the wall's foot, its length, the way it faces]
	var sides: Array[Array] = [[Vector2(c.x, LO.y), w.x, 0.0], [Vector2(c.x, HI.y), w.x, PI], [Vector2(LO.x, c.y), w.y, PI * 0.5], [Vector2(HI.x, c.y), w.y, -PI * 0.5]]
	for side: Array in sides:
		var foot: Vector2 = side[0]
		var turn := Basis(Vector3.UP, side[2])
		var long: float = side[1]
		var part := func(x: float, y: float, z: float, size: Vector3, color: Color) -> void:
			var node := _slab(walls, "Wall", _spot(foot.x, foot.y) + turn * Vector3(x, y, z), size, color)
			node.basis = turn
		part.call(0.0, HIGH * 0.5, -1.0, Vector3(long + 4.0, HIGH, 2.0), C_WALL)
		part.call(0.0, PANEL * 0.5, 0.1, Vector3(long, PANEL, 0.3), C_PANEL)
		part.call(0.0, 1.3, 0.3, Vector3(long, 2.6, 0.6), C_TRIM)
		part.call(0.0, PANEL + 0.3, 0.4, Vector3(long, 0.7, 0.9), C_TRIM)
		part.call(0.0, HIGH - 1.5, 0.6, Vector3(long, 3.0, 1.4), C_TRIM)
		var fields := int(long / 11.0)
		for k in fields:
			part.call((k + 0.5) * long / fields - long * 0.5, 7.7, 0.3, Vector3(long / fields - 2.4, 8.2, 0.25), C_PANEL_LIGHT)
			part.call((k + 0.5) * long / fields - long * 0.5, 0.5 * (HIGH + PANEL), 0.03, Vector3(long / fields * 0.5, HIGH - PANEL, 0.1), C_STRIPE)
	_planks()
	for z: float in [-92.0, -36.0]:
		_window("West", Vector3(LO.x + 0.2, 0, z), PI * 0.5)
	_window("South", Vector3(66, 0, HI.y - 0.2), PI)
	_window("North", Vector3(-78, 0, LO.y + 0.2), 0.0)

## Long planks from west to east with dark joints.
func _planks() -> void:
	var woods: Array[Color] = [Color("8d4a28"), Color("7f4224"), Color("98532f"), Color("884626")]
	var z := LO.y
	var row := 0
	while z < HI.y:
		var x := LO.x - _rng.randf_range(0.0, 30.0)
		while x < HI.x:
			var long := _rng.randf_range(20.0, 38.0)
			var a := maxf(x + 0.1, LO.x)
			var b := minf(x + long - 0.1, HI.x)
			if b > a:
				_flat_rect(Rect2(a, z, b - a, minf(3.1, HI.y - z)), 0.0, Surf.of(woods[(row + _rng.randi_range(0, 2)) % 4], Surf.VENEER_X))
			x += long
		z += 3.2
		row += 1
	var joints := PlaneMesh.new()
	joints.size = HI - LO + Vector2(4, 4)
	var node := MeshInstance3D.new()
	node.name = "Joints"
	node.mesh = joints
	node.material_override = ToyParts.material(Surf.of(Color("1c0f08"), Surf.SOIL), 0.9)
	node.position = _spot((LO.x + HI.x) * 0.5, (LO.y + HI.y) * 0.5, -0.02)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	node.owner = _root

## A tall window with a deep sill, curtains and a flower pot. It looks along `yaw` (0 = to +z).
func _window(title: String, foot: Vector3, yaw: float) -> void:
	var g := _node("Window" + title + str(int(foot.z)), Vector3(foot.x, _ground, foot.z), yaw)
	LivingRoom._root = _root
	var wide := 34.0
	var low := 15.5
	var tall := 44.0
	var pane := _slab(g, "Pane", Vector3(0, low + tall * 0.5, 0.05), Vector3(wide, tall, 0.2), Color("a8deff"))
	pane.material_override = LivingRoom._mat(Color("a8deff"), 0.2, 0.0, 1.6)
	for bar: Array in [[0.0, low, wide + 3.0, 1.8], [0.0, low + tall, wide + 3.0, 1.8], [0.0, low + tall * 0.64, wide, 1.1]]:
		_slab(g, "Bar", Vector3(bar[0], bar[1], 0.5), Vector3(bar[2], bar[3], 1.0), C_TRIM)
	for x: float in [-wide * 0.5, 0.0, wide * 0.5]:
		_slab(g, "Bar", Vector3(x, low + tall * 0.5, 0.5), Vector3(1.2 if x == 0.0 else 1.8, tall, 1.0), C_TRIM)
	_slab(g, "Sill", Vector3(0, low - 0.8, 1.8), Vector3(wide + 6.0, 1.1, 4.0), C_TRIM)
	for side: float in [-1.0, 1.0]:
		LivingRoom._curtain(g, 9.0, low + tall + 4.0, Vector3(side * (wide * 0.5 + 3.4), 0.3, 2.6), C_CURTAIN)
	var rail := LivingRoom._cyl(g, 0.45, 0.45, wide + 20.0, Vector3.ZERO, C_GOLD, 12)
	rail.rotation.z = PI * 0.5
	rail.position = Vector3(0, low + tall + 4.4, 2.6)
	var x := Transform3D(g.basis, g.position)
	_flower_pot(x * Vector3(-9, low - 0.2, 2.0), 1.5, 5.0, PILLOWS[int(absf(foot.z)) % 6])

func _flower_pot(at: Vector3, r: float, tall: float, color: Color) -> void:
	_parts.cylinder(at + Vector3(0, r * 0.75, 0), r, r * 0.72, r * 1.5, Surf.of(color, Surf.CERAMIC), Basis.IDENTITY, 28)
	_parts.cylinder(at + Vector3(0, r * 1.45, 0), r * 1.12, r * 1.12, r * 0.3, Surf.of(color, Surf.CERAMIC), Basis.IDENTITY, 28)
	for k in 5:
		var a := TAU * k / 5.0
		_leaf_ball(at + Vector3(cos(a) * r * 0.7, r * 1.5 + tall * 0.42, sin(a) * r * 0.7), Vector3(tall * 0.2, tall * 0.34, tall * 0.2))
	_leaf_ball(at + Vector3(0, r * 1.5 + tall * 0.62, 0), Vector3(tall * 0.22, tall * 0.36, tall * 0.22))

# --- The ruler on the books ----------------------------------------------------------------

func _book_ramp(s0: float, s1: float) -> void:
	# Stacks of books, as high as the road above them lets them be.
	var colors: Array[Color] = [Color("c0392f"), Color("1f5fa8"), Color("e0a21e"), Color("2f8a57"), Color("7a4bb0"), Color("d9662b"), Color("1f8a92")]
	var k := 0
	var s := s0 + 7.0
	while s < s1:
		var low := INF
		for e: float in [-4.5, 0.0, 4.5]:
			for d: float in [-_half - 0.6, _half + 0.6]:
				low = minf(low, _at(_slice(s + e), d, 0.0).y)
		var i := _slice(s)
		var fwd := _forward(i)
		var y := _ground
		var top := low - 0.42
		while top - y > 0.35:
			var thick := minf(_rng.randf_range(0.8, 1.35), top - y)
			if top - y - thick < 0.35:
				thick = top - y
			var c := _pos[i] + _right[i] * _rng.randf_range(-0.5, 0.5)
			_book(Vector3(c.x, y, c.z), Vector3(_rng.randf_range(12.0, 14.5), thick, _rng.randf_range(9.2, 10.4)),
				atan2(fwd.x, fwd.z) + _rng.randf_range(-0.09, 0.09) + (PI if k % 2 == 0 else 0.0), colors[k % 7])
			y += thick
			k += 1
		s += 9.0
	# The ruler's marks and numbers along both edges.
	var ink := Color("3a2616")
	for i in range(_slice(s0 + 1.5), _slice(s1)):
		var long := 1.0 if i % 10 == 0 else (0.7 if i % 5 == 0 else 0.4)
		var fwd := _forward(i)
		for side: float in [-1.0, 1.0]:
			var a := _at(i, side * 2.62, 0.022)
			var b := _at(i, side * (2.62 - long), 0.022)
			var w := fwd * (0.07 if i % 5 == 0 else 0.045)
			_quad_into(_parts, a - w, a + w, b + w, b - w, Vector3.UP, ink)
		if i % 10 == 0:
			var up := (_at(i + 1, 0, 0) - _at(i - 1, 0, 0)).normalized()
			var right := _right[posmod(i, _count)]
			_letter(str((i - _slice(s0)) / 10), _at(i, -1.05, 0.03) + up * 0.9, 1.1, ink, Basis(right, up, right.cross(up)), 0.02)

# --- The sofa ------------------------------------------------------------------------------

func _sofa() -> void:
	var front := -91.0
	var back := -114.0
	var x0 := -32.5
	var x1 := 112.0
	var chaise := 84.0         # east of this the seat reaches further into the room
	var chaise_front := -82.0
	var y := _ground
	var deep := front - back
	# The body, its feet, and the seat cushions with their seams.
	_parts.add(BevelBox.arrays(Vector3(x1 - x0, 3.0, deep + 8.0), 0.5, 2), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, y + 2.3, (front + back) * 0.5 - 4.2)), C_SOFA)
	_parts.add(BevelBox.arrays(Vector3(x1 - chaise, 3.0, chaise_front - front + 2.0), 0.5, 2), Transform3D(Basis.IDENTITY, Vector3((x1 + chaise) * 0.5, y + 2.3, (front + chaise_front) * 0.5 - 1.2)), C_SOFA)
	for x: float in [x0 + 4.0, 24.0, 60.0, chaise + 3.0, x1 - 4.0]:
		var z := chaise_front - 3.0 if x > chaise else front - 3.0
		_parts.cylinder(Vector3(x, y + 0.45, z), 0.9, 0.65, 1.0, C_TABLE, Basis.IDENTITY, 20)
	var seats := 3
	var wide := (chaise - x0) / seats
	for k in seats:
		_seat(Vector3(x0 + (k + 0.5) * wide, 0, (front + back) * 0.5), Vector3(wide - 0.12, 3.2, deep))
	_seat(Vector3((chaise + x1) * 0.5, 0, (chaise_front + back) * 0.5), Vector3(x1 - chaise - 0.12, 3.2, chaise_front - back))
	# The back: a frame and fat cushions leaning on it, and round the corner on the east side.
	_parts.add(BevelBox.arrays(Vector3(x1 - x0 + 8.0, 17.0, 5.0), 1.6, 3), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5 + 3.0, y + 9.0, back - 6.6)), C_SOFA)
	_parts.add(BevelBox.arrays(Vector3(5.5, 14.0, chaise_front - back + 8.0), 1.6, 3), Transform3D(Basis.IDENTITY, Vector3(x1 + 3.0, y + 7.6, (chaise_front + back) * 0.5 - 4.0)), C_SOFA)
	for k in 5:
		var w := (x1 - x0) / 5.0
		_cushion(Vector3(x0 + (k + 0.5) * w, y + SEAT + 6.3, back - 2.6), Vector3(w - 0.4, 12.6, 5.0), Color(C_SOFA_LIGHT.r, C_SOFA_LIGHT.g, C_SOFA_LIGHT.b), Basis(Vector3.RIGHT, -0.14), 0.42)
	# The armrest the road jumps from, and the cushion that makes the ramp.
	_parts.add(BevelBox.arrays(Vector3(9.5, 6.3, deep + 9.0), 2.2, 5), Transform3D(Basis.IDENTITY, Vector3(x0 - 4.6, y + 3.1, (front + back) * 0.5 - 3.6)), C_SOFA)
	# Throw cushions along the back, and toys among them.
	for c: Array in [[60.0, 0, 0.1], [35.0, 2, -0.15], [68.5, 4, -0.1], [-6.0, 1, 0.12], [-24.0, 5, -0.1], [104.0, 3, 0.0]]:
		_cushion(Vector3(c[0], y + SEAT + 4.0, back + 1.1), Vector3(8.4, 8.4, 2.6), PILLOWS[c[1]], Basis(Vector3.RIGHT, -0.3) * Basis(Vector3.BACK, c[2]), 0.47)
	_cushion(Vector3(108.6, y + SEAT + 3.8, -97.0), Vector3(2.6, 8.0, 8.4), PILLOWS[2], Basis(Vector3.BACK, -0.28), 0.47)
	_toy("loewe", Vector3(47.5, y + SEAT, -111.0), 12.0, 0.05, ToyMotion.Kind.NOD, 0.05, 0.25)
	_toy("hase", Vector3(26.0, y + SEAT, -112.5), 7.5, 0.25, ToyMotion.Kind.ROCK, 0.06, 0.35)
	_toy("elch", Vector3(-15.0, y + SEAT, -112.0), 7.0, 0.1, ToyMotion.Kind.ROCK, 0.05, 0.3)
	_toy("baer", Vector3(103.5, y + SEAT, -109.0), 10.0, -0.7, ToyMotion.Kind.ROCK, 0.05, 0.3)
	_popcorn(Vector3(9.0, y + SEAT, -95.3))
	_remote(Vector3(63.0, y + SEAT + 0.25, -94.5), 0.5)
	_book(Vector3(22.5, y + SEAT, -95.0), Vector3(5.2, 0.7, 3.8), 0.35, Color("1f8a92"))
	# A crocheted blanket hanging over the front, in stripes.
	for k in 9:
		var x := 30.0 + k * 1.6
		var color := Surf.of(PILLOWS[k % 6].lerp(Color.WHITE, 0.12), Surf.WOOL)
		_parts.box(Vector3(x, y + SEAT + 0.08, front - 1.6), Vector3(1.6, 0.22, 3.6), color)
		_parts.box(Vector3(x, y + SEAT - 2.0, front + 0.28), Vector3(1.6, 4.2, 0.24), color)
		for t in 3:
			_rope(Vector3(x - 0.5 + t * 0.5, y + SEAT - 4.0, front + 0.3), Vector3(x - 0.5 + t * 0.5, y + SEAT - 4.8, front + 0.32), 0.07, color)
	_bulb_line(Vector3(-28.0, 24.0, LO.y + 1.0), Vector3(34.0, 25.0, LO.y + 1.0), 4.0, 2.2)
	_bulb_line(Vector3(34.0, 25.0, LO.y + 1.0), Vector3(100.0, 24.0, LO.y + 1.0), 4.0, 2.2)
	_pictures()

func _seat(at: Vector3, size: Vector3) -> void:
	_parts.add(BevelBox.arrays(size, 0.9, 4, 0.0), Transform3D(Basis.IDENTITY, Vector3(at.x, _ground + SEAT - size.y * 0.5, at.z)), C_SOFA_LIGHT)
	# Piping along the front edge.
	_pole(Vector3(at.x - size.x * 0.5 + 0.8, _ground + SEAT - 0.35, at.z + size.z * 0.5 - 0.2), Vector3(at.x + size.x * 0.5 - 0.8, _ground + SEAT - 0.35, at.z + size.z * 0.5 - 0.2), 0.14, C_SOFA)

func _popcorn(at: Vector3) -> void:
	var stripes := 20
	for k in stripes:
		var a := TAU * k / stripes
		var out := Vector3(cos(a), 0, sin(a))
		_parts.box(at + out * 2.05 + Vector3(0, 1.5, 0), Vector3(0.24, 3.0, 0.74), Surf.of(C_RED if k % 2 == 0 else Color("fbf7ec"), Surf.PAPER), Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.2))
	for k in 90:
		var a := k * 2.4
		var r := 2.1 * sqrt((k + 0.5) / 90.0)
		var p := at + Vector3(cos(a) * r, 2.9 + 0.75 * (1.0 - r * r / 4.6), sin(a) * r)
		_parts.ball(p, Vector3.ONE * _rng.randf_range(0.26, 0.4), Surf.of([Color("fff4cf"), Color("ffe08a"), Color("fffdf2")][k % 3], Surf.PLUSH))
	for k in 9:
		var a := k * 1.9
		_parts.ball(at + Vector3(cos(a) * (3.0 + k % 3 * 0.5), 0.25, sin(a) * 2.6), Vector3.ONE * 0.32, Surf.of(Color("fff4cf"), Surf.PLUSH))

func _remote(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_parts.box(at + Vector3(0, 0.15, 0), Vector3(2.2, 0.8, 7.0), Color("24262d"), turn)
	for k in 12:
		var c := at + turn * Vector3((k % 3 - 1) * 0.6, 0.6, -0.4 + int(k / 3.0) * 0.75)
		_parts.cylinder(c, 0.2, 0.2, 0.14, Color("dfe3ea"), Basis.IDENTITY, 14)
	_parts.cylinder(at + turn * Vector3(0, 0.6, -2.6), 0.36, 0.36, 0.16, C_RED, Basis.IDENTITY, 18)
	for k in 4:
		_parts.cylinder(at + turn * Vector3(-0.75 + k * 0.5, 0.6, -1.5), 0.17, 0.17, 0.14, TOYS[k], Basis.IDENTITY, 14)

## Framed children's drawings on the wall over the sofa.
func _pictures() -> void:
	var z := LO.y + 0.4
	var frames: Array[Array] = [[-14.0, 36.0, 17.0, 21.0], [10.0, 38.0, 24.0, 18.0], [38.0, 36.0, 18.0, 22.0], [66.0, 38.0, 26.0, 19.0], [94.0, 36.0, 17.0, 21.0]]
	for k in frames.size():
		var f := frames[k]
		var c := Vector3(f[0], f[1], z)
		var w: float = f[2]
		var h: float = f[3]
		_parts.box(c, Vector3(w, h, 0.8), Surf.of(TOYS[(k * 2 + 1) % 6], Surf.PAINTED))
		_parts.box(c + Vector3(0, 0, 0.3), Vector3(w - 2.0, h - 2.0, 0.6), C_PAPER)
		var draw := func(x: float, y: float, r: Vector2, color: Color, lift := 0.0) -> void:
			_parts.ball(c + Vector3(x, y, 0.62 + lift), Vector3(r.x, r.y, 0.06), Surf.of(color, Surf.PAPER))
		match k:
			0:   # a rocket among stars
				_parts.box(c + Vector3(0, 0, 0.6), Vector3(w - 2.4, h - 2.4, 0.1), Surf.of(Color("22356e"), Surf.PAPER))
				draw.call(0.0, 1.0, Vector2(2.2, 5.6), Color("f4f6fb"), 0.1)
				draw.call(0.0, 2.4, Vector2(1.0, 1.0), Color("3b8beb"), 0.18)
				draw.call(-2.2, -3.4, Vector2(1.2, 2.2), Color("e8483f"), 0.05)
				draw.call(2.2, -3.4, Vector2(1.2, 2.2), Color("e8483f"), 0.05)
				draw.call(0.0, -6.0, Vector2(1.2, 2.6), Color("ffb400"), 0.02)
				for s in 9:
					draw.call(-5.6 + fposmod(s * 4.7, 11.4), -7.0 + fposmod(s * 6.1, 14.6), Vector2(0.4, 0.4), Color("ffe27a"), 0.02)
			1:   # sun, hills and a red car
				_parts.box(c + Vector3(0, 0, 0.6), Vector3(w - 2.4, h - 2.4, 0.1), Surf.of(Color("8fd3ff"), Surf.PAPER))
				draw.call(-7.0, 4.2, Vector2(2.4, 2.4), Color("ffc81e"), 0.05)
				_parts.box(c + Vector3(0, -4.6, 0.68), Vector3(w - 2.4, 6.0, 0.1), Surf.of(Color("3fbf5f"), Surf.PAPER))
				_parts.box(c + Vector3(1.0, -2.6, 0.78), Vector3(9.0, 2.6, 0.12), Surf.of(Color("e8483f"), Surf.PAPER))
				_parts.box(c + Vector3(0.6, -0.4, 0.78), Vector3(4.6, 2.2, 0.12), Surf.of(Color("e8483f"), Surf.PAPER))
				draw.call(-1.8, -4.2, Vector2(1.3, 1.3), Color("2a2b33"), 0.2)
				draw.call(3.8, -4.2, Vector2(1.3, 1.3), Color("2a2b33"), 0.2)
			2:   # Koba the lion
				_parts.box(c + Vector3(0, 0, 0.6), Vector3(w - 2.4, h - 2.4, 0.1), Surf.of(Color("bfe6c4"), Surf.PAPER))
				for s in 12:
					var a := TAU * s / 12.0
					draw.call(cos(a) * 4.6, sin(a) * 4.6, Vector2(2.0, 2.0), Color("e0701e"), 0.02)
				draw.call(0.0, 0.0, Vector2(4.6, 4.6), Color("f2b90f"), 0.1)
				for side: float in [-1.0, 1.0]:
					draw.call(side * 1.7, 1.0, Vector2(0.6, 0.8), Color("2a2b33"), 0.2)
				draw.call(0.0, -0.6, Vector2(0.8, 0.55), Color("a8422a"), 0.2)
				draw.call(0.0, -2.2, Vector2(1.8, 0.4), Color("a8422a"), 0.18)
			3:   # fish in the sea
				_parts.box(c + Vector3(0, 0, 0.6), Vector3(w - 2.4, h - 2.4, 0.1), Surf.of(Color("2fa3c9"), Surf.PAPER))
				for s in 4:
					var p := Vector2(-8.0 + s * 5.2, [2.8, -3.0, 3.6, -1.4][s])
					draw.call(p.x, p.y, Vector2(2.3, 1.4), TOYS[[5, 2, 0, 4][s]], 0.1)
					draw.call(p.x + 2.5, p.y, Vector2(0.8, 1.3), TOYS[[5, 2, 0, 4][s]], 0.06)
					draw.call(p.x - 1.2, p.y + 0.3, Vector2(0.3, 0.3), Color("2a2b33"), 0.2)
			4:   # a house under a rainbow
				_parts.box(c + Vector3(0, 0, 0.6), Vector3(w - 2.4, h - 2.4, 0.1), Surf.of(Color("dff1ff"), Surf.PAPER))
				for s in 5:
					draw.call(0.0, -3.0, Vector2(6.6 - s * 0.8, 9.6 - s * 0.9), [Color("e8483f"), Color("f08a24"), Color("ffc81e"), Color("3fbf5f"), Color("dff1ff")][s], 0.02 + s * 0.03)
				_parts.box(c + Vector3(0, -6.0, 0.8), Vector3(w - 2.4, 6.6, 0.14), Surf.of(Color("3fbf5f"), Surf.PAPER))
				_parts.box(c + Vector3(0, -3.6, 0.9), Vector3(5.0, 5.0, 0.14), Surf.of(Color("e8483f"), Surf.PAPER))
				_prism(c + Vector3(0, -1.1, 0.9), Vector3(6.6, 3.4, 0.14), Surf.of(Color("8e44d8"), Surf.PAPER))

# --- The cushions to land in ---------------------------------------------------------------

func _cushion_heap(lip: float) -> void:
	# The road's landing slope is itself a row of cushions; more of them lie heaped on both sides.
	var n := 0
	var s := lip + 11.0
	while s < lip + 52.0:
		for side: float in [-1.0, 1.0]:
			var i := _slice(s + (1.6 if side > 0.0 else 0.0))
			var road := _at(i, side * (_half + 0.6), 0.0).y
			for row in 2:
				if road < 0.3 and row == 1 and n % 3 != 0:
					n += 1
					continue
				var y := _ground
				var d := side * (_half + 3.7 + row * 4.4 + _rng.randf_range(0.0, 0.5))
				var high := maxf(road - 0.4 - row * 1.4, 0.9)
				while y < _ground + high:
					var thick := _rng.randf_range(1.3, 1.8)
					var p := _at(i, d + _rng.randf_range(-0.3, 0.3), 0.0)
					if not _b.call("_is_clear", p, 2.3):
						break
					_cushion(Vector3(p.x, y + thick * 0.42, p.z), Vector3(5.2, thick, 5.0), PILLOWS[n % 6],
						Basis(Vector3.UP, _rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.12, 0.12)))
					y += thick * 0.84
					n += 1
				n += 1
		s += 4.3
	# Under the flight itself: a pile up to the edge of the landing, so nobody sees the floor.
	for step in 3:
		for d: float in [-4.6, -1.6, 1.5, 4.5]:
			var i := _slice(lip + 8.4 + step * 1.5)
			var top := _at(i, 0.0, 0.0).y - 1.5 - (2 - step) * 0.35
			var y := _ground
			while y < top - 0.5:
				var p := _at(i, d + _rng.randf_range(-0.2, 0.2), 0.0)
				var thick := minf(_rng.randf_range(1.3, 1.7), top - y)
				_cushion(Vector3(p.x, y + thick * 0.42, p.z), Vector3(4.6, thick, 4.6), PILLOWS[n % 6], Basis(Vector3.UP, _rng.randf_range(0.0, TAU)))
				y += thick * 0.84
				n += 1
	print("wohnzimmer: %d cushions" % n)

func _teddy(lip: float) -> void:
	var fort := PillowFort.new()
	fort.name = "PillowFort"
	var i := _slice(lip + 26.0)
	var p := _at(i, _half + 13.0, 0.0)
	fort.teddy_spot = Vector3(p.x, _ground, p.z)
	fort.teddy_facing = (-_right[i] - _forward(i) * 0.55).normalized()
	fort.lip_point = _at(_slice(lip), 0.0, 0.0)
	_root.add_child(fort)
	fort.owner = _root

# --- The coffee table ----------------------------------------------------------------------

func _table() -> void:
	var c := TABLE.get_center()
	var top := _ground + TABLE_TOP
	_parts.add(BevelBox.arrays(Vector3(TABLE.size.x, TABLE_THICK, TABLE.size.y), 0.4, 3), Transform3D(Basis.IDENTITY, Vector3(c.x, top - TABLE_THICK * 0.5, c.y)), C_TABLE)
	for x: float in [TABLE.position.x + 1.3, TABLE.end.x - 1.3]:
		for z: float in [TABLE.position.y + 1.3, TABLE.end.y - 1.3]:
			_need_clear(Vector2(x, z), 0.9, "table leg")
			_parts.box(Vector3(x, (top - TABLE_THICK + _ground) * 0.5, z), Vector3(1.8, top - TABLE_THICK - _ground, 1.8), C_TABLE)
	# The chase camera ducks under it, as under a bridge.
	var ceiling := StaticBody3D.new()
	ceiling.name = "TableCeiling"
	ceiling.add_to_group(&"camera_ceiling", true)
	var shape := BoxShape3D.new()
	shape.size = Vector3(TABLE.size.x + 0.6, 0.1, TABLE.size.y + 0.6)
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = shape
	collision.position = Vector3(c.x, top - TABLE_THICK + 0.4, c.y)
	ceiling.add_child(collision)
	_root.add_child(ceiling)
	ceiling.owner = _root
	collision.owner = _root
	# Fairy lights all round under its edge, and across underneath: a cave.
	var y := top - TABLE_THICK - 0.1
	var a := TABLE.position + Vector2(0.4, 0.4)
	var b := TABLE.end - Vector2(0.4, 0.4)
	for k in 6:
		var u0 := k / 6.0
		var u1 := (k + 1) / 6.0
		for z: float in [a.y, b.y]:
			_bulb_line(Vector3(lerpf(a.x, b.x, u0), y, z), Vector3(lerpf(a.x, b.x, u1), y, z), 0.3, 1.5)
	for k in 5:
		var z := lerpf(a.y + 5.0, b.y - 5.0, k / 4.0)
		_bulb_line(Vector3(a.x + 3.0, y, z), Vector3(c.x, y, z + 2.0), 0.35, 2.0)
		_bulb_line(Vector3(c.x, y, z + 2.0), Vector3(b.x - 3.0, y, z), 0.35, 2.0)
	_light(Vector3(8.0, _ground + 3.0, -57.0), Color(1.0, 0.72, 0.38), 3.0, 20.0)
	_light(Vector3(29.0, _ground + 3.0, -36.0), Color(1.0, 0.72, 0.38), 3.0, 20.0)
	# On top, north of the road: cocoa, cookies, crayons, a picture book.
	_mug(Vector3(-6.0, top, -57.0), Color("e8483f"))
	_cookies(Vector3(8.5, top, -57.5))
	_open_book(Vector3(25.5, top, -57.2), 0.12)
	_fruit(Vector3(40.5, top, -57.0))
	# South of it: juice, a jar of pencils, a jigsaw, a drawing.
	_juice(Vector3(-9.0, top, -34.5))
	_pencils(Vector3(4.0, top, -34.0))
	_jigsaw(Vector3(18.0, top, -34.5))
	for k in 5:
		_crayon(Vector3(28.0 + k * 1.3, top + 0.4, -34.6 + (k % 2) * 1.4), 0.4 + k * 0.33, TOYS[k])
	_toy("polizei", Vector3(38.5, top, -34.5), 4.0, 0.6, ToyMotion.Kind.ORBIT, 0.06, 2.4)
	(_toys.get_child(_toys.get_child_count() - 1) as ToyMotion).radius = 3.4
	(_toys.get_child(_toys.get_child_count() - 1) as ToyMotion).bob_height = 0.0

func _mug(at: Vector3, color: Color) -> void:
	var c := Surf.of(color, Surf.CERAMIC)
	_parts.cylinder(at + Vector3(0, 2.6, 0), 2.7, 2.4, 5.2, c, Basis.IDENTITY, 36)
	_parts.cylinder(at + Vector3(0, 5.22, 0), 2.35, 2.35, 0.08, Color("5a2f1a"), Basis.IDENTITY, 32)
	for k in 7:
		var a := lerpf(-1.25, 1.25, k / 7.0)
		var b := lerpf(-1.25, 1.25, (k + 1) / 7.0)
		_tube(_parts, at + Vector3(2.4 + cos(a) * 1.5, 2.7 + sin(a) * 1.6, 0), at + Vector3(2.4 + cos(b) * 1.5, 2.7 + sin(b) * 1.6, 0), 0.34, c)
	for k in 6:
		_parts.box(at + Vector3(cos(k * 1.1) * 1.1, 5.4, sin(k * 1.1) * 1.1), Vector3(0.8, 0.7, 0.8), Surf.of(Color("fff4f0"), Surf.PLUSH), Basis(Vector3.UP, k * 0.7))
	for k in 5:
		var a := -0.9 + k * 0.45
		_parts.ball(at + Vector3(sin(a) * 2.6, 2.7, cos(a) * 2.6), Vector3(0.42, 0.42, 0.12), Surf.of(Color("fff4d8"), Surf.CERAMIC), Basis(Vector3.UP, a))
	_moving.steam.append(at + Vector3(0, 5.8, 0))

func _cookies(at: Vector3) -> void:
	_parts.cylinder(at + Vector3(0, 0.25, 0), 5.0, 3.6, 0.5, Surf.of(Color("eaf2f8"), Surf.CERAMIC), Basis.IDENTITY, 40)
	_parts.cylinder(at + Vector3(0, 0.45, 0), 5.1, 5.0, 0.16, Surf.of(Color("3b8beb"), Surf.CERAMIC), Basis.IDENTITY, 40)
	for k in 9:
		var ring := 0.0 if k >= 7 else 2.7
		var a := k * TAU / 7.0
		var c := at + Vector3(cos(a) * ring, 0.85 + (0.7 if k >= 7 else 0.0) + (k - 7) * 0.65 * float(k >= 7), sin(a) * ring)
		var tilt := Basis(Vector3.RIGHT, 0.14 * sin(k * 2.0)) * Basis(Vector3.BACK, 0.14 * cos(k * 3.0))
		_parts.cylinder(c, 1.55, 1.65, 0.6, Surf.of(Color("d1934a"), Surf.SAND), tilt, 24)
		for j in 7:
			var b := j * 2.4 + k
			_parts.ball(c + tilt * Vector3(cos(b) * (0.3 + j * 0.16), 0.32, sin(b) * (0.3 + j * 0.16)), Vector3(0.22, 0.15, 0.22), Color("4a2616") if (j + k) % 3 else TOYS[(j + k) % 6])

func _open_book(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_parts.box(at + Vector3(0, 0.12, 0), Vector3(16.4, 0.24, 11.0), Surf.of(Color("1f5fa8"), Surf.PAINTED), turn)
	for side: float in [-1.0, 1.0]:
		_parts.box(at + turn * Vector3(side * 3.95, 0.62, 0), Vector3(7.8, 0.8, 10.4), C_PAPER, turn * Basis(Vector3.BACK, side * -0.035))
		var page := turn * Basis(Vector3.BACK, side * -0.035)
		var at_page := func(x: float, z: float, lift := 0.0) -> Vector3: return at + turn * Vector3(side * 3.95, 0.62, 0) + page * Vector3(x, 0.42 + lift, z)
		if side < 0.0:   # a picture: a green hill, a tree, a sun
			_parts.box(at_page.call(0.0, -1.0), Vector3(6.4, 0.05, 6.6), Surf.of(Color("8fd3ff"), Surf.PAPER), page)
			_parts.box(at_page.call(0.0, 1.4, 0.03), Vector3(6.4, 0.05, 1.9), Surf.of(Color("3fbf5f"), Surf.PAPER), page)
			_parts.cylinder(at_page.call(-1.8, -2.8, 0.04), 0.9, 0.9, 0.05, Surf.of(Color("ffc81e"), Surf.PAPER), page, 24)
			_parts.cylinder(at_page.call(1.6, -1.0, 0.06), 1.5, 1.5, 0.05, Surf.of(Color("2f8a57"), Surf.PAPER), page, 24)
			_parts.box(at_page.call(1.6, 0.9, 0.05), Vector3(0.5, 0.05, 1.6), Surf.of(Color("8b5a2b"), Surf.PAPER), page)
		else:
			for k in 8:
				_parts.box(at_page.call(-0.2 if k % 4 != 3 else -1.2, -3.6 + k * 0.95), Vector3(5.8 if k % 4 != 3 else 3.8, 0.04, 0.26), Surf.of(Color("6a6f7c"), Surf.PAPER), page)

func _fruit(at: Vector3) -> void:
	_parts.cylinder(at + Vector3(0, 1.0, 0), 4.4, 2.2, 2.0, Surf.of(Color("1f9ea8"), Surf.CERAMIC), Basis.IDENTITY, 36)
	for f: Array in [[-1.6, 0.4, 0], [1.5, -0.6, 3], [0.2, 1.8, 0], [-0.4, -1.9, 5], [2.0, 1.4, 5]]:
		var c := at + Vector3(f[0], 2.7, f[1])
		_parts.ball(c, Vector3(1.45, 1.35, 1.45), TOYS[f[2]])
		_parts.cylinder(c + Vector3(0.1, 1.45, 0), 0.07, 0.09, 0.6, Color("6b3a1c"), Basis(Vector3.BACK, -0.2), 8)
	for b in 3:
		for k in 8:
			var a := lerpf(-0.9, 0.9, k / 7.0)
			_parts.ball(at + Vector3(-0.8 + b * 0.75, 3.1 + cos(a) * 1.4, sin(a) * 3.2), Vector3(0.44, 0.44, 0.7), Color("ffd21e") if k > 0 and k < 7 else Color("6b4a1c"), Basis(Vector3.RIGHT, a * 0.9))

func _juice(at: Vector3) -> void:
	_parts.box(at + Vector3(0, 3.2, 0), Vector3(3.8, 6.4, 2.6), Surf.of(Color("ff8a1e"), Surf.PAPER), Basis(Vector3.UP, 0.3))
	var turn := Basis(Vector3.UP, 0.3)
	_parts.box(at + Vector3(0, 5.6, 0), Vector3(3.84, 0.9, 2.64), Surf.of(Color("fbf7ec"), Surf.PAPER), turn)
	for side: float in [-1.0, 1.0]:
		_parts.ball(at + turn * Vector3(0, 2.8, side * 1.3), Vector3(1.2, 1.2, 0.08), Surf.of(Color("ffd21e"), Surf.PAPER), turn)
	_parts.cylinder(at + turn * Vector3(1.0, 7.4, 0.4), 0.16, 0.16, 2.6, C_RED, Basis.IDENTITY, 12)
	_parts.cylinder(at + turn * Vector3(1.5, 8.85, 0.4), 0.16, 0.16, 1.3, C_CREAM, Basis(Vector3.BACK, -1.0), 12)

func _pencils(at: Vector3) -> void:
	_parts.cylinder(at + Vector3(0, 1.9, 0), 2.0, 1.8, 3.8, Surf.of(Color("a55de0"), Surf.CERAMIC), Basis.IDENTITY, 30)
	for k in 7:
		var a := k * TAU / 7.0
		var lean := Basis(Vector3(sin(a), 0, -cos(a)), 0.16)
		var foot := at + Vector3(cos(a) * 1.1, 3.4, sin(a) * 1.1)
		var c := TOYS[k % 6]
		_parts.cylinder(foot + lean * Vector3(0, 2.0, 0), 0.34, 0.34, 4.4, c, lean, 6)
		_parts.cylinder(foot + lean * Vector3(0, 4.65, 0), 0.1, 0.34, 0.9, C_BEECH, lean, 6)
		_parts.cylinder(foot + lean * Vector3(0, 5.2, 0), 0.0, 0.11, 0.3, c, lean, 6)

func _crayon(at: Vector3, yaw: float, color: Color) -> void:
	var lie := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5)
	var wax := Surf.of(color, Surf.PAPER)
	_parts.cylinder(at, 0.42, 0.42, 4.2, wax, lie, 16)
	_parts.cylinder(at + lie * Vector3(0, 2.45, 0), 0.16, 0.36, 0.8, color, lie, 16)
	for y: float in [-1.6, 1.6]:
		_parts.cylinder(at + lie * Vector3(0, y, 0), 0.435, 0.435, 0.24, Color("2a2b33"), lie, 16)

## A half-finished jigsaw: coloured pieces with knobs.
func _jigsaw(at: Vector3) -> void:
	for x in 4:
		for z in 3:
			if (x == 3 and z == 0) or (x == 2 and z == 2):
				continue
			var c := at + Vector3((x - 1.5) * 2.1, 0.12, (z - 1.0) * 2.1)
			var color := Surf.of(TOYS[(x + z * 2) % 6], Surf.PAPER)
			_parts.box(c, Vector3(2.02, 0.24, 2.02), color)
			_parts.cylinder(c + Vector3(1.15, 0.02, 0), 0.34, 0.34, 0.24, color, Basis.IDENTITY, 14)
			_parts.cylinder(c + Vector3(0, 0.02, 1.15), 0.34, 0.34, 0.24, color, Basis.IDENTITY, 14)
	var loose := at + Vector3(5.6, 0.12, 2.6)
	_parts.box(loose, Vector3(2.02, 0.24, 2.02), Surf.of(TOYS[1], Surf.PAPER), Basis(Vector3.UP, 0.6))
	_parts.cylinder(loose + Vector3(0.95, 0.02, -0.65), 0.34, 0.34, 0.24, Surf.of(TOYS[1], Surf.PAPER), Basis.IDENTITY, 14)

# --- The play rug in the west --------------------------------------------------------------

func _rug_town() -> void:
	var r := Rect2(-111.0, -96.0, 47.0, 58.0)
	var green := Surf.of(Color("58a84c"), Surf.WOOL)
	var grey := Surf.of(Color("7f8794"), Surf.WOOL)
	var white := Surf.of(Color("f4f2ea"), Surf.WOOL)
	_flat_rect(Rect2(r.position - Vector2(0.7, 0.7), r.size + Vector2(1.4, 1.4)), 0.015, Surf.of(Color("2f6fc8"), Surf.WOOL))
	_flat_rect(r, 0.022, green)
	# Streets, each with a dashed line.
	for x: float in [-105.0, -70.0]:
		_flat_rect(Rect2(x - 1.7, r.position.y, 3.4, r.size.y), 0.028, grey)
		for k in 14:
			_flat_rect(Rect2(x - 0.12, r.position.y + 1.0 + k * 4.2, 0.24, 2.0), 0.034, white)
	for z: float in [-90.0, -68.0, -45.0]:
		_flat_rect(Rect2(r.position.x, z - 1.7, r.size.x, 3.4), 0.03, grey)
		for k in 11:
			_flat_rect(Rect2(r.position.x + 1.0 + k * 4.3, z - 0.12, 2.0, 0.24), 0.036, white)
	var pond := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		pond.append(Vector2(-98.0 + cos(a) * (4.0 + 0.6 * sin(a * 3.0)), -57.0 + sin(a) * 4.8))
	_flat_poly(pond, 0.03, Surf.of(Color("4aa8dc"), Surf.WOOL))
	for h: Array in [[-98.5, -80.0, 0, 5.4], [-98.0, -73.5, 3, 4.6], [-109.0, -79.0, 1, 5.0], [-109.0, -57.0, 4, 5.2], [-77.0, -80.0, 2, 4.6], [-76.0, -58.0, 5, 4.4]]:
		var p := Vector2(h[0], h[1])
		if _b.call("_is_clear", Vector3(p.x, 0, p.y), 3.0):
			_house(_spot(p.x, p.y), float(h[3]), TOYS[h[2]], TOYS[(int(h[2]) + 3) % 6])
	for t: Array in [[-94.8, -84.0], [-102.0, -63.0], [-94.0, -64.0], [-109.0, -66.0], [-109.5, -50.0], [-66.5, -74.0], [-66.8, -52.0], [-75.0, -74.0]]:
		if _b.call("_is_clear", Vector3(t[0], 0, t[1]), 1.4):
			_wood_tree(_spot(t[0], t[1]), 5.0)
	_toy("krankenwagen", _spot(-105.0, -84.0), 2.6, 0.0, ToyMotion.Kind.HOP, 0.12, 0.8)
	_toy("bauarbeiterin", _spot(-104.4, -73.0), 3.0, 1.4, ToyMotion.Kind.HOP, 0.3, 0.7)
	_toy("traktor", _spot(-70.0, -62.0), 2.6, 0.0, ToyMotion.Kind.ROCK, 0.02, 1.2)

## A painted wooden house.
func _house(at: Vector3, size: float, wall: Color, roof: Color) -> void:
	var w := Surf.of(wall.lightened(0.12), Surf.PAINTED)
	_parts.box(at + Vector3(0, size * 0.45, 0), Vector3(size, size * 0.9, size * 0.9), w)
	_prism(at + Vector3(0, size * 0.9, 0), Vector3(size * 1.2, size * 0.62, size * 1.05), Surf.of(roof, Surf.PAINTED))
	_parts.box(at + Vector3(size * 0.28, size * 1.35, 0), Vector3(size * 0.16, size * 0.5, size * 0.16), Surf.of(Color("9a4a34"), Surf.PAINTED))
	for side: float in [-1.0, 1.0]:
		var z := side * size * 0.455
		_parts.box(at + Vector3(0, size * 0.26, z), Vector3(size * 0.24, size * 0.5, 0.1), Surf.of(Color("7a4a26"), Surf.PAINTED))
		for x: float in [-0.3, 0.3]:
			_parts.box(at + Vector3(x * size, size * 0.56, z), Vector3(size * 0.22, size * 0.24, 0.08), C_TRIM)
			_parts.box(at + Vector3(x * size, size * 0.56, z + side * 0.03), Vector3(size * 0.17, size * 0.19, 0.08), Color("9ad8ff"))
		_parts.box(at + Vector3(side * size * 0.505, size * 0.5, 0), Vector3(0.08, size * 0.28, size * 0.26), Color("9ad8ff"))

## A tree of the wooden building set: a trunk and a turned cone or ball.
func _wood_tree(at: Vector3, tall: float) -> void:
	_parts.cylinder(at + Vector3(0, tall * 0.14, 0), tall * 0.05, tall * 0.06, tall * 0.28, C_BEECH_DARK, Basis.IDENTITY, 14)
	if int(at.x) % 2 == 0:
		for k in 3:
			_parts.cylinder(at + Vector3(0, tall * (0.38 + k * 0.2), 0), tall * 0.03, tall * (0.26 - k * 0.055), tall * 0.3, Surf.of(Color("2f8a45"), Surf.PAINTED), Basis.IDENTITY, 24)
	else:
		_parts.ball(at + Vector3(0, tall * 0.58, 0), Vector3(tall * 0.24, tall * 0.34, tall * 0.24), Surf.of(Color("5fae3a"), Surf.PAINTED))

# --- Foam mats, toy box --------------------------------------------------------------------

func _foam_mats() -> void:
	var size := 9.0
	for gx in 6:
		for gz in 5:
			var x := 44.0 + gx * size
			var z := -52.0 + gz * size
			var color := TOYS[(gx + gz * 2) % 4]
			_flat_rect(Rect2(x + 0.08, z + 0.08, size - 0.16, size - 0.16), 0.02, Surf.of(color, Surf.FOAM))
			# Every other mat has a pressed-out animal's place: a round patch.
			if (gx + gz) % 2 == 0:
				var disc := PackedVector2Array()
				for k in 20:
					disc.append(Vector2(x, z) + Vector2.ONE * size * 0.5 + Vector2.from_angle(TAU * k / 20.0) * 2.3)
				_flat_poly(disc, 0.027, Surf.of(TOYS[(gx + gz * 2 + 2) % 4], Surf.FOAM))
	_toy_box(_spot(69.5, -31.0), 0.35)

func _toy_box(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var wood := Surf.of(Color("2f7fd8"), Surf.PAINTED)
	for side: float in [-1.0, 1.0]:
		_parts.box(at + turn * Vector3(0, 3.2, side * 3.9), Vector3(13.0, 6.4, 0.7), wood, turn)
		_parts.box(at + turn * Vector3(side * 6.2, 3.2, 0), Vector3(0.7, 6.4, 8.0), wood, turn)
		_parts.box(at + turn * Vector3(0, 6.3, side * 3.9), Vector3(13.6, 0.5, 1.1), C_BEECH, turn)
		_letter("SPIELZEUG", at + turn * Vector3(0, 3.4, side * 4.3), 2.5, C_TRIM, turn if side > 0.0 else turn * Basis(Vector3.UP, PI), 0.2)
	_parts.box(at + turn * Vector3(0, 9.6, -4.9), Vector3(13.4, 0.6, 7.4), C_BEECH, turn * Basis(Vector3.RIGHT, 1.35))
	_parts.box(at + Vector3(0, 4.6, 0), Vector3(12.0, 1.0, 7.0), Surf.of(Color("7a4a26"), Surf.PAINTED), turn)
	for b: Array in [[-3.8, 6.4, 0.6, 2.1, 0], [-0.4, 6.0, 1.6, 1.6, 2], [3.4, 6.6, -0.6, 2.4, 3], [0.6, 6.4, -1.8, 1.7, 5]]:
		_beach_ball(at + turn * Vector3(b[0], b[1], b[2]), b[3], TOYS[b[4]])
	_toy("katze", at + turn * Vector3(4.6, 5.4, 1.8), 4.6, yaw + 0.3, ToyMotion.Kind.ROCK, 0.08, 0.4)

## A ball in coloured wedges.
func _beach_ball(at: Vector3, r: float, color: Color) -> void:
	for k in 12:
		var c := color if k % 2 == 0 else Color("fbf7ec")
		for j in 6:
			var e0 := PI * j / 6.0 - PI * 0.5
			var e1 := PI * (j + 1) / 6.0 - PI * 0.5
			var q: Array[Vector3] = []
			for p: Vector2 in [Vector2(k, e0), Vector2(k + 1, e0), Vector2(k + 1, e1), Vector2(k, e1)]:
				var a := TAU * p.x / 12.0
				q.append(Vector3(cos(a) * cos(p.y), sin(p.y), sin(a) * cos(p.y)))
			var st := _parts._parts.get(c) as SurfaceTool
			if st == null:
				_parts.ball(at, Vector3.ONE * r * 0.5, c)   # opens the surface; hidden inside
				st = _parts._parts[c]
			for idx: int in ([0, 2, 1, 0, 3, 2] if (q[2] - q[0]).cross(q[1] - q[0]).dot(q[0] + q[2]) < 0.0 else [0, 1, 2, 0, 2, 3]):
				st.set_uv(Vector2.ZERO)
				st.set_normal(q[idx])
				st.add_vertex(at + q[idx] * r)

# --- The wooden railway --------------------------------------------------------------------

func _railway(mid: Vector2, half: Vector2) -> void:
	# A rounded oval of beech track pieces with two grooves; RoomLife runs the train on it.
	var rug := PackedVector2Array()
	for k in 72:
		var a := TAU * k / 72.0
		rug.append(mid + Vector2(cos(a) * (half.x + 5.0), sin(a) * (half.y + 3.4)))
	_flat_poly(rug, 0.012, Surf.of(Color("e9dcc0"), Surf.WOOL))
	var inner := PackedVector2Array()
	for p in rug:
		inner.append(mid + (p - mid) * Vector2(0.94, 0.9))
	_flat_poly(inner, 0.018, Surf.of(Color("d1624a"), Surf.WOOL))
	for k in inner.size():
		inner[k] = mid + (inner[k] - mid) * Vector2(0.96, 0.93)
	_flat_poly(inner, 0.024, Surf.of(Color("e9dcc0"), Surf.WOOL))
	_moving.rail_mid = _spot(mid.x, mid.y, 0.55)
	_moving.rail_half = half
	var n := 120
	for k in n:
		var a := RoomLife.rail_point(half, float(k) / n)
		var b := RoomLife.rail_point(half, float(k + 1) / n)
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var c := (a + b) * 0.5
		var turn := Basis(Vector3.UP, atan2(dir.x, dir.y))
		var long := a.distance_to(b) + 0.03
		var piece := C_BEECH if int(k / 6.0) % 2 == 0 else Surf.of(Color("dca962"), Surf.WOOD_X)
		for part: Array in [[0.0, 1.0, 0.5], [-1.25, 0.6, 0.5], [1.25, 0.6, 0.5], [0.0, 2.6, 0.36]]:
			_parts.box(_spot(mid.x + c.x + side.x * float(part[0]), mid.y + c.y + side.y * float(part[0]), float(part[2]) * 0.5 + 0.03), Vector3(part[1], part[2], long), piece, turn)
	# Inside: a station, trees, the Duplo shop.
	var hut := _spot(mid.x - 13.0, mid.y + 1.0)
	_house(hut, 6.4, Color("f2b90f"), Color("e8483f"))
	_parts.box(hut + Vector3(0, 0.4, 5.0), Vector3(11.0, 0.8, 2.6), C_BEECH)
	for x: float in [-4.6, 4.6]:
		_parts.cylinder(hut + Vector3(x, 2.6, 5.0), 0.2, 0.2, 4.0, Surf.of(C_RED, Surf.PAINTED), Basis.IDENTITY, 14)
	_parts.box(hut + Vector3(0, 4.7, 5.0), Vector3(11.4, 0.4, 3.4), Surf.of(C_RED, Surf.PAINTED))
	_toy("duplojunge", hut + Vector3(-2.0, 0.8, 5.0), 2.6, 0.2, ToyMotion.Kind.HOP, 0.3, 0.8)
	_toy("junge", hut + Vector3(2.0, 0.8, 5.0), 2.6, -0.2, ToyMotion.Kind.HOP, 0.3, 0.9)
	for t: Array in [[-3.0, -3.5, 6.0], [0.5, 3.0, 5.0], [4.5, -2.5, 7.0], [9.0, 2.5, 5.4], [14.0, -3.0, 6.4], [17.5, 1.5, 5.0]]:
		_wood_tree(_spot(mid.x + t[0], mid.y + t[1]), t[2])
	_letter_block(_spot(mid.x + 22.0, mid.y), 4.0, 0.3, 2)

# --- The castle of wooden blocks -----------------------------------------------------------

func _castle(p: Vector2) -> void:
	_need_clear(p, 11.0, "block castle")
	var at := _spot(p.x, p.y)
	var red := Surf.of(Color("d8432f"), Surf.PAINTED)
	var blue := Surf.of(Color("2f74c8"), Surf.PAINTED)
	var yellow := Surf.of(Color("f0b41e"), Surf.PAINTED)
	var green := Surf.of(Color("3f9e52"), Surf.PAINTED)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var foot := at + Vector3(side * 7.6, 0, z * 7.0)
			for k in 3:
				_parts.cylinder(foot + Vector3(0, 1.7 + k * 3.4, 0), 2.3, 2.3, 3.36, C_BEECH if k % 2 == 0 else (blue if side > 0.0 else yellow), Basis.IDENTITY, 32)
			_parts.cylinder(foot + Vector3(0, 10.45, 0), 2.8, 2.8, 0.5, C_BEECH_DARK, Basis.IDENTITY, 32)
			_parts.cylinder(foot + Vector3(0, 13.0, 0), 0.0, 2.7, 4.6, red if z > 0.0 else green, Basis.IDENTITY, 32)
			_flag(foot + Vector3(0, 15.2, 0), TOYS[int(side + 1.0) + int(z + 1.0) / 2])
		# Walls between the towers: a row of bricks, then arches.
		_parts.box(at + Vector3(side * 7.6, 1.6, 0), Vector3(2.6, 3.2, 9.6), C_BEECH)
		_parts.box(at + Vector3(side * 7.6, 4.2, 0), Vector3(2.4, 2.0, 9.4), green)
	_parts.box(at + Vector3(0, 1.6, -7.0), Vector3(10.6, 3.2, 2.6), C_BEECH)
	_parts.box(at + Vector3(0, 4.2, -7.0), Vector3(10.4, 2.0, 2.4), red)
	for side: float in [-1.0, 1.0]:
		_parts.box(at + Vector3(side * 3.7, 2.4, 7.0), Vector3(3.0, 4.8, 2.6), C_BEECH)
	_parts.box(at + Vector3(0, 5.8, 7.0), Vector3(10.6, 2.0, 2.6), blue)
	_prism(at + Vector3(0, 6.8, 7.0), Vector3(7.0, 2.8, 2.6), red)
	# The keep in the middle.
	_parts.box(at + Vector3(0, 5.0, 0), Vector3(7.4, 10.0, 7.0), C_BEECH)
	_parts.box(at + Vector3(0, 10.6, 0), Vector3(8.2, 1.2, 7.8), yellow)
	for x in 3:
		for z: float in [-1.0, 1.0]:
			_parts.box(at + Vector3((x - 1) * 3.1, 11.9, z * 3.0), Vector3(1.6, 1.4, 1.4), blue)
	_parts.cylinder(at + Vector3(0, 13.2, 0), 2.2, 2.2, 4.0, red, Basis.IDENTITY, 32)
	_parts.cylinder(at + Vector3(0, 17.2, 0), 0.0, 2.8, 4.0, blue, Basis.IDENTITY, 32)
	_flag(at + Vector3(0, 19.0, 0), C_RED)
	for z: float in [-1.0, 1.0]:
		for x: float in [-2.0, 2.0]:
			_parts.box(at + Vector3(x, 6.6, z * 3.5), Vector3(1.3, 2.4, 0.14), Color("3a2616"))
	_toy("dino", at + Vector3(0, 0, 13.0), 5.0, 0.2, ToyMotion.Kind.NOD, 0.07, 0.35)

func _flag(foot: Vector3, color: Color) -> void:
	_pole(foot, foot + Vector3(0, 2.6, 0), 0.1, C_BEECH_DARK)
	for n: float in [-1.0, 1.0]:
		_tri(foot + Vector3(0, 2.5, 0), foot + Vector3(0, 1.3, 0), foot + Vector3(1.9, 1.9, 0), Vector3(0, 0, n), color)

# --- Middle, east, south, overhead ---------------------------------------------------------

func _infield() -> void:
	# The robot vacuum cleaner on its rounds, with a passenger.
	_moving.robot = Vector3(2.0, _ground, -23.0)
	_need_clear(Vector2(2, -23), 9.6, "robot vacuum")
	for b: Array in [[-13.0, -9.0, 4.0, 0.3, 0], [-8.2, -10.0, 4.0, -0.2, 1], [-10.6, -9.6, 4.0, 0.6, 2, 4.0], [28.0, -13.0, 3.6, 0.5, 3]]:
		var p := Vector2(b[0], b[1])
		if _b.call("_is_clear", Vector3(p.x, 0, p.y), 2.9):
			_letter_block(_spot(p.x, p.y, float(b[5]) if b.size() > 5 else 0.0), b[2], b[3], b[4])
		else:
			push_warning("Letter block at %s left out: too close to the road." % p)
	# A jack-in-the-box in the last hairpin: it pops up when a kart comes round.
	_moving.jack = Vector3(-55.5, _ground, -13.5)
	_need_clear(Vector2(-55.5, -13.5), 3.4, "jack-in-the-box")
	# A stacking ring tower and marbles.
	var at := _spot(-13.5, -88.5)
	_ring_tower(_spot(12.0, -80.0), 1.0)
	for k in 7:
		var p := Vector2(at.x + k * 3.1 + sin(k * 2.0), at.z + 6.0 + cos(k * 1.7) * 2.0)
		if _b.call("_is_clear", Vector3(p.x, 0, p.y), 1.2):
			_parts.ball(_spot(p.x, p.y, 0.9), Vector3.ONE * 0.9, Surf.of(TOYS[k % 6], Surf.BAUBLE))
	_xylophone(_spot(-54.0, -36.5), 0.0)

func _ring_tower(at: Vector3, k: float) -> void:
	_parts.cylinder(at + Vector3(0, 0.5, 0) * k, 4.2 * k, 4.4 * k, 1.0 * k, C_BEECH, Basis.IDENTITY, 36)
	for j in 6:
		var r := (3.7 - j * 0.42) * k
		_parts.add(_torus(r * 0.36, r), Transform3D(Basis.IDENTITY, at + Vector3(0, (1.85 + j * 1.7) * k, 0)), Surf.of(TOYS[j], Surf.PAINTED))
	_parts.ball(at + Vector3(0, 12.4 * k, 0), Vector3.ONE * 1.4 * k, Surf.of(C_RED, Surf.PAINTED))

static func _torus(inner: float, outer: float) -> Array:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 36
	mesh.ring_segments = 14
	return mesh.get_mesh_arrays()

func _xylophone(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	if not _b.call("_is_clear", at, 4.0):
		push_warning("The xylophone stands too close to the road.")
	for side: float in [-1.0, 1.0]:
		_parts.box(at + turn * Vector3(0, 0.5, side * 1.7), Vector3(13.0, 0.9, 0.7), C_BEECH, turn * Basis(Vector3.UP, side * 0.06))
	for k in 8:
		_parts.box(at + turn * Vector3(-5.6 + k * 1.6, 1.15, 0), Vector3(1.3, 0.35, 6.2 - k * 0.42), Surf.of([C_RED, C_ORANGE, C_YELLOW, C_GREEN, Color("1f9ea8"), C_BLUE, C_PURPLE, Color("e8476a")][k], Surf.PAINTED), turn)
	_pole(at + turn * Vector3(-3.0, 1.7, 1.0), at + turn * Vector3(4.0, 1.7, -1.6), 0.14, C_BEECH_DARK)
	_parts.ball(at + turn * Vector3(4.2, 1.8, -1.7), Vector3.ONE * 0.6, C_RED)

func _east_side() -> void:
	# A long bookshelf along the wall the start straight runs toward.
	_shelf(Vector3(HI.x - 4.0, _ground, -34.0), 70.0, -PI * 0.5)
	_toy("elch", _spot(118.0, 2.0), 14.0, -PI * 0.5, ToyMotion.Kind.ROCK, 0.05, 0.28)
	_need_clear(Vector2(118, 2), 5.0, "moose")
	_floor_lamp(_spot(119.0, 21.0))
	_big_plant(_spot(119.0, -73.0))
	_ring_tower(_spot(117.0, -16.0), 0.75)

## A white shelf full of books and toys, `long` metres; its open side looks along `yaw`.
func _shelf(at: Vector3, long: float, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var deep := 7.0
	var levels := 4
	var step := 11.4
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	_parts.box(place.call(0.0, levels * step * 0.5, -deep * 0.5 + 0.2), Vector3(long, levels * step, 0.5), Surf.of(Color("c79f70"), Surf.VENEER_X), turn)
	for k in levels + 1:
		_parts.box(place.call(0.0, k * step + 0.5, 0.0), Vector3(long + 1.0, 1.0, deep), C_OAK, turn)
	var bays := 5
	for k in bays + 1:
		_parts.box(place.call((float(k) / bays - 0.5) * long, levels * step * 0.5, 0.0), Vector3(1.0, levels * step, deep), C_OAK, turn)
	for level in levels:
		for bay in bays:
			var x := (float(bay) / bays - 0.5) * long + 1.0
			var end := (float(bay + 1) / bays - 0.5) * long - 0.8
			var y := level * step + 1.0
			match (level * 3 + bay * 2) % 7:
				1:
					_letter_block(place.call((x + end) * 0.5 - 2.0, y, 0.6), 4.2, yaw + 0.3, bay + level)
					_beach_ball(place.call((x + end) * 0.5 + 3.4, y + 2.4, 0.4), 2.4, TOYS[(bay + level) % 6])
					continue
				4:
					var toy: String = ["robbe", "schnecke", "maehnenloewe", "loewenjunges"][(bay + level) % 4]
					_toy(toy, place.call((x + end) * 0.5, y, 0.6), 7.4, yaw, ToyMotion.Kind.ROCK, 0.05, 0.3)
					continue
			while x < end - 1.0:
				var thick := minf(_rng.randf_range(1.0, 2.2), end - x)
				var tall := _rng.randf_range(6.4, 9.6)
				var c := TOYS[_rng.randi_range(0, 5)].lerp(Color("7a5a3a"), _rng.randf_range(0.0, 0.3))
				_parts.box(place.call(x + thick * 0.5, y + tall * 0.5, _rng.randf_range(-0.2, 0.5)), Vector3(thick - 0.08, tall, deep - 1.6), Surf.of(c, Surf.BOOK), turn)
				x += thick
	_toy("motorrad", place.call(-long * 0.28, levels * step + 1.0, 0.0), 6.5, yaw + 0.5, ToyMotion.Kind.ROCK, 0.03, 0.3)
	_flower_pot(place.call(long * 0.3, levels * step + 1.0, 0.0), 2.2, 8.0, Color("1f9ea8"))

func _floor_lamp(at: Vector3) -> void:
	_parts.cylinder(at + Vector3(0, 0.5, 0), 4.6, 5.0, 1.0, Surf.of(Color("2f3238"), Surf.METAL), Basis.IDENTITY, 36)
	_parts.cylinder(at + Vector3(0, 21.0, 0), 0.5, 0.5, 41.0, Surf.of(Color("2f3238"), Surf.METAL), Basis.IDENTITY, 16)
	var shade := CylinderMesh.new()
	shade.top_radius = 5.4
	shade.bottom_radius = 9.0
	shade.height = 10.5
	shade.cap_bottom = false
	shade.radial_segments = 40
	_shade(at + Vector3(0, 45.0, 0), shade, Color("ffd896"), 1.1)
	_light(at + Vector3(0, 38.0, 0), Color(1.0, 0.76, 0.42), 6.0, 62.0)

func _big_plant(at: Vector3) -> void:
	_parts.cylinder(at + Vector3(0, 5.0, 0), 6.0, 4.4, 10.0, Surf.of(Color("e9e2d4"), Surf.CERAMIC), Basis.IDENTITY, 40)
	_parts.cylinder(at + Vector3(0, 9.7, 0), 6.5, 6.5, 1.4, Surf.of(Color("e9e2d4"), Surf.CERAMIC), Basis.IDENTITY, 40)
	_parts.cylinder(at + Vector3(0, 10.2, 0), 5.6, 5.6, 0.6, Surf.of(Color("4a2c18"), Surf.SOIL), Basis.IDENTITY, 30)
	for k in 9:
		var a := k * TAU / 9.0
		_leaf_ball(at + Vector3(cos(a) * 4.6, 17.0 + (k % 3) * 4.0, sin(a) * 4.6), Vector3(4.2, 7.0, 4.2))
	_leaf_ball(at + Vector3(0, 27.0, 0), Vector3(5.0, 8.0, 5.0))

func _south_side() -> void:
	# The television on its sideboard: it runs a cartoon (RoomLife).
	var tv := _spot(-24.0, 22.5)
	var wood := C_OAK
	_parts.box(tv + Vector3(0, 5.4, 0), Vector3(62.0, 8.4, 10.0), wood)
	_parts.box(tv + Vector3(0, 9.8, 0), Vector3(63.0, 0.8, 10.8), wood)
	for k in 4:
		_parts.box(tv + Vector3(-23.0 + k * 15.4, 5.4, -5.05), Vector3(14.6, 7.4, 0.3), C_TRIM)
		_parts.ball(tv + Vector3(-23.0 + k * 15.4, 7.4, -5.5), Vector3.ONE * 0.6, C_GOLD)
	for x: float in [-28.0, 28.0]:
		_parts.cylinder(tv + Vector3(x, 0.6, 0), 0.8, 0.6, 1.2, C_TABLE, Basis.IDENTITY, 18)
	_parts.box(tv + Vector3(0, 27.0, 1.5), Vector3(46.0, 27.0, 1.8), Color("17181d"))
	_parts.box(tv + Vector3(0, 12.0, 1.5), Vector3(4.0, 4.0, 1.2), Color("17181d"))
	_parts.box(tv + Vector3(0, 10.5, 0.5), Vector3(18.0, 0.6, 6.0), Color("17181d"))
	_moving.screen = Transform3D(Basis(Vector3.UP, PI), tv + Vector3(0, 27.0, 0.55))
	_toy("jumbo", tv + Vector3(-27.0, 10.2, 0), 5.0, PI + 0.4, ToyMotion.Kind.ROCK, 0.04, 0.3)
	_flower_pot(tv + Vector3(27.0, 10.2, 0), 2.0, 9.0, Color("e8476a"))
	_big_plant(_spot(-98.0, 14.0))
	# The fans on a big picture book by the start line.
	var stand := _spot(-14.0, 8.6)
	_need_clear(Vector2(stand.x, stand.z), 2.6, "fans")
	LivingRoom._root = _root
	LivingRoom.crowd(_root, stand, 0.0)
	_letter_block(_spot(8.0, 11.0), 5.0, 0.4, 4)
	_letter_block(_spot(14.0, 12.0), 5.0, -0.2, 5)
	_letter_block(_spot(11.0, 11.6, 5.0), 5.0, 0.15, 0)
	_toy("robbe", _spot(34.0, 14.0), 9.0, PI, ToyMotion.Kind.ROCK, 0.06, 0.35)
	_beach_ball(_spot(44.0, 12.0, 3.4), 3.4, C_BLUE)
	_book(_spot(84.0, 16.0), Vector3(12.0, 1.6, 9.0), 0.3, Color("d9662b"))
	_book(_spot(84.0, 16.0, 1.6), Vector3(10.0, 1.3, 8.0), 0.1, Color("1f5fa8"))
	_toy("schnecke", _spot(84.0, 16.0, 2.9), 5.0, PI + 0.5, ToyMotion.Kind.NOD, 0.06, 0.3)

## The camp under the coffee table: sheets hung over two sides, sleeping bags, lanterns.
func _cave() -> void:
	var top := _ground + TABLE_TOP - TABLE_THICK
	for side: Array in [[TABLE.position.x + 0.1, 1.0, Color("7a5bd0"), Color("ffe27a")], [TABLE.end.x - 0.1, -1.0, Color("1f8a92"), Color("ffd6df")]]:
		var x: float = side[0]
		var cloth := Surf.of(side[2], Surf.LINEN)
		# In soft folds, tied up in the middle so one can look in.
		var folds := 60
		for k in folds:
			var u := float(k) / folds
			var z0 := lerpf(TABLE.position.y + 2.6, TABLE.end.y - 2.6, u)
			var z1 := lerpf(TABLE.position.y + 2.6, TABLE.end.y - 2.6, float(k + 1) / folds)
			var open := smoothstep(0.34, 0.1, absf(u - 0.5))
			var open1 := smoothstep(0.34, 0.1, absf(float(k + 1) / folds - 0.5))
			var a := Vector3(x + 0.35 * sin(k * 1.1), 0, z0)
			var b := Vector3(x + 0.35 * sin((k + 1) * 1.1), 0, z1)
			var low0 := lerpf(_ground + 0.05, top - 0.9, open)
			var low1 := lerpf(_ground + 0.05, top - 0.9, open1)
			var n := Vector3(-(z1 - z0), 0, b.x - a.x).normalized()
			for face: float in [-1.0, 1.0]:
				_quad_into(_parts, Vector3(a.x, low0, z0), Vector3(b.x, low1, z1), Vector3(b.x, top, z1), Vector3(a.x, top, z0), n * face, cloth)
		for k in 22:
			var z := lerpf(TABLE.position.y + 4.0, TABLE.end.y - 4.0, fposmod(k * 0.37, 1.0))
			var u := (z - TABLE.position.y) / TABLE.size.y
			if absf(u - 0.5) < 0.33:
				continue
			_parts.ball(Vector3(x + float(side[1]) * -0.42, _ground + 0.7 + fposmod(k * 1.7, 2.6), z), Vector3(0.08, 0.3, 0.3), Surf.of(side[3], Surf.LINEN))
	for bag: Array in [[-7.5, -52.0, 0.5, 1, "baer"], [-9.0, -44.5, 0.1, 2, "loewenjunges"], [31.0, -55.0, 2.6, 4, "robbe"], [38.0, -51.5, 2.9, 3, "katze"]]:
		var at := _spot(bag[0], bag[1])
		if not _off_low_road(at, 2.6):
			push_warning("A sleeping bag at %s left out: too close to the road." % at)
			continue
		var turn := Basis(Vector3.UP, bag[2])
		_cushion(at + Vector3(0, 0.45, 0), Vector3(3.4, 0.9, 6.0), PILLOWS[bag[3]], turn)
		_cushion(at + turn * Vector3(0, 1.0, -2.0), Vector3(2.6, 0.8, 1.5), Color("fbf3dc"), turn)
		_toy(bag[4], at + turn * Vector3(0, 0.75, -0.6), 2.5, float(bag[2]), ToyMotion.Kind.ROCK, 0.05, 0.3)
	for l: Vector2 in [Vector2(-3.0, -48.5), Vector2(34.0, -57.5), Vector2(8.5, -36.0)]:
		if not _off_low_road(_spot(l.x, l.y), 0.9):
			continue
		var at := _spot(l.x, l.y)
		_parts.cylinder(at + Vector3(0, 0.2, 0), 0.75, 0.85, 0.4, Color("2f3238"), Basis.IDENTITY, 20)
		_parts.cylinder(at + Vector3(0, 1.7, 0), 0.5, 0.8, 0.4, Color("2f3238"), Basis.IDENTITY, 20)
		var glass := CylinderMesh.new()
		glass.top_radius = 0.55
		glass.bottom_radius = 0.55
		glass.height = 1.1
		_shade(at + Vector3(0, 0.95, 0), glass, Color("ffc65a"), 3.0)
		_light(at + Vector3(0, 1.6, 0), Color(1.0, 0.7, 0.35), 2.2, 13.0)

## Clear of the road on the floor; the one over the table does not count.
func _off_low_road(p: Vector3, r: float) -> bool:
	for q in _pos:
		if q.y < 2.0 and Vector2(p.x - q.x, p.z - q.z).length() < _half + 1.2 + r:
			return false
	return true

## What lies about on a playroom floor: bricks, crayons, marbles, wooden rings.
func _scatter() -> void:
	var taken: Array[Vector3] = [Vector3(2, -23, 11.5), Vector3(-47, -72, 13.0), Vector3(-55.5, -13.5, 4.0), Vector3(69.5, -31, 9.0),
		Vector3(118, 2, 6.0), Vector3(119, 21, 7.0), Vector3(-14, 8.6, 15.0), Vector3(-10.6, -9.6, 5.0), Vector3(11, 11.6, 8.0), Vector3(34, 14, 6.0),
		Vector3(44, 12, 5.0), Vector3(84, 16, 8.0), Vector3(-54, -36.5, 8.0), Vector3(12, -80, 6.0), Vector3(-98, 14, 8.0), Vector3(117, -16, 5.0), Vector3(119, -73, 8.0)]
	var areas: Array[Rect2] = [Rect2(-60, -88, 50, 34), Rect2(-22, -42, 64, 36), Rect2(-60, -43, 40, 14), Rect2(92, 6, 22, 18), Rect2(48, 7, 44, 14),
		Rect2(-108, -36, 34, 44), Rect2(-6, -90, 22, 24), Rect2(108, -60, 10, 44)]
	var placed := 0
	for attempt in 900:
		if placed >= 78:
			break
		var area := areas[_rng.randi_range(0, areas.size() - 1)]
		var p := area.position + area.size * Vector2(_rng.randf(), _rng.randf())
		var r := 1.5
		var free: bool = _b.call("_is_clear", Vector3(p.x, 0, p.y), r)
		for q in taken:
			free = free and p.distance_to(Vector2(q.x, q.y)) > q.z + r
		if not free:
			continue
		taken.append(Vector3(p.x, p.y, r + 0.6))
		var at := _spot(p.x, p.y)
		var yaw := _rng.randf_range(0.0, TAU)
		var color := TOYS[_rng.randi_range(0, 5)]
		match placed % 6:
			0, 3:
				_brick(at, yaw, color, 2 if placed % 4 else 4)
				if placed % 5 == 0:
					_brick(at + Vector3(0, 1.2, 0), yaw + 0.05, TOYS[(placed + 2) % 6], 2)
			1:
				_crayon(at + Vector3(0, 0.42, 0), yaw, color)
			2:
				_parts.ball(at + Vector3(0, 0.62, 0), Vector3.ONE * 0.62, Surf.of(color, Surf.BAUBLE))
			4:
				_parts.add(_torus(0.6, 1.5), Transform3D(Basis.IDENTITY, at + Vector3(0, 0.45, 0)), Surf.of(color, Surf.PAINTED))
			5:
				_letter_block(at, 2.2, yaw, placed)
		placed += 1
	print("wohnzimmer: %d things on the floor" % placed)

## A toy brick with `studs` pairs of studs.
func _brick(at: Vector3, yaw: float, color: Color, studs: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_parts.box(at + Vector3(0, 0.6, 0), Vector3(studs * 0.95, 1.2, 1.9), color, turn)
	for x in studs:
		for z: float in [-0.475, 0.475]:
			_parts.cylinder(at + turn * Vector3((x - (studs - 1) * 0.5) * 0.95, 1.32, z), 0.3, 0.3, 0.26, color, Basis.IDENTITY, 16)

func _overhead() -> void:
	# Two paper lanterns, the toy planes, and the lamps' warm light.
	for l: Array in [[Vector3(20.0, 50.0, -46.0), 8.0], [Vector3(-52.0, 46.0, -30.0), 5.6]]:
		var ball := SphereMesh.new()
		ball.radius = l[1]
		ball.height = float(l[1]) * 1.8
		_shade(l[0], ball, Color("ffe3b0"), 1.0)
		_rope((l[0] as Vector3) + Vector3(0, float(l[1]) * 0.9, 0), Vector3((l[0] as Vector3).x, 80.0, (l[0] as Vector3).z), 0.12, Color("2f3238"))
		_light((l[0] as Vector3) - Vector3(0, float(l[1]) + 1.0, 0), Color(1.0, 0.8, 0.5), 4.5, 60.0)
	for p: Array in [["duploflieger", 6.0, Vector3(14, 34, -52), 62.0, 11.0], ["flieger", 6.5, Vector3(24, 26, -50), -40.0, 9.0]]:
		_toy(p[0], p[2], p[1], 0.0, ToyMotion.Kind.ORBIT, 0.3, p[4])
		(_toys.get_child(_toys.get_child_count() - 1) as ToyMotion).radius = p[3]
