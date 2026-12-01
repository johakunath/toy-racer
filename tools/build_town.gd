extends SceneTree
## Builds Spielzeugstadt, the toy town for the "Entdecken" mode (free driving, 8 lost things,
## friends, bedtime):
##
##   godot --headless --path . --script res://tools/build_town.gd
##
## Writes scenes/worlds/spielzeugstadt.tscn (+ _town.res, _ground.res). Not a square grid: curvy
## streets (drawn on the lawn, the whole town is drivable), a river with a bridge wherever a
## street crosses it (wooden or stone), a roundabout with a fountain, and buildings to drive
## into: the fire station (in and through), the Duplo shop (in, turn, out), the car wash
## (through, with brushes and bubbles) and the car park (up a ramp onto the roof).
## Bodies in the group "drive" are ground for the floor map (OpenMap); the river is "no_drive".
## Markers the mode reads: Spots/Start0..1, Spots/Park0..3, Finds/<id> (meta "for"),
## Friends/<id> (meta "model", "height"). To move something: change the lists below, run this,
## run the checks. Later (BACKLOG): castle hill with hairpins and tunnel, paint shop, train,
## the car park as a spiral (needs a floor map with more than one level).

const OUT := "res://scenes/worlds/spielzeugstadt.tscn"
const LO := Vector2(-135.0, -115.0)
const HI := Vector2(135.0, 115.0)

## Streets: polylines (x, z) in metres, drawn smooth. All 7 m wide.
const STREETS := [
	[Vector2(-56, -112), Vector2(-55, -80), Vector2(-50, -50), Vector2(-42, -25), Vector2(-34, 0), Vector2(-28, 22)],
	[Vector2(-26, 46), Vector2(-22, 66), Vector2(-15, 112)],
	[Vector2(-36, 40), Vector2(-68, 54), Vector2(-124, 86)],
	[Vector2(-37, 30), Vector2(-68, 16), Vector2(-104, -6), Vector2(-114, -28), Vector2(-108, -44)],
	[Vector2(-15, 31), Vector2(10, 30), Vector2(40, 23), Vector2(85, 6), Vector2(130, -14)],
	[Vector2(12, 30), Vector2(17, 60), Vector2(24, 112)],
	[Vector2(-47, -37), Vector2(0, -42), Vector2(42, -46), Vector2(62, -42)],
	[Vector2(62, -42), Vector2(58, -12), Vector2(52, 19)],
]
const STREET_HALF := 3.5
const ROUNDABOUT := Vector2(-26, 34)
const RING_OUT := 12.0
const ISLAND := 5.0
## The river: a smooth line, 12 m wide. Bridges come by themselves where a street crosses it;
## the first one west of x = 0 is wooden, the others stone.
const RIVER := [Vector2(-140, -68), Vector2(-97, -56), Vector2(-65, -38), Vector2(-30, -15), Vector2(5, 0),
	Vector2(33, 20), Vector2(60, 42), Vector2(90, 64), Vector2(140, 86)]
const RIVER_HALF := 6.0
const BRIDGE_LENGTH := 42.0
const BRIDGE_HALF := 4.2
const BRIDGE_ARCH := 2.0
const BLOCK_TOP := 0.6          ## the river's invisible no-drive block: as high as the kart's ball, low under the bridges

## Drive-in buildings: [kind, centre (x, z), yaw (radians; the open side faces +z turned by yaw)].
const FIRE_STATION := [Vector2(15, 48), 0.17]   ## straddles the south street, open both ends
const SHOP := [Vector2(-62, 70), -0.45]          ## door toward the west street
const CAR_WASH := [Vector2(104, -3), 1.12]       ## straddles the east street
const CAR_PARK := [Vector2(-74, 34), 0.0]        ## ramp from the west onto the roof
const PAINT_SHOP := [Vector2(6, -42.5), 1.666]   ## straddles the north street: drive through, new colour
const CAR_PARK_SIZE := 22.0
const CAR_PARK_HEIGHT := 5.0
const RAMP_LENGTH := 36.0
## Houses that stand in the way (with collision): [centre, size (x, height, z), yaw, colour, roof colour].
const HOUSES := [
	[Vector2(-92, -26), Vector3(14, 9, 11), 0.3, Color("e8a55a"), Color("c0392b")],   # bakery
	[Vector2(74, -18), Vector3(13, 10, 12), -0.2, Color("2f7fe8"), Color("1f3f8a")],  # police
	[Vector2(-14, -96), Vector3(26, 9, 10), 0.0, Color("9b4de0"), Color("ffc81e")],   # station
	[Vector2(-104, 64), Vector3(11, 8, 11), 0.4, Color("ffc81e"), Color("e3241b")],
	[Vector2(48, 82), Vector3(12, 9, 10), -0.3, Color("3fb44a"), Color("e3241b")],
	[Vector2(-40, 95), Vector3(10, 7, 12), 0.2, Color("f4f6fb"), Color("2f7fe8")],
	[Vector2(96, 32), Vector3(10, 8, 10), 0.5, Color("ff7a12"), Color("1f3f8a")],
	[Vector2(30, -88), Vector3(12, 8, 10), -0.1, Color("e3241b"), Color("f4f6fb")],
	[Vector2(-100, -88), Vector3(12, 9, 12), 0.6, Color("3fb44a"), Color("ffc81e")],
]
const POND := [Vector2(98, 98), 10.0]
## The castle hill: middle, radius, height, flat top radius (smooth, at most ~28 % steep).
const HILL := [Vector2(88, -78), 40.0, 5.5, 9.5]
## The winding road up the hill (painted on it; the whole hill is drivable).
const HILL_ROAD := [Vector2(62, -42), Vector2(68, -52), Vector2(84, -52), Vector2(108, -58), Vector2(114, -66),
	Vector2(98, -68), Vector2(72, -68), Vector2(64, -76), Vector2(72, -86), Vector2(90, -90), Vector2(88, -84)]
## The 8 lost things: [id, where (x, z), height above the ground, friend or ""].
const FINDS := [
	["sock", Vector2(-70, 30), CAR_PARK_HEIGHT, ""],  # on the car park roof
	["remote", Vector2(-60, 66), 0.0, ""],           # in the Duplo shop
	["crayon", Vector2(-41, -22), -1.0, ""],         # on the wooden bridge (-1: on the deck)
	["puzzle", Vector2(15, 50), 0.0, ""],            # in the fire station
	["brick", Vector2(104, -3), 0.0, ""],            # in the car wash
	["dummy", Vector2(-26, 22), 0.0, "sanitaeter"],  # by the fountain
	["car", Vector2(89, -77), -2.0, "polizei"],      # in the castle courtyard (-2: on the hill)
	["dino", Vector2(84, 96), 0.0, "koba"],          # in the park by the pond
]
## Toy friends: [id, model, height, where (x, z), facing (radians, 0 = south)].
const FRIENDS := [
	["koba", "loewe", 12.0, Vector2(108, 80), -2.4],
	["sanitaeter", "duplojunge", 10.0, Vector2(30, 40), -1.2],
	["polizei", "polizei", 6.5, Vector2(66, -8), -0.9],
]
const STARTS := [Vector2(-25, 60), Vector2(-18, 60)]
const PARKING := [Vector2(-27, 72), Vector2(-20, 72), Vector2(-13, 72), Vector2(-34, 72)]

