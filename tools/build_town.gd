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
## (through, with brushes and bubbles) and the car park (up a spiral tower onto the roof).
## Bodies in the group "drive" are ground for the floor map (OpenMap); the river is "no_drive".
## Markers the mode reads: Spots/Start0..1, Spots/Park0..3, Finds/<id> (meta "for"),
## Friends/<id> (meta "model", "height"). To move something: change the lists below, run this,
## run the checks. The spiral's deck is in the group "deck": the floor map (OpenMap) looks under
## it for the floors below.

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
	# The tunnel road: from the north street through the castle hill (TUNNEL_Z) to the east street.
	[Vector2(-54, -104), Vector2(-14, -99), Vector2(24, -95), Vector2(50, -86), Vector2(73, -86), Vector2(103, -86),
		Vector2(126, -86), Vector2(130, -76), Vector2(130, -50), Vector2(130, -14)],
	# The way into the car park's spiral tower (SPIRAL), from the west street south to its foot.
	[Vector2(-90.75, 4), Vector2(-90.75, 20), Vector2(-90.75, 37)],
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
const CAR_WASH := [Vector2(104, -2.3), 1.985]   ## straddles the east street
const CAR_PARK := [Vector2(-74, 34), 0.0]        ## up the spiral tower west of it onto the roof
const PAINT_SHOP := [Vector2(6, -42.5), 1.666]   ## straddles the north street: drive through, new colour
const CAR_PARK_SIZE := 22.0
const CAR_PARK_HEIGHT := 10.0
## The car park's spiral tower: middle (x, z), core radius, outer radius, turns. In from the
## north on its east side, 1 3/4 turns up round the core, out on its north side straight east
## over a bridge onto the roof. Under the first turn it is solid (nobody drives under a low
## ramp), except the gap where the way in passes under the end of the first turn.
const SPIRAL := Vector2(-100, 38)
const SPIRAL_IN := 5.5
const SPIRAL_OUT := 13.0
const SPIRAL_TURNS := 1.75
const SPIRAL_GAP := 1.15        ## radians at the end of the first turn left open for the way in
const SPIRAL_DECK := 0.4        ## deck thickness
## Houses that stand in the way (with collision): [centre, size (x, height, z), yaw, colour, roof colour].
const HOUSES := [
	[Vector2(-92, -26), Vector3(14, 9, 11), 0.3, Color("e8a55a"), Color("c0392b")],   # bakery
	[Vector2(74, -18), Vector3(13, 10, 12), -0.2, Color("2f7fe8"), Color("1f3f8a")],  # police
	[Vector2(-14, -84), Vector3(26, 9, 10), 0.0, Color("9b4de0"), Color("ffc81e")],   # station
	[Vector2(-104, 64), Vector3(11, 8, 11), 0.4, Color("ffc81e"), Color("e3241b")],
	[Vector2(48, 82), Vector3(12, 9, 10), -0.3, Color("3fb44a"), Color("e3241b")],
	[Vector2(-40, 95), Vector3(10, 7, 12), 0.2, Color("f4f6fb"), Color("2f7fe8")],
	[Vector2(96, 32), Vector3(10, 8, 10), 0.5, Color("ff7a12"), Color("1f3f8a")],
	[Vector2(30, -74), Vector3(12, 8, 10), -0.1, Color("e3241b"), Color("f4f6fb")],
	[Vector2(-100, -88), Vector3(12, 9, 12), 0.6, Color("3fb44a"), Color("ffc81e")],
]
const POND := [Vector2(98, 98), 10.0]
## No trees here: the buildings that come as models (TownLandmarks) and the lawn in front of them,
## where the Kiez-Einsatz's jobs play. [middle, radius]
const CLEAR := [[Vector2(-86, -7), 14.0], [Vector2(30, -24), 15.0], [Vector2(35, -4), 15.0], [Vector2(-79, -73), 16.0], [Vector2(-60, -71), 15.0],
	[Vector2(-70, -88), 7.0], [Vector2(74, 76), 9.0], [Vector2(69, 90), 14.0], [Vector2(-12, 50), 8.0], [Vector2(-7, 65), 11.0],
	# The Kiez-Einsatz: the cat's tree, the ducks' crossing and pond, the T-Rex with toothache.
	[Vector2(73, 25), 12.0], [Vector2(72, 35), 10.0], [Vector2(-7, 82), 11.0], [Vector2(-28, 85), 7.0], [Vector2(-20, -63), 13.0], [Vector2(-7, -58), 11.0],
	# The yard's evening: the rockfall at the foot of the hill, the bus in the mud, the hungry bin lorry.
	[Vector2(47, -64), 15.0], [Vector2(52, -53), 11.0], [Vector2(38, 62), 14.0], [Vector2(32, 66), 9.0], [Vector2(-84, 52), 12.0], [Vector2(-86, 60), 9.0],
	# The helpers' third evening: the rocket, the brachiosaurus with a cold, the lost teddy.
	[Vector2(-56, -2), 16.5], [Vector2(-53, 12), 9.0], [Vector2(106, -27), 16.0], [Vector2(-11, 13), 13.0],
	# Their fourth evening: the traffic light, the foam before the car wash, the pteranodon's rock.
	[Vector2(12, 36), 11.0], [Vector2(11, 21), 12.0], [Vector2(90, 3), 13.0], [Vector2(78, 9), 11.0], [Vector2(107, -73), 9.0],
	# The building site on the bank, seen from over the river.
	[Vector2(-3, -24.5), 15.0], [Vector2(-1, -10), 13.0],
	# The dinosaurs' evening: the egg's street and its nest, the triceratops on the rails, the brachiosaurus as a slide.
	[Vector2(-6, 97), 9.0], [Vector2(-33, 49), 9.0], [Vector2(13, 98), 9.0], [Vector2(33, 98), 9.0], [Vector2(23, 84), 9.0], [Vector2(23, 111), 7.0],
	[Vector2(-71, -10), 17.0], [Vector2(-50, -10), 12.0]]
