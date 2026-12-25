class_name KidsRoom extends OpenRoomDecor
## The "Kinderzimmer" (Entdecken): everything that stands still in it, and its colliders.
## tools/build_kids_room.gd calls raise() and adds light, markers and turbo arrows. What moves,
## glows or makes a sound is done by KidsRoomLife and FloorPlay.
## One metre in the game is 5 cm in the room; the floor is y = 0 (meta "floor_y"), north is -z.
##
##   high bed with a patchwork blanket to drive on, a cave under it   north-west
##   ramp of building blocks along the south and west wall, up to the bed
##   slide from the bed down to the paint pots and the painting paper  north
##   play rug with streets, wooden railway round it                    middle
##   doll house to drive into, marble run                              east
##   floor piano, dominoes, night lamp, reading corner                 south

const K_LO := Vector2(-44, -52)
const K_HI := Vector2(44, 52)
const K_HIGH := 66.0
const MURAL := 21.0                      ## up to here the walls are painted

const BED := Rect2(-44, -48, 24, 46)     ## the mattress on the ground plan
const BED_Y := 8.0
const BED_UNDER := 6.7
const HILLS := Vector2(-30, -6)          ## between these z the blanket makes two waves
const RAMP_W := 10.4
const RAMP_LINE := [Vector2(3, 46.4), Vector2(-30.5, 46.4), Vector2(-38.4, 38.5), Vector2(-38.4, -2)]
const RAMP_BEND := 7.9
const SLIDE_Z := Vector2(-41, -32)
const SLIDE_LONG := Vector2(-20, 13)     ## x where it begins and ends
const PAPER := Rect2(17, -48, 24, 21)
const PAINTS := [Vector2(15.4, -45), Vector2(16.4, -40.6), Vector2(15.4, -36.4), Vector2(16.4, -32.2), Vector2(15.4, -28)]
const PAINT_COLORS := [Color("ffc21e"), Color("e3241b"), Color("1f7fe0"), Color("2fb84a"), Color("ff5fa8")]
const RUG := Rect2(-10, -19, 32, 31)
const LOOP := Rect2(-6, -15, 24, 23)     ## the middle of the street that goes round
const LOOP_R := 4.5
const HOUSE := Rect2(28.4, -20, 15.6, 25)
const HOUSE_FLOOR := 8.6
const HOUSE_WALL := 17.4
const RUN := Vector2(36.6, 18.6)         ## middle of the marble run
const RUN_HALF := 4.4
const RUN_TOP := 17.0
const PIANO := Rect2(-16, 25, 40.6, 10)
const KEYS := 14
const DOMINOES := [Vector2(-20, 36), Vector2(-28.4, 32), Vector2(-28.6, 27.4), Vector2(-19.6, 23.6), Vector2(-19.4, 19.2), Vector2(-28.4, 16), Vector2(-28.6, 11), Vector2(-20, 7.6), Vector2(-20.4, 3.4), Vector2(-25.4, 1.4)]
const JACK := Vector2(-28.6, 0.4)
const LAMP := Vector2(-28.6, 37.4)
const SWITCH := Vector2(-11.6, 39)
const RAIL := [Vector2(24.8, -15), Vector2(24.8, 9.6), Vector2(20, 14.6), Vector2(-8, 14.6), Vector2(-13, 9.6), Vector2(-13, -2), Vector2(-17.5, -8),
	Vector2(-29, -10), Vector2(-36.5, -17), Vector2(-34, -26), Vector2(-22, -28), Vector2(4, -25.4), Vector2(19.6, -22.4)]
const BEAN_BAG := Vector2(37.4, 33.4)
const SHELF := Vector2(35, 48.2)
const CHEST := Vector2(27.6, 43.6)

static var C_BEDWOOD := Surf.of(Color("f0cf9c"), Surf.WOOD_X)
static var C_BEDWOOD_DARK := Surf.of(Color("d9ab6a"), Surf.WOOD_X)
static var C_SHEET := Surf.of(Color("fff8ea"), Surf.LINEN)
static var C_SNOW := Surf.of(Color("fffaf0"), Surf.PAINTED)
static var C_CORD := Surf.of(Color("e9cf9a"), Surf.LINEN)
const PATCHES: Array[Color] = [Color("ff8fb0"), Color("8fd0ff"), Color("ffe08a"), Color("a8e08f"), Color("c9b0ff"), Color("ffb27a"), Color("fff4dc")]

var solids: StaticBody3D
var life: KidsRoomLife
var play: FloorPlay
var _bed_body: StaticBody3D

func raise(root: Node3D) -> void:
	_root = root
	_rng.seed = 2612
	_ground = 0.0
	_toys = _node("RoomToys")
	_leaves = _node("RoomLeaves")
	_moving = RoomLife.new()
	_moving.name = "RoomLife"
	life = KidsRoomLife.new()
	life.name = "KidsRoomLife"
	play = FloorPlay.new()
	play.name = "FloorPlay"
	solids = _static("Solids", [])
	for part: Array in [["shell", [_walls, _floor, _mural, _door, _wall_things]], ["bed", [_bed, _quilt, _under_the_bed]], ["ramp", [_ramp]],
			["slide", [_bed_slide, _paper]], ["rug", [_rug, _railroad]], ["house", [_doll_house]], ["south", [_marble_run, _piano, _lamp_corner, _reading_corner]],
			["small", [_small_things, _overhead_things]]]:
		_parts = MovedParts.new(0.5, 0.35)
		_parts.thrifty = true
		for step: Callable in part[1]:
			var before := _parts.triangles
			step.call()
			print("  %s: %d" % [step.get_method(), _parts.triangles - before])
		if _parts.triangles == 0:
			continue
		var path := "res://scenes/worlds/kinderzimmer_%s.res" % str(part[0])
		ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
		var body := MeshInstance3D.new()
		body.name = str(part[0]).capitalize() + "Mesh"
		body.mesh = load(path)
		root.add_child(body)
		body.owner = root
	for node: Node3D in [_moving, life, play]:
		root.add_child(node)
		node.owner = root

# --- Colliders ---------------------------------------------------------------------------------