const C_GRASS := Color("4cbd4a")
const C_STREET := Color("5a5d6b")
const C_LINE := Color("f4f6fb")
const C_CURB := Color("c9ced8")
const C_WATER := Color("3a9ff0")
const C_WATER_LIGHT := Color("7cc4ff")
const C_BANK := Color("e8d39a")
const C_WOOD := Color("b5793f")
const C_WOOD_DARK := Color("7a4a26")
const C_STONE := Color("a3a8b6")
const C_STONE_DARK := Color("7d8392")
const C_RED := Color("e3241b")
const C_WHITE := Color("f4f6fb")
const C_YELLOW := Color("ffc81e")
const C_BLUE := Color("2f7fe8")
const C_GREEN := Color("3fb44a")
const C_BLACK := Color("1c1d24")
const C_GLASS := Color("9fd6ff")
const C_CONCRETE := Color("b8bcc8")
const C_HEDGE := Color("2a8a36")
const BRICK_COLORS: Array[Color] = [Color("e3241b"), Color("2f7fe8"), Color("ffc81e"), Color("3fb44a"), Color("ff7a12"), Color("b04de0")]

var _root: Node3D
var _parts: ToyParts
var _ground_st: SurfaceTool
var _solids: StaticBody3D       ## walls and houses (layer 1)
var _drive: StaticBody3D        ## extra ground: bridge decks, ramp, roof
var _river_lines: Array[PackedVector2Array] = []
var _bridges: Array[Dictionary] = []
var _seed := 7

func _process(_delta: float) -> bool:
	_root = Node3D.new()
	_root.name = "OpenWorld"
	_root.set_meta("room_lo", LO)
	_root.set_meta("room_hi", HI)
	var center := Vector3((LO.x + HI.x) * 0.5, 0, (LO.y + HI.y) * 0.5)
	TrackBuildCommon.add_atmosphere(_root, Atmosphere.Look.SUNNY_DAY, center, Vector3(HI.x - LO.x, 0, HI.y - LO.y))
	TrackBuildCommon.add_ground_collider(_root)
	(_root.get_node("Ground") as Node).add_to_group(&"drive", true)
	_parts = ToyParts.new(0.55, 0.3)
	_ground_st = SurfaceTool.new()
	_ground_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_solids = _body("Solids")
	_drive = _body("Decks")
	_drive.add_to_group(&"drive", true)

	_lawn()
	var river := _smooth(RIVER, 2.0)
	_river(river)
	for street: Array in STREETS:
		var line := _smooth(street, 1.0)
		_street(line)
		_find_bridges(line, river)
	_roundabout()
	for b in _bridges:
		_bridge(b)
	_fire_station()
	_shop()
	_car_wash()
	_car_park()
	_paint_shop()
	_hill()
	for house: Array in HOUSES:
		_house(house[0], house[1], house[2], house[3], house[4])
	_pond()
	_border()
	_trees()
	var life := TownLife.new()
	life.name = "TownLife"
	life.fountain = Vector3(ROUNDABOUT.x, 0.0, ROUNDABOUT.y)
	life.car_wash = Transform3D(Basis(Vector3.UP, CAR_WASH[1]), Vector3(CAR_WASH[0].x, 0, CAR_WASH[0].y))
	life.paint_shop = Transform3D(Basis(Vector3.UP, PAINT_SHOP[1]), Vector3(PAINT_SHOP[0].x, 0, PAINT_SHOP[0].y))
	_root.add_child(life)
	life.owner = _root
	_markers()
	_save_meshes()
	_add_pads()

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/worlds"))
	TrackBuildCommon.name_unnamed(_root)
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	if err == OK:
		err = TrackBuildCommon.stable_node_ids(OUT)
	print("town written: %s  bridges=%d  solids=%d  err=%d" % [OUT, _bridges.size(), _solids.get_child_count(), err])
	_root.free()
	quit(0 if err == OK else 1)
	return true

# --- Helpers -------------------------------------------------------------------------------

func _rand(a: float, b: float) -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return lerpf(a, b, float(_seed % 10000) / 10000.0)

func _body(body_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	_root.add_child(body)
	body.owner = _root
	return body

## A box collider (layer 1) on `body`: centre, size, yaw.
func _box_shape(body: StaticBody3D, center: Vector3, size: Vector3, yaw := 0.0) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = Transform3D(Basis(Vector3.UP, yaw), center)
	body.add_child(shape)
	shape.owner = _root

func _faces_shape(body: StaticBody3D, faces: PackedVector3Array) -> void:
	var shape := CollisionShape3D.new()
	var poly := ConcavePolygonShape3D.new()
	poly.backface_collision = true
	poly.set_faces(faces)
	shape.shape = poly
	body.add_child(shape)
	shape.owner = _root

func _box(center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_parts.add(box.get_mesh_arrays(), Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), center), color)