## The castle hill: middle, radius, height, flat top radius (smooth, at most ~28 % steep).
const HILL := [Vector2(88, -78), 40.0, 5.5, 9.5]
## The winding road up the hill (painted on it; the whole hill is drivable).
const HILL_ROAD := [Vector2(62, -42), Vector2(70, -50), Vector2(90, -47), Vector2(110, -55), Vector2(112, -62),
	Vector2(94, -61), Vector2(72, -61), Vector2(66, -67), Vector2(76, -71), Vector2(88, -74)]
## The tunnel straight through the hill, west to east: between these z (metres), roofed between
## these x (the portals); outside them a cutting down to the lawn. Road and rail run side by side.
const TUNNEL_Z := Vector2(-93.0, -81.0)
const PORTAL_X := Vector2(73.0, 103.0)
const TUNNEL_HEIGHT := 3.6
## Trees in front of the station's big plain roof, behind the T-Rex with toothache.
const SCREEN_TREES := [Vector2(-29, -75.5), Vector2(-22, -76.5), Vector2(-15, -75.5), Vector2(-8, -74)]
## The toy train's rail: a closed loop round the town and through the tunnel (z = -91 inside).
const RAIL := [Vector2(52, -91), Vector2(88, -91), Vector2(126, -91), Vector2(133, -82), Vector2(134, -58),
	Vector2(134, 0), Vector2(134, 60), Vector2(130, 96), Vector2(114, 104), Vector2(40, 104), Vector2(-40, 104),
	Vector2(-104, 104), Vector2(-121, 96), Vector2(-124, 60), Vector2(-124, 0), Vector2(-124, -60), Vector2(-122, -100),
	Vector2(-110, -110), Vector2(-60, -110), Vector2(0, -110), Vector2(24, -106), Vector2(42, -96)]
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
const C_PAVE := Color("d8cdb8")        ## paving stones, two shades
const C_PAVE_2 := Color("cdc3af")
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
	for street: Array in STREETS:
		_pavement(_smooth(street, 1.0))
	_roundabout()
	for b in _bridges:
		_bridge(b)
	_fire_station()
	_shop()
	_car_wash()
	_car_park()
	_paint_shop()
	_hill()
	_rail()
	for house: Array in HOUSES:
		_house(house[0], house[1], house[2], house[3], house[4])
	_pond()
	_border()
	_trees()
	TownQuarters.add_to(_root, self)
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
	_river_water(line)
	# The invisible no-drive block: boxes along the river, a little under the bridges.
	var block := _body("River")
	block.add_to_group(&"no_drive", true)
	for k in line.size() - 1:
		var a := line[k]
		var b := line[k + 1]
		var mid := (a + b) * 0.5
		var yaw := atan2(b.x - a.x, b.y - a.y)
		_box_shape(block, Vector3(mid.x, BLOCK_TOP * 0.5, mid.y), Vector3(RIVER_HALF * 2.0 - 0.2, BLOCK_TOP, a.distance_to(b) + 0.3), yaw)