func _static(title: String, groups: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = title
	for group: StringName in groups:
		body.add_to_group(group, true)
	_root.add_child(body)
	body.owner = _root
	return body

func _add_shape(body: StaticBody3D, shape: Shape3D, xform := Transform3D.IDENTITY) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = xform
	body.add_child(node)
	node.owner = _root

func _hit_box(center: Vector3, size: Vector3, turn := Basis.IDENTITY, body: StaticBody3D = null) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_add_shape(body if body else solids, box, Transform3D(turn, center))

func _hit_round(at: Vector2, r: float, tall: float, y := 0.0) -> void:
	var can := CylinderShape3D.new()
	can.radius = r
	can.height = tall
	_add_shape(solids, can, Transform3D(Basis.IDENTITY, Vector3(at.x, y + tall * 0.5, at.y)))

func _hit_hull(points: PackedVector3Array) -> void:
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	_add_shape(solids, hull)

func _hit_faces(body: StaticBody3D, faces: PackedVector3Array, both_sides := false) -> void:
	var poly := ConcavePolygonShape3D.new()
	poly.backface_collision = both_sides
	poly.set_faces(faces)
	_add_shape(body, poly)

## Two triangles of a floor: they push up only.
static func _up_faces(v: Array[Vector3]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for tri: Array in [[v[0], v[1], v[2]], [v[0], v[2], v[3]]]:
		if ((tri[1] - tri[0]) as Vector3).cross(tri[2] - tri[0]).y > 0.0:
			tri = [tri[0], tri[2], tri[1]]
		out.append_array(PackedVector3Array(tri))
	return out

# --- Walls, floor --------------------------------------------------------------------------------

## The four walls: [middle of the foot, length, yaw (looking into the room)].
func _sides() -> Array[Array]:
	return [[Vector2(0, K_LO.y), 88.0, 0.0], [Vector2(0, K_HI.y), 88.0, PI], [Vector2(K_LO.x, 0), 104.0, PI * 0.5], [Vector2(K_HI.x, 0), 104.0, -PI * 0.5]]

func _walls() -> void:
	var walls := _node("Walls")
	var sky := Surf.of(Color("bfe6f7"), Surf.PLASTER)
	var white := Surf.of(Color("ffe7a6"), Surf.PLASTER)
	for side in _sides():
		var foot: Vector2 = side[0]
		var turn := Basis(Vector3.UP, side[2])
		var long: float = side[1]
		for part: Array in [[MURAL * 0.5, -1.0, Vector3(long + 4.0, MURAL, 2.0), sky], [(K_HIGH + MURAL) * 0.5, -1.0, Vector3(long + 4.0, K_HIGH - MURAL, 2.0), white],
				[1.1, 0.2, Vector3(long, 2.2, 0.5), C_TRIM], [MURAL, 0.15, Vector3(long, 0.8, 0.5), C_TRIM], [K_HIGH - 1.5, 0.6, Vector3(long, 3.0, 1.4), C_TRIM]]:
			var node := _slab(walls, "Wall", _spot(foot.x, foot.y) + turn * Vector3(0, part[0], part[1]), part[2], part[3])
			node.basis = turn
		_hit_box(_spot(foot.x, foot.y, 20.0) + turn * Vector3(0, 0, -2.0), Vector3(long + 8.0, 44.0, 4.0), turn)
	var teal := C_CURTAIN
	C_CURTAIN = Surf.of(Color("ff9e4a"), Surf.LINEN)
	_window("North", Vector3(19, 0, K_LO.y + 0.2), 0.0)
	life.blind = Vector3(19, 60.6, K_LO.y + 1.9)
	C_CURTAIN = teal

func _floor() -> void:
	var woods: Array[Color] = [Color("bd8049"), Color("b17440"), Color("c68a54"), Color("b87a45")]
	var z := K_LO.y
	var row := 0
	while z < K_HI.y:
		var x := K_LO.x - _rng.randf_range(0.0, 24.0)
		while x < K_HI.x:
			var long := _rng.randf_range(16.0, 30.0)
			var a := maxf(x + 0.07, K_LO.x)
			var b := minf(x + long - 0.07, K_HI.x)
			if b > a:
				_flat_rect(Rect2(a, z, b - a, minf(2.93, K_HI.y - z)), 0.0, Surf.of(woods[(row + _rng.randi_range(0, 2)) % 4], Surf.VENEER_X))
			x += long
		z += 3.0
		row += 1
	var plane := PlaneMesh.new()
	plane.size = K_HI - K_LO + Vector2(4, 4)
	var joints := MeshInstance3D.new()
	joints.name = "Joints"
	joints.mesh = plane
	joints.material_override = ToyParts.material(Surf.of(Color("4a2c16"), Surf.SOIL), 0.9)
	joints.position = Vector3(0, -0.02, 0)
	joints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(joints)
	joints.owner = _root

## Something flat painted on a wall: `points` along the wall and up, `lift` in front of it.
func _painted_on(side: Array, points: PackedVector2Array, lift: float, color: Color) -> void:
	var ids := Geometry2D.triangulate_polygon(points)
	var foot: Vector2 = side[0]
	var turn := Basis(Vector3.UP, side[2])
	var at := func(p: Vector2) -> Vector3: return Vector3(foot.x, 0, foot.y) + turn * Vector3(p.x, p.y, lift)
	for k in range(0, ids.size(), 3):
		_tri(at.call(points[ids[k]]), at.call(points[ids[k + 1]]), at.call(points[ids[k + 2]]), turn.z, Surf.of(color, Surf.PLASTER))

static func _disc(c: Vector2, r: Vector2, n := 28) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		out.append(c + Vector2(cos(TAU * k / n) * r.x, sin(TAU * k / n) * r.y))
	return out

## Hills, a rainbow, clouds and trees all round the room, as painted by mum and dad.
func _mural() -> void:
	var hills: Array[Color] = [Color("bfe3a0"), Color("9fd587"), Color("7fc46e")]
	var number := 0
	for side in _sides():
		var half := float(side[1]) * 0.5
		for layer in 3:
			var line := PackedVector2Array([Vector2(half, 2.0), Vector2(-half, 2.0)])
			for k in 41:
				var x := -half + 2.0 * half * k / 40.0
				line.append(Vector2(x, 11.5 - layer * 3.0 + 2.3 * sin(x * (0.085 + layer * 0.03) + number * 1.9 + layer * 2.2) + 0.8 * sin(x * 0.21 + layer)))
			_painted_on(side, line, 0.04 + layer * 0.03, hills[layer])
		for k in 7:
			var c := Vector2(-half + (k + 0.5) * half * 2.0 / 7.0 + 3.0 * sin(k * 2.7 + number), 17.0 + 1.6 * sin(k * 1.9 + number))
			for puff: Array in [[-1.7, 0.0, 1.35], [0.0, 0.5, 1.9], [1.9, 0.0, 1.45]]:
				_painted_on(side, _disc(c + Vector2(puff[0], puff[1]), Vector2(puff[2] * 1.25, puff[2] * 0.85), 18), 0.05 + float(puff[2]) * 0.01, Color("ffffff"))
		for k in 9:
			var x := -half + (k + 0.4) * half * 2.0 / 9.0 + 2.0 * sin(k * 3.1 + number * 2.0)
			var y := 5.2 + 1.2 * sin(k * 1.3 + number)
			_painted_on(side, PackedVector2Array([Vector2(x - 0.3, y - 1.8), Vector2(x + 0.3, y - 1.8), Vector2(x + 0.24, y + 1.0), Vector2(x - 0.24, y + 1.0)]), 0.13, Color("a8744a"))
			if k % 3 == 0:
				for j in 3:
					_painted_on(side, PackedVector2Array([Vector2(x - 1.9 + j * 0.4, y + 0.2 + j * 1.3), Vector2(x + 1.9 - j * 0.4, y + 0.2 + j * 1.3), Vector2(x, y + 2.8 + j * 1.3)]), 0.15 + j * 0.01, Color("4fa06a").lightened(j * 0.1))
			else:
				_painted_on(side, _disc(Vector2(x, y + 2.4), Vector2(1.7, 2.1), 20), 0.15, Color("5fb35a") if k % 2 else Color("f2a65a"))
		number += 1
	# The rainbow over the bed, a sun over the doll house.
	var west := _sides()[2]
	for k in 6:
		var band := PackedVector2Array()
		for j in 25:
			band.append(Vector2(26.0, 6.0) + Vector2.from_angle(PI * j / 24.0) * (17.0 - k * 1.1) * Vector2(1.0, 0.86))
		for j in 25:
			band.append(Vector2(26.0, 6.0) + Vector2.from_angle(PI * (24 - j) / 24.0) * (15.95 - k * 1.1) * Vector2(1.0, 0.86))
		_painted_on(west, band, 0.034, [Color("ff7a70"), Color("ffab5a"), Color("ffe06a"), Color("8fd67a"), Color("7ab8f5"), Color("b08af0")][k])
	var east := _sides()[3]
	_painted_on(east, _disc(Vector2(26, 15.5), Vector2(3.0, 3.0), 32), 0.05, Color("ffd64a"))
	for k in 12:
		var d := Vector2.from_angle(TAU * k / 12.0)
		_painted_on(east, PackedVector2Array([Vector2(26, 15.5) + d * 3.5 + d.orthogonal() * 0.35, Vector2(26, 15.5) + d * 3.5 - d.orthogonal() * 0.35, Vector2(26, 15.5) + d * 5.2]), 0.05, Color("ffd64a"))

func _door() -> void:
	var x := 15.0
	var z := K_HI.y - 0.25
	var wood := Surf.of(Color("fdf3df"), Surf.PAINTED)
	_span(Vector3(x - 8.4, 0, z - 0.5), Vector3(x + 8.4, 41.6, z), C_TRIM)
	_span(Vector3(x - 7.2, 0.2, z - 0.8), Vector3(x + 7.2, 40.4, z - 0.4), wood)
	for y: float in [3.0, 21.5]:
		for s: float in [-1.0, 1.0]:
			_span(Vector3(x + s * 1.0, y, z - 1.0), Vector3(x + s * 6.2, y + 16.5, z - 0.7), C_TRIM, 0.12)
	_parts.cylinder(Vector3(x - 6.0, 20.2, z - 1.4), 0.5, 0.5, 1.4, C_GOLD, Basis(Vector3.RIGHT, PI * 0.5), 20)
	_parts.add(BevelBox.arrays(Vector3(3.2, 0.7, 0.6), 0.28, 3), Transform3D(Basis.IDENTITY, Vector3(x - 4.8, 20.2, z - 2.1)), C_GOLD)
	# The paper sign he painted, and the light switch.
	_parts.box(Vector3(x, 27.0, z - 1.08), Vector3(9.0, 5.6, 0.12), C_PAPER, Basis(Vector3.BACK, 0.05))
	var flip := Basis(Vector3.UP, PI)
	var word := "SPIEL"
	for k in 5:
		_letter(word[k], Vector3(x + 3.0 - k * 1.5, 27.0 + 0.3 * sin(k * 2.0), z - 1.2), 2.6, TOYS[k], flip * Basis(Vector3.BACK, 0.1 * sin(k * 1.7)), 0.1)
	_span(Vector3(x - 11.4, 21.0, z - 0.3), Vector3(x - 9.6, 22.8, z), C_WHITE_PLASTIC, 0.12)
	_span(Vector3(x - 11.0, 21.4, z - 0.5), Vector3(x - 10.0, 22.4, z - 0.25), Color("ffffff"), 0.1)

# --- The high bed ----------------------------------------------------------------------------------

## How high the blanket lies over the mattress.
static func quilt_y(x: float, z: float) -> float:
	if z <= HILLS.x or z >= HILLS.y:
		return 0.0
	var wave := 0.5 - 0.5 * cos(TAU * (z - HILLS.x) / 12.0)
	return wave * (0.95 + 0.2 * sin(x * 0.45 + z * 0.1))

func _bed() -> void:
	_bed_body = _static("BedDeck", [&"drive", &"deck", &"camera_ceiling"])
	var a := BED.position
	var b := BED.end
	# Frame, slats, mattress.
	_hit_box(Vector3((a.x + b.x) * 0.5, (BED_UNDER + BED_Y - 0.12) * 0.5, (a.y + b.y) * 0.5), Vector3(BED.size.x, BED_Y - 0.12 - BED_UNDER, BED.size.y), Basis.IDENTITY, _bed_body)
	for z in 23:
		_parts.box(Vector3((a.x + b.x) * 0.5, BED_UNDER + 0.12, a.y + 1.0 + z * 2.0), Vector3(BED.size.x - 0.6, 0.24, 1.1), C_BEDWOOD)
	_span(Vector3(a.x + 0.4, BED_UNDER + 0.3, a.y + 0.4), Vector3(b.x - 0.4, BED_Y - 0.06, b.y - 0.4), C_SHEET)
	_span(Vector3(b.x - 0.5, BED_UNDER - 0.3, a.y), Vector3(b.x + 0.1, BED_Y + 0.1, b.y), C_BEDWOOD_DARK, 0.12)
	_span(Vector3(a.x + 10.8, BED_UNDER - 0.3, b.y - 0.5), Vector3(b.x, BED_Y + 0.1, b.y + 0.1), C_BEDWOOD_DARK, 0.12)
	# Four thick posts with coloured balls, one in the middle of the long side.
	for p: Vector3 in [Vector3(b.x - 0.4, 14.5, a.y + 0.9), Vector3(b.x - 0.4, 12.0, b.y - 0.4), Vector3(a.x + 11.4, 12.0, b.y - 0.4), Vector3(b.x - 0.4, 12.0, -20.0), Vector3(a.x + 0.9, 14.5, a.y + 0.9)]:
		_parts.cylinder(Vector3(p.x, p.y * 0.5, p.z), 0.72, 0.72, p.y, Surf.of(Color("f0cf9c"), Surf.WOOD_Y), Basis.IDENTITY, 24)
		_parts.ball(Vector3(p.x, p.y + 0.6, p.z), Vector3.ONE * 0.95, TOYS[int(absf(p.z)) % 6])
		_hit_round(Vector2(p.x, p.z), 0.85, p.y)
	# Rails: closed all round, open where the ramp arrives and where the slide begins.
	_bed_rail(Vector2(b.x - 0.3, a.y + 0.9), Vector2(b.x - 0.3, SLIDE_Z.x - 0.35))
	_bed_rail(Vector2(b.x - 0.3, SLIDE_Z.y + 0.35), Vector2(b.x - 0.3, b.y - 0.4))
	_bed_rail(Vector2(a.x + 11.4, b.y - 0.3), Vector2(b.x - 0.4, b.y - 0.3))
	# The head of the bed: a board with a moon and stars.
	var arch := PackedVector2Array()
	_span(Vector3(a.x, BED_Y - 1.0, a.y - 0.2), Vector3(b.x, 14.0, a.y + 0.5), C_BEDWOOD, 0.2)
	for k in 25:
		arch.append(Vector2(-32.0 + 11.4 * cos(PI * k / 24.0), 13.8 + 3.6 * sin(PI * k / 24.0)))
	for k in 24:
		var p := arch[k]
		var q := arch[k + 1]
		_parts.box(Vector3((p.x + q.x) * 0.5, (13.6 + (p.y + q.y) * 0.5) * 0.5, a.y + 0.15), Vector3(absf(p.x - q.x) + 0.02, maxf((p.y + q.y) * 0.5 - 13.6, 0.05), 0.68), C_BEDWOOD)
		_pole(Vector3(p.x, p.y, a.y + 0.15), Vector3(q.x, q.y, a.y + 0.15), 0.42, C_BEDWOOD_DARK)
	_hit_box(Vector3((a.x + b.x) * 0.5, 11.0, a.y), Vector3(BED.size.x, 8.0, 1.0))
	for star: Array in [[-39.0, 12.0, 0.9, 2], [-35.6, 14.6, 0.7, 0], [-29.0, 14.8, 0.8, 1], [-24.8, 12.0, 1.0, 5]]:
		_star_on_wall(Vector3(star[0], star[1], a.y + 0.62), star[2], TOYS[star[3]], Basis.IDENTITY)
	_parts.cylinder(Vector3(-32, 13.2, a.y + 0.6), 1.7, 1.7, 0.24, Surf.of(Color("ffd94a"), Surf.PAINTED), Basis(Vector3.RIGHT, PI * 0.5), 36)
	# A big pillow for the soft toys (solid), a small one leaning on it.
	_cushion(Vector3(-32, BED_Y + 1.15, a.y + 3.5), Vector3(20.5, 2.5, 5.4), Color("fff3f6"), Basis(Vector3.RIGHT, 0.12))
	for k in 5:
		_parts.box(Vector3(-40.0 + k * 4.0, BED_Y + 2.28, a.y + 3.6), Vector3(0.5, 0.12, 5.2), Surf.of(Color("ff8fb0"), Surf.LINEN), Basis(Vector3.RIGHT, 0.12))
	_hit_box(Vector3(-32, BED_Y + 1.2, a.y + 3.2), Vector3(21.5, 2.4, 5.6))
	_cushion(Vector3(-24.2, BED_Y + 3.3, a.y + 2.4), Vector3(5.4, 5.0, 1.7), Color("ffd94a"), Basis(Vector3.RIGHT, -0.4))
	_toy("hase", Vector3(-28.6, BED_Y + 2.3, a.y + 3.6), 4.6, 0.2, ToyMotion.Kind.ROCK, 0.05, 0.3)
	_toy("robbe", Vector3(-33.6, BED_Y + 2.3, a.y + 3.4), 4.0, -0.1, ToyMotion.Kind.ROCK, 0.05, 0.25)
	_toy("schnecke", Vector3(-24.0, BED_Y + 2.3, a.y + 4.6), 3.4, -0.4, ToyMotion.Kind.NOD, 0.06, 0.3)

## A wooden rail on the mattress' edge: posts, three bars, a collider.
func _bed_rail(p: Vector2, q: Vector2) -> void:
	var d := q - p
	var turn := Basis(Vector3.UP, atan2(d.x, d.y))
	var n := maxi(1, roundi(d.length() / 2.1))
	for k in n + 1:
		var c := p.lerp(q, float(k) / n)
		_parts.cylinder(Vector3(c.x, BED_Y + 1.2, c.y), 0.26, 0.26, 2.4, Surf.of(Color("f0cf9c"), Surf.WOOD_Y), Basis.IDENTITY, 14)
	var mid := (p + q) * 0.5
	_parts.add(BevelBox.arrays(Vector3(0.75, 0.55, d.length() + 0.5), 0.2, 3), Transform3D(turn, Vector3(mid.x, BED_Y + 2.55, mid.y)), C_BEDWOOD_DARK)
	_parts.box(Vector3(mid.x, BED_Y + 0.35, mid.y), Vector3(0.5, 0.7, d.length() + 0.3), C_BEDWOOD, turn)
	_hit_box(Vector3(mid.x, BED_Y + 1.4, mid.y), Vector3(0.7, 3.0, d.length()), turn)

## The patchwork blanket: the ground on top of the bed.
func _quilt() -> void:
	var faces := PackedVector3Array()
	var step := 1.0
	var top := func(x: float, z: float) -> Vector3: return Vector3(x, BED_Y + quilt_y(x, z), z)
	for ix in 24:
		for iz in 46:
			var x := BED.position.x + ix * step
			var z := BED.position.y + iz * step
			var v: Array[Vector3] = [top.call(x, z), top.call(x + step, z), top.call(x + step, z + step), top.call(x, z + step)]
			faces.append_array(_up_faces(v))
	_hit_faces(_bed_body, faces)
	# What one sees: patches of 3 m with stitched seams, puffed up a little between them.
	var fine := 0.5
	var from := -31.0
	var patch := 3.0
	for ix in int(23.4 / patch) + 1:
		for iz in int((BED.end.y - 0.3 - from) / patch) + 1:
			var color := Surf.of(PATCHES[(ix * 3 + iz * 5 + (ix * iz) % 3) % 7], Surf.LINEN)
			var x0 := BED.position.x + 0.3 + ix * patch
			var z0 := from + iz * patch
			var nx := int(minf(patch, BED.end.x - 0.6 - x0) / fine)
			var nz := int(minf(patch, BED.end.y - 0.3 - z0) / fine)
			var at := func(i: int, j: int) -> Vector3:
				var x := x0 + i * fine
				var z := z0 + j * fine
				var puff := sin(PI * i * fine / patch) * sin(PI * j * fine / patch)
				return Vector3(x, BED_Y + quilt_y(x, z) - 0.05 + 0.13 * pow(maxf(puff, 0.0), 0.45), z)
			for i in nx:
				for j in nz:
					var q: Array[Vector3] = [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
					var n: Array[Vector3] = []
					for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
						var dx: Vector3 = at.call(c.x + 1, c.y) - at.call(c.x - 1, c.y)
						var dz: Vector3 = at.call(c.x, c.y + 1) - at.call(c.x, c.y - 1)
						n.append(dz.cross(dx).normalized())
					_parts.patch(q, n, color)
	# The turned-over edge, white with dots.
	_cushion(Vector3(-32.2, BED_Y + 0.02, from - 0.9), Vector3(23.2, 0.36, 2.6), Color("fffdf6"))
	for k in 15:
		_parts.cylinder(Vector3(-42.8 + k * 1.5, BED_Y + 0.2, from - 0.9 + 0.5 * (k % 2 * 2 - 1)), 0.3, 0.3, 0.05, Surf.of(TOYS[k % 6], Surf.LINEN), Basis.IDENTITY, 14)

## The cave: a rug, the monster's corner, a drawer box, fairy lights.
func _under_the_bed() -> void:
	_flat_poly(_disc(Vector2(-35.0, -35.6), Vector2(6.6, 6.0), 40), 0.012, Surf.of(Color("5a48a8"), Surf.WOOL))
	_flat_poly(_disc(Vector2(-35.0, -35.6), Vector2(5.6, 5.0), 40), 0.018, Surf.of(Color("8f7ae0"), Surf.WOOL))
	for k in 7:
		var a := TAU * k / 7.0
		_flat_poly(_disc(Vector2(-35.0 + cos(a) * 3.9, -35.6 + sin(a) * 3.4), Vector2(0.6, 0.6), 12), 0.024, Surf.of(Color("ffe08a"), Surf.WOOL))
	# A box on wheels full of bricks, pushed against the wall.
	var box := Vector3(-41.0, 0, -5.4)
	_span(box + Vector3(-2.4, 0.5, -2.6), box + Vector3(2.4, 3.6, 2.6), Surf.of(Color("2f9fb8"), Surf.PAINTED), 0.2)
	_span(box + Vector3(-2.0, 3.5, -2.2), box + Vector3(2.0, 3.7, 2.2), Color("1c4a58"))
	for k in 9:
		_brick(box + Vector3(-1.3 + (k % 3) * 1.3, 3.5 + 0.3 * (k % 2), -1.4 + (k / 3) * 1.4), k * 0.8, TOYS[k % 6], 2)
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.8, 1.8]:
			_parts.cylinder(box + Vector3(x, 0.4, z), 0.4, 0.4, 0.4, C_BLACK_SOFT, Basis(Vector3.BACK, PI * 0.5), 14)
	_hit_box(box + Vector3(0, 2.0, 0), Vector3(5.2, 4.0, 5.6))
	life.monster = Transform3D(Basis(Vector3.UP, 0.75), Vector3(-41.2, 0, -44.6))
	_hit_round(Vector2(-41.2, -44.6), 2.2, 5.0)
	life.cave = Vector3(-32, 5.4, -26)
	life.dust = PackedVector3Array([Vector3(-24.5, 0, -44.0), Vector3(-42.0, 0, -20.0), Vector3(-41.6, 0, -13.0), Vector3(-23.6, 0, -20.4)])
	for z: float in [-46.4, -31.0, -19.0, -5.0]:
		_bulb_line(Vector3(-43.4, BED_UNDER - 0.2, z), Vector3(-21.0, BED_UNDER - 0.2, z), 0.7)
	_bulb_line(Vector3(-43.6, BED_UNDER - 0.2, -46.4), Vector3(-43.6, BED_UNDER - 0.2, -3.0), 0.6)

# --- The ramp of building blocks -------------------------------------------------------------------

## The ramp's middle line, one point every `step` metres.
static func ramp_line(step := 1.0) -> PackedVector2Array:
	var curve := Curve2D.new()
	curve.bake_interval = 0.2
	var a: Vector2 = RAMP_LINE[1]
	var b: Vector2 = RAMP_LINE[2]
	curve.add_point(RAMP_LINE[0])
	curve.add_point(a, Vector2.ZERO, Vector2(-RAMP_BEND * 0.55, 0))
	curve.add_point(b, Vector2(0, RAMP_BEND * 0.55), Vector2.ZERO)
	curve.add_point(RAMP_LINE[3])
	var length := curve.get_baked_length()
	var n := roundi(length / step)
	var out := PackedVector2Array()
	for k in n + 1:
		out.append(curve.sample_baked(length * k / n))
	return out

## Height at `u` = 0..1 of the way up: even, with a soft beginning and end.
static func ramp_y(u: float, soft := 0.07) -> float:
	var fall := 1.0 / (1.0 - soft)
	if u < soft:
		return BED_Y * fall * u * u / (2.0 * soft)
	if u > 1.0 - soft:
		return BED_Y * (1.0 - fall * (1.0 - u) * (1.0 - u) / (2.0 * soft))
	return BED_Y * fall * (u - soft * 0.5)

func _ramp() -> void:
	var body := _static("Ramp", [&"drive"])
	var line := ramp_line(1.0)
	var n := line.size() - 1
	var half := RAMP_W * 0.5
	var faces := PackedVector3Array()
	var rails := PackedVector3Array()
	var edge := func(k: int, s: float, y: float) -> Vector3:
		var d := (line[mini(k + 1, n)] - line[maxi(k - 1, 0)]).normalized()
		var p := line[k] + d.orthogonal() * s * half    # orthogonal(): to the outside of the room for s < 0
		return Vector3(p.x, y, p.y)
	# Which side looks into the room?
	var into := 1.0 if absf((edge.call(2, 1.0, 0.0) as Vector3).z) < absf((edge.call(2, -1.0, 0.0) as Vector3).z) else -1.0
	var boards: Array[Color] = [Surf.of(Color("f0cf9c"), Surf.WOOD_X), Surf.of(Color("e6bd82"), Surf.WOOD_X), Surf.of(Color("f5d9ac"), Surf.WOOD_X)]
	for k in n:
		var y0 := ramp_y(float(k) / n)
		var y1 := ramp_y(float(k + 1) / n)
		var i0: Vector3 = edge.call(k, into, y0)
		var o0: Vector3 = edge.call(k, -into, y0)
		var i1: Vector3 = edge.call(k + 1, into, y1)
		var o1: Vector3 = edge.call(k + 1, -into, y1)
		faces.append_array(_up_faces([i0, o0, o1, i1]))
		var up := (o0 - i0).cross(i1 - i0).normalized()
		up = -up if up.y < 0.0 else up
		var gap0 := i0.lerp(i1, 0.03)
		var gap1 := o0.lerp(o1, 0.03)
		var lift := Vector3(0, 0.02, 0)
		_quad_into(_parts, gap0 + lift, gap1 + lift, o1 + lift, i1 + lift, up, boards[(k * 5) % 3])
		_quad_into(_parts, i0 - lift, o0 - lift, o1 - lift, i1 - lift, up, Surf.of(Color("8a5a30"), Surf.SOIL))
		if y1 > 0.5:
			var low := Vector3.DOWN * 0.06
			_hit_hull(PackedVector3Array([i0 + low, o0 + low, i1 + low, o1 + low, Vector3(i0.x, 0, i0.z), Vector3(o0.x, 0, o0.z), Vector3(i1.x, 0, i1.z), Vector3(o1.x, 0, o1.z)]))
		# The side toward the wall is closed too: behind the bend is a hole in the corner.
		rails.append_array(PackedVector3Array([Vector3(o0.x, 0, o0.z), Vector3(o1.x, 0, o1.z), o1 + Vector3.UP * 3.0, Vector3(o0.x, 0, o0.z), o1 + Vector3.UP * 3.0, o0 + Vector3.UP * 3.0]))
		if k >= 6:
			rails.append_array(PackedVector3Array([Vector3(i0.x, 0, i0.z), Vector3(i1.x, 0, i1.z), i1 + Vector3.UP * 2.2, Vector3(i0.x, 0, i0.z), i1 + Vector3.UP * 2.2, i0 + Vector3.UP * 2.2]))
	_hit_faces(body, faces)
	_hit_faces(solids, rails, true)
	# White arrows that say: up here.
	for k in range(5, n - 4, 9):
		for arm: float in [-1.0, 1.0]:
			var y := ramp_y(float(k) / n)
			var d3 := Vector3(line[k + 1].x - line[k].x, ramp_y(float(k + 1) / n) - y, line[k + 1].y - line[k].y).normalized()
			var side := d3.cross(Vector3.UP).normalized()
			var up := side.cross(d3).normalized()
			var tip := Vector3(line[k].x, y, line[k].y) + d3 * 1.0 + up * 0.05
			_quad_into(_parts, tip + d3 * 0.5, tip - d3 * 0.5, tip + side * arm * 2.2 - d3 * 2.4, tip + side * arm * 2.2 - d3 * 1.4, up, Surf.of(Color("ff8a1e"), Surf.PAINTED))
	# The side that looks into the room: building blocks stacked up to the boards.
	var s := 2
	var number := 0
	while s < n - 1:
		var wide := 3
		var k := mini(s + wide, n)
		var p: Vector3 = edge.call(s, into, 0.0)
		var q: Vector3 = edge.call(k, into, 0.0)
		var long := p.distance_to(q)
		if long < 0.6:       # the inside of the bend
			s = k
			continue
		var turn := Basis(Vector3.UP, atan2(-(q - p).z, (q - p).x))
		var out := turn.z if turn.z.dot(Vector3(line[s].x, 0, line[s].y) - p) < 0.0 else -turn.z
		var mid := (p + q) * 0.5 + out * -0.55
		var y0 := ramp_y(float(s) / n) - 0.06
		var y1 := ramp_y(float(k) / n) - 0.06
		var y := 0.0
		var high := 2.0
		while y + high <= minf(y0, y1):
			var color := Surf.of(TOYS[(number * 5 + int(y)) % 6].lightened(0.08), Surf.PAINTED)
			_parts.box(mid + Vector3(0, y + high * 0.5, 0), Vector3(long - 0.06, high - 0.06, 1.3), color, turn)
			if number % 2 == 0:
				var face := Basis(Vector3.UP, atan2(out.x, out.z))
				_letter("ABCDEFGHIJKLMNOPRSTUVWZ123456789"[(number * 7 + int(y) * 3) % 32], mid + out * 0.68 + Vector3(0, y + high * 0.5, 0), 1.7, C_TRIM, face, 0.1)
			else:
				_parts.cylinder(mid + out * 0.66 + Vector3(0, y + high * 0.5, 0), 0.6, 0.6, 0.1, C_TRIM, Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, PI * 0.5), 20)
			y += high
		# The wedge on top.
		var w: Array[Vector3] = [p + Vector3(0, y, 0), q + Vector3(0, y, 0), q + Vector3(0, y1, 0), p + Vector3(0, y0, 0)]
		_quad_into(_parts, w[0] + out * 0.1, w[1] + out * 0.1, w[2] + out * 0.1, w[3] + out * 0.1, out, C_BEDWOOD_DARK)
		s = k
		number += 1
	# In the corner behind the bend: a tower of letter blocks and a ball.
	for b: Array in [[-41.6, 0.0, 0.1, 3], [-41.6, 4.0, -0.12, 0], [-41.4, 8.0, 0.2, 5]]:
		_letter_block(Vector3(b[0], b[1], 49.6), 4.0, b[2], b[3])
	_beach_ball(Vector3(-41.5, 13.4, 49.6), 1.6, C_YELLOW)
	# A fence of giant coloured pencils along the open side.
	for k in range(6, n + 1, 2):
		var p: Vector3 = edge.call(k, into, ramp_y(float(k) / n))
		var color := Surf.of(TOYS[(k / 2) % 6], Surf.PAINTED)
		_parts.cylinder(p + Vector3(0, 0.75, 0), 0.34, 0.34, 1.7, color, Basis.IDENTITY, 8)
		_parts.cylinder(p + Vector3(0, 1.95, 0), 0.1, 0.34, 0.7, C_BEECH, Basis.IDENTITY, 8)
		_parts.cylinder(p + Vector3(0, 2.36, 0), 0.02, 0.11, 0.22, TOYS[(k / 2) % 6], Basis.IDENTITY, 8)
	for h: float in [0.55, 1.25]:
		for k in range(6, n - 1, 2):
			_pole((edge.call(k, into, ramp_y(float(k) / n)) as Vector3) + Vector3(0, h, 0), (edge.call(k + 2, into, ramp_y(float(k + 2) / n)) as Vector3) + Vector3(0, h, 0), 0.1, C_CORD)

# --- Slide and painting paper ------------------------------------------------------------------------

static func slide_y(x: float) -> float:
	var length := SLIDE_LONG.y - SLIDE_LONG.x
	var soft := 5.0
	var fall := BED_Y / (length - soft)
	var d := clampf(x - SLIDE_LONG.x, 0.0, length)
	if d < soft:
		return BED_Y - fall * d * d / (2.0 * soft)
	if d > length - soft:
		return fall * pow(length - d, 2.0) / (2.0 * soft)
	return BED_Y - fall * (d - soft * 0.5)

func _bed_slide() -> void:
	var deck := _static("SlideDeck", [&"drive", &"deck", &"camera_ceiling"])
	var faces := PackedVector3Array()
	var rails := PackedVector3Array()
	var n := 44
	var solid_from := 0.0
	for k in n:
		var a := lerpf(SLIDE_LONG.x, SLIDE_LONG.y, float(k) / n)
		var b := lerpf(SLIDE_LONG.x, SLIDE_LONG.y, float(k + 1) / n)
		var ya := slide_y(a) + 0.02
		var yb := slide_y(b) + 0.02
		var v: Array[Vector3] = [Vector3(a, ya, SLIDE_Z.x), Vector3(b, yb, SLIDE_Z.x), Vector3(b, yb, SLIDE_Z.y), Vector3(a, ya, SLIDE_Z.y)]
		var up := Vector3(ya - yb, b - a, 0).normalized()
		_quad_into(_parts, v[0], v[1], v[2], v[3], up, C_YELLOW if k % 6 < 3 else Color("ffd84a"))
		faces.append_array(_up_faces(v))
		var under := Vector3.DOWN * 0.35
		_quad_into(_parts, v[0] + under, v[1] + under, v[2] + under, v[3] + under, Vector3.DOWN, Color("e8a80a"))
		var turn := Basis(Vector3.BACK, -atan2(ya - yb, b - a))
		var long := Vector2(b - a, ya - yb).length()
		for s: float in [-1.0, 1.0]:
			var z := SLIDE_Z.x - 0.2 if s < 0.0 else SLIDE_Z.y + 0.2
			var mid := Vector3((a + b) * 0.5, (ya + yb) * 0.5, z)
			_parts.box(mid + Vector3(0, 0.4, 0), Vector3(long + 0.12, 1.5, 0.4), C_RED, turn)
			_parts.cylinder(mid + Vector3(0, 1.2, 0), 0.34, 0.34, long + 0.1, C_RED, turn * Basis(Vector3.BACK, PI * 0.5), 12)
			rails.append_array(PackedVector3Array([Vector3(a, maxf(ya - 0.4, 0), z), Vector3(b, maxf(yb - 0.4, 0), z), Vector3(b, yb + 1.4, z),
				Vector3(a, maxf(ya - 0.4, 0), z), Vector3(b, yb + 1.4, z), Vector3(a, ya + 1.4, z)]))
		if ya < 4.7 and solid_from == 0.0:
			solid_from = a
	_hit_faces(deck, faces)
	_hit_faces(solids, rails, true)
	# Solid below its low end, dressed with blue boards; two legs under the high part.
	var points := PackedVector3Array()
	var last := SLIDE_LONG.y - 3.0
	for z: float in [SLIDE_Z.x - 0.3, SLIDE_Z.y + 0.3]:
		points.append_array([Vector3(solid_from, 0, z), Vector3(last, 0, z), Vector3(solid_from, slide_y(solid_from) - 0.1, z), Vector3(last, maxf(slide_y(last) - 0.1, 0.05), z)])
		for k in int(last + 1.0 - solid_from):
			var x := solid_from + 0.5 + k
			var h := slide_y(x) - 0.2
			if h > 0.15:
				_parts.box(Vector3(x, h * 0.5, z), Vector3(0.94, h, 0.3), Surf.of(C_BLUE if k % 2 else Color("4b95f2"), Surf.PAINTED))
		_pole(Vector3(-13.0, 0, z), Vector3(-13.0, slide_y(-13.0) - 0.3, z), 0.36, C_BLUE)
		_hit_round(Vector2(-13.0, z), 0.45, 5.5)
	_hit_hull(points)
	_parts.box(Vector3(solid_from, slide_y(solid_from) * 0.5 - 0.1, (SLIDE_Z.x + SLIDE_Z.y) * 0.5), Vector3(0.3, slide_y(solid_from) - 0.3, SLIDE_Z.y - SLIDE_Z.x + 0.6), Surf.of(C_BLUE, Surf.PAINTED))

## The big sheet, what is painted on it already, five paint pots poured out in front of it.
func _paper() -> void:
	var p := PAPER
	_flat_rect(Rect2(p.position - Vector2(0.5, 0.5), p.size + Vector2(1.0, 1.0)), 0.012, Surf.of(Color("d8c4a0"), Surf.PAPER))
	_flat_rect(p, 0.022, Surf.of(Color("fffdf4"), Surf.PAPER))
	for corner: Vector2 in [p.position, Vector2(p.end.x, p.position.y), p.end, Vector2(p.position.x, p.end.y)]:
		var c := corner + (p.get_center() - corner).normalized() * 0.7
		_parts.box(Vector3(c.x, 0.03, c.y), Vector3(3.0, 0.03, 1.1), Surf.of(Color("8fd0ff"), Surf.PAPER), Basis(Vector3.UP, 0.8 if (corner - p.get_center()).x * (corner - p.get_center()).y > 0.0 else -0.8))
	# A child's drawing, strokes of crayon: a house, a sun, three people, a flower.
	var stroke := func(points: Array, color: Color, wide: float) -> void:
		for k in points.size() - 1:
			var a: Vector2 = points[k]
			var b: Vector2 = points[k + 1]
			var side := (b - a).normalized().orthogonal() * wide * 0.5
			var long := (b - a).normalized() * wide * 0.3
			_flat_poly(PackedVector2Array([a - long - side, b + long - side, b + long + side, a - long + side]), 0.028 + 0.0004 * (k % 5), Surf.of(color, Surf.PAPER))
	var o := p.position
	stroke.call([o + Vector2(12, 12), o + Vector2(12, 6.4), o + Vector2(15.2, 3.2), o + Vector2(18.4, 6.4), o + Vector2(18.4, 12), o + Vector2(12, 12)], Color("c0392b"), 0.34)
	stroke.call([o + Vector2(12, 6.4), o + Vector2(18.4, 6.4)], Color("c0392b"), 0.34)
	stroke.call([o + Vector2(14.4, 12), o + Vector2(14.4, 9), o + Vector2(16, 9), o + Vector2(16, 12)], Color("8a4b2a"), 0.3)
	var sun := []
	for k in 17:
		sun.append(o + Vector2(20.6, 3.0) + Vector2.from_angle(TAU * k / 16.0) * 1.3)
	stroke.call(sun, Color("f5a800"), 0.36)
	for k in 8:
		stroke.call([o + Vector2(20.6, 3.0) + Vector2.from_angle(TAU * k / 8.0) * 1.8, o + Vector2(20.6, 3.0) + Vector2.from_angle(TAU * k / 8.0) * 2.6], Color("f5a800"), 0.3)
	for who: Array in [[5.0, 1.25, Color("1f7fe0")], [7.4, 0.8, Color("2fa84a")], [9.6, 1.15, Color("e0509a")]]:
		var foot := o + Vector2(who[0], 17.4)
		var k: float = who[1]
		var c: Color = who[2]
		var head := []
		for j in 13:
			head.append(foot + Vector2(0, -5.6 * k) + Vector2.from_angle(TAU * j / 12.0) * 0.9 * k)
		stroke.call(head, c, 0.26)
		stroke.call([foot + Vector2(0, -4.7 * k), foot + Vector2(0, -2.0 * k)], c, 0.28)
		stroke.call([foot + Vector2(-1.4 * k, -3.6 * k), foot + Vector2(1.4 * k, -3.6 * k)], c, 0.26)
		stroke.call([foot + Vector2(-1.0 * k, 0), foot + Vector2(0, -2.0 * k), foot + Vector2(1.0 * k, 0)], c, 0.26)
		stroke.call([foot + Vector2(-0.4 * k, -5.3 * k), foot + Vector2(0, -5.1 * k), foot + Vector2(0.4 * k, -5.3 * k)], c, 0.16)
	for k in 6:
		stroke.call([o + Vector2(2.0 + k * 3.6, 19.6), o + Vector2(3.0 + k * 3.6, 18.8), o + Vector2(3.8 + k * 3.6, 19.8), o + Vector2(5.0 + k * 3.6, 19.0)], Color("3fae4a"), 0.3)
	# The paints.
	play.paper = PAPER
	for k in PAINTS.size():
		var c: Vector2 = PAINTS[k]
		var color: Color = PAINT_COLORS[k]
		play.paints.append(Vector3(c.x, 0, c.y))
		play.paint_colors.append(color)
		var blob := PackedVector2Array()
		for j in 36:
			var a := TAU * j / 36.0
			blob.append(c + Vector2.from_angle(a) * (1.55 + 0.28 * sin(a * 3.0 + k) + 0.16 * sin(a * 5.0 + k * 2.0)))
		_flat_poly(blob, 0.045 + 0.002 * k, color)
		for j in 3:
			_flat_poly(_disc(c + Vector2.from_angle(k * 1.3 + j * 2.1) * (2.2 + 0.2 * j), Vector2.ONE * (0.18 + 0.08 * j), 12), 0.046, color)
	for spec: Array in [[Vector2(12.4, -47.2), 0], [Vector2(13.6, -49.6), 1], [Vector2(10.2, -48.8), 2]]:
		var c: Vector2 = spec[0]
		var color: Color = PAINT_COLORS[spec[1]]
		_parts.cylinder(Vector3(c.x, 1.0, c.y), 0.95, 0.95, 2.0, C_WHITE_PLASTIC, Basis.IDENTITY, 28)
		_parts.cylinder(Vector3(c.x, 1.0, c.y), 0.97, 0.97, 1.1, color, Basis.IDENTITY, 28)
		_parts.cylinder(Vector3(c.x, 2.02, c.y), 0.82, 0.82, 0.05, color, Basis.IDENTITY, 28)
		_hit_round(c, 1.1, 3.0)
	# A glass of water with two brushes, crayons beside the sheet.
	var glass := Vector3(37.0, 0, -50.2)
	_parts.cylinder(glass + Vector3(0, 1.5, 0), 1.3, 1.1, 3.0, Color("a8d8f0"), Basis.IDENTITY, 28)
	_parts.cylinder(glass + Vector3(0, 2.9, 0), 1.18, 1.18, 0.1, Color("7a9be0"), Basis.IDENTITY, 28)
	for s: Array in [[Vector3(0.7, 6.4, 0.4), C_RED], [Vector3(-0.9, 6.0, 0.2), C_BLUE]]:
		_pole(glass + Vector3(0, 1.0, 0), glass + (s[0] as Vector3), 0.16, Surf.of(s[1], Surf.PAINTED))
		_parts.ball(glass + (s[0] as Vector3) * 1.09, Vector3(0.24, 0.62, 0.24), Color("5a3a22"))
	_hit_round(Vector2(37.0, -50.2), 1.5, 5.0)
	for c: Array in [[Vector3(22.0, 0.42, -50.4), 0.2, 0], [Vector3(27.6, 0.42, -50.2), -0.3, 1], [Vector3(32.0, 0.42, -50.6), 0.1, 3], [Vector3(42.7, 0.42, -26.2), 1.6, 4]]:   # none before the picture door at z -38
		_crayon(c[0], c[1], TOYS[c[2]])

# --- Play rug, railway -------------------------------------------------------------------------------

## The street round the rug as a closed line (rounded corners), one point per `step` metres.
static func loop_line(step := 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var c := LOOP.get_center()
	var h := LOOP.size * 0.5
	for corner in 4:
		var a0 := PI * 0.5 * corner
		var mid := c + Vector2((h.x - LOOP_R) * (1.0 if corner in [0, 3] else -1.0), (h.y - LOOP_R) * (1.0 if corner < 2 else -1.0))
		for k in 9:
			pts.append(mid + Vector2.from_angle(a0 + PI * 0.5 * k / 8.0) * LOOP_R)
	pts.append(pts[0])
	var out := PackedVector2Array()
	for k in pts.size() - 1:
		var n := maxi(1, roundi(pts[k].distance_to(pts[k + 1]) / step))
		for j in n:
			out.append(pts[k].lerp(pts[k + 1], float(j) / n))
	return out

func _rug() -> void:
	var green := Surf.of(Color("63b552"), Surf.WOOL)
	var grey := Surf.of(Color("8a93a3"), Surf.WOOL)
	var white := Surf.of(Color("fbf7ea"), Surf.WOOL)
	_flat_rect(Rect2(RUG.position - Vector2(0.8, 0.8), RUG.size + Vector2(1.6, 1.6)), 0.012, Surf.of(Color("2f6fc8"), Surf.WOOL))
	_flat_rect(RUG, 0.018, green)
	for k in 26:   # lighter patches of lawn
		var c := Vector2(_rng.randf_range(RUG.position.x + 2, RUG.end.x - 2), _rng.randf_range(RUG.position.y + 2, RUG.end.y - 2))
		_flat_poly(_disc(c, Vector2(_rng.randf_range(0.6, 1.7), _rng.randf_range(0.5, 1.2)), 14), 0.021, Surf.of(Color("7cc863"), Surf.WOOL))
	var half := 2.6
	var line := loop_line()
	line.append(line[0])
	var band := func(a: Vector2, b: Vector2, na: Vector2, nb: Vector2, d0: float, d1: float, y: float, color: Color) -> void:
		var q: Array[Vector2] = [a + na * d0, a + na * d1, b + nb * d1, b + nb * d0]
		_quad_into(_parts, Vector3(q[0].x, y, q[0].y), Vector3(q[1].x, y, q[1].y), Vector3(q[2].x, y, q[2].y), Vector3(q[3].x, y, q[3].y), Vector3.UP, color)
	var normal := func(k: int) -> Vector2:
		var m := line.size() - 1
		return (line[(k + 1) % m] - line[(k - 1 + m) % m]).normalized().orthogonal()
	for k in line.size() - 1:
		var na: Vector2 = normal.call(k)
		var nb: Vector2 = normal.call((k + 1) % (line.size() - 1))
		band.call(line[k], line[k + 1], na, nb, -half - 0.3, half + 0.3, 0.026, white)
		band.call(line[k], line[k + 1], na, nb, -half, half, 0.032, grey)
		if k % 5 < 3:
			band.call(line[k], line[k + 1], na, nb, -0.13, 0.13, 0.042, white)
	var c := LOOP.get_center()
	for cross: Array in [[Vector2(c.x, LOOP.position.y + half), Vector2(c.x, LOOP.end.y - half)], [Vector2(LOOP.position.x + half, c.y), Vector2(LOOP.end.x - half, c.y)]]:
		var a: Vector2 = cross[0]
		var b: Vector2 = cross[1]
		var na := (b - a).normalized().orthogonal()
		band.call(a, b, na, na, -half - 0.3, half + 0.3, 0.024, white)
		band.call(a, b, na, na, -half, half, 0.036, grey)
		var long := a.distance_to(b)
		for k in int(long / 2.5):
			var u0 := (k + 0.2) * 2.5 / long
			var p := a.lerp(b, u0)
			if p.distance_to(c) > 4.4:
				band.call(p, a.lerp(b, minf(u0 + 1.4 / long, 1.0)), na, na, -0.13, 0.13, 0.044, white)
		for s: float in [-1.0, 1.0]:   # zebra crossings before the middle
			for k in 6:
				var at := c + (b - a).normalized() * s * 3.8
				band.call(at + na * (-2.1 + k * 0.84) - (b - a).normalized() * 0.65, at + na * (-2.1 + k * 0.84) + (b - a).normalized() * 0.65, na, na, -0.22, 0.22, 0.046, white)
	# Four blocks: houses, a pond, a park, the fire station.
	var blocks := [Vector2(c.x - 6.0, c.y - 5.75), Vector2(c.x + 6.0, c.y - 5.75), Vector2(c.x - 6.0, c.y + 5.75), Vector2(c.x + 6.0, c.y + 5.75)]
	_rug_house(blocks[0] + Vector2(-0.6, 0.0), 3.6, 0)
	_rug_house(blocks[1] + Vector2(0.5, 0.3), 3.8, 3)
	_rug_house(blocks[3] + Vector2(0.4, -0.2), 3.6, 1)
	_flat_poly(_disc(blocks[2], Vector2(2.7, 2.2)), 0.04, Surf.of(Color("4aa8dc"), Surf.WOOL))
	_parts.ball(Vector3(blocks[2].x + 0.4, 0.3, blocks[2].y), Vector3(0.7, 0.42, 0.95), C_YELLOW)
	_parts.ball(Vector3(blocks[2].x + 0.4, 0.95, blocks[2].y + 0.5), Vector3.ONE * 0.46, C_YELLOW)
	_parts.ball(Vector3(blocks[2].x + 0.4, 0.9, blocks[2].y + 1.0), Vector3(0.2, 0.1, 0.24), C_ORANGE)
	for t: Array in [[blocks[2] + Vector2(-2.9, -2.3), 3.8], [blocks[2] + Vector2(3.0, 2.4), 3.2], [blocks[0] + Vector2(2.5, 2.4), 3.0], [blocks[1] + Vector2(-2.6, -2.3), 3.4], [blocks[3] + Vector2(-2.7, 2.4), 3.2],
			[Vector2(-9.0, -18.0), 3.6], [Vector2(21.2, -18.2), 3.4], [Vector2(-9.2, 11.2), 3.4], [Vector2(21.0, 11.0), 3.8]]:
		var at: Vector2 = t[0]
		_wood_tree(Vector3(at.x, 0.02, at.y), t[1])
		_hit_round(at, 0.5, 3.0)
	life.street = line

func _rug_house(at: Vector2, size: float, k: int) -> void:
	_house(Vector3(at.x, 0.02, at.y), size, TOYS[k], TOYS[(k + 3) % 6])
	_hit_box(Vector3(at.x, size * 0.5, at.y), Vector3(size + 0.2, size, size))

func _railroad() -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.4
	var m := RAIL.size()
	for k in m + 1:
		var p: Vector2 = RAIL[k % m]
		var handle: Vector2 = (RAIL[(k + 1) % m] - RAIL[(k - 1 + m) % m]) / 6.0
		curve.add_point(Vector3(p.x, 0, p.y), Vector3(-handle.x, 0, -handle.y), Vector3(handle.x, 0, handle.y))
	var length := curve.get_baked_length()
	var n := int(length / 0.8)
	var dark := Surf.of(Color("dca962"), Surf.WOOD_X)
	for k in n:
		var a := curve.sample_baked(length * k / n)
		var b := curve.sample_baked(length * (k + 1) / n)
		var turn := Basis(Vector3.UP, atan2((b - a).x, (b - a).z))
		var long := a.distance_to(b) + 0.06
		var wood := C_BEECH if (k / 8) % 2 == 0 else dark
		# A flat wooden track with two grooves, low enough to drive over.
		for part: Array in [[0.0, 0.94, 0.17], [-1.05, 0.5, 0.17], [1.05, 0.5, 0.17], [0.0, 2.4, 0.09]]:
			_parts.box((a + b) * 0.5 + turn * Vector3(part[0], float(part[2]) * 0.5, 0), Vector3(part[1], part[2], long), wood, turn)
	var train := TownTrain.new()
	train.name = "Train"
	train.rail = curve
	_root.add_child(train)
	train.owner = _root
	print("  railway: %.0f m" % length)

# --- The doll house ------------------------------------------------------------------------------------

## Open to the west. Ground floor to drive into: kitchen in the north, bathroom in the south.
func _doll_house() -> void:
	var a := HOUSE.position
	var b := HOUSE.end
	var mid := HOUSE.get_center().y
	var pink := Surf.of(Color("ffb3c8"), Surf.PAINTED)
	var body := _static("DollHouseFloor", [&"camera_ceiling"])
	var wall := func(p: Vector3, q: Vector3, color: Color) -> void:
		_span(p, q, color)
		_hit_box((p + q) * 0.5, (q - p).abs())
	# Side walls, middle wall (open in front), back wall papers.
	for z: float in [a.y, b.y - 0.8]:
		wall.call(Vector3(a.x, 0, z), Vector3(b.x, HOUSE_WALL, z + 0.8), pink)
		_span(Vector3(a.x - 0.35, 0, z - 0.25), Vector3(a.x + 0.35, HOUSE_WALL, z + 1.05), C_SNOW, 0.12)
	wall.call(Vector3(b.x - 7.0, 0, mid - 0.3), Vector3(b.x, HOUSE_WALL, mid + 0.3), C_SNOW)
	_span(Vector3(b.x - 0.35, 0, a.y), Vector3(b.x, HOUSE_FLOOR, mid), Surf.of(Color("fff0b8"), Surf.PAPER))
	_span(Vector3(b.x - 0.35, 0, mid), Vector3(b.x, HOUSE_FLOOR, b.y), Surf.of(Color("bdeaf0"), Surf.CERAMIC))
	_span(Vector3(b.x - 0.35, HOUSE_FLOOR, a.y), Vector3(b.x, HOUSE_WALL, mid), Surf.of(Color("d8c8ff"), Surf.PAPER))
	_span(Vector3(b.x - 0.35, HOUSE_FLOOR, mid), Vector3(b.x, HOUSE_WALL, b.y), Surf.of(Color("c8f0c0"), Surf.PAPER))
	# Outside, on both side walls: painted windows with shutters and flower boxes, a white band between the floors.
	for s: float in [-1.0, 1.0]:
		var face := a.y if s < 0.0 else b.y
		_span(Vector3(a.x, HOUSE_FLOOR - 0.1, face - 0.1), Vector3(b.x, HOUSE_FLOOR + 0.7, face + 0.1 + 0.0), C_SNOW)
		for spot: Array in [[a.x + 4.4, 4.8], [a.x + 11.0, 4.8], [a.x + 4.4, 13.2], [a.x + 11.0, 13.2]]:
			var c := Vector3(spot[0], spot[1], face)
			var out := func(x: float, y: float, z: float) -> Vector3: return c + Vector3(x, y, z * s)
			_parts.box(out.call(0, 0, 0.08), Vector3(3.3, 4.1, 0.3), C_SNOW)
			_parts.box(out.call(0, 0, 0.18), Vector3(2.7, 3.5, 0.2), Surf.of(Color("a8deff"), Surf.CERAMIC))
			_parts.box(out.call(0, 0, 0.26), Vector3(0.22, 3.5, 0.16), C_SNOW)
			_parts.box(out.call(0, 0.3, 0.26), Vector3(2.7, 0.22, 0.16), C_SNOW)
			for side: float in [-1.0, 1.0]:
				_parts.box(out.call(side * 2.2, 0, 0.12), Vector3(1.0, 3.9, 0.28), Surf.of(Color("7fc8f0"), Surf.PAINTED))
				for k in 5:
					_parts.box(out.call(side * 2.2, -1.4 + k * 0.7, 0.28), Vector3(0.74, 0.3, 0.1), Surf.of(Color("a4dcf8"), Surf.PAINTED))
			_parts.box(out.call(0, -2.4, 0.5), Vector3(3.6, 0.7, 0.9), Surf.of(Color("e6b878"), Surf.WOOD_X))
			for k in 6:
				_parts.ball(out.call(-1.5 + k * 0.6, -1.85 + 0.12 * (k % 2), 0.55), Vector3.ONE * 0.34, [Color("ff5a7a"), Color("ffd21e"), Color("ffffff")][k % 3])
				_parts.ball(out.call(-1.35 + k * 0.6, -2.05, 0.75), Vector3(0.3, 0.2, 0.2), Color("5fb83f"))
	# Floors: kitchen checks, bathroom tiles, a rug's edge at the door.
	for ix in 7:
		for iz in 11:
			var size := 2.2
			var r := Rect2(a.x + ix * size, a.y + 0.8 + iz * 2.127, size - 0.03, 2.1)
			var kitchen := r.get_center().y < mid
			_flat_rect(r, 0.02, Surf.of(([Color("ffffff"), Color("ff8a7a")] if kitchen else [Color("e8fbff"), Color("5fc4d8")])[(ix + iz) % 2], Surf.CERAMIC))
	# The first floor: a slab (the camera stays below it), white front edge, posts.
	var slab := Vector3(b.x - a.x, 0.7, b.y - a.y)
	_parts.box(Vector3((a.x + b.x) * 0.5, HOUSE_FLOOR + 0.35, mid), slab, C_BEDWOOD)
	_hit_box(Vector3((a.x + b.x) * 0.5, HOUSE_FLOOR + 0.35, mid), slab, Basis.IDENTITY, body)
	_span(Vector3(a.x - 0.4, HOUSE_FLOOR - 0.3, a.y - 0.2), Vector3(a.x + 0.3, HOUSE_FLOOR + 1.0, b.y + 0.2), C_SNOW, 0.15)
	_span(Vector3(a.x - 0.2, HOUSE_WALL, a.y - 0.2), Vector3(b.x, HOUSE_WALL + 0.8, b.y + 0.2), C_SNOW)
	# The roof: two slopes with round shingles, a gable with a heart window, a chimney.
	var ridge := HOUSE_WALL + 10.5
	var half := (b.y - a.y) * 0.5 + 1.6
	for s: float in [-1.0, 1.0]:
		var low := Vector3((a.x + b.x) * 0.5, HOUSE_WALL + 0.4, mid + s * half)
		var top := Vector3((a.x + b.x) * 0.5, ridge, mid)
		var slope := top - low
		var turn := Basis(Vector3.RIGHT, Vector3(0, slope.z * -s, slope.y * s).normalized() * 1.0, slope.normalized())
		var up := slope.normalized().cross(Vector3.RIGHT)
		up = -up if up.y < 0.0 else up
		turn = Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
		_parts.box((low + top) * 0.5, Vector3(b.x - a.x + 1.6, 0.5, slope.length()), Surf.of(Color("e8506a"), Surf.PAINTED), turn)
		for row in 9:
			for k in 9:
				var p := low.lerp(top, (row + 0.35) / 9.0) + up * 0.3
				p.x = a.x - 0.2 + (k + (0.5 if row % 2 else 0.0)) * 1.95
				_parts.cylinder(p, 1.0, 1.0, 0.16, Surf.of(Color("f0607a") if (row + k) % 3 else Color("ff7a8f"), Surf.PAINTED), turn, 14)
	_pole(Vector3(a.x - 0.8, ridge, mid), Vector3(b.x, ridge, mid), 0.5, C_SNOW)
	var gable := PackedVector3Array([Vector3(b.x - 0.6, HOUSE_WALL, a.y), Vector3(b.x - 0.6, HOUSE_WALL, b.y), Vector3(b.x - 0.6, ridge, mid)])
	_tri(gable[0], gable[1], gable[2], Vector3.LEFT, Surf.of(Color("ffe0ea"), Surf.PAPER))
	_span(Vector3(b.x - 5.6, ridge - 6.0, b.y - 6.6), Vector3(b.x - 3.0, ridge + 1.6, b.y - 4.0), Surf.of(Color("c96a4a"), Surf.PAINTED))
	_span(Vector3(b.x - 5.9, ridge + 1.4, b.y - 6.9), Vector3(b.x - 2.7, ridge + 2.0, b.y - 3.7), C_SNOW)
	_doll_kitchen(b.x, a.y + 0.8, mid - 0.3)
	_doll_bath(b.x, mid + 0.3, b.y - 0.8)
	_doll_upstairs(b.x, a.y + 0.8, mid - 0.3, mid + 0.3, b.y - 0.8)
	life.house_lights = PackedVector3Array([Vector3(a.x + 7.0, HOUSE_FLOOR - 1.2, (a.y + mid) * 0.5), Vector3(a.x + 7.0, HOUSE_FLOOR - 1.2, (b.y + mid) * 0.5),
		Vector3(a.x + 7.0, HOUSE_WALL - 1.2, (a.y + mid) * 0.5), Vector3(a.x + 7.0, HOUSE_WALL - 1.2, (b.y + mid) * 0.5)])
	for p in life.house_lights:
		_pole(p + Vector3(0, 0.2, 0), p + Vector3(0, 1.2, 0), 0.08, C_GOLD)

func _doll_kitchen(back: float, z0: float, z1: float) -> void:
	var red := Surf.of(Color("e8483f"), Surf.PAINTED)
	_span(Vector3(back - 3.4, 0.2, z0), Vector3(back - 0.3, 3.0, z0 + 9.0), C_SNOW, 0.12)
	_span(Vector3(back - 3.6, 3.0, z0), Vector3(back - 0.3, 3.3, z0 + 9.0), C_BEECH, 0.08)
	_hit_box(Vector3(back - 1.8, 2.0, z0 + 4.5), Vector3(3.8, 4.0, 9.2))
	for k in 3:
		_span(Vector3(back - 3.5, 0.6, z0 + 0.3 + k * 3.0), Vector3(back - 3.36, 2.7, z0 + 2.7 + k * 3.0), red, 0.05)
		_parts.ball(Vector3(back - 3.62, 2.2, z0 + 2.3 + k * 3.0), Vector3.ONE * 0.16, C_GOLD)
	for p: Vector2 in [Vector2(-2.6, 0.9), Vector2(-1.3, 0.9), Vector2(-2.6, 2.2), Vector2(-1.3, 2.2)]:   # stove
		_parts.cylinder(Vector3(back + p.x, 3.33, z0 + p.y), 0.5, 0.5, 0.06, C_BLACK_SOFT, Basis.IDENTITY, 18)
	_parts.cylinder(Vector3(back - 2.6, 3.85, z0 + 0.9), 0.6, 0.55, 0.9, Surf.of(C_BLUE, Surf.PAINTED), Basis.IDENTITY, 20)   # pot
	_parts.cylinder(Vector3(back - 2.6, 4.36, z0 + 0.9), 0.1, 0.62, 0.16, Surf.of(C_BLUE, Surf.PAINTED), Basis.IDENTITY, 20)
	_span(Vector3(back - 2.8, 3.2, z0 + 4.0), Vector3(back - 1.0, 3.36, z0 + 6.0), C_STEEL)    # sink with tap
	_pole(Vector3(back - 0.9, 3.3, z0 + 5.0), Vector3(back - 0.9, 4.6, z0 + 5.0), 0.1, C_STEEL)
	_pole(Vector3(back - 0.9, 4.6, z0 + 5.0), Vector3(back - 1.8, 4.5, z0 + 5.0), 0.1, C_STEEL)
	_span(Vector3(back - 2.0, 5.2, z0 + 0.2), Vector3(back - 0.3, 7.6, z0 + 6.0), C_SNOW, 0.1)  # wall cupboard
	for k in 2:
		_span(Vector3(back - 2.12, 5.4, z0 + 0.4 + k * 2.9), Vector3(back - 1.98, 7.4, z0 + 2.9 + k * 2.9), red, 0.05)
	_span(Vector3(back - 3.4, 0.1, z0 + 9.2), Vector3(back - 0.3, 6.8, z0 + 11.6), Surf.of(Color("8fd8e8"), Surf.PAINTED), 0.3)  # fridge
	_pole(Vector3(back - 3.55, 3.2, z0 + 9.6), Vector3(back - 3.55, 4.6, z0 + 9.6), 0.09, C_STEEL)
	_hit_box(Vector3(back - 1.8, 3.4, z0 + 10.4), Vector3(3.6, 6.8, 2.5))
	for k in 3:
		_star_on_wall(Vector3(back - 3.48, 5.0 - k * 0.8, z0 + 10.6 + 0.3 * (k % 2)), 0.26, TOYS[k], Basis(Vector3.UP, -PI * 0.5))

func _doll_bath(back: float, z0: float, z1: float) -> void:
	var tub := Vector3(back - 3.2, 0, z1 - 2.4)
	_parts.add(BevelBox.arrays(Vector3(5.8, 2.0, 3.6), 0.8, 4), Transform3D(Basis.IDENTITY, tub + Vector3(0, 1.3, 0)), C_PLATE)
	_parts.add(BevelBox.arrays(Vector3(4.9, 0.3, 2.7), 0.14, 3), Transform3D(Basis.IDENTITY, tub + Vector3(0, 2.24, 0)), Color("8fdcf5"))
	for k in 16:
		_parts.ball(tub + Vector3(-1.9 + (k % 6) * 0.72, 2.45 + 0.16 * (k % 3), -0.9 + (k / 6) * 0.8), Vector3.ONE * (0.32 + 0.09 * (k % 4)), Color("ffffff"))
	_parts.ball(tub + Vector3(1.6, 2.7, 0.2), Vector3(0.42, 0.34, 0.56), C_YELLOW)
	_parts.ball(tub + Vector3(1.6, 3.12, 0.48), Vector3.ONE * 0.3, C_YELLOW)
	_parts.ball(tub + Vector3(1.6, 3.08, 0.8), Vector3(0.13, 0.07, 0.16), C_ORANGE)
	_hit_box(tub + Vector3(0, 1.8, 0), Vector3(6.2, 3.6, 4.2))
	# Basin, mirror, toothpaste.
	var at := Vector3(back - 1.6, 0, z0 + 2.6)
	_parts.cylinder(at + Vector3(0, 1.4, 0), 0.4, 0.6, 2.8, C_PLATE, Basis.IDENTITY, 20)
	_parts.add(BevelBox.arrays(Vector3(2.6, 0.8, 3.4), 0.36, 4), Transform3D(Basis.IDENTITY, at + Vector3(0, 3.1, 0)), C_PLATE)
	_pole(at + Vector3(0.9, 3.4, 0), at + Vector3(0.9, 4.2, 0), 0.1, C_STEEL)
	_pole(at + Vector3(0.9, 4.2, 0), at + Vector3(0.2, 4.1, 0), 0.1, C_STEEL)
	_span(Vector3(back - 0.6, 4.4, at.z - 1.6), Vector3(back - 0.34, 7.6, at.z + 1.6), C_GOLD, 0.1)
	_span(Vector3(back - 0.68, 4.7, at.z - 1.3), Vector3(back - 0.56, 7.3, at.z + 1.3), Surf.of(Color("dff4ff"), Surf.METAL))
	_hit_box(at + Vector3(0, 1.9, 0), Vector3(2.9, 3.8, 3.6))
	_flat_poly(_disc(Vector2(back - 8.6, z1 - 3.4), Vector2(2.6, 1.9), 26), 0.03, Surf.of(Color("ff9ac0"), Surf.WOOL))

func _doll_upstairs(back: float, z0: float, z1: float, z2: float, z3: float) -> void:
	var y := HOUSE_FLOOR + 0.7
	# Bedroom: bed, wardrobe, a doll jumping on the bed.
	_span(Vector3(back - 7.4, y + 0.4, z0 + 0.6), Vector3(back - 0.6, y + 1.8, z0 + 4.6), Surf.of(Color("b088f0"), Surf.PAINTED), 0.15)
	_cushion(Vector3(back - 4.4, y + 2.1, z0 + 2.6), Vector3(6.4, 0.9, 3.7), Color("ffe08a"))
	_cushion(Vector3(back - 1.8, y + 2.7, z0 + 2.6), Vector3(1.9, 0.9, 2.9), Color("ffffff"), Basis(Vector3.BACK, 0.3))
	_span(Vector3(back - 0.8, y, z0 + 0.6), Vector3(back - 0.35, y + 4.2, z0 + 4.6), Surf.of(Color("b088f0"), Surf.PAINTED), 0.2)
	_span(Vector3(back - 3.2, y, z1 - 4.2), Vector3(back - 0.4, y + 6.4, z1 - 0.2), C_SNOW, 0.12)
	for s: float in [-1.0, 1.0]:
		_span(Vector3(back - 3.3, y + 0.4, z1 - 2.2 + s * 0.1), Vector3(back - 3.18, y + 6.0, z1 - 2.2 + s * 1.8), Surf.of(Color("ffb3c8"), Surf.PAINTED), 0.05)
		_parts.ball(Vector3(back - 3.4, y + 3.2, z1 - 2.2 + s * 0.4), Vector3.ONE * 0.15, C_GOLD)
	_flat_poly(_disc(Vector2(back - 8.4, z0 + 7.0), Vector2(3.0, 2.6), 26), y + 0.02, Surf.of(Color("8fd0ff"), Surf.WOOL))
	_toy("bauarbeiterin", Vector3(back - 5.6, y + 2.5, z0 + 2.6), 3.2, -PI * 0.5, ToyMotion.Kind.HOP, 0.7, 0.9)
	# Living room: sofa, table, television, a plant.
	_cushion(Vector3(back - 1.8, y + 0.9, z2 + 4.0), Vector3(2.8, 1.7, 6.0), Color("ff8a5a"))
	_cushion(Vector3(back - 0.8, y + 2.2, z2 + 4.0), Vector3(1.0, 2.8, 6.0), Color("ff7a4a"))
	for z: float in [1.0, 7.0]:
		_cushion(Vector3(back - 1.8, y + 1.5, z2 + z), Vector3(2.9, 2.0, 0.8), Color("ff7a4a"))
	_parts.cylinder(Vector3(back - 6.0, y + 1.3, z2 + 4.0), 1.5, 1.5, 0.24, C_BEECH, Basis.IDENTITY, 28)
	_parts.cylinder(Vector3(back - 6.0, y + 0.6, z2 + 4.0), 0.2, 0.3, 1.2, C_BEECH_DARK, Basis.IDENTITY, 14)
	_parts.cylinder(Vector3(back - 6.0, y + 1.7, z2 + 4.0), 0.4, 0.34, 0.6, C_PLATE, Basis.IDENTITY, 18)
	_flower_pot(Vector3(back - 2.0, y, z3 - 1.6), 0.8, 3.0, Color("1f9ea8"))
	_toy("katze", Vector3(back - 1.9, y + 1.7, z2 + 4.4), 2.4, -PI * 0.5, ToyMotion.Kind.ROCK, 0.05, 0.4)
	_toy("junge", Vector3(back - 9.0, y, z2 + 6.8), 3.4, -PI * 0.5 + 0.3, ToyMotion.Kind.HOP, 0.3, 0.7)
	for w: Array in [[z0 + 7.2, y + 4.6], [z2 + 9.4, y + 4.4]]:   # little pictures
		_span(Vector3(back - 0.5, float(w[1]) - 1.0, float(w[0]) - 1.2), Vector3(back - 0.32, float(w[1]) + 1.0, float(w[0]) + 1.2), C_GOLD, 0.05)
		_span(Vector3(back - 0.56, float(w[1]) - 0.8, float(w[0]) - 1.0), Vector3(back - 0.48, float(w[1]) + 0.8, float(w[0]) + 1.0), Color("7ec8f0"))
	# In the attic: a trunk and somebody who looks out.
	_span(Vector3(back - 6.0, HOUSE_WALL + 0.8, z1 - 3.0), Vector3(back - 2.6, HOUSE_WALL + 3.0, z1 + 1.6), Surf.of(Color("9a5a30"), Surf.WOOD_X), 0.2)
	_toy("duplojunge", Vector3(back - 9.0, HOUSE_WALL + 0.8, z2 + 0.4), 4.0, -PI * 0.5, ToyMotion.Kind.ROCK, 0.08, 0.4)

# --- Marble run, piano ----------------------------------------------------------------------------------

## The way of the marbles: down round the tower three times. The lift stands at the end.
static func marble_line() -> PackedVector3Array:
	var out := PackedVector3Array()
	var turns := 3.0
	var n := 130
	for k in n + 1:
		var u := float(k) / n
		var a := TAU * turns * u - PI * 0.5
		# A square with round corners.
		var d := Vector2.from_angle(a)
		var r := RUN_HALF / pow(pow(absf(d.x), 5.0) + pow(absf(d.y), 5.0), 0.2)
		out.append(Vector3(RUN.x + d.x * r, lerpf(RUN_TOP - 0.8, 1.6, u), RUN.y + d.y * r))
	return out

func _marble_run() -> void:
	var line := marble_line()
	life.marble_line = line
	var tones: Array[Color] = [C_BEECH, Surf.of(Color("dca962"), Surf.WOOD_X)]
	for k in line.size() - 1:
		var a := line[k]
		var b := line[k + 1]
		var z := (b - a).normalized()
		var x := Vector3.UP.cross(z).normalized()
		var turn := Basis(x, z.cross(x), z)
		var mid := (a + b) * 0.5
		var long := a.distance_to(b) + 0.05
		var wood := tones[(k / 10) % 2]
		_parts.box(mid + turn * Vector3(0, -0.62, 0), Vector3(1.9, 0.3, long), wood, turn)
		for s: float in [-1.0, 1.0]:
			_parts.box(mid + turn * Vector3(s * 0.84, -0.3, 0), Vector3(0.24, 0.6, long), wood, turn)
	# Posts carry the track, blocks in four colours at their feet.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(RUN.x + sx * 2.7, 0, RUN.y + sz * 2.7)
			_span(p + Vector3(-0.4, 0, -0.4), p + Vector3(0.4, RUN_TOP - 1.6, 0.4), Surf.of(Color("e6b878"), Surf.WOOD_Y), 0.08)
			for y: float in [4.4, 9.0, 13.4]:
				_parts.box(p + Vector3(sx * 0.75, y - 1.0, 0), Vector3(1.5, 0.4, 0.5), C_BEECH_DARK)
				_parts.box(p + Vector3(0, y - 1.0, sz * 0.75), Vector3(0.5, 0.4, 1.5), C_BEECH_DARK)
			_span(p + Vector3(-0.9, 0, -0.9), p + Vector3(0.9, 1.8, 0.9), Surf.of(TOYS[int(sx + 1.0) + int(sz * 0.5 + 0.5)], Surf.PAINTED), 0.12)
	# The tower in the middle: bells and wheels, a flag on top.
	for k in 5:
		_parts.cylinder(Vector3(RUN.x, 1.6 + k * 3.1, RUN.y), 1.5 - k * 0.1, 1.5 - k * 0.1, 2.9, Surf.of(TOYS[(k * 2 + 1) % 6], Surf.PAINTED), Basis.IDENTITY, 30)
		_parts.cylinder(Vector3(RUN.x, 3.15 + k * 3.1, RUN.y), 1.75 - k * 0.1, 1.75 - k * 0.1, 0.2, C_BEECH, Basis.IDENTITY, 30)
	_parts.cylinder(Vector3(RUN.x, RUN_TOP + 0.6, RUN.y), 0.1, 2.4, 3.0, Surf.of(C_RED, Surf.PAINTED), Basis.IDENTITY, 30)
	_flag(Vector3(RUN.x, RUN_TOP + 1.8, RUN.y), C_YELLOW)
	# The lift: two rails beside the start, a tray for the marbles below.
	var start := line[0]
	life.marble_lift = Vector2(start.x, start.z - 1.5)
	for s: float in [-1.0, 1.0]:
		_pole(Vector3(start.x + s * 1.0, 0, start.z - 1.7), Vector3(start.x + s * 1.0, RUN_TOP + 1.6, start.z - 1.7), 0.18, C_STEEL)
	_pole(Vector3(start.x - 1.0, RUN_TOP + 1.6, start.z - 1.7), Vector3(start.x + 1.0, RUN_TOP + 1.6, start.z - 1.7), 0.3, C_RED)
	_hit_box(Vector3(RUN.x, 6.0, RUN.y), Vector3(RUN_HALF * 2.0 + 2.4, 12.0, RUN_HALF * 2.0 + 2.8))

func _piano() -> void:
	var p := PIANO
	var wide := p.size.x / KEYS
	play.piano = p
	play.keys = KEYS
	_flat_rect(Rect2(p.position - Vector2(1.0, 2.6), p.size + Vector2(2.0, 3.6)), 0.014, Surf.of(Color("2b2f3c"), Surf.FOAM))
	# The strip above the keys: knobs, a screen, a note.
	for k in 9:
		_flat_poly(_disc(Vector2(p.position.x + 3.0 + k * 2.0, p.position.y - 1.2), Vector2.ONE * 0.62, 20), 0.022, TOYS[k % 6])
	_flat_rect(Rect2(p.end.x - 13.0, p.position.y - 2.0, 9.0, 1.6), 0.022, Color("9be8c0"))
	for k in 5:
		_flat_poly(_disc(Vector2(p.end.x - 11.6 + k * 1.6, p.position.y - 0.95 - 0.12 * (k % 3)), Vector2(0.24, 0.17), 12), 0.026, Color("1f5a48"))
		_flat_rect(Rect2(p.end.x - 11.44 + k * 1.6, p.position.y - 1.75 - 0.12 * (k % 3), 0.07, 0.8), 0.026, Color("1f5a48"))
	for k in KEYS:
		_flat_rect(Rect2(p.position.x + k * wide + 0.06, p.position.y, wide - 0.12, p.size.y), 0.022, Surf.of(Color("fffdf6"), Surf.PLASTIC))
	for k in KEYS - 1:
		if (k % 7) in [2, 6]:
			continue
		_flat_rect(Rect2(p.position.x + (k + 1) * wide - 0.8, p.position.y, 1.6, 5.6), 0.03, Surf.of(Color("23252e"), Surf.FOAM))
	# Note names on the keys, the way he learns them.
	for k in KEYS:
		var c := Vector3(p.position.x + (k + 0.5) * wide, 0.03, p.end.y - 1.6)
		_letter("CDEFGAH"[k % 7], c, 1.6, TOYS[k % 6], Basis(Vector3.RIGHT, -PI * 0.5), 0.02)

# --- Night lamp, dominoes, reading corner -----------------------------------------------------------------

func _lamp_corner() -> void:
	play.dominoes = PackedVector2Array(DOMINOES)
	_moving.jack = Vector3(JACK.x, 0, JACK.y)
	_moving.jack_near = 5.5
	_hit_box(Vector3(JACK.x, 2.0, JACK.y), Vector3(4.4, 4.2, 4.4), Basis(Vector3.UP, 0.5))
	# A mushroom lamp on a round foot; its shade is made (and lit) by KidsRoomLife.
	var at := Vector3(LAMP.x, 0, LAMP.y)
	_parts.cylinder(at + Vector3(0, 0.3, 0), 2.2, 2.4, 0.6, C_BEECH, Basis.IDENTITY, 32)
	_parts.cylinder(at + Vector3(0, 2.6, 0), 1.1, 1.5, 4.4, Surf.of(Color("fff3dc"), Surf.CERAMIC), Basis.IDENTITY, 28)
	life.lamp = at + Vector3(0, 4.7, 0)
	_hit_round(LAMP, 2.5, 8.0)
	# The switch on the floor, with a cable to the lamp.
	var s := Vector3(SWITCH.x, 0, SWITCH.y)
	life.switch_at = s
	_parts.cylinder(s + Vector3(0, 0.03, 0), 2.5, 2.7, 0.06, Surf.of(Color("ff8a1e"), Surf.PLASTIC), Basis.IDENTITY, 40)
	var cable := PackedVector3Array()
	for k in 25:
		var u := k / 24.0
		cable.append(Vector3(lerpf(s.x - 2.4, at.x + 2.2, u), 0.06, lerpf(s.z, at.z, u) + 0.8 * sin(u * 9.0)))
	for k in 24:
		_pole(cable[k], cable[k + 1], 0.09, Color("fff3dc"))

func _reading_corner() -> void:
	_flat_poly(_disc(Vector2(35.6, 36.0), Vector2(8.0, 6.6), 44), 0.012, Surf.of(Color("ff9a5a"), Surf.WOOL))
	_flat_poly(_disc(Vector2(35.6, 36.0), Vector2(7.0, 5.6), 44), 0.018, Surf.of(Color("ffe3b0"), Surf.WOOL))
	for k in 12:
		var a := TAU * k / 12.0
		_flat_poly(_disc(Vector2(35.6 + cos(a) * 5.7, 36.0 + sin(a) * 4.4), Vector2(0.6, 0.5), 12), 0.024, Surf.of(TOYS[k % 6], Surf.WOOL))
	# A beanbag for the teddy who reads.
	var at := Vector3(BEAN_BAG.x, 0, BEAN_BAG.y)
	_parts.ball(at + Vector3(0, 1.6, 0), Vector3(4.6, 2.0, 4.4), Surf.of(Color("2f9fd8"), Surf.LINEN))
	_parts.ball(at + Vector3(1.6, 3.2, -0.6), Vector3(3.0, 2.8, 3.4), Surf.of(Color("2f9fd8"), Surf.LINEN))
	_hit_round(BEAN_BAG, 4.5, 6.0)
	_figure("teddy", at + Vector3(-0.6, 2.3, 0.2), 1.15, -PI * 0.5 + 0.5)
	_set_down(at + Vector3(-3.4, 3.7, 1.4), 0.34, -PI * 0.5 + 0.5)
	_open_book(Vector3.ZERO, 0.0)
	_set_free()
	# Bookshelf on the south wall, a chest for dressing up beside it.
	_book_wall(Vector3(SHELF.x, 0, SHELF.y))
	_set_down(Vector3(CHEST.x, 0, CHEST.y), 0.62, 0.0)
	_dress_up_chest()
	_set_free()
	_hit_box(Vector3(CHEST.x, 2.0, CHEST.y), Vector3(8.4, 4.0, 5.4))
	_figure("rocking_horse", Vector3(39.6, 0, 43.6), 0.8, -2.4)
	_hit_round(Vector2(39.6, 43.6), 2.6, 6.0)

func _figure(model: String, at: Vector3, size: float, yaw: float) -> void:
	var node := (load("res://assets/models/kids/%s.glb" % model) as PackedScene).instantiate() as Node3D
	node.name = model.to_pascal_case()
	node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	_root.add_child(node)
	node.owner = _root

## A low white shelf, three boards of books and boxes, toys on top.
func _book_wall(at: Vector3) -> void:
	var long := 17.0
	var deep := 5.6
	var turn := Basis(Vector3.UP, PI)
	_hit_box(at + Vector3(0, 8.0, 0.6), Vector3(long + 0.6, 16.0, deep + 1.4))
	_span(at + Vector3(-long * 0.5, 0, deep * 0.5 - 0.3), at + Vector3(long * 0.5, 15.6, deep * 0.5), C_SNOW)
	for k in 4:
		_span(at + Vector3(-long * 0.5, k * 5.0, -deep * 0.5), at + Vector3(long * 0.5, k * 5.0 + 0.6, deep * 0.5), C_SNOW, 0.08)
	for k in 4:
		var x := lerpf(-long * 0.5, long * 0.5, k / 3.0)
		_span(at + Vector3(x - 0.3, 0, -deep * 0.5), at + Vector3(x + 0.3, 15.6, deep * 0.5), C_SNOW, 0.08)
	for level in 3:
		for bay in 3:
			var from := at + Vector3(long * 0.5 - bay * long / 3.0 - 0.5, level * 5.0 + 0.6, 0.3)
			var room := long / 3.0 - 1.0
			match (level + bay * 2) % 4:
				0, 1:
					_row_of_books(from, Vector3.LEFT, Vector3.FORWARD, room, 4.1, 3.8)
				2:
					var color := Surf.of([Color("ff8fb0"), Color("8fd0ff"), Color("ffe08a")][bay], Surf.LINEN)
					_parts.add(BevelBox.arrays(Vector3(room - 0.3, 3.4, 4.4), 0.4, 3), Transform3D(Basis.IDENTITY, from + Vector3(-room * 0.5, 1.8, -0.6)), color)
					_parts.cylinder(from + Vector3(-room * 0.5, 2.0, -2.85), 0.5, 0.5, 0.1, C_SNOW, Basis(Vector3.RIGHT, PI * 0.5), 18)
				3:
					_letter_block(from + Vector3(-1.2, 0, -0.6), 2.0, 0.3, bay)
					_letter_block(from + Vector3(-3.4, 0, -0.8), 1.8, -0.2, bay + 3)
					_beach_ball(from + Vector3(-2.2, 2.9, -0.6), 0.9, TOYS[bay])
	_toy("elch", at + Vector3(-5.4, 15.6, 0), 7.0, PI + 0.2, ToyMotion.Kind.ROCK, 0.05, 0.28)
	_toy("loewenjunges", at + Vector3(5.6, 15.6, 0), 5.0, PI - 0.3, ToyMotion.Kind.ROCK, 0.05, 0.33)
	_ring_tower(at + Vector3(0.6, 15.6, 0), 0.42)

func _dress_up_chest() -> void:
	var wood := Surf.of(Color("a86a34"), Surf.WOOD_X)
	for s: float in [-1.0, 1.0]:
		_parts.box(Vector3(0, 2.6, s * 3.9), Vector3(13.0, 5.2, 0.6), wood)
		_parts.box(Vector3(s * 6.2, 2.6, 0), Vector3(0.6, 5.2, 8.0), wood)
		_parts.box(Vector3(s * 4.0, 2.6, -4.25), Vector3(1.0, 5.4, 0.2), C_GOLD)
	_parts.cylinder(Vector3(0, 6.4, 4.4), 4.0, 4.0, 13.2, wood, Basis(Vector3.BACK, PI * 0.5), 30)
	_parts.cylinder(Vector3(0, 4.4, -4.3), 0.9, 0.9, 0.3, C_GOLD, Basis(Vector3.RIGHT, PI * 0.5), 20)
	# Out of it hang a cape, a feather boa, a pirate hat, a wand.
	_cushion(Vector3(-2.6, 5.2, -1.6), Vector3(5.6, 1.6, 6.0), Color("7a3fd0"), Basis(Vector3.RIGHT, 0.25))
	_cushion(Vector3(-3.0, 3.6, -4.7), Vector3(4.2, 3.8, 0.5), Color("7a3fd0"))
	for k in 12:
		_parts.ball(Vector3(1.2 + k * 0.42, 5.6 - 0.05 * k * k, -3.0 - k * 0.22), Vector3.ONE * 0.62, Surf.of(Color("ff7ab8"), Surf.WOOL))
	_parts.cylinder(Vector3(3.2, 6.4, 0.6), 2.4, 2.6, 0.4, Color("23252e"), Basis(Vector3.BACK, 0.2), 28)
	_parts.ball(Vector3(3.2, 7.2, 0.6), Vector3(1.5, 1.3, 1.5), Color("23252e"))
	_pole(Vector3(0.4, 5.0, 0.4), Vector3(-0.6, 9.2, -0.6), 0.16, C_GOLD)
	_star_on_wall(Vector3(-0.75, 9.9, -0.7), 1.1, C_YELLOW, Basis(Vector3.UP, PI))

# --- Small things, overhead ---------------------------------------------------------------------------------

func _wall_things() -> void:
	# Children's pictures on the east wall, a height chart by the door, shelves with toys in the north-west.
	for k in 4:
		var c := Vector3(K_HI.x - 0.35, 27.0 + 1.2 * (k % 2), 12.0 + k * 9.0)
		var turn := Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.BACK, 0.05 * (1 - 2 * (k % 2)))
		_parts.box(c, Vector3(7.4, 6.0, 0.3), Surf.of(TOYS[k], Surf.PAINTED), turn)
		_parts.box(c + Vector3(-0.12, 0, 0), Vector3(6.6, 5.2, 0.24), C_PAPER, turn)
		match k:
			0:
				for j in 6:
					_parts.cylinder(c + Vector3(-0.27, -1.0, 0), 2.7 - j * 0.32, 2.7 - j * 0.32, 0.05 + j * 0.02, Surf.of(TOYS[j], Surf.PAPER), turn * Basis(Vector3.RIGHT, PI * 0.5), 30)
			1:
				_star_on_wall(c + Vector3(-0.3, 0.2, 0), 1.9, C_YELLOW, turn)
			2:
				_parts.cylinder(c + Vector3(-0.28, 0.6, 0), 1.2, 1.2, 0.08, C_RED, turn * Basis(Vector3.RIGHT, PI * 0.5), 24)
				for j in 6:
					var d := Vector2.from_angle(TAU * j / 6.0) * 1.7
					_parts.cylinder(c + Vector3(-0.28, 0.6 + d.y, d.x), 0.75, 0.75, 0.06, Color("ff8fb0"), turn * Basis(Vector3.RIGHT, PI * 0.5), 18)
				_parts.box(c + Vector3(-0.28, -1.7, 0), Vector3(0.24, 1.8, 0.06), C_GREEN, turn)
			3:
				_parts.box(c + Vector3(-0.28, -0.4, 0), Vector3(3.6, 1.4, 0.08), C_BLUE, turn)
				_parts.box(c + Vector3(-0.28, 0.6, 0.3), Vector3(1.9, 1.0, 0.08), Color("8fd0ff"), turn)
				for j: float in [-1.1, 1.1]:
					_parts.cylinder(c + Vector3(-0.32, -1.2, j), 0.5, 0.5, 0.1, C_BLACK_SOFT, turn * Basis(Vector3.RIGHT, PI * 0.5), 18)
	var x := K_LO.x + 0.3
	for z: float in [22.0]:   # height chart: a giraffe's neck
		_span(Vector3(x, 14.0, z - 1.6), Vector3(x + 0.2, 34.0, z + 1.6), Surf.of(Color("ffd66a"), Surf.PAPER))
		for k in 10:
			_span(Vector3(x + 0.2, 14.8 + k * 1.9, z + 0.4), Vector3(x + 0.26, 15.0 + k * 1.9, z + 1.6), Color("8a5a30"))
			_parts.cylinder(Vector3(x + 0.2, 15.6 + k * 1.9, z - 0.8 + 0.5 * (k % 2)), 0.5, 0.5, 0.06, Surf.of(Color("c98236"), Surf.PAPER), Basis(Vector3.BACK, PI * 0.5), 14)
		_cushion(Vector3(x + 0.4, 36.0, z), Vector3(0.8, 4.6, 5.4), Color("ffd66a"))
		for s: float in [-1.0, 1.0]:
			_parts.ball(Vector3(x + 0.9, 36.8, z + s * 1.1), Vector3(0.14, 0.4, 0.34), Color("2a1c14"))
			_pole(Vector3(x + 0.4, 38.0, z + s * 0.9), Vector3(x + 0.4, 39.8, z + s * 1.1), 0.2, Surf.of(Color("c98236"), Surf.PAINTED))
	var shelf := Vector3(K_LO.x + 2.4, 25.0, -26.0)
	_span(shelf + Vector3(-2.2, 0, -13.0), shelf + Vector3(2.2, 0.8, 13.0), C_OAK, 0.12)
	for z: float in [-10.0, 10.0]:
		_prism(shelf + Vector3(-1.0, -2.4, z), Vector3(2.2, 2.4, 0.5), C_BEDWOOD_DARK)
	_toy("maehnenloewe", shelf + Vector3(0, 0.8, -9.6), 6.0, PI * 0.5, ToyMotion.Kind.ROCK, 0.04, 0.3)
	_toy("dino", shelf + Vector3(0, 0.8, -3.4), 5.4, PI * 0.5, ToyMotion.Kind.ROCK, 0.05, 0.27)
	_letter_block(shelf + Vector3(0, 0.8, 1.6), 3.0, 0.3, 1)
	_letter_block(shelf + Vector3(0, 0.8, 5.0), 3.0, -0.2, 4)
	_beach_ball(shelf + Vector3(0, 2.6, 9.4), 1.8, C_BLUE)

func _small_things() -> void:
	# Bricks, marbles and blocks that lie about beside the ways (low, nothing to bump into).
	for b: Array in [[-24.2, 41.0, 0.4, 0, 4], [-22.0, 39.4, 1.4, 1, 2], [-16.6, 21.0, 0.7, 3, 3], [26.6, 22.6, 0.2, 2, 4], [27.0, 27.4, 1.0, 4, 2], [42.0, -23.6, 0.6, 5, 4], [40.0, -24.6, 1.8, 0, 2], [-16.4, -21.6, 0.9, 2, 3], [-14.6, -45.6, 0.3, 1, 4], [-12.0, -47.6, 1.2, 3, 2]]:
		_brick(Vector3(b[0], 0, b[1]), b[2], TOYS[b[3]], b[4])
	# A tower of letter blocks between slide and wall, a ball, the ring tower: solid.
	for b: Array in [[-6.0, -47.6, 3.4, 0.2, 0, 0.0], [-2.2, -48.0, 3.4, -0.15, 1, 0.0], [-4.2, -47.8, 3.4, 0.35, 2, 3.4]]:
		_letter_block(Vector3(b[0], b[5], b[1]), b[2], b[3], b[4])
	_hit_box(Vector3(-4.1, 3.4, -47.8), Vector3(7.8, 6.8, 4.2))
	_beach_ball(Vector3(5.0, 2.6, -48.6), 2.6, C_RED)
	_hit_round(Vector2(5.0, -48.6), 2.4, 5.0)
	_ring_tower(Vector3(41.0, 0, 8.6), 0.55)
	_hit_round(Vector2(41.0, 8.6), 2.4, 7.0)
	_toy("krankenwagen", Vector3(29.8, 0, 9.4), 2.7, 1.1, ToyMotion.Kind.HOP, 0.1, 0.8)
	_hit_round(Vector2(29.8, 9.4), 1.6, 3.0)
	_xylophone_small(Vector3(-15.6, 0, -47.4))

func _xylophone_small(at: Vector3) -> void:
	_set_down(at, 0.62, 0.25)
	for side: float in [-1.0, 1.0]:
		_parts.box(Vector3(0, 0.5, side * 1.7), Vector3(13.0, 0.9, 0.7), C_BEECH, Basis(Vector3.UP, side * 0.06))
	for k in 8:
		_parts.box(Vector3(-5.6 + k * 1.6, 1.15, 0), Vector3(1.3, 0.35, 6.2 - k * 0.42), Surf.of([C_RED, C_ORANGE, C_YELLOW, C_GREEN, Color("1f9ea8"), C_BLUE, C_PURPLE, Color("e8476a")][k], Surf.PAINTED))
	_pole(Vector3(-3.0, 1.7, 1.0), Vector3(4.0, 1.7, -1.6), 0.16, C_BEECH_DARK)
	_parts.ball(Vector3(4.2, 1.8, -1.7), Vector3.ONE * 0.6, C_RED)
	_set_free()
	_hit_box(at + Vector3(0, 1.0, 0), Vector3(8.4, 2.0, 4.0), Basis(Vector3.UP, 0.25))

func _overhead_things() -> void:
	# Flags from wall to wall, fairy lights over the piano; the mobile over the rug is KidsRoomLife's.
	for rope: Array in [[Vector3(-43.5, 34, 6), Vector3(43.5, 32, 20)], [Vector3(-20, 30, 51.5), Vector3(43.5, 31, 24)]]:
		var a: Vector3 = rope[0]
		var b: Vector3 = rope[1]
		_sag(a, b, 0.09, 4.0, C_CORD, 18)
		var n := int(a.distance_to(b) / 3.4)
		var along := (b - a).normalized()
		for k in n:
			var u := (k + 0.5) / n
			var p := a.lerp(b, u) + Vector3(0, -4.0 * 4.0 * u * (1.0 - u), 0)
			var color := Surf.of(TOYS[k % 6], Surf.LINEN)
			for s: float in [1.0, -1.0]:
				_tri(p - along * 1.2, p + along * 1.2, p + Vector3(0, -2.9, 0), along.cross(Vector3.UP).normalized() * s, color)
	_bulb_line(Vector3(-43.4, 13.0, -47.2), Vector3(-43.4, 13.0, -3.0), 1.2)
	life.mobile = Vector3(6, 34, -3.5)