## A solid box: seen and bumped into.
func _solid(center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	_box(center, size, color, yaw)
	_box_shape(_solids, center, size, yaw)

## A Catmull-Rom line through the points, one point every `step` metres (open, not a loop).
static func _smooth(points: Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for k in n - 1:
		var p0: Vector2 = points[maxi(k - 1, 0)]
		var p1: Vector2 = points[k]
		var p2: Vector2 = points[k + 1]
		var p3: Vector2 = points[mini(k + 2, n - 1)]
		var count := maxi(1, int(p1.distance_to(p2) / step))
		for j in count:
			var t := float(j) / count
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(points[n - 1])
	return out

static func _dir(line: PackedVector2Array, k: int) -> Vector2:
	var a := line[maxi(k - 1, 0)]
	var b := line[mini(k + 1, line.size() - 1)]
	return (b - a).normalized()

## A flat band along a line on the ground (vertex colours): from `d0` to `d1` metres to the side.
func _band(line: PackedVector2Array, d0: float, d1: float, y: float, color_at: Callable) -> void:
	for k in line.size() - 1:
		var color: Color = color_at.call(k)
		if color.a < 0.5:
			continue
		var ra := _dir(line, k).orthogonal()
		var rb := _dir(line, k + 1).orthogonal()
		var a := line[k]
		var b := line[k + 1]
		var v: Array[Vector3] = [_v3(a + ra * d0, y), _v3(a + ra * d1, y), _v3(b + rb * d1, y), _v3(b + rb * d0, y)]
		_flat_quad(v, color)

static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

func _flat_quad(v: Array[Vector3], color: Color, normal := Vector3.UP) -> void:
	var facing := (v[2] - v[0]).cross(v[1] - v[0])
	var order := [0, 1, 2, 0, 2, 3]
	if facing.dot(normal) < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for k: int in order:
		_ground_st.set_color(color)
		_ground_st.set_normal(normal)
		_ground_st.add_vertex(v[k])

# --- Ground, river, streets ----------------------------------------------------------------

func _lawn() -> void:
	var pad := 60.0
	_flat_quad([Vector3(LO.x - pad, 0.0, LO.y - pad), Vector3(HI.x + pad, 0.0, LO.y - pad),
		Vector3(HI.x + pad, 0.0, HI.y + pad), Vector3(LO.x - pad, 0.0, HI.y + pad)], C_GRASS)

func _river(line: PackedVector2Array) -> void:
	_river_lines.append(line)
	_band(line, -RIVER_HALF - 1.6, -RIVER_HALF, 0.012, func(_k: int) -> Color: return C_BANK)
	_band(line, RIVER_HALF, RIVER_HALF + 1.6, 0.012, func(_k: int) -> Color: return C_BANK)
	_band(line, -RIVER_HALF, RIVER_HALF, 0.02, func(_k: int) -> Color: return C_WATER)
	for d: float in [-3.0, 0.5, 3.5]:
		_band(line, d - 0.25, d + 0.25, 0.025, func(k: int) -> Color: return C_WATER_LIGHT if (k + int(d)) % 6 < 3 else Color.TRANSPARENT)
	# The invisible no-drive block: boxes along the river, a little under the bridges.
	var block := _body("River")
	block.add_to_group(&"no_drive", true)
	for k in line.size() - 1:
		var a := line[k]
		var b := line[k + 1]
		var mid := (a + b) * 0.5
		var yaw := atan2(b.x - a.x, b.y - a.y)
		_box_shape(block, Vector3(mid.x, BLOCK_TOP * 0.5, mid.y), Vector3(RIVER_HALF * 2.0 - 0.2, BLOCK_TOP, a.distance_to(b) + 0.3), yaw)

func _street(line: PackedVector2Array) -> void:
	_band(line, -STREET_HALF - 0.4, -STREET_HALF, 0.05, func(_k: int) -> Color: return C_CURB)
	_band(line, STREET_HALF, STREET_HALF + 0.4, 0.05, func(_k: int) -> Color: return C_CURB)
	_band(line, -STREET_HALF, STREET_HALF, 0.04, func(_k: int) -> Color: return C_STREET)
	_band(line, -0.12, 0.12, 0.045, func(k: int) -> Color: return C_LINE if k % 4 < 2 else Color.TRANSPARENT)

## Where a street line crosses the river: a bridge (centre, direction along the street).
func _find_bridges(street: PackedVector2Array, river: PackedVector2Array) -> void:
	for k in street.size() - 1:
		for j in river.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(street[k], street[k + 1], river[j], river[j + 1])
			if hit == null:
				continue
			var at: Vector2 = hit
			for b in _bridges:
				if (b["at"] as Vector2).distance_to(at) < 10.0:
					return
			var wooden := _bridges.is_empty() and at.x < 0.0
			_bridges.append({"at": at, "dir": _dir(street, k), "wooden": wooden})
			return

func _roundabout() -> void:
	var c := ROUNDABOUT
	var n := 48
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p := func(a: float, r: float, y: float) -> Vector3: return Vector3(c.x + cos(a) * r, y, c.y + sin(a) * r)
		_flat_quad([p.call(a0, ISLAND, 0.04), p.call(a0, RING_OUT, 0.04), p.call(a1, RING_OUT, 0.04), p.call(a1, ISLAND, 0.04)], C_STREET)
		_flat_quad([p.call(a0, RING_OUT, 0.05), p.call(a0, RING_OUT + 0.4, 0.05), p.call(a1, RING_OUT + 0.4, 0.05), p.call(a1, RING_OUT, 0.05)], C_CURB)
		if k % 2 == 0:
			_flat_quad([p.call(a0, 8.4, 0.045), p.call(a0, 8.6, 0.045), p.call(a1, 8.6, 0.045), p.call(a1, 8.4, 0.045)], C_LINE)
	# The island: a round flower bed with the fountain (TownLife adds the water).
	var mid := Vector3(c.x, 0.0, c.y)
	_parts.cylinder(mid + Vector3(0, 0.3, 0), ISLAND, ISLAND + 0.2, 0.6, C_WHITE, Basis.IDENTITY, 32)
	_parts.cylinder(mid + Vector3(0, 0.62, 0), ISLAND - 0.4, ISLAND - 0.4, 0.06, C_GREEN, Basis.IDENTITY, 32)
	_parts.cylinder(mid + Vector3(0, 1.0, 0), 2.6, 2.8, 0.8, C_STONE, Basis.IDENTITY, 24)
	_parts.cylinder(mid + Vector3(0, 1.42, 0), 2.3, 2.3, 0.05, C_WATER, Basis.IDENTITY, 24)
	_parts.cylinder(mid + Vector3(0, 2.4, 0), 0.35, 0.45, 2.0, C_STONE)
	_parts.cylinder(mid + Vector3(0, 3.4, 0), 1.2, 0.3, 0.3, C_STONE, Basis.IDENTITY, 16)
	for k in 10:
		var a := TAU * k / 10.0
		_parts.ball(mid + Vector3(cos(a) * 3.8, 0.85, sin(a) * 3.8), Vector3.ONE * 0.45, BRICK_COLORS[k % BRICK_COLORS.size()])
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = ISLAND
	cyl.height = 3.0
	shape.shape = cyl
	shape.position = mid + Vector3(0, 1.5, 0)
	_solids.add_child(shape)
	shape.owner = _root

# --- Bridges -------------------------------------------------------------------------------

func _bridge(b: Dictionary) -> void:
	var at: Vector2 = b["at"]
	var dir: Vector2 = b["dir"]
	var wooden: bool = b["wooden"]
	var side := dir.orthogonal()
	var n := 36
	var half := BRIDGE_LENGTH * 0.5
	var h := func(u: float) -> float: return BRIDGE_ARCH * (0.5 + 0.5 * cos(PI * clampf(u / half, -1.0, 1.0)))
	var p := func(u: float, d: float, y: float) -> Vector3:
		var q := at + dir * u + side * d
		return Vector3(q.x, y, q.y)
	var deck := PackedVector3Array()
	var top := C_WOOD if wooden else C_STONE
	var edge := C_WOOD_DARK if wooden else C_STONE_DARK
	var rails := PackedVector3Array()
	for k in n:
		var u0 := -half + BRIDGE_LENGTH * k / n
		var u1 := -half + BRIDGE_LENGTH * (k + 1) / n
		var h0: float = h.call(u0)
		var h1: float = h.call(u1)
		var a: Vector3 = p.call(u0, -BRIDGE_HALF, h0)
		var bb: Vector3 = p.call(u0, BRIDGE_HALF, h0)
		var c: Vector3 = p.call(u1, BRIDGE_HALF, h1)
		var d: Vector3 = p.call(u1, -BRIDGE_HALF, h1)
		deck.append_array([a, c, bb, a, d, c])
		# Planks across (wooden) or cobbles (stone): stripes of two shades.
		_flat_quad([a + Vector3.UP * 0.03, bb + Vector3.UP * 0.03, c + Vector3.UP * 0.03, d + Vector3.UP * 0.03], top if k % 2 == 0 else top.darkened(0.12))
		# Sides down to the water and the railings, on the middle part (over the water and banks).
		for s: float in [-1.0, 1.0]:
			var e0: Vector3 = p.call(u0, s * BRIDGE_HALF, h0)
			var e1: Vector3 = p.call(u1, s * BRIDGE_HALF, h1)
			var low0: Vector3 = p.call(u0, s * BRIDGE_HALF, minf(h0 - 0.5, 0.0))
			var low1: Vector3 = p.call(u1, s * BRIDGE_HALF, minf(h1 - 0.5, 0.0))
			_flat_quad([e0, low0, low1, e1], edge, _v3(side * s, 0.0))
			if absf(u0) < half - 4.0:
				var r0: Vector3 = p.call(u0, s * (BRIDGE_HALF - 0.15), h0)
				var r1: Vector3 = p.call(u1, s * (BRIDGE_HALF - 0.15), h1)
				rails.append_array([r0, r0 + Vector3.UP * 1.3, r1 + Vector3.UP * 1.3, r0, r1 + Vector3.UP * 1.3, r1])
				if k % 3 == 0:
					_box(r0 + Vector3.UP * 0.6, Vector3(0.3, 1.2, 0.3), edge)
				_box((r0 + r1) * 0.5 + Vector3.UP * 1.15, Vector3(0.22, 0.22, BRIDGE_LENGTH / n + 0.05), top.lightened(0.1), atan2(dir.x, dir.y))
		# Underside, seen from the river banks.
		_flat_quad([a + Vector3.DOWN * 0.5, bb + Vector3.DOWN * 0.5, c + Vector3.DOWN * 0.5, d + Vector3.DOWN * 0.5], edge.darkened(0.2), Vector3.DOWN)
	_faces_shape(_drive, deck)
	_faces_shape(_solids, rails)
	if not wooden:
		# Two stone pillars in the water.
		for u: float in [-3.5, 3.5]:
			var c: Vector3 = p.call(u, 0.0, 0.0)
			_parts.cylinder(c + Vector3(0, 0.6, 0), 1.0, 1.2, 1.2, C_STONE_DARK, Basis.IDENTITY, 16)

# --- Drive-in buildings --------------------------------------------------------------------

## A hall with walls on two sides (and a back wall if `closed`), open where the karts go in:
## its local +z/-z ends (only +z when `closed`). Size: width (x), height, length (z).
func _hall(center: Vector2, yaw: float, size: Vector3, wall: Color, roof: Color, closed: bool, door: Color) -> Basis:
	var basis := Basis(Vector3.UP, yaw)
	var c := Vector3(center.x, 0.0, center.y)
	var t := 0.8
	for s: float in [-1.0, 1.0]:
		_solid(c + basis * Vector3(s * (size.x * 0.5 + t * 0.5), size.y * 0.5, 0.0), Vector3(t, size.y, size.z), wall, yaw)
	if closed:
		_solid(c + basis * Vector3(0.0, size.y * 0.5, -size.z * 0.5 - t * 0.5), Vector3(size.x + 2.0 * t, size.y, t), wall, yaw)
	# Roof (no collision: far above the karts and the cameras) and a coloured frame round each door.
	_box(c + Vector3(0, size.y + 0.4, 0), Vector3(size.x + 2.6, 0.8, size.z + 1.6), roof, yaw)
	for end: float in ([1.0] if closed else [1.0, -1.0]):
		var z := end * (size.z * 0.5 + 0.1)
		_box(c + basis * Vector3(0, size.y - 0.5, z), Vector3(size.x + 2.0 * t, 1.0, 0.4), door, yaw)
		for s: float in [-1.0, 1.0]:
			_box(c + basis * Vector3(s * (size.x * 0.5 + t * 0.5), size.y * 0.5, z), Vector3(t + 0.2, size.y, 0.4), door, yaw)
	# A floor in a lighter colour, so it reads as inside.
	var corners: Array[Vector3] = []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(c + basis * Vector3(q.x * size.x * 0.5, 0.06, q.y * size.z * 0.5))
	_flat_quad(corners, C_CONCRETE)
	return basis

## The fire station: red hall over the south street, in at one end and out at the other,
## a fire engine parked on one side.
func _fire_station() -> void:
	var center: Vector2 = FIRE_STATION[0]
	var yaw: float = FIRE_STATION[1]
	var basis := _hall(center, yaw, Vector3(16, 9, 20), C_RED, C_WHITE, false, C_YELLOW)
	var c := Vector3(center.x, 0, center.y)
	# The fire engine along the left wall (solid), ladder on top.
	var truck := c + basis * Vector3(-5.2, 0, 0)
	_solid(truck + Vector3(0, 1.6, 0), Vector3(3.6, 3.2, 9.0), C_RED, yaw)
	_box(truck + basis * Vector3(0, 2.4, 3.2), Vector3(3.4, 1.4, 2.4), C_GLASS, yaw)
	_box(truck + Vector3(0, 3.5, 0), Vector3(1.0, 0.4, 8.0), C_STONE, yaw)
	for z: float in [-3.0, 3.0]:
		for s: float in [-1.0, 1.0]:
			_parts.cylinder(truck + basis * Vector3(s * 1.9, 0.8, z), 0.8, 0.8, 0.5, C_BLACK, basis * Basis(Vector3.FORWARD, PI * 0.5), 16)
	_parts.ball(truck + basis * Vector3(0, 3.4, 3.4), Vector3(0.4, 0.3, 0.4), C_BLUE)
	# The big number on the front.
	_box(c + basis * Vector3(0, 7.6, 10.35), Vector3(5.0, 1.6, 0.2), C_WHITE, yaw)

## The Duplo shop: drive in through the big door, shelves with giant Duplo bricks inside.
func _shop() -> void:
	var center: Vector2 = SHOP[0]
	var yaw: float = SHOP[1]
	var basis := _hall(center, yaw, Vector3(20, 9, 18), C_YELLOW, C_RED, true, C_BLUE)
	var c := Vector3(center.x, 0, center.y)
	# Shelves along the back wall (solid) with bricks; a counter by the right wall.
	_solid(c + basis * Vector3(0, 2.0, -7.6), Vector3(16, 4.0, 1.6), C_WOOD, yaw)
	for k in 8:
		var x := -7.0 + k * 2.0
		var brick := c + basis * Vector3(x, 4.5, -7.6)
		_box(brick, Vector3(1.6, 1.0, 1.2), BRICK_COLORS[k % BRICK_COLORS.size()], yaw)
		for s: float in [-0.4, 0.4]:
			_parts.cylinder(brick + basis * Vector3(s, 0.6, 0), 0.25, 0.25, 0.25, BRICK_COLORS[k % BRICK_COLORS.size()])
	_solid(c + basis * Vector3(7.8, 1.3, 2.0), Vector3(2.4, 2.6, 6.0), C_GREEN, yaw)
	# A shop sign over the door: big Duplo bricks in a row.
	for k in 4:
		var sign_at := c + basis * Vector3(-4.5 + k * 3.0, 10.4, 9.2)
		_box(sign_at, Vector3(2.6, 1.6, 1.6), BRICK_COLORS[(k + 2) % BRICK_COLORS.size()], yaw)

## The car wash: a blue tunnel over the east street; TownLife spins the brushes and blows bubbles.
func _car_wash() -> void:
	var center: Vector2 = CAR_WASH[0]
	var yaw: float = CAR_WASH[1]
	_hall(center, yaw, Vector3(12, 7, 16), C_BLUE, C_WHITE, false, C_YELLOW)
	var c := Vector3(center.x, 0, center.y)
	var basis := Basis(Vector3.UP, yaw)
	# Bubbles painted along the walls.
	for k in 6:
		_parts.ball(c + basis * Vector3(6.9, 2.0 + (k % 3) * 1.5, -6.0 + k * 2.4), Vector3.ONE * 0.6, C_WHITE)
		_parts.ball(c + basis * Vector3(-6.9, 2.5 + (k % 2) * 1.5, -5.0 + k * 2.2), Vector3.ONE * 0.5, C_GLASS)

## The paint shop: a pink hall over the north street, a rainbow on the roof, paint pots and
## spray nozzles; TownLife paints a kart driving through in the next colour.
func _paint_shop() -> void:
	var center: Vector2 = PAINT_SHOP[0]
	var yaw: float = PAINT_SHOP[1]
	var basis := _hall(center, yaw, Vector3(12, 8, 16), Color("ff7fb0"), C_WHITE, false, Color("8e44d8"))
	var c := Vector3(center.x, 0, center.y)
	# A rainbow arch over the roof.
	for k in BRICK_COLORS.size():
		var r := 7.5 - k * 0.6
		var prev := Vector3.ZERO
		for j in 17:
			var a := PI * j / 16.0
			var p := c + basis * Vector3(cos(a) * r, 8.8 + sin(a) * r * 0.55, 0)
			if j > 0:
				_parts.cylinder((prev + p) * 0.5, 0.3, 0.3, prev.distance_to(p) + 0.05, BRICK_COLORS[k], _along(p - prev), 8)
			prev = p
	# Spray nozzles on both walls inside, and paint pots outside the doors (solid).
	for z: float in [-4.0, 0.0, 4.0]:
		for s: float in [-1.0, 1.0]:
			var nozzle := c + basis * Vector3(s * 5.4, 4.5, z)
			_parts.cylinder(nozzle, 0.3, 0.5, 1.0, C_STONE_DARK, _along(basis * Vector3(-s, -0.4, 0)), 10)
	for k in 4:
		var s := -1.0 if k < 2 else 1.0
		var pot := c + basis * Vector3(s * 9.0, 0, -6.0 + (k % 2) * 12.0)
		var color := BRICK_COLORS[(k * 2 + 1) % BRICK_COLORS.size()]
		_solid(pot + Vector3(0, 1.2, 0), Vector3(2.2, 2.4, 2.2), C_STONE, yaw)
		_parts.cylinder(pot + Vector3(0, 2.45, 0), 1.0, 1.0, 0.1, color, Basis.IDENTITY, 16)
		_parts.ball(pot + Vector3(0.6, 2.4, 0.3), Vector3(0.5, 0.25, 0.4), color)

static func _along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y).normalized())