## The river's water: toon water (the race tracks' pond shader) with foam along both banks and
## ripples drifting downstream. UV.x is 0 at the banks and 1 in the middle.
func _river_water(line: PackedVector2Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 4
	for k in line.size() - 1:
		var ra := _dir(line, k).orthogonal()
		var rb := _dir(line, k + 1).orthogonal()
		for side: float in [-1.0, 1.0]:
			for r in rings:
				var f0 := float(r) / rings
				var f1 := float(r + 1) / rings
				var pts := [line[k] + ra * side * RIVER_HALF * f0, line[k] + ra * side * RIVER_HALF * f1,
					line[k + 1] + rb * side * RIVER_HALF * f1, line[k + 1] + rb * side * RIVER_HALF * f0]
				var uvs := [Vector2(1.0 - f0, 0), Vector2(1.0 - f1, 0), Vector2(1.0 - f1, 0), Vector2(1.0 - f0, 0)]
				var order := [0, 2, 1, 0, 3, 2] if side < 0.0 else [0, 1, 2, 0, 2, 3]
				for idx: int in order:
					st.set_uv(uvs[idx])
					st.set_normal(Vector3.UP)
					st.add_vertex(_v3(pts[idx], 0.03))
	var mesh := st.commit()
	ResourceSaver.save(mesh, "res://scenes/worlds/spielzeugstadt_river.res")
	var water := MeshInstance3D.new()
	water.name = "RiverWater"
	water.mesh = load("res://scenes/worlds/spielzeugstadt_river.res")
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/toon_water.gdshader")
	var downstream := (line[line.size() - 1] - line[0]).normalized()
	material.set_shader_parameter("flow", downstream * 0.8)
	material.set_shader_parameter("foam_width", 0.12)
	water.material_override = material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(water)
	water.owner = _root

func _street(line: PackedVector2Array) -> void:
	_band(line, -STREET_HALF - 0.4, -STREET_HALF, 0.05, func(_k: int) -> Color: return C_CURB)
	_band(line, STREET_HALF, STREET_HALF + 0.4, 0.05, func(_k: int) -> Color: return C_CURB)
	_band(line, -STREET_HALF, STREET_HALF, 0.04, func(_k: int) -> Color: return C_STREET)
	_band(line, -0.12, 0.12, 0.045, func(k: int) -> Color: return C_LINE if k % 4 < 2 else Color.TRANSPARENT)

## Paving stones on both sides, but not on the bridges, the castle hill or the way into the tunnel.
func _pavement(line: PackedVector2Array) -> void:
	for side: float in [-1.0, 1.0]:
		_band(line, side * (STREET_HALF + 0.4), side * (STREET_HALF + 2.6), 0.028, func(k: int) -> Color:
			var p := line[k] + _dir(line, k).orthogonal() * side * 5.0
			for b in _bridges:
				if (b["at"] as Vector2).distance_to(line[k]) < BRIDGE_LENGTH * 0.5:
					return Color.TRANSPARENT
			if _hill_h(p) > 0.02 or (p.x > 46.0 and p.y < -78.0):
				return Color.TRANSPARENT
			return C_PAVE if k % 2 else C_PAVE_2)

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
				# The railing's wall reaches down to the ground: no kart on the bank can creep under the
				# deck's edge and wedge there (it did at the stone bridge's foot).
				var g0 := Vector3(r0.x, 0.0, r0.z)
				var g1 := Vector3(r1.x, 0.0, r1.z)
				rails.append_array([g0, r0 + Vector3.UP * 1.3, r1 + Vector3.UP * 1.3, g0, r1 + Vector3.UP * 1.3, g1])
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
	# Shelves along the back wall (solid, wall to wall: no slot to get stuck in) with bricks; a
	# counter against the right wall.
	_solid(c + basis * Vector3(0, 2.0, -7.6), Vector3(20, 4.0, 1.6), C_WOOD, yaw)
	for k in 8:
		var x := -7.0 + k * 2.0
		var brick := c + basis * Vector3(x, 4.5, -7.6)
		_box(brick, Vector3(1.6, 1.0, 1.2), BRICK_COLORS[k % BRICK_COLORS.size()], yaw)
		for s: float in [-0.4, 0.4]:
			_parts.cylinder(brick + basis * Vector3(s, 0.6, 0), 0.25, 0.25, 0.25, BRICK_COLORS[k % BRICK_COLORS.size()])
	_solid(c + basis * Vector3(8.8, 1.3, 2.0), Vector3(2.4, 2.6, 6.0), C_GREEN, yaw)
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

## The car park: a concrete block two storeys high with a roof to drive on, the spiral tower
## beside it (_spiral), a bridge from the tower's top onto the roof, railings.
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
	# Two floors of dark openings with a coloured band between, so it reads as a car park.
	for floor_y: float in [h * 0.28, h * 0.72]:
		for side: float in [-1.0, 1.0]:
			for k in 4:
				var along := -s * 0.35 + k * s * 0.233
				_box(c + Vector3(along, floor_y, side * (s * 0.5 + 0.02)), Vector3(4.0, 2.2, 0.1), C_BLACK)
				_box(c + Vector3(side * (s * 0.5 + 0.02), floor_y, along), Vector3(0.1, 2.2, 4.0), C_BLACK)
	for k in 2:
		_box(c + Vector3(0, h * 0.5 + 0.1 * k - 0.05, 0), Vector3(s + 0.16, 0.5, s + 0.16), C_BLUE if k == 0 else C_YELLOW)
	# A big blue "P" sign on the north face (toward the way in).
	var sign_at := c + Vector3(-s * 0.25, h * 0.5, -s * 0.5 - 0.2)
	_box(sign_at, Vector3(4.4, 4.4, 0.2), C_BLUE)
	# Seen from the north, +x is on the left: the stem is at +x.
	for part: Array in [[Vector3(0.8, 0, 0), Vector3(0.6, 3.2, 0.1)], [Vector3(-0.1, 1.3, 0), Vector3(1.8, 0.6, 0.1)],
			[Vector3(-0.1, 0.1, 0), Vector3(1.8, 0.6, 0.1)], [Vector3(-0.9, 0.7, 0), Vector3(0.6, 1.4, 0.1)]]:
		_box(sign_at + part[0] - Vector3(0, 0, 0.15), part[1], C_WHITE)
	_flat_quad([c + Vector3(-s * 0.5, h + 0.02, -s * 0.5), c + Vector3(s * 0.5, h + 0.02, -s * 0.5),
		c + Vector3(s * 0.5, h + 0.02, s * 0.5), c + Vector3(-s * 0.5, h + 0.02, s * 0.5)], C_STREET)
	for k in 5:
		var x := c.x - s * 0.3 + k * s * 0.15
		_flat_quad([Vector3(x - 0.08, h + 0.04, c.z + s * 0.2), Vector3(x + 0.08, h + 0.04, c.z + s * 0.2),
			Vector3(x + 0.08, h + 0.04, c.z + s * 0.45), Vector3(x - 0.08, h + 0.04, c.z + s * 0.45)], C_LINE)
	# Roof railings on all edges but where the bridge from the spiral comes in.
	var bridge_z := SPIRAL.y - (SPIRAL_IN + SPIRAL_OUT) * 0.5
	var lane := (SPIRAL_OUT - SPIRAL_IN) * 0.5
	var e := s * 0.5
	var roof_y := h + 0.6
	for spec: Array in [[Vector3(0, roof_y, -e), Vector3(s, 1.2, 0.4)], [Vector3(0, roof_y, e), Vector3(s, 1.2, 0.4)],
			[Vector3(e, roof_y, 0), Vector3(0.4, 1.2, s)]]:
		_solid(c + spec[0], spec[1], C_YELLOW)
	var gap0 := bridge_z - lane - c.z      # the opening on the west edge, relative to the middle
	var gap1 := bridge_z + lane - c.z
	_solid(c + Vector3(-e, roof_y, (-e + gap0) * 0.5), Vector3(0.4, 1.2, gap0 + e), C_YELLOW)
	_solid(c + Vector3(-e, roof_y, (gap1 + e) * 0.5), Vector3(0.4, 1.2, e - gap1), C_YELLOW)
	# A railing across each corner: no square pocket to get wedged in.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := c + Vector3(corner.x * (e - 1.4), roof_y, corner.y * (e - 1.4))
		_solid(at, Vector3(4.2, 1.2, 0.4), C_YELLOW, atan2(corner.x, corner.y))
	# Two parked toy cars on the roof (solid), out of the way to the sock.
	for k in 2:
		var car := c + Vector3(1.0 + k * 5.0, h, 6.5)
		_solid(car + Vector3(0, 0.9, 0), Vector3(2.6, 1.6, 4.4), BRICK_COLORS[k + 1])
		_box(car + Vector3(0, 2.0, -0.3), Vector3(2.2, 0.9, 2.2), C_GLASS)
	_spiral(c.x - e)

## The spiral tower: a deck winding round a striped core, railings outside, the bridge from its
## top east to the car park's roof edge at x = `roof_x`.
func _spiral(roof_x: float) -> void:
	var h := CAR_PARK_HEIGHT
	var end := TAU * SPIRAL_TURNS
	var mid_r := (SPIRAL_IN + SPIRAL_OUT) * 0.5
	var deck := StaticBody3D.new()
	deck.name = "SpiralDeck"
	for group: StringName in [&"drive", &"deck", &"camera_ceiling"]:
		deck.add_to_group(group, true)
	_root.add_child(deck)
	deck.owner = _root
	var top := PackedVector3Array()     # the deck's top faces (collision: up only)
	var rails := PackedVector3Array()   # the railing walls (collision)
	var segments := int(ceil(end / deg_to_rad(4.0)))
	var at := func(a: float, r: float, y: float) -> Vector3:
		return Vector3(SPIRAL.x + cos(a) * r, y, SPIRAL.y + sin(a) * r)
	for k in segments:
		var a0 := end * k / segments
		var a1 := end * (k + 1) / segments
		var y0 := h * a0 / end
		var y1 := h * a1 / end
		var i0: Vector3 = at.call(a0, SPIRAL_IN, y0)
		var o0: Vector3 = at.call(a0, SPIRAL_OUT, y0)
		var i1: Vector3 = at.call(a1, SPIRAL_IN, y1)
		var o1: Vector3 = at.call(a1, SPIRAL_OUT, y1)
		var up := (o0 - i0).cross(i1 - i0).normalized()
		if up.y < 0.0:
			up = -up
		_flat_quad([i0, o0, o1, i1], C_STREET, up)
		# Collision faces up: (b - a) x (c - a) pointing down (Godot's winding).
		for tri: Array in [[i0, i1, o0], [o0, i1, o1]]:
			var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
			if n.y > 0.0:
				tri = [tri[0], tri[2], tri[1]]
			top.append_array(PackedVector3Array(tri))
		# Yellow middle dashes and white edge lines.
		if k % 2 == 0:
			_flat_quad([at.call(a0, mid_r - 0.12, y0 + 0.03), at.call(a0, mid_r + 0.12, y0 + 0.03),
				at.call(a1, mid_r + 0.12, y1 + 0.03), at.call(a1, mid_r - 0.12, y1 + 0.03)], C_YELLOW, up)
		for r: float in [SPIRAL_IN + 0.5, SPIRAL_OUT - 0.5]:
			_flat_quad([at.call(a0, r - 0.1, y0 + 0.03), at.call(a0, r + 0.1, y0 + 0.03),
				at.call(a1, r + 0.1, y1 + 0.03), at.call(a1, r - 0.1, y1 + 0.03)], C_LINE, up)
		var filled := a1 <= TAU - SPIRAL_GAP
		var bottom0 := 0.0 if filled else y0 - SPIRAL_DECK
		var bottom1 := 0.0 if filled else y1 - SPIRAL_DECK
		var out0 := Vector3(cos(a0), 0, sin(a0))
		var out1 := Vector3(cos(a1), 0, sin(a1))
		var out := (out0 + out1).normalized()
		# Outside: the wall under the deck (down to the lawn where it is solid), and the railing.
		var colour := C_CONCRETE if filled else C_STONE
		_flat_quad([at.call(a0, SPIRAL_OUT, bottom0), at.call(a1, SPIRAL_OUT, bottom1), o1, o0], colour, out)
		var rail_colour := C_RED if (k / 3) % 2 == 0 else C_WHITE
		for side: float in [1.0, -1.0]:
			var r := SPIRAL_OUT + 0.15 * side
			_flat_quad([at.call(a0, r, y0), at.call(a1, r, y1), at.call(a1, r, y1 + 1.1), at.call(a0, r, y0 + 1.1)],
				rail_colour, out * side)
		_flat_quad([at.call(a0, SPIRAL_OUT - 0.15, y0 + 1.1), at.call(a1, SPIRAL_OUT - 0.15, y1 + 1.1),
			at.call(a1, SPIRAL_OUT + 0.15, y1 + 1.1), at.call(a0, SPIRAL_OUT + 0.15, y0 + 1.1)], C_YELLOW)
		var w0: Vector3 = at.call(a0, SPIRAL_OUT, bottom0)
		var w1: Vector3 = at.call(a1, SPIRAL_OUT, bottom1)
		var t0: Vector3 = at.call(a0, SPIRAL_OUT, y0 + 1.1)
		var t1: Vector3 = at.call(a1, SPIRAL_OUT, y1 + 1.1)
		rails.append_array(PackedVector3Array([w0, w1, t1, w0, t1, t0]))
		if filled:
			# Solid under the first turn: a block per segment, its top just under the deck.
			var hull := ConvexPolygonShape3D.new()
			hull.points = PackedVector3Array([at.call(a0, SPIRAL_IN, 0.0), at.call(a0, SPIRAL_OUT, 0.0),
				at.call(a1, SPIRAL_IN, 0.0), at.call(a1, SPIRAL_OUT, 0.0), i0 + Vector3.DOWN * 0.05, o0 + Vector3.DOWN * 0.05,
				i1 + Vector3.DOWN * 0.05, o1 + Vector3.DOWN * 0.05])
			var shape := CollisionShape3D.new()
			shape.shape = hull
			_solids.add_child(shape)
			shape.owner = _root
		else:
			# A bridge part: its underside and its inner edge show.
			_flat_quad([i0 + Vector3.DOWN * SPIRAL_DECK, i1 + Vector3.DOWN * SPIRAL_DECK, o1 + Vector3.DOWN * SPIRAL_DECK,
				o0 + Vector3.DOWN * SPIRAL_DECK], C_STONE, Vector3.DOWN)
	# The end wall of the solid part, facing the way in.
	var a_gap := TAU - SPIRAL_GAP
	var y_gap := h * a_gap / end
	_flat_quad([at.call(a_gap, SPIRAL_IN, 0.0), at.call(a_gap, SPIRAL_OUT, 0.0), at.call(a_gap, SPIRAL_OUT, y_gap),
		at.call(a_gap, SPIRAL_IN, y_gap)], C_CONCRETE, Vector3(-sin(a_gap), 0, cos(a_gap)))
	# The core: a tall striped drum, one colour band per 2 m, a flag on top.
	var core_h := h + 1.2
	var bands := int(core_h / 2.0) + 1
	for k in bands:
		var y0 := core_h * k / bands
		_parts.cylinder(Vector3(SPIRAL.x, y0 + core_h / bands * 0.5, SPIRAL.y), SPIRAL_IN, SPIRAL_IN, core_h / bands + 0.01,
			BRICK_COLORS[k % BRICK_COLORS.size()], Basis.IDENTITY, 32)
	var drum := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = SPIRAL_IN
	cyl.height = core_h
	drum.shape = cyl
	drum.position = Vector3(SPIRAL.x, core_h * 0.5, SPIRAL.y)
	_solids.add_child(drum)
	drum.owner = _root
	var pole := Vector3(SPIRAL.x, core_h, SPIRAL.y)
	_parts.cylinder(pole + Vector3(0, 2.5, 0), 0.12, 0.12, 5.0, C_WHITE)
	_box(pole + Vector3(1.2, 4.3, 0), Vector3(2.2, 1.3, 0.08), C_RED)
	_parts.ball(pole + Vector3(0, 5.1, 0), Vector3.ONE * 0.3, C_YELLOW)
	# The bridge from the top of the spiral east onto the roof.
	var z := SPIRAL.y - mid_r
	var half := (SPIRAL_OUT - SPIRAL_IN) * 0.5
	var x0 := SPIRAL.x
	var length := roof_x - x0
	var bridge_mid := Vector3(x0 + length * 0.5, h - SPIRAL_DECK * 0.5, z)
	_box(bridge_mid, Vector3(length + 0.3, SPIRAL_DECK, half * 2.0), C_STONE)
	_flat_quad([Vector3(x0, h + 0.01, z - half), Vector3(roof_x, h + 0.01, z - half), Vector3(roof_x, h + 0.01, z + half),
		Vector3(x0, h + 0.01, z + half)], C_STREET)
	_box_shape(deck, bridge_mid, Vector3(length + 0.3, SPIRAL_DECK, half * 2.0))
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(x0 + length * 0.5, h + 0.55, z + side * (half + 0.2)), Vector3(length, 1.1, 0.4), C_YELLOW)
	for side: float in [-1.0, 1.0]:
		# Pillars outside the tower, beside the way in.
		_solid(Vector3(roof_x - 1.0, (h - SPIRAL_DECK) * 0.5, z + side * (half - 0.4)), Vector3(0.8, h - SPIRAL_DECK, 0.8), C_STONE)
	var poly := ConcavePolygonShape3D.new()
	poly.set_faces(top)
	var shape := CollisionShape3D.new()
	shape.shape = poly
	deck.add_child(shape)
	shape.owner = _root
	_faces_shape(_solids, rails)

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
	var block := _body("Pond")
	block.add_to_group(&"no_drive", true)
	# The race tracks' toy pond: toon water, sandy rim, lily pads and ducks (built when it loads).
	var pond := Pond.new()
	pond.name = "PondWater"
	pond.radius = r * 0.92
	pond.shape_seed = 3
	pond.ducks = 2
	pond.lily_pads = 6
	pond.position = Vector3(c.x, 0.0, c.y)
	_root.add_child(pond)
	pond.owner = _root
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 0.92
	cyl.height = BLOCK_TOP
	shape.shape = cyl
	shape.position = Vector3(c.x, BLOCK_TOP * 0.5, c.y)
	block.add_child(shape)
	shape.owner = _root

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