## The car park: a concrete block with a roof to drive on, a long ramp up from the west, railings.
func _car_park() -> void:
	var center: Vector2 = CAR_PARK[0]
	var c := Vector3(center.x, 0, center.y)
	var s := CAR_PARK_SIZE
	var h := CAR_PARK_HEIGHT
	# The block (solid sides, its top is ground to drive on).
	_box(c + Vector3(0, h * 0.5, 0), Vector3(s, h, s), C_CONCRETE)
	var block := StaticBody3D.new()
	block.name = "CarParkBlock"
	block.add_to_group(&"drive", true)
	_root.add_child(block)
	block.owner = _root
	_box_shape(block, c + Vector3(0, h * 0.5, 0), Vector3(s, h, s))
	# Windows and stripes, so it reads as a car park.
	for side: float in [-1.0, 1.0]:
		for k in 4:
			_box(c + Vector3(-s * 0.35 + k * s * 0.233, h * 0.5, side * (s * 0.5 + 0.02)), Vector3(3.2, 1.4, 0.1), C_BLACK)
	_flat_quad([c + Vector3(-s * 0.5, h + 0.02, -s * 0.5), c + Vector3(s * 0.5, h + 0.02, -s * 0.5),
		c + Vector3(s * 0.5, h + 0.02, s * 0.5), c + Vector3(-s * 0.5, h + 0.02, s * 0.5)], C_STREET)
	for k in 5:
		var x := c.x - s * 0.3 + k * s * 0.15
		_flat_quad([Vector3(x - 0.08, h + 0.04, c.z - s * 0.45), Vector3(x + 0.08, h + 0.04, c.z - s * 0.45),
			Vector3(x + 0.08, h + 0.04, c.z - s * 0.2), Vector3(x - 0.08, h + 0.04, c.z - s * 0.2)], C_LINE)
	# The ramp from the west, up to the middle of the west edge.
	var ramp_w := 8.0
	var x0 := c.x - s * 0.5 - RAMP_LENGTH
	var x1 := c.x - s * 0.5
	var z0 := c.z - ramp_w * 0.5
	var z1 := c.z + ramp_w * 0.5
	var wedge := ConvexPolygonShape3D.new()
	wedge.points = PackedVector3Array([Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(x1, 0, z0), Vector3(x1, 0, z1),
		Vector3(x1, h, z0), Vector3(x1, h, z1)])
	var shape := CollisionShape3D.new()
	shape.shape = wedge
	block.add_child(shape)
	shape.owner = _root
	_flat_quad([Vector3(x0, 0.03, z0), Vector3(x1, h + 0.03, z0), Vector3(x1, h + 0.03, z1), Vector3(x0, 0.03, z1)], C_STREET,
		Vector3(-h, RAMP_LENGTH, 0).normalized())
	for side: float in [-1.0, 1.0]:
		var z := c.z + side * ramp_w * 0.5
		var wall: Array[Vector3] = [Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, h, z), Vector3(x1, h, z)]
		_flat_quad(wall, C_CONCRETE, Vector3(0, 0, side))
		# Ramp railings: a wall that rises with the ramp, from where it is high enough to matter.
		var rail := PackedVector3Array()
		var steps := 12
		for k in steps:
			var u0 := float(k) / steps
			var u1 := float(k + 1) / steps
			var a := Vector3(lerpf(x0, x1, u0), h * u0, z)
			var b := Vector3(lerpf(x0, x1, u1), h * u1, z)
			rail.append_array([a, a + Vector3.UP * 1.2, b + Vector3.UP * 1.2, a, b + Vector3.UP * 1.2, b])
			if u0 > 0.15:
				_box((a + b) * 0.5 + Vector3.UP * 1.0, Vector3(RAMP_LENGTH / steps + 0.05, 0.25, 0.25), C_YELLOW)
				_box(a + Vector3.UP * 0.5, Vector3(0.25, 1.0, 0.25), C_YELLOW)
		_faces_shape(_solids, rail)
	# Roof railings on all edges but where the ramp comes in.
	var e := s * 0.5
	var roof_y := h + 0.6
	for spec: Array in [[Vector3(0, roof_y, -e), Vector3(s, 1.2, 0.4)], [Vector3(0, roof_y, e), Vector3(s, 1.2, 0.4)],
			[Vector3(e, roof_y, 0), Vector3(0.4, 1.2, s)]]:
		_solid(c + spec[0], spec[1], C_YELLOW)
	var gap := ramp_w * 0.5
	for side: float in [-1.0, 1.0]:
		var length := e - gap
		_solid(c + Vector3(-e, roof_y, side * (gap + length * 0.5)), Vector3(0.4, 1.2, length), C_YELLOW)
	# Two parked toy cars on the roof (solid).
	for k in 2:
		var car := c + Vector3(4.0 + k * 5.0, h, -5.0)
		_solid(car + Vector3(0, 0.9, 0), Vector3(2.6, 1.6, 4.4), BRICK_COLORS[k + 1])
		_box(car + Vector3(0, 2.0, -0.3), Vector3(2.2, 0.9, 2.2), C_GLASS)

# --- Houses, pond, border, trees ------------------------------------------------------------

func _house(center: Vector2, size: Vector3, yaw: float, wall: Color, roof: Color) -> void:
	var c := Vector3(center.x, 0, center.y)
	var basis := Basis(Vector3.UP, yaw)
	_solid(c + Vector3(0, size.y * 0.5, 0), size, wall, yaw)
	# A pitched roof: a long box turned 45 degrees about the house's length, half inside the house.
	var w := size.x * 0.74
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_parts.add(box.get_mesh_arrays(), Transform3D(basis * Basis(Vector3.BACK, PI * 0.25) * Basis.from_scale(Vector3(w, w, size.z + 0.8)),
		c + Vector3(0, size.y, 0)), roof)
	for k in 3:
		for side: float in [-1.0, 1.0]:
			_box(c + basis * Vector3(-size.x * 0.3 + k * size.x * 0.3, size.y * 0.6, side * (size.z * 0.5 + 0.03)), Vector3(1.6, 1.8, 0.1), C_GLASS, yaw)
	_box(c + basis * Vector3(0, 1.4, size.z * 0.5 + 0.05), Vector3(2.0, 2.8, 0.1), C_WOOD_DARK, yaw)

func _pond() -> void:
	var c: Vector2 = POND[0]
	var r: float = POND[1]
	var n := 32
	var block := _body("Pond")
	block.add_to_group(&"no_drive", true)
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p := func(a: float, rr: float, y: float) -> Vector3: return Vector3(c.x + cos(a) * rr, y, c.y + sin(a) * rr * 0.75)
		_flat_quad([p.call(a0, 0.0, 0.03), p.call(a0, r, 0.03), p.call(a1, r, 0.03), p.call(a0, 0.0, 0.03)], C_WATER)
		_flat_quad([p.call(a0, r, 0.02), p.call(a0, r + 1.5, 0.02), p.call(a1, r + 1.5, 0.02), p.call(a1, r, 0.02)], C_BANK)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 0.85
	cyl.height = BLOCK_TOP
	shape.shape = cyl
	shape.position = Vector3(c.x, BLOCK_TOP * 0.5, c.y)
	block.add_child(shape)
	shape.owner = _root
	for k in 3:
		_parts.ball(Vector3(c.x - 3.0 + k * 3.0, 0.25, c.y + (k - 1) * 2.0), Vector3(1.2, 0.12, 1.2), C_GREEN)