## Tunnel band: road and rail go through here (no hill surface but the roof between the portals).
static func _in_band(p: Vector2) -> bool:
	return p.y > TUNNEL_Z.x and p.y < TUNNEL_Z.y

static func _in_tunnel(p: Vector2) -> bool:
	return _in_band(p) and p.x > PORTAL_X.x and p.x < PORTAL_X.y

## Height of the ground a kart drives on: the hill, but the lawn in the tunnel band.
static func _ground_h(p: Vector2) -> float:
	return 0.0 if _in_band(p) else _hill_h(p)

## The hill surface as the mesh has it: two triangles per 1 m cell (diagonal from the cell's
## lowest x,z corner), so a road laid on it sits exactly on what is drawn and what collides.
static func _mesh_h(p: Vector2) -> float:
	var c: Vector2 = HILL[0]
	var q := p - c
	var ix := floorf(q.x)
	var iz := floorf(q.y)
	var fx := q.x - ix
	var fz := q.y - iz
	var o := c + Vector2(ix, iz)
	var h0 := _hill_h(o)
	var h1 := _hill_h(o + Vector2(1, 0))
	var h2 := _hill_h(o + Vector2(1, 1))
	var h3 := _hill_h(o + Vector2(0, 1))
	if fx >= fz:
		return h0 + (h1 - h0) * fx + (h2 - h1) * fz
	return h0 + (h2 - h3) * fx + (h3 - h0) * fz

## The hill (one triangle mesh: what is drawn is what collides), a cutting and a tunnel for the
## road and the rail, the winding road painted on it, and the castle on top.
func _hill() -> void:
	var c: Vector2 = HILL[0]
	var radius: float = HILL[1]
	var n := int(radius)
	var hill_faces := PackedVector3Array()
	var roof_faces := PackedVector3Array()
	var roof := SurfaceTool.new()
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v3 := func(q: Vector2) -> Vector3: return Vector3(q.x, _hill_h(q), q.y)
	for iz in range(-n, n):
		for ix in range(-n, n):
			var o := c + Vector2(ix, iz)
			var corners: Array[Vector2] = [o, o + Vector2(1, 0), o + Vector2(1, 1), o + Vector2(0, 1)]
			for tri: Array in [[0, 2, 1], [0, 3, 2]]:
				var a: Vector2 = corners[tri[0]]
				var b: Vector2 = corners[tri[1]]
				var d: Vector2 = corners[tri[2]]
				var mid := (a + b + d) / 3.0
				var va: Vector3 = v3.call(a)
				var vb: Vector3 = v3.call(b)
				var vd: Vector3 = v3.call(d)
				if va.y < 0.01 and vb.y < 0.01 and vd.y < 0.01:
					continue
				if _in_band(mid) and not _in_tunnel(mid):
					continue  # the cutting: lawn
				var normal := (vb - va).cross(vd - va).normalized()
				if normal.y < 0.0:
					normal = -normal
				var k := clampf(mid.distance_to(c) / radius, 0.0, 1.0)
				var color := Color("7fd65a").lerp(C_GRASS, k)
				if _in_tunnel(mid):
					roof_faces.append_array([va, vb, vd])
				else:
					hill_faces.append_array([va, vb, vd])
				# Drawn faces wind the other way round than collision faces (Godot draws the side
				# where the corners run clockwise; collision faces up along (b - a) x (c - a)).
				for v: Vector3 in [va, vd, vb]:
					_ground_st.set_color(color)
					_ground_st.set_normal(normal)
					_ground_st.add_vertex(v + Vector3(0, 0.015, 0))
				if _in_tunnel(mid):
					# The tunnel's ceiling: the roof seen from below, dark stone.
					for v: Vector3 in [va, vb, vd]:
						roof.set_color(C_STONE_DARK.darkened(0.25))
						roof.set_normal(-normal)
						roof.add_vertex(v - Vector3(0, 0.05, 0))
	var body := _body("Hill")
	body.add_to_group(&"drive", true)
	_faces_shape(body, hill_faces)
	# The roof over the tunnel: karts drive on it from above, the floor map looks past it (not
	# "drive", so the tunnel's floor counts), and the chase camera ducks under it.
	var roof_body := _body("TunnelRoof")
	roof_body.add_to_group(&"camera_ceiling", true)
	_faces_shape(roof_body, roof_faces)
	roof.set_material(_vertex_mat())
	var ceiling := MeshInstance3D.new()
	ceiling.name = "TunnelCeiling"
	ceiling.mesh = roof.commit()
	_root.add_child(ceiling)
	ceiling.owner = _root
	_tunnel_walls(c, n)
	# The winding road, laid exactly on the hill's triangles, in strips across its width.
	var road := _smooth(HILL_ROAD, 1.0)
	var strips := 6
	for k in road.size() - 1:
		var ra := _dir(road, k).orthogonal()
		var rb := _dir(road, k + 1).orthogonal()
		var lay := func(q: Vector2, lift: float) -> Vector3: return Vector3(q.x, _mesh_h(q) + lift, q.y)
		for spec: Array in [[-STREET_HALF - 0.4, -STREET_HALF, C_CURB, 0.06], [STREET_HALF, STREET_HALF + 0.4, C_CURB, 0.06]]:
			var quad: Array[Vector3] = [lay.call(road[k] + ra * float(spec[0]), spec[3]), lay.call(road[k] + ra * float(spec[1]), spec[3]),
				lay.call(road[k + 1] + rb * float(spec[1]), spec[3]), lay.call(road[k + 1] + rb * float(spec[0]), spec[3])]
			_flat_quad(quad, spec[2])
		for j in strips:
			var d0 := -STREET_HALF + 2.0 * STREET_HALF * j / strips
			var d1 := -STREET_HALF + 2.0 * STREET_HALF * (j + 1) / strips
			var quad: Array[Vector3] = [lay.call(road[k] + ra * d0, 0.05), lay.call(road[k] + ra * d1, 0.05),
				lay.call(road[k + 1] + rb * d1, 0.05), lay.call(road[k + 1] + rb * d0, 0.05)]
			_flat_quad(quad, C_STREET)
		if k % 4 < 2:
			var quad: Array[Vector3] = [lay.call(road[k] - ra * 0.12, 0.055), lay.call(road[k] + ra * 0.12, 0.055),
				lay.call(road[k + 1] + rb * 0.12, 0.055), lay.call(road[k + 1] - rb * 0.12, 0.055)]
			_flat_quad(quad, C_LINE)
	_castle(Vector3(c.x, float(HILL[2]), c.y))
	# A few trees on the slopes, standing on the hill.
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var q := c + Vector2(cos(a), sin(a)) * radius * 0.72
		var on_road := _in_band(q) or q.y < TUNNEL_Z.x and q.y > TUNNEL_Z.x - 5.0 or q.y > TUNNEL_Z.y and q.y < TUNNEL_Z.y + 5.0
		for j in range(0, road.size(), 2):
			if road[j].distance_to(q) < STREET_HALF + 3.0:
				on_road = true
		if on_road:
			continue
		var foot := Vector3(q.x, _mesh_h(q), q.y)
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