## A hedge round the whole town (solid), so nobody drives off the edge of the world.
func _border() -> void:
	var lo := LO - Vector2(3, 3)
	var hi := HI + Vector2(3, 3)
	for spec: Array in [[Vector2((lo.x + hi.x) * 0.5, lo.y), Vector2(hi.x - lo.x, 2.0)], [Vector2((lo.x + hi.x) * 0.5, hi.y), Vector2(hi.x - lo.x, 2.0)],
			[Vector2(lo.x, (lo.y + hi.y) * 0.5), Vector2(2.0, hi.y - lo.y)], [Vector2(hi.x, (lo.y + hi.y) * 0.5), Vector2(2.0, hi.y - lo.y)]]:
		var at: Vector2 = spec[0]
		var size: Vector2 = spec[1]
		_box_shape(_solids, Vector3(at.x, 2.0, at.y), Vector3(size.x, 4.0, size.y))
		var count := int(maxf(size.x, size.y) / 4.0)
		for k in count + 1:
			var u := float(k) / count
			var p := Vector3(at.x - size.x * 0.5 + size.x * u, 2.0, at.y - size.y * 0.5 + size.y * u)
			if size.x > size.y:
				p.z = at.y
			else:
				p.x = at.x
			_parts.ball(p, Vector3(2.6, 2.4, 2.6), C_HEDGE if k % 2 == 0 else C_GREEN)