func _vertex_mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	return mat

## Stone walls along both sides of the cutting and the tunnel (solid), portal fronts with a
## keystone, and lamps along the tunnel's ceiling.
func _tunnel_walls(c: Vector2, n: int) -> void:
	var faces := PackedVector3Array()
	for z: float in [TUNNEL_Z.x, TUNNEL_Z.y]:
		var inward := 1.0 if z == TUNNEL_Z.x else -1.0
		for ix in range(-n, n):
			var x0 := c.x + ix
			var x1 := x0 + 1.0
			var h0 := _hill_h(Vector2(x0, z))
			var h1 := _hill_h(Vector2(x1, z))
			if h0 < 0.05 and h1 < 0.05:
				continue
			var q: Array[Vector3] = [Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, h1, z), Vector3(x0, h0, z)]
			faces.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
			var stone := C_STONE if int(x0) % 3 else C_STONE.darkened(0.1)
			_flat_quad(q, stone, Vector3(0, 0, inward))
	_faces_shape(_solids, faces)
	# A low striped wall between the road and the rail lane, all along the cutting and the tunnel,
	# so karts keep to their road and the train to its rail.
	var x0 := 50.0
	var x1 := 126.0
	var lane_z := -89.2
	var pieces := int((x1 - x0) / 2.0)
	for k in pieces:
		var xa := lerpf(x0, x1, float(k) / pieces)
		var xb := lerpf(x0, x1, float(k + 1) / pieces)
		_solid(Vector3((xa + xb) * 0.5, 0.45, lane_z), Vector3(xb - xa + 0.02, 0.9, 0.5), C_RED if k % 2 == 0 else C_WHITE)
	# Portal fronts: stone from the top of the opening up to the hill, with a yellow keystone.
	for x: float in [PORTAL_X.x, PORTAL_X.y]:
		var out := -1.0 if x == PORTAL_X.x else 1.0
		var steps := 12
		for k in steps:
			var z0 := lerpf(TUNNEL_Z.x, TUNNEL_Z.y, float(k) / steps)
			var z1 := lerpf(TUNNEL_Z.x, TUNNEL_Z.y, float(k + 1) / steps)
			var q: Array[Vector3] = [Vector3(x, TUNNEL_HEIGHT, z0), Vector3(x, TUNNEL_HEIGHT, z1),
				Vector3(x, _hill_h(Vector2(x, z1)) + 0.05, z1), Vector3(x, _hill_h(Vector2(x, z0)) + 0.05, z0)]
			_flat_quad(q, C_STONE_DARK, Vector3(out, 0, 0))
		var mid := (TUNNEL_Z.x + TUNNEL_Z.y) * 0.5
		_box(Vector3(x + out * 0.3, TUNNEL_HEIGHT + 0.4, mid), Vector3(0.6, 1.0, 1.6), C_YELLOW)
		_box(Vector3(x + out * 0.3, TUNNEL_HEIGHT - 0.15, mid), Vector3(0.5, 0.3, TUNNEL_Z.y - TUNNEL_Z.x), C_STONE)
	for k in 6:
		var x := lerpf(PORTAL_X.x + 3.0, PORTAL_X.y - 3.0, k / 5.0)
		_parts.ball(Vector3(x, TUNNEL_HEIGHT - 0.35, -85.5), Vector3(0.45, 0.25, 0.45), Color("ffe680"))
		_parts.ball(Vector3(x, TUNNEL_HEIGHT - 0.35, -91.0), Vector3(0.45, 0.25, 0.45), Color("ffe680"))