# --- The castle hill ------------------------------------------------------------------------

## The hill (a height field to drive on), the winding road painted on it, and the castle on top.
func _hill() -> void:
	var c: Vector2 = HILL[0]
	var radius: float = HILL[1]
	# Collision: a height field with 1 m cells, in the "drive" group.
	var n := int(radius) * 2 + 1
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for z in n:
		for x in n:
			heights[z * n + x] = _hill_h(c + Vector2(x - (n - 1) * 0.5, z - (n - 1) * 0.5))
	var field := HeightMapShape3D.new()
	field.map_width = n
	field.map_depth = n
	field.map_data = heights
	var body := _body("Hill")
	body.add_to_group(&"drive", true)
	var shape := CollisionShape3D.new()
	shape.shape = field
	shape.position = Vector3(c.x, 0, c.y)
	body.add_child(shape)
	shape.owner = _root
	# The look: a grid of 2 m quads, greener toward the top.
	var step := 2.0
	var cells := int(radius * 2.0 / step)
	var corner := c - Vector2(radius, radius)
	var at := func(ix: int, iz: int) -> Vector3:
		var q := corner + Vector2(ix, iz) * step
		return Vector3(q.x, _hill_h(q) + 0.015, q.y)
	var normal_at := func(q: Vector3) -> Vector3:
		var e := 0.5
		var hx := _hill_h(Vector2(q.x + e, q.z)) - _hill_h(Vector2(q.x - e, q.z))
		var hz := _hill_h(Vector2(q.x, q.z + e)) - _hill_h(Vector2(q.x, q.z - e))
		return Vector3(-hx, 2.0 * e, -hz).normalized()
	for iz in cells:
		for ix in cells:
			var v: Array[Vector3] = [at.call(ix, iz), at.call(ix + 1, iz), at.call(ix + 1, iz + 1), at.call(ix, iz + 1)]
			if v[0].y < 0.02 and v[1].y < 0.02 and v[2].y < 0.02 and v[3].y < 0.02:
				continue
			var k := clampf(((v[0].y + v[2].y) * 0.5) / float(HILL[2]), 0.0, 1.0)
			var color := C_GRASS.lerp(Color("7fd65a"), k * 0.6)
			for idx: int in [0, 2, 1, 0, 3, 2]:
				_ground_st.set_color(color)
				_ground_st.set_normal(normal_at.call(v[idx]))
				_ground_st.add_vertex(v[idx])
	# The winding road, laid on the hill.
	var road := _smooth(HILL_ROAD, 1.0)
	for spec: Array in [[-STREET_HALF - 0.4, -STREET_HALF, C_CURB, 0.05], [STREET_HALF, STREET_HALF + 0.4, C_CURB, 0.05],
			[-STREET_HALF, STREET_HALF, C_STREET, 0.04], [-0.12, 0.12, C_LINE, 0.045]]:
		for k in road.size() - 1:
			if spec[2] == C_LINE and k % 4 >= 2:
				continue
			var ra := _dir(road, k).orthogonal()
			var rb := _dir(road, k + 1).orthogonal()
			var quad: Array[Vector3] = []
			for q: Vector2 in [road[k] + ra * float(spec[0]), road[k] + ra * float(spec[1]), road[k + 1] + rb * float(spec[1]), road[k + 1] + rb * float(spec[0])]:
				quad.append(Vector3(q.x, _hill_h(q) + float(spec[3]), q.y))
			_flat_quad(quad, spec[2])
	_castle(Vector3(c.x, float(HILL[2]), c.y))
	# A few trees on the slopes, standing on the hill.
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var q := c + Vector2(cos(a), sin(a)) * radius * 0.72
		var on_road := false
		for j in range(0, road.size(), 2):
			if road[j].distance_to(q) < STREET_HALF + 3.0:
				on_road = true
		if on_road:
			continue
		var foot := Vector3(q.x, _hill_h(q), q.y)
		_parts.cylinder(foot + Vector3(0, 2.0, 0), 0.4, 0.5, 4.0, C_WOOD_DARK)
		_parts.ball(foot + Vector3(0, 5.0, 0), Vector3(2.6, 2.4, 2.6), C_HEDGE if k % 2 else C_GREEN)
		var trunk := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.6
		cyl.height = 4.0
		trunk.shape = cyl
		trunk.position = foot + Vector3(0, 2.0, 0)
		_solids.add_child(trunk)
		trunk.owner = _root

## A toy castle on the hill top: a ring of walls with a gate toward the road, four towers with
## red roofs and flags. The courtyard is drivable.
func _castle(c: Vector3) -> void:
	var r := 8.0
	var gate_dir := (Vector2(HILL_ROAD[HILL_ROAD.size() - 2]) - Vector2(c.x, c.z)).angle()
	var parts := 24
	for k in parts:
		var a := TAU * (k + 0.5) / parts
		if absf(angle_difference(a, gate_dir)) < 0.36:
			continue  # the gate
		var p := c + Vector3(cos(a) * r, 2.0, sin(a) * r)
		_solid(p, Vector3(0.9, 4.0, TAU * r / parts + 0.15), C_STONE, -a)
		if k % 2 == 0:
			_box(p + Vector3(0, 2.35, 0), Vector3(1.0, 0.7, 0.9), C_STONE_DARK, -a)
	for k in 4:
		var a := gate_dir + PI * 0.25 + PI * 0.5 * k
		var t := c + Vector3(cos(a) * r, 0, sin(a) * r)
		_parts.cylinder(t + Vector3(0, 3.5, 0), 1.6, 1.8, 7.0, C_STONE, Basis.IDENTITY, 16)
		_parts.cylinder(t + Vector3(0, 8.4, 0), 0.0, 2.2, 2.8, C_RED, Basis.IDENTITY, 16)
		_parts.cylinder(t + Vector3(0, 10.6, 0), 0.08, 0.08, 1.8, C_WOOD_DARK)
		_box(t + Vector3(0.6, 11.1, 0), Vector3(1.1, 0.7, 0.06), BRICK_COLORS[k], 0.0)
		var tower := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 1.8
		cyl.height = 7.0
		tower.shape = cyl
		tower.position = t + Vector3(0, 3.5, 0)
		_solids.add_child(tower)
		tower.owner = _root
	# The gate: an arch over the way in.
	var g := c + Vector3(cos(gate_dir) * r, 0, sin(gate_dir) * r)
	var across := Vector3(-sin(gate_dir), 0, cos(gate_dir))
	_box(g + Vector3(0, 5.0, 0), Vector3(1.2, 1.2, 7.4), C_STONE_DARK, -gate_dir)
	_parts.ball(g + Vector3(0, 6.0, 0), Vector3(1.0, 1.0, 1.0), C_YELLOW)
	for s: float in [-1.0, 1.0]:
		_box(g + across * s * 3.3 + Vector3(0, 2.5, 0), Vector3(1.4, 5.0, 1.4), C_STONE_DARK, -gate_dir)