# --- The toy train's rail -----------------------------------------------------------------

## The rail (two rails on sleepers), wooden trestles where it crosses the river, level
## crossings with posts where it crosses a street, and the train itself (TownTrain).
func _rail() -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.5
	var m := RAIL.size()
	for k in m + 1:
		var p: Vector2 = RAIL[k % m]
		var handle: Vector2 = (RAIL[(k + 1) % m] - RAIL[(k - 1 + m) % m]) / 6.0
		curve.add_point(Vector3(p.x, 0.0, p.y), Vector3(-handle.x, 0, -handle.y), Vector3(handle.x, 0, handle.y))
	var length := curve.get_baked_length()
	var line := PackedVector2Array()
	var steps := int(length / 1.2)
	for k in steps:
		var a := curve.sample_baked(length * k / steps)
		line.append(Vector2(a.x, a.z))
	line.append(line[0])
	_band(line, -1.1, 1.1, 0.03, func(_k: int) -> Color: return Color("b89a6a"))  # gravel bed
	for k in line.size() - 1:
		var d := _dir(line, k)
		var side := d.orthogonal()
		_box(_v3(line[k], 0.08), Vector3(2.0, 0.1, 0.45), C_WOOD_DARK, atan2(side.x, side.y) + PI * 0.5)
	for off: float in [-0.6, 0.6]:
		_band(line, off - 0.07, off + 0.07, 0.16, func(_k: int) -> Color: return Color("c9ced8"))
	# Trestles over the river.
	for river in _river_lines:
		for k in line.size() - 1:
			for j in range(0, river.size() - 1):
				var hit: Variant = Geometry2D.segment_intersects_segment(line[k], line[k + 1], river[j], river[j + 1])
				if hit == null:
					continue
				var at: Vector2 = hit
				var d := (line[k + 1] - line[k]).normalized()
				var yaw := atan2(d.x, d.y)
				_box(_v3(at, 0.12), Vector3(2.6, 0.2, RIVER_HALF * 2.0 + 4.0), C_WOOD, yaw)
				for u: float in [-4.0, 0.0, 4.0]:
					for s: float in [-1.0, 1.0]:
						_box(_v3(at + d * u + d.orthogonal() * s * 1.1, -0.2), Vector3(0.3, 0.8, 0.3), C_WOOD_DARK, yaw)
	# Level crossings: where the rail crosses a street.
	var crossings: Array[Dictionary] = []
	for street: Array in STREETS:
		var sl := _smooth(street, 1.0)
		for k in line.size() - 1:
			for j in range(0, sl.size() - 1):
				var hit: Variant = Geometry2D.segment_intersects_segment(line[k], line[k + 1], sl[j], sl[j + 1])
				if hit == null:
					continue
				var at: Vector2 = hit
				var near := false
				for cr in crossings:
					if (cr["at2"] as Vector2).distance_to(at) < 8.0:
						near = true
				if near:
					continue
				var street_dir := _dir(sl, j)
				crossings.append({"at2": at, "pos": _v3(at, 0.0), "s": curve.get_closest_offset(_v3(at, 0.0)),
					"street": _v3(street_dir, 0.0)})
				# Red-white posts on both street edges, one each side of the rail.
				for e: float in [-1.0, 1.0]:
					var post := at + street_dir * e * 3.2 + street_dir.orthogonal() * e * (STREET_HALF + 0.6)
					for q in 6:
						_parts.cylinder(_v3(post, 0.25 + q * 0.5), 0.15, 0.15, 0.5, C_RED if q % 2 == 0 else C_WHITE)
					_parts.ball(_v3(post, 3.15), Vector3.ONE * 0.28, C_RED)
	var train := TownTrain.new()
	train.name = "TownTrain"
	train.rail = curve
	train.crossings = crossings
	train.street_half = STREET_HALF
	_root.add_child(train)
	train.owner = _root
	print("rail: %.0f m, %d level crossings" % [length, crossings.size()])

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
	for spot: Array in CLEAR + TownQuarters.CLEAR:
		if (spot[0] as Vector2).distance_to(p) < float(spot[1]) + r:
			return false
	if _hill_h(p) > 0.05:
		return false
	for k in RAIL.size():
		if Geometry2D.get_closest_point_to_segment(p, RAIL[k], RAIL[(k + 1) % RAIL.size()]).distance_to(p) < r + 3.5:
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
	for spot: Vector2 in [FIRE_STATION[0], SHOP[0], CAR_WASH[0], PAINT_SHOP[0]]:
		if spot.distance_to(p) < 22.0 + r:
			return false
	if p.distance_to(SPIRAL) < SPIRAL_OUT + 3.0 + r:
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
	for p: Vector2 in SCREEN_TREES:
		_tree(p, 2.6, 10.5, C_HEDGE)
	var placed := 0
	for attempt in 900:
		var p := Vector2(_rand(LO.x + 4, HI.x - 4), _rand(LO.y + 4, HI.y - 4))
		var r := _rand(1.4, 2.2)
		if not _open(p, r + 1.0):
			continue
		_tree(p, r, _rand(5.0, 8.0), C_HEDGE if placed % 3 else C_GREEN)
		placed += 1
		if placed >= 70:
			break
	print("trees: %d" % placed)

func _tree(p: Vector2, r: float, h: float, color: Color) -> void:
	var c := Vector3(p.x, 0, p.y)
	_parts.cylinder(c + Vector3(0, h * 0.3, 0), 0.4, 0.5, h * 0.6, C_WOOD_DARK)
	_parts.ball(c + Vector3(0, h * 0.75, 0), Vector3(r * 1.5, r * 1.4, r * 1.5), color)
	_parts.ball(c + Vector3(r * 0.5, h * 0.9, 0.2), Vector3(r, r, r), C_GREEN)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 4.0
	shape.shape = cyl
	shape.position = c + Vector3(0, 2.0, 0)
	_solids.add_child(shape)
	shape.owner = _root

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
		return _mesh_h(at)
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