## Is (x, z) clear of streets, the river, buildings and the pond? For trees.
func _open(p: Vector2, r: float) -> bool:
	if _hill_h(p) > 0.05:
		return false
	for street: Array in STREETS:
		for k in street.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, street[k], street[k + 1]).distance_to(p) < STREET_HALF + r + 2.0:
				return false
	for line in _river_lines:
		for k in range(0, line.size() - 1, 2):
			if line[k].distance_to(p) < RIVER_HALF + r + 2.5:
				return false
	if p.distance_to(ROUNDABOUT) < RING_OUT + r + 2.0 or p.distance_to(POND[0]) < float(POND[1]) + r + 2.0:
		return false
	for spot: Vector2 in [FIRE_STATION[0], SHOP[0], CAR_WASH[0], PAINT_SHOP[0], CAR_PARK[0] - Vector2(RAMP_LENGTH * 0.5, 0)]:
		if spot.distance_to(p) < 22.0 + r:
			return false
	if p.distance_to(CAR_PARK[0]) < 20.0 + r:
		return false
	for house: Array in HOUSES:
		if (house[0] as Vector2).distance_to(p) < 11.0 + r:
			return false
	for f: Array in FINDS:
		if (f[1] as Vector2).distance_to(p) < 6.0 + r:
			return false
	for f: Array in FRIENDS:
		if (f[3] as Vector2).distance_to(p) < 9.0 + r:
			return false
	for s: Vector2 in STARTS + PARKING:
		if s.distance_to(p) < 8.0 + r:
			return false
	return true

func _trees() -> void:
	var placed := 0
	for attempt in 900:
		var p := Vector2(_rand(LO.x + 4, HI.x - 4), _rand(LO.y + 4, HI.y - 4))
		var r := _rand(1.4, 2.2)
		if not _open(p, r + 1.0):
			continue
		var c := Vector3(p.x, 0, p.y)
		var h := _rand(5.0, 8.0)
		_parts.cylinder(c + Vector3(0, h * 0.3, 0), 0.4, 0.5, h * 0.6, C_WOOD_DARK)
		_parts.ball(c + Vector3(0, h * 0.75, 0), Vector3(r * 1.5, r * 1.4, r * 1.5), C_HEDGE if placed % 3 else C_GREEN)
		_parts.ball(c + Vector3(r * 0.5, h * 0.9, 0.2), Vector3(r, r, r), C_GREEN)
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.6
		cyl.height = 4.0
		shape.shape = cyl
		shape.position = c + Vector3(0, 2.0, 0)
		_solids.add_child(shape)
		shape.owner = _root
		placed += 1
		if placed >= 70:
			break
	print("trees: %d" % placed)

# --- Markers, meshes, pads ------------------------------------------------------------------

func _node(node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	_root.add_child(node)
	node.owner = _root
	return node

func _marker(parent: Node3D, marker_name: String, at: Vector3, yaw: float) -> Marker3D:
	var m := Marker3D.new()
	m.name = marker_name
	m.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	parent.add_child(m)
	m.owner = _root
	return m

## Height of the castle hill at (x, z) (0 off the hill).
static func _hill_h(p: Vector2) -> float:
	var c: Vector2 = HILL[0]
	var r := p.distance_to(c)
	var radius: float = HILL[1]
	var top: float = HILL[3]
	if r >= radius:
		return 0.0
	if r <= top:
		return HILL[2]
	return float(HILL[2]) * 0.5 * (1.0 + cos(PI * (r - top) / (radius - top)))

## Ground height under a find: on a bridge deck (-1), on the hill (-2), on the roof, or the lawn.
func _find_height(at: Vector2, above: float) -> float:
	if above >= 0.0:
		return above
	if above < -1.5:
		return _hill_h(at)
	for b in _bridges:
		var rel: Vector2 = at - (b["at"] as Vector2)
		var u := rel.dot(b["dir"])
		if absf(u) < BRIDGE_LENGTH * 0.5 and absf(rel.dot((b["dir"] as Vector2).orthogonal())) < BRIDGE_HALF:
			return BRIDGE_ARCH * (0.5 + 0.5 * cos(PI * u / (BRIDGE_LENGTH * 0.5)))
	push_error("Spielzeugstadt: a find at %s should be on a bridge, but no bridge is there." % at)
	return 0.0

func _markers() -> void:
	var spots := _node("Spots")
	for i in STARTS.size():
		_marker(spots, "Start%d" % i, _v3(STARTS[i], 0.0), PI)
	for i in PARKING.size():
		_marker(spots, "Park%d" % i, _v3(PARKING[i], 0.0), PI)
	var finds := _node("Finds")
	for spec: Array in FINDS:
		var at: Vector2 = spec[1]
		_marker(finds, spec[0], _v3(at, _find_height(at, spec[2])), 0.0).set_meta("for", spec[3])
	var friends := _node("Friends")
	for spec: Array in FRIENDS:
		var m := _marker(friends, spec[0], _v3(spec[3], 0.0), spec[4])
		m.set_meta("model", spec[1])
		m.set_meta("height", spec[2])

func _save_meshes() -> void:
	_ground_st.index()
	var ground_mat := StandardMaterial3D.new()
	ground_mat.vertex_color_use_as_albedo = true
	ground_mat.vertex_color_is_srgb = true
	ground_mat.roughness = 0.85
	_ground_st.set_material(ground_mat)
	var ground := _ground_st.commit()
	ResourceSaver.save(ground, "res://scenes/worlds/spielzeugstadt_ground.res")
	var town := _parts.build().mesh
	ResourceSaver.save(town, "res://scenes/worlds/spielzeugstadt_town.res")
	for spec: Array in [["GroundMesh", "res://scenes/worlds/spielzeugstadt_ground.res"], ["TownMesh", "res://scenes/worlds/spielzeugstadt_town.res"]]:
		var node := MeshInstance3D.new()
		node.name = spec[0]
		node.mesh = load(spec[1])
		_root.add_child(node)
		node.owner = _root

## Turbo arrows on the long streets.
func _add_pads() -> void:
	var pads := _node("BoostPads")
	var number := 1
	for spec: Array in [[1, 0.25], [4, 0.55], [0, 0.3], [5, 0.5]]:
		var line := _smooth(STREETS[spec[0]], 1.0)
		var k := int(line.size() * float(spec[1]))
		var d := _dir(line, k)
		var pad := BoostPad.new()
		pad.name = "Pad%d" % number
		number += 1
		pad.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), _v3(line[k], 0.05))
		pads.add_child(pad)
		pad.owner = _root
