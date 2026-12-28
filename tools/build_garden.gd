extends "res://tools/build_town.gd"
## Builds "Garten entdecken", the open garden for the "Entdecken" mode, with the helpers of the
## toy town's builder:
##
##   godot --headless --path . --script res://tools/build_garden.gd
##
## Writes scenes/worlds/garten.tscn (+ _ground.res, _things.res). Layout A of the sketch in
## docs/mockups/garten.png: the house and its terrace in the south (start and bedtime), a winding
## path round the big oak with the tree house. A ramp winds up round the trunk, over a bridge
## into the hut and onto the platform; a long yellow slide leads down again toward the house.
## Round it: vegetable patch, bean tunnel, hedge maze, washing line, pond with a bridge, lawn
## sprinkler, pile of leaves and flower beds. The whole lawn is drivable.
## Moving things (frogs, hedgehog, flowers that bend, bedtime lights): scripts/explore/garden_world.gd.
## Same markers and body groups as the town. To move something: change the lists, run this, run the checks.

const G_OUT := "res://scenes/worlds/garten.tscn"
const G_LO := Vector2(-92, -104)
const G_HI := Vector2(92, 100)
const MODELS := "res://assets/models/garden/%s.glb"

## Paths over the lawn: [half width, points (x, z)].
const PATHS := [
	[3.6, [Vector2(0, 73), Vector2(-3, 62), Vector2(-24, 45), Vector2(-42, 25), Vector2(-50, 2), Vector2(-48, -22),
		Vector2(-38, -42), Vector2(-20, -54), Vector2(4, -57), Vector2(28, -46), Vector2(46, -30), Vector2(54, -10),
		Vector2(48, 10), Vector2(30, 23), Vector2(14, 40), Vector2(3, 62), Vector2(0, 73)]],
	[3.2, [Vector2(-49, 6), Vector2(-20, 2), Vector2(10, -9), Vector2(34, -11), Vector2(53, -9)]],
	[3.2, [Vector2(-8, -56), Vector2(-10.75, -48), Vector2(-10.75, -31)]],            # up to the ramp
	[3.2, [Vector2(-27, -51), Vector2(-28, -62), Vector2(-28, -88), Vector2(-37, -95), Vector2(-60, -95), Vector2(-80, -90),
		Vector2(-84, -66), Vector2(-78, -44), Vector2(-62, -33), Vector2(-47, -28)]],   # through the beans, round the patch
	[3.2, [Vector2(16, 38), Vector2(31, 44)]],                                        # to the pond's bridge ...
	[3.2, [Vector2(73, 44), Vector2(83, 32), Vector2(80, 8), Vector2(68, -7), Vector2(54, -9)]],   # ... and on from it
	[3.2, [Vector2(40, -38), Vector2(56, -46), Vector2(59.5, -54)]],                  # to the maze
]
const TREE := Vector2(-20, -30)
const RAMP_IN := 5.5
const RAMP_OUT := 13.0
const RAMP_TURNS := 1.75
const RAMP_GAP := 1.15          ## radians at the end of the first turn left open for the way in
const DECK_Y := 10.0            ## height of the platform
const PLATFORM := Rect2(-5, -45, 22, 22)
const HUT := Rect2(1.5, -44.6, 13, 10.4)
const SLIDE_X := Vector2(6, 14)
const SLIDE_END := 19.0         ## z where it meets the lawn
const PATCH := Rect2(-76, -83, 42, 36)
const TUNNEL := Rect2(-32.2, -88, 8.4, 27)
const MAZE := Rect2(37, -96, 47, 44)
## Hedge walls of the maze: from, to.
const HEDGES := [
	[Vector2(37, -96), Vector2(84, -96)], [Vector2(84, -96), Vector2(84, -52)],
	[Vector2(37, -96), Vector2(37, -84)], [Vector2(37, -72), Vector2(37, -52)],
	[Vector2(37, -52), Vector2(54, -52)], [Vector2(65, -52), Vector2(84, -52)],
	[Vector2(48, -85), Vector2(55, -85)], [Vector2(66, -85), Vector2(73, -85)],
	[Vector2(48, -85), Vector2(48, -63)], [Vector2(73, -85), Vector2(73, -63)], [Vector2(48, -63), Vector2(73, -63)],
]
const LAKE := Vector2(52, 44)
const LAKE_R := 13.0           ## the bridge clears the water block (BLOCK_TOP) only inside 13.4 m
const LEAVES := Vector2(-68, 56)
const SPRINKLER := Vector2(-22, 24)
const LINE := [Vector2(75, -44), Vector2(75, -16)]
const TERRACE_Z := 73.0
const HOUSE_X := 58.0
## Rows of the patch: z, the plant, its collider's radius, the x it stands at.
const ROWS := [
	[-79.0, "tomato_plant", 1.1, [-72.0, -63.5, -55.0, -46.5, -38.0]],
	[-70.0, "cabbage", 2.5, [-72.0, -63.5, -46.5, -38.0]],
	[-61.0, "carrot_plant", 1.4, [-72.0, -63.5, -55.0, -46.5, -38.0]],
	[-52.0, "pumpkin", 2.5, [-70.0, -52.0]],
	[-52.0, "radish_plant", 1.6, [-61.0, -43.0]],
]
## Flower beds (nothing solid: the flowers bend aside): middle, radii, kinds.
const BEDS := [
	[Vector2(-76, 14), Vector2(9, 17), ["tulip_red", "tulip_yellow", "tulip_pink", "daisy"]],
	[Vector2(30, 4), Vector2(9, 5), ["daisy", "tulip_pink", "daisy"]],
	[Vector2(-30, 64), Vector2(11, 4), ["tulip_yellow", "tulip_red"]],
	[Vector2(34, 66), Vector2(12, 4), ["tulip_pink", "daisy", "tulip_red"]],
	[Vector2(24, -70), Vector2(7, 9), ["daisy", "tulip_yellow", "tulip_red"]],
]
const BIG_TREES := [Vector2(-82, -14), Vector2(-60, 32), Vector2(-86, 40), Vector2(84, 62), Vector2(20, -92), Vector2(2, -84),
	Vector2(-10, -96), Vector2(28, -30), Vector2(86, -4), Vector2(-50, 78), Vector2(-86, 78), Vector2(80, 82), Vector2(34, -80)]
const TOADSTOOLS := [Vector2(-56, 37), Vector2(-79, -21), Vector2(6, -79), Vector2(24, -86), Vector2(33, -26), Vector2(-3, -92), Vector2(80, 68)]
const GNOMES := [["gnome_wave", Vector2(-9, 66), 0.3], ["gnome_flower", Vector2(60, -47.5), 3.4], ["gnome_can", Vector2(-41, -44.5), 0.7],
	["gnome_wave", Vector2(26, 50), -1.9]]
## The 8 lost things: [id, where (x, z), height, friend or ""].
const G_FINDS := [
	["boot", Vector2(-55, -68), 0.0, ""],            # between the vegetables
	["kite", Vector2(7, -39.5), DECK_Y, ""],         # in the tree house
	["duck", LAKE, BRIDGE_ARCH, ""],                 # on the pond's bridge
	["can", Vector2(-22, 34), 0.0, ""],              # under the sprinkler
	["shovel", Vector2(75, -30), 0.0, ""],           # under the washing line
	["carrot", Vector2(60.5, -74), 0.0, "hase"],     # in the middle of the maze
	["strawberry", Vector2(-28, -75), 0.0, "schnecke"],  # in the bean tunnel
	["ball", LEAVES, 0.0, "robbe"],                  # in the pile of leaves
]
const G_FRIENDS := [
	["hase", "hase", 10.0, Vector2(-66, -20), 1.2],
	["schnecke", "schnecke", 7.0, Vector2(-62, 14), 1.4],
	["robbe", "robbe", 8.0, Vector2(64, 18), -0.6],
]
const G_STARTS := [Vector2(-4, 84), Vector2(4, 84)]
const G_PARKING := [Vector2(-3.5, 91), Vector2(3.5, 91), Vector2(10.5, 91), Vector2(-10.5, 91)]

const C_BLACK := Color("1c1d24")
const C_PATH := Color("dcbf8c")
const C_SOIL := Color("6b4428")
const C_SOIL_LIGHT := Color("82573a")
const C_PLANK := [Color("b5793f"), Color("9f6a37"), Color("bc8652")]
const C_LOG := Color("8a5a30")
const C_FENCE := [Color("c98d52"), Color("bd8046"), Color("d49a60")]
const C_BARK := Color("a97a4e")
const C_ROOF := Color("d5452c")
const C_WALL := Color("fbeecb")
const C_BEAN := Color("3f9c35")

var _models: Node3D
var _flowers: Node3D
var _path_lines: Array = []
var _windows := PackedVector4Array()

## A basis whose y runs along `dir` (for cylinders from one point to another).
static func _along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y).normalized())

func _process(_delta: float) -> bool:
	_root = Node3D.new()
	_root.name = "OpenWorld"
	_root.set_meta("room_lo", G_LO)
	_root.set_meta("room_hi", G_HI)
	TrackKit.add_atmosphere(_root, Atmosphere.Look.SUNNY_DAY, Vector3(0, 0, -2), Vector3(G_HI.x - G_LO.x, 0, G_HI.y - G_LO.y))
	TrackKit.add_ground_collider(_root)
	(_root.get_node("Ground") as Node).add_to_group(&"drive", true)
	_parts = ToyParts.new(0.6, 0.1)
	_parts.thrifty = true
	_ground_st = SurfaceTool.new()
	_ground_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_solids = _body("Solids")
	_drive = _body("Decks")
	_drive.add_to_group(&"drive", true)
	_models = _node("Plants")
	_flowers = _node("Flowers")

	_flat_quad([Vector3(-160, 0, -170), Vector3(160, 0, -170), Vector3(160, 0, 170), Vector3(-160, 0, 170)], C_GRASS)
	var before := 0
	var report := ""
	for step: Callable in [_paths, _great_tree, _ramp, _platform, _hut, _slide, _patch, _bean_tunnel, _maze, _lake,
			_leaf_pile, _washing_line, _terrace, _house_front, _fence, _beds, _garden_trees, _little_things, _life]:
		step.call()
		report += " %s %dk" % [step.get_method().trim_prefix("_"), roundi((_parts.triangles - before) / 1000.0)]
		before = _parts.triangles
	print("triangles:", report)
	_garden_markers()
	_garden_pads()
	_save()

	TrackBuildCommon.name_unnamed(_root)
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, G_OUT)
	if err == OK:
		err = TrackBuildCommon.stable_node_ids(G_OUT)
	print("garden written: %s  solids=%d  plants=%d  flowers=%d  err=%d" % [G_OUT, _solids.get_child_count(),
		_models.get_child_count(), _flowers.get_child_count(), err])
	_root.free()
	quit(0 if err == OK else 1)
	return true

# --- Helpers ---------------------------------------------------------------------------------

static func _wood(color: Color) -> Color:
	return Surf.of(color, Surf.WOOD_X)

static func _painted(color: Color) -> Color:
	return Surf.of(color, Surf.PAINTED)

func _plank(center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	_parts.box(center, size, _wood(color), Basis(Vector3.UP, yaw))

## A round collider standing on y = `y`.
func _round(at: Vector2, r: float, height: float, y := 0.0) -> void:
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = r
	cylinder.height = height
	shape.shape = cylinder
	shape.position = Vector3(at.x, y + height * 0.5, at.y)
	_solids.add_child(shape)
	shape.owner = _root

func _place(parent: Node3D, model: String, at: Vector3, yaw: float, size := 1.0) -> Node3D:
	var node := (load(MODELS % model) as PackedScene).instantiate() as Node3D
	node.name = "%s%d" % [model.to_pascal_case(), parent.get_child_count()]
	node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	parent.add_child(node)
	node.owner = _root
	return node

## A rod between two points.
func _rod(a: Vector3, b: Vector3, r: float, color: Color, sides := 10) -> void:
	_parts.cylinder((a + b) * 0.5, r, r, a.distance_to(b), color, _along(b - a), sides)

func _deck_body(body_name: String) -> StaticBody3D:
	var deck := _body(body_name)
	for group: StringName in [&"drive", &"deck", &"camera_ceiling"]:
		deck.add_to_group(group, true)
	return deck

## Collision faces that push up only.
static func _up_faces(v: Array[Vector3]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for tri: Array in [[v[0], v[1], v[2]], [v[0], v[2], v[3]]]:
		if ((tri[1] - tri[0]) as Vector3).cross(tri[2] - tri[0]).y > 0.0:
			tri = [tri[0], tri[2], tri[1]]
		out.append_array(PackedVector3Array(tri))
	return out

func _add_faces(body: StaticBody3D, faces: PackedVector3Array) -> void:
	var poly := ConcavePolygonShape3D.new()
	poly.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = poly
	body.add_child(shape)
	shape.owner = _root

# --- Paths -----------------------------------------------------------------------------------

func _paths() -> void:
	for path: Array in PATHS:
		_path_lines.append([path[0], _smooth(path[1], 1.0)])
	for n in _path_lines.size():
		var half: float = _path_lines[n][0]
		var line: PackedVector2Array = _path_lines[n][1]
		_band(line, -half, half, 0.034 + 0.004 * n, func(_k: int) -> Color: return C_PATH)
		# Round flat stones along both edges, none where another path (or its own end) joins.
		for k in range(0, line.size(), 2):
			for side: float in [-1.0, 1.0]:
				var p := line[k] + _dir(line, k).orthogonal() * side * (half + 0.1)
				if _on_path(p, 0.1, n, k) or p.y > TERRACE_Z - 1.0:
					continue
				_parts.ball(_v3(p, 0.02), Vector3(_rand(0.45, 0.75), 0.16, _rand(0.4, 0.6)), Surf.of(C_STONE if k % 4 else Color("c4bba8"), Surf.ROCK), Basis(Vector3.UP, _rand(0, 3)), 0)

## Is `p` on a path? `own`, `at`: not counting the stretch of its own path round that point.
func _on_path(p: Vector2, margin: float, own := -1, at := -1) -> bool:
	for n in _path_lines.size():
		var half: float = _path_lines[n][0]
		var line: PackedVector2Array = _path_lines[n][1]
		for k in line.size():
			if n == own and absi(k - at) < 10:
				continue
			if line[k].distance_to(p) < half + margin:
				return true
	return false

# --- The oak with the tree house ---------------------------------------------------------------

func _great_tree() -> void:
	# The trunk: a lumpy column with roots, bent a little, splitting into big limbs.
	var rings := 26
	var sides := 48
	var top := 29.0
	var at := func(u: float, k: int) -> Vector3:
		var a := TAU * k / sides
		var y := u * top
		var r := lerpf(5.15, 2.9, smoothstep(0.42, 1.0, u)) + 0.22 * sin(a * 9.0 + u * 5.0) + 0.12 * sin(a * 17.0 - u * 9.0)
		return Vector3(TREE.x + cos(a) * r, y, TREE.y + sin(a) * r)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	for i in rings + 1:
		for k in sides:
			var p: Vector3 = at.call(float(i) / rings, k)
			var across: Vector3 = at.call(float(i) / rings, k + 1) - at.call(float(i) / rings, k - 1)
			verts.append(p)
			normals.append(Vector3.UP.cross(across).normalized() * -1.0)
			if i < rings:
				var a := i * sides + k
				var b := i * sides + (k + 1) % sides
				order.append_array([a, b, b + sides, a, b + sides, a + sides])
	if normals[0].dot(Vector3(1, 0, 0)) < 0.0:
		for i in normals.size():
			normals[i] = -normals[i]
	# Godot draws the side where the corners run clockwise.
	if (verts[order[1]] - verts[order[0]]).cross(verts[order[2]] - verts[order[0]]).dot(normals[order[0]]) > 0.0:
		order.reverse()
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	var bark := Surf.of(C_BARK, Surf.BARK)
	_parts.add(arrays, Transform3D.IDENTITY, bark)
	var fork := _v3(TREE, top - 4.0)
	for limb: Array in GardenWorld.LIMBS:
		var tip := _v3(TREE, 0) + (limb[0] as Vector3)
		var bend := (fork + tip) * 0.5 + Vector3(0, -1.5, 0)
		_parts.cylinder((fork + bend) * 0.5, 1.5, 2.3, fork.distance_to(bend) + 1.0, bark, _along(bend - fork), 14)
		_parts.ball(bend, Vector3.ONE * 1.55, bark)
		_parts.cylinder((bend + tip) * 0.5, 0.5, 1.45, bend.distance_to(tip), bark, _along(tip - bend), 12)
	# Roots run out over the lawn where no kart drives (the ramp stands there), knots on the trunk.
	for k in 9:
		var a := TAU * k / 9.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		_parts.ball(_v3(TREE, 0.4) + out * 4.9, Vector3(1.2, 1.5, 2.2), bark, Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, 0.5))
	for spec: Array in [[1.1, 14.6, 1.0], [3.4, 17.5, 0.8], [5.2, 13.0, 0.9], [2.3, 20.0, 0.7]]:
		var out := Vector3(cos(spec[0]), 0, sin(spec[0]))
		var r := lerpf(5.15, 2.9, smoothstep(0.42, 1.0, float(spec[1]) / top))
		_parts.ball(_v3(TREE, spec[1]) + out * r, Vector3(spec[2], float(spec[2]) * 1.25, 0.45), bark, Basis(Vector3.UP, atan2(out.x, out.z)))
		_parts.ball(_v3(TREE, spec[1]) + out * (r + 0.3), Vector3(float(spec[2]) * 0.55, float(spec[2]) * 0.75, 0.3), Surf.of(Color("4a2e18"), Surf.BARK), Basis(Vector3.UP, atan2(out.x, out.z)))
	_round(TREE, RAMP_IN, top)
	# A little door with a round window at the foot, where the way up begins.
	var face := TREE + Vector2(0.72, -0.69) * 5.2
	var turn := Basis(Vector3.UP, atan2(0.72, -0.69))
	_parts.box(_v3(face, 1.9), Vector3(2.4, 3.8, 0.5), _painted(Color("2f7fe8")), turn)
	_parts.cylinder(_v3(face, 3.8), 1.2, 1.2, 0.5, _painted(Color("2f7fe8")), turn * Basis(Vector3.RIGHT, PI * 0.5), 24)
	_parts.cylinder(_v3(face, 3.5) + turn.z * 0.27, 0.6, 0.6, 0.1, Surf.of(Color("ffe9a0"), Surf.GLOW), turn * Basis(Vector3.RIGHT, PI * 0.5), 20)
	_parts.ball(_v3(face, 1.8) + turn * Vector3(0.8, 0, 0.35), Vector3.ONE * 0.17, C_YELLOW)

## The wooden ramp winding up round the trunk (the shape of the town's car park tower).
func _ramp() -> void:
	var end := TAU * RAMP_TURNS
	var deck := _deck_body("RampDeck")
	var top := PackedVector3Array()
	var rails := PackedVector3Array()
	var count := int(ceil(end / deg_to_rad(4.0)))
	var at := func(a: float, r: float, y: float) -> Vector3:
		return Vector3(TREE.x + cos(a) * r, y, TREE.y + sin(a) * r)
	for k in count:
		var a0 := end * k / count
		var a1 := end * (k + 1) / count
		var y0 := DECK_Y * a0 / end
		var y1 := DECK_Y * a1 / end
		var i0: Vector3 = at.call(a0, RAMP_IN, y0)
		var o0: Vector3 = at.call(a0, RAMP_OUT, y0)
		var i1: Vector3 = at.call(a1, RAMP_IN, y1)
		var o1: Vector3 = at.call(a1, RAMP_OUT, y1)
		var up := (o0 - i0).cross(i1 - i0).normalized()
		up = -up if up.y < 0.0 else up
		_flat_quad([i0, o0, o1, i1], C_PLANK[(k * 7) % 3], up)
		top.append_array(_up_faces([i0, o0, o1, i1]))
		var out := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		var filled := a1 <= TAU - RAMP_GAP
		var side := Basis(Vector3.UP, atan2(out.x, out.z))
		var foot: Vector3 = at.call((a0 + a1) * 0.5, RAMP_OUT, 0.0)
		var mid_y := (y0 + y1) * 0.5
		if filled:
			# A palisade of round logs carries the first turn.
			var tall := mid_y + 0.1 + 0.25 * float(k % 2)
			_parts.cylinder(foot + Vector3(0, tall * 0.5, 0), 0.44, 0.48, tall, Surf.of(C_LOG if k % 3 else C_LOG.lightened(0.08), Surf.WOOD_Y), Basis.IDENTITY, 10)
			var hull := ConvexPolygonShape3D.new()
			var low := Vector3.DOWN * 0.05
			hull.points = PackedVector3Array([at.call(a0, RAMP_IN, 0.0), at.call(a0, RAMP_OUT, 0.0), at.call(a1, RAMP_IN, 0.0),
				at.call(a1, RAMP_OUT, 0.0), i0 + low, o0 + low, i1 + low, o1 + low])
			var shape := CollisionShape3D.new()
			shape.shape = hull
			_solids.add_child(shape)
			shape.owner = _root
		else:
			var under := Vector3.DOWN * 0.4
			_flat_quad([i0 + under, i1 + under, o1 + under, o0 + under], Color("613b1e"), Vector3.DOWN)
			_flat_quad([o0 + under, o1 + under, o1, o0], C_WOOD_DARK, out)
			if k % 5 == 2:
				# A strut from the trunk carries every fifth plank.
				_rod(at.call((a0 + a1) * 0.5, 5.0, mid_y - 2.2), at.call((a0 + a1) * 0.5, RAMP_OUT - 1.2, mid_y - 0.5), 0.26, Surf.of(C_LOG, Surf.WOOD_Y))
		# The railing: posts and two ropes.
		if k % 3 == 0:
			_parts.cylinder(foot + Vector3(0, mid_y + 0.65, 0), 0.2, 0.2, 1.5, Surf.of(C_LOG, Surf.WOOD_Y), Basis.IDENTITY, 8)
			_parts.ball(foot + Vector3(0, mid_y + 1.42, 0), Vector3.ONE * 0.27, BRICK_COLORS[(k / 3) % BRICK_COLORS.size()])
		for h: float in [0.55, 1.15]:
			_parts.box((o0 + o1) * 0.5 + Vector3(0, h, 0), Vector3(o0.distance_to(o1) + 0.1, 0.13, 0.13), Surf.of(Color("e9cf9a"), Surf.LINEN),
				side * Basis(Vector3.BACK, -atan2(y1 - y0, Vector2(o1.x - o0.x, o1.z - o0.z).length()) * -signf(side.x.dot(o1 - o0))))
		var w0: Vector3 = at.call(a0, RAMP_OUT, 0.0 if filled else y0 - 0.4)
		var w1: Vector3 = at.call(a1, RAMP_OUT, 0.0 if filled else y1 - 0.4)
		var t0 := o0 + Vector3(0, 1.3, 0)
		var t1 := o1 + Vector3(0, 1.3, 0)
		rails.append_array(PackedVector3Array([w0, w1, t1, w0, t1, t0]))
	# The wall where the way in passes under the ramp's second half.
	var a_gap := TAU - RAMP_GAP
	var y_gap := DECK_Y * a_gap / end
	_flat_quad([at.call(a_gap, RAMP_IN, 0.0), at.call(a_gap, RAMP_OUT, 0.0), at.call(a_gap, RAMP_OUT, y_gap), at.call(a_gap, RAMP_IN, y_gap)],
		C_PLANK[1], Vector3(-sin(a_gap), 0, cos(a_gap)))
	_add_faces(deck, top)
	_faces_shape(_solids, rails)
	# The bridge from the top of the ramp east into the hut.
	var z := TREE.y - (RAMP_IN + RAMP_OUT) * 0.5
	var half := (RAMP_OUT - RAMP_IN) * 0.5
	_planks(Rect2(TREE.x, z - half, PLATFORM.position.x - TREE.x, half * 2.0), true)
	_box_shape(deck, Vector3((TREE.x + PLATFORM.position.x) * 0.5, DECK_Y - 0.2, z), Vector3(PLATFORM.position.x - TREE.x + 0.4, 0.4, half * 2.0))
	for s: float in [-1.0, 1.0]:
		_railing(Vector2(TREE.x, z + s * (half + 0.1)), Vector2(PLATFORM.position.x, z + s * (half + 0.1)))

## Boards on the platform's height; `along_z`: each board runs across x (one board after the other in x).
func _planks(area: Rect2, along_z: bool) -> void:
	var length := area.size.x if along_z else area.size.y
	var n := int(ceil(length / 1.0))
	for k in n:
		var u0 := length * k / n
		var u1 := length * (k + 1) / n - 0.06
		var r := Rect2(area.position + (Vector2(u0, 0) if along_z else Vector2(0, u0)),
			Vector2(u1 - u0, area.size.y) if along_z else Vector2(area.size.x, u1 - u0))
		var y := DECK_Y
		_flat_quad([Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)],
			C_PLANK[(k * 5) % 3])
	var y := DECK_Y - 0.03
	_flat_quad([Vector3(area.position.x, y, area.position.y), Vector3(area.end.x, y, area.position.y), Vector3(area.end.x, y, area.end.y),
		Vector3(area.position.x, y, area.end.y)], Color("613b1e"))
	_parts.box(Vector3(area.get_center().x, DECK_Y - 0.28, area.get_center().y), Vector3(area.size.x, 0.45, area.size.y), _wood(C_WOOD_DARK))

## A solid railing on the platform's height: posts with coloured knobs and two bars.
func _railing(a: Vector2, b: Vector2) -> void:
	var d := b - a
	var yaw := atan2(d.x, d.y)
	var n := maxi(1, int(round(d.length() / 2.6)))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		_parts.box(_v3(p, DECK_Y + 0.65), Vector3(0.36, 1.3, 0.36), _wood(C_LOG), Basis(Vector3.UP, yaw))
		_parts.ball(_v3(p, DECK_Y + 1.45), Vector3.ONE * 0.28, BRICK_COLORS[k % BRICK_COLORS.size()])
	for h: float in [0.5, 1.05]:
		_parts.box(_v3((a + b) * 0.5, DECK_Y + h), Vector3(0.18, 0.24, d.length()), _wood(C_FENCE[2]), Basis(Vector3.UP, yaw))
	_box_shape(_solids, _v3((a + b) * 0.5, DECK_Y + 0.65), Vector3(0.4, 1.3, d.length()), yaw)

func _platform() -> void:
	var r := PLATFORM
	var deck := _deck_body("PlatformDeck")
	_planks(r, false)
	_box_shape(deck, Vector3(r.get_center().x, DECK_Y - 0.2, r.get_center().y), Vector3(r.size.x, 0.4, r.size.y))
	# Log posts with braces; room to drive between them.
	for p: Vector2 in [Vector2(r.position.x + 1, r.position.y + 1), Vector2(r.end.x - 1, r.position.y + 1), Vector2(r.position.x + 1, r.end.y - 1), Vector2(r.end.x - 1, r.end.y - 1)]:
		_parts.cylinder(_v3(p, (DECK_Y - 0.5) * 0.5), 0.75, 0.85, DECK_Y - 0.5, Surf.of(C_LOG, Surf.WOOD_Y), Basis.IDENTITY, 14)
		_round(p, 0.9, DECK_Y - 0.6)
		var inward := (r.get_center() - p).sign()
		for d: Vector2 in [Vector2(inward.x, 0), Vector2(0, inward.y)]:
			_rod(_v3(p, DECK_Y - 4.6), _v3(p + d * 3.6, DECK_Y - 0.6), 0.3, Surf.of(C_LOG, Surf.WOOD_Y))
	var z0 := TREE.y - RAMP_OUT
	var z1 := TREE.y - RAMP_IN
	_railing(r.position, Vector2(r.end.x, r.position.y))
	_railing(Vector2(r.end.x, r.position.y), r.end)
	_railing(Vector2(r.position.x, r.position.y), Vector2(r.position.x, z0 - 0.1))
	_railing(Vector2(r.position.x, z1 + 0.1), Vector2(r.position.x, r.end.y))
	_railing(Vector2(r.position.x, r.end.y), Vector2(SLIDE_X.x - 0.2, r.end.y))
	_railing(Vector2(SLIDE_X.y + 0.2, r.end.y), r.end)
	# No square pocket to get wedged in.
	for corner: Array in [[Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]:
		var c: Vector2 = corner[0]
		var d: Vector2 = corner[1]
		_railing(c + Vector2(d.x * 2.8, 0), c + Vector2(0, d.y * 2.8))
	# A swing under the platform's east side, a rope ladder and a tyre on a rope.
	var swing := Vector3(r.end.x + 0.2, DECK_Y - 0.5, r.get_center().y)
	for s: float in [-1.0, 1.0]:
		_rod(swing + Vector3(0, 0, s * 1.4), swing + Vector3(0.6, -7.0, s * 1.4), 0.07, Surf.of(Color("e9cf9a"), Surf.LINEN), 6)
	_parts.box(swing + Vector3(0.6, -7.05, 0), Vector3(1.0, 0.2, 3.3), _painted(C_RED))

## The hut: in from the bridge in the west, out to the slide in the south.
func _hut() -> void:
	var r := HUT
	var tall := 6.6
	var y := DECK_Y
	var door_z := Vector2(TREE.y - RAMP_OUT, TREE.y - RAMP_IN)
	var board := func(a: Vector2, b: Vector2, windows: bool) -> void:
		var d := b - a
		var yaw := atan2(d.x, d.y)
		var n := maxi(1, int(round(d.length() / 1.05)))
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var u := (k + 0.5) / n
			var hole := windows and absf(u - 0.5) < 0.2
			var color: Color = C_FENCE[(k * 5) % 3]
			var size := Vector3(0.4, tall, d.length() / n - 0.05)
			if hole:
				_plank(_v3(p, y + 1.1), Vector3(size.x, 2.2, size.z), color, yaw)
				_plank(_v3(p, y + tall - 0.7), Vector3(size.x, 1.4, size.z), color, yaw)
			else:
				_plank(_v3(p, y + tall * 0.5), size, color, yaw)
		if windows:
			var mid := _v3((a + b) * 0.5, y + 3.7)
			var turn := Basis(Vector3.UP, yaw)
			for h: float in [-1.55, 0.0, 1.55]:
				_parts.box(mid + Vector3(0, h, 0), Vector3(0.6, 0.24, d.length() * 0.42), _painted(C_WHITE), turn)
			for s: float in [-0.21, 0.0, 0.21]:
				_parts.box(mid + turn.z * d.length() * s, Vector3(0.6, 3.3, 0.24), _painted(C_WHITE), turn)
		_box_shape(_solids, _v3((a + b) * 0.5, y + 2.0), Vector3(0.6, 4.0, d.length()), yaw)
	board.call(r.position, Vector2(r.end.x, r.position.y), true)
	board.call(Vector2(r.end.x, r.position.y), r.end, true)
	board.call(Vector2(r.end.x, r.end.y), Vector2(r.end.x - 1.2, r.end.y), false)
	board.call(Vector2(r.position.x, r.end.y), Vector2(r.position.x + 1.6, r.end.y), false)
	board.call(Vector2(r.position.x, door_z.y + 0.1), Vector2(r.position.x, r.end.y), false)
	board.call(r.position, Vector2(r.position.x, door_z.x + 0.05), false)
	# Beams over the two doors.
	_parts.box(Vector3(r.position.x, y + tall - 0.5, r.get_center().y), Vector3(0.7, 1.0, r.size.y + 0.4), _painted(C_WHITE))
	_parts.box(Vector3(r.get_center().x, y + tall - 0.5, r.end.y), Vector3(r.size.x + 0.4, 1.0, 0.7), _painted(C_WHITE))
	# A shingled gable roof, its ridge from west to east.
	var c := Vector3(r.get_center().x, y + tall, r.get_center().y)
	var half := r.size.y * 0.5 + 1.5
	var rise := 4.6
	var slope := atan2(rise, half)
	var long := Vector2(half, rise).length()
	var rows := 6
	for s: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.RIGHT, s * slope)
		for k in rows:
			var u := (k + 0.5) / rows
			var at := c + Vector3(0, rise * (1.0 - u), s * half * u)
			var tone := Color("e23a26") if k % 2 else Color("c92c1c")
			for j in 9:
				var shift := 0.5 if k % 2 else 0.0
				_parts.box(at + Vector3((j - 4 + shift - 0.25) * 1.72, 0.12, 0), Vector3(1.64, 0.3, long / rows + 0.35), _painted(tone if (j * 3 + k) % 4 else tone.lightened(0.12)),
					turn * Basis(Vector3.RIGHT, s * 0.06))
	_parts.box(c + Vector3(0, rise + 0.3, 0), Vector3(r.size.x + 3.2, 0.5, 0.8), _painted(Color("a82014")))
	for s: float in [-1.0, 1.0]:
		var x := c.x + s * (r.size.x * 0.5)
		for k in 7:
			var u := (k + 0.5) / 7.0 * 2.0 - 1.0
			var h := rise * (1.0 - absf(u) * r.size.y * 0.5 / half) - 0.2
			_plank(Vector3(x, c.y + h * 0.5, c.z + u * r.size.y * 0.5), Vector3(0.35, h, r.size.y / 7.0 - 0.05), C_FENCE[k % 3])
	# A flag on top, a heart over the door, a rug inside.
	var pole := c + Vector3(r.size.x * 0.5 + 0.9, rise, 0)
	_rod(pole, pole + Vector3(0, 5.0, 0), 0.12, _painted(C_WHITE))
	_parts.ball(pole + Vector3(0, 5.1, 0), Vector3.ONE * 0.28, C_YELLOW)
	var heart := Vector3(r.position.x - 0.42, y + tall + 1.5, r.get_center().y)
	for s: float in [-1.0, 1.0]:
		_parts.ball(heart + Vector3(0, 0.25, s * 0.42), Vector3(0.2, 0.72, 0.5), Color("ff5f8a"), Basis(Vector3.RIGHT, s * 0.75))
	var rug := Vector3(r.get_center().x + 0.6, y, r.get_center().y)
	for ring: Array in [[3.6, 0.015, "ff8a3a"], [2.8, 0.025, "ffd84a"], [2.0, 0.035, "4fb6f0"], [1.1, 0.045, "ff6fa5"]]:
		_parts.cylinder(rug + Vector3(0, float(ring[1]), 0), ring[0], ring[0], 0.03, Surf.of(Color(str(ring[2])), Surf.WOOL), Basis.IDENTITY, 40)

## Height of the slide at z: straight, rounded at both ends.
static func _slide_y(z: float) -> float:
	var z0 := PLATFORM.end.y
	var length := SLIDE_END - z0
	var ease_len := 5.0
	var fall := DECK_Y / (length - ease_len)
	var d := clampf(z - z0, 0.0, length)
	if d < ease_len:
		return DECK_Y - fall * d * d / (2.0 * ease_len)
	if d > length - ease_len:
		return fall * pow(length - d, 2.0) / (2.0 * ease_len)
	return DECK_Y - fall * (d - ease_len * 0.5)

func _slide() -> void:
	var deck := _deck_body("SlideDeck")
	var faces := PackedVector3Array()
	var rails := PackedVector3Array()
	var z0 := PLATFORM.end.y
	var n := 42
	var yellow := C_YELLOW
	var solid_from := 0.0
	for k in n:
		var a := lerpf(z0, SLIDE_END, float(k) / n)
		var b := lerpf(z0, SLIDE_END, float(k + 1) / n)
		var ya := _slide_y(a) + 0.02
		var yb := _slide_y(b) + 0.02
		var v: Array[Vector3] = [Vector3(SLIDE_X.x, ya, a), Vector3(SLIDE_X.y, ya, a), Vector3(SLIDE_X.y, yb, b), Vector3(SLIDE_X.x, yb, b)]
		var up := Vector3(0, b - a, ya - yb).normalized()
		_flat_quad(v, yellow if k % 6 < 3 else Color("ffd84a"), up)
		faces.append_array(_up_faces(v))
		var under := Vector3.DOWN * 0.35
		_flat_quad([v[0] + under, v[1] + under, v[2] + under, v[3] + under], Color("e8a80a"), Vector3.DOWN)
		var turn := Basis(Vector3.RIGHT, atan2(ya - yb, b - a))
		for s: float in [-1.0, 1.0]:
			var x := SLIDE_X.x - 0.2 if s < 0.0 else SLIDE_X.y + 0.2
			var mid := Vector3(x, (ya + yb) * 0.5, (a + b) * 0.5)
			_parts.box(mid + Vector3(0, 0.4, 0), Vector3(0.4, 1.5, Vector2(b - a, ya - yb).length() + 0.12), C_RED, turn)
			_parts.cylinder(mid + Vector3(0, 1.2, 0), 0.34, 0.34, Vector2(b - a, ya - yb).length() + 0.1, C_RED, turn * Basis(Vector3.RIGHT, PI * 0.5), 12)
			rails.append_array(PackedVector3Array([Vector3(x, maxf(ya - 0.4, 0), a), Vector3(x, maxf(yb - 0.4, 0), b), Vector3(x, yb + 1.4, b),
				Vector3(x, maxf(ya - 0.4, 0), a), Vector3(x, yb + 1.4, b), Vector3(x, ya + 1.4, a)]))
		if (ya < 4.7 and solid_from == 0.0):
			solid_from = a
	_add_faces(deck, faces)
	_faces_shape(_solids, rails)
	# Solid under the low end, dressed with blue boards; two pairs of legs under the high part.
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for x: float in [SLIDE_X.x - 0.3, SLIDE_X.y + 0.3]:
		points.append_array([Vector3(x, 0, solid_from), Vector3(x, 0, SLIDE_END - 3.0), Vector3(x, _slide_y(solid_from) - 0.1, solid_from),
			Vector3(x, maxf(_slide_y(SLIDE_END - 3.0) - 0.1, 0.05), SLIDE_END - 3.0)])
		var m := int((SLIDE_END - 2.0 - solid_from) / 1.0)
		for k in m:
			var z := solid_from + 0.5 + k
			var h := _slide_y(z) - 0.2
			if h > 0.15:
				_parts.box(Vector3(x, h * 0.5, z), Vector3(0.3, h, 0.94), _painted(C_BLUE if k % 2 else Color("4b95f2")))
	hull.points = points
	var shape := CollisionShape3D.new()
	shape.shape = hull
	_solids.add_child(shape)
	shape.owner = _root
	var wide := SLIDE_X.y - SLIDE_X.x + 0.6
	_parts.box(Vector3((SLIDE_X.x + SLIDE_X.y) * 0.5, _slide_y(solid_from) * 0.5 - 0.1, solid_from), Vector3(wide, _slide_y(solid_from) - 0.3, 0.3), _painted(C_BLUE))
	for x: float in [SLIDE_X.x - 0.2, SLIDE_X.y + 0.2]:
		_rod(Vector3(x, 0, -17.0), Vector3(x, _slide_y(-17.0) - 0.3, -17.0), 0.36, C_BLUE)
		_round(Vector2(x, -17.0), 0.45, 7.0)

# --- Vegetables, beans, maze --------------------------------------------------------------------

func _patch() -> void:
	# Soil with raked furrows, a low edge of round stones (flat, nothing to bump into).
	var r := PATCH
	var n := int(r.size.y / 0.75)
	for k in n:
		var z0 := r.position.y + r.size.y * k / n
		var z1 := r.position.y + r.size.y * (k + 1) / n
		_flat_quad([Vector3(r.position.x, 0.025, z0), Vector3(r.end.x, 0.025, z0), Vector3(r.end.x, 0.025, z1), Vector3(r.position.x, 0.025, z1)],
			C_SOIL if k % 2 else C_SOIL_LIGHT)
	for k in 78:
		var u := float(k) / 78.0 * 4.0
		var corner := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		var p: Vector2 = (corner[int(u)] as Vector2).lerp(corner[(int(u) + 1) % 4], fposmod(u, 1.0))
		_parts.ball(_v3(p, 0.05), Vector3(_rand(0.8, 1.1), 0.24, _rand(0.6, 0.8)), Surf.of(Color("c4bba8") if k % 2 else C_STONE, Surf.ROCK), Basis(Vector3.UP, _rand(0, 3)), 0)
	for row: Array in ROWS:
		for x: float in row[3]:
			var at := Vector2(x, row[0])
			var size := _rand(0.92, 1.12)
			_parts.ball(_v3(at, 0.0), Vector3(float(row[2]) + 1.1, 0.4, float(row[2]) + 1.0), Surf.of(C_SOIL, Surf.SOIL))
			_place(_models, row[1], _v3(at, 0.1), _rand(0, TAU), size)
			_round(at, row[2], 5.0)
	# Name signs at the ends of the rows would need reading: a scarecrow instead.
	var c := Vector3(-79.2, 0, -57.0)
	_rod(c, c + Vector3(0, 7.4, 0), 0.24, _wood(C_LOG))
	_rod(c + Vector3(0, 5.2, -2.6), c + Vector3(0, 5.2, 2.6), 0.2, _wood(C_LOG))
	_parts.ball(c + Vector3(0, 4.3, 0), Vector3(0.95, 1.5, 1.15), Surf.of(Color("3b7dd8"), Surf.LINEN))
	for s: float in [-1.0, 1.0]:
		_parts.cylinder(c + Vector3(0, 5.15, s * 1.35), 0.42, 0.62, 1.9, Surf.of(Color("3b7dd8"), Surf.LINEN), Basis(Vector3.RIGHT, PI * 0.5 * -s), 12)
		for k in 5:
			_rod(c + Vector3(0, 5.2, s * 2.2), c + Vector3(sin(k * 1.3) * 0.35, 5.2 + cos(k * 1.3) * 0.35, s * 3.1), 0.05, Color("f2cf5a"), 5)
	_parts.ball(c + Vector3(0, 6.9, 0), Vector3(1.0, 1.05, 1.0), Surf.of(Color("f3d9a4"), Surf.LINEN))
	_parts.cylinder(c + Vector3(0, 7.5, 0), 1.9, 1.9, 0.14, Surf.of(Color("e6bb4c"), Surf.LINEN), Basis.IDENTITY, 24)
	_parts.cylinder(c + Vector3(0, 8.15, 0), 0.55, 1.0, 1.3, Surf.of(Color("e6bb4c"), Surf.LINEN), Basis.IDENTITY, 20)
	_parts.cylinder(c + Vector3(0, 7.7, 0), 1.03, 1.05, 0.3, C_RED, Basis.IDENTITY, 20)
	for s: float in [-1.0, 1.0]:
		_parts.ball(c + Vector3(0.88, 7.05, s * 0.38), Vector3.ONE * 0.15, C_BLACK)
	_parts.cylinder(c + Vector3(1.3, 6.8, 0), 0.02, 0.16, 0.8, Color("ff8a1f"), Basis(Vector3.BACK, -PI * 0.5), 10)
	_round(Vector2(c.x, c.z), 0.9, 6.0)

## Beans climb over arches of canes: a green tunnel to drive through.
func _bean_tunnel() -> void:
	var r := TUNNEL
	var x := r.get_center().x
	var half := r.size.x * 0.5
	var arches := 11
	var arch := func(a: float) -> Vector2: return Vector2(cos(a) * half, 3.0 + sin(a) * 4.4)
	for k in arches:
		var z := r.position.y + r.size.y * k / (arches - 1)
		for s: float in [-1.0, 1.0]:
			_rod(Vector3(x + s * half, 0, z), Vector3(x + s * half, 3.0, z), 0.18, _wood(Color("d2a05c")))
		for j in 12:
			var p: Vector2 = arch.call(PI * j / 12.0)
			var q: Vector2 = arch.call(PI * (j + 1) / 12.0)
			_rod(Vector3(x + p.x, p.y, z), Vector3(x + q.x, q.y, z), 0.16, _wood(Color("d2a05c")), 8)
	for a: float in [0.0, PI * 0.25, PI * 0.5, PI * 0.75, PI]:
		var p: Vector2 = arch.call(a)
		_rod(Vector3(x + p.x, p.y, r.position.y), Vector3(x + p.x, p.y, r.end.y), 0.12, _wood(Color("c08f4e")), 8)
	for s: float in [-1.0, 1.0]:
		_box_shape(_solids, Vector3(x + s * (half + 0.1), 1.6, r.get_center().y), Vector3(0.7, 3.2, r.size.y))
	# Beans, blossoms and a few leaves; GardenWorld grows the thick leaves over the arches.
	for k in 230:
		var z := _rand(r.position.y - 0.3, r.end.y + 0.3)
		var u := _rand(-0.42, 1.42)
		var p := Vector2(half if u < 0.0 else -half, 0.0)
		var out := Vector3(1, 0, 0) if u < 0.0 else Vector3(-1, 0, 0)
		if u >= 0.0 and u <= 1.0:
			p = arch.call(PI * u)
			out = Vector3(cos(PI * u), sin(PI * u), 0)
		else:
			p.y = 3.0 + 7.0 * (u if u < 0.0 else 1.0 - u)
		var at := Vector3(x + p.x, p.y, z) + out * _rand(-0.05, 0.35)
		var size := _rand(0.3, 0.55)
		var turn := _along(out) * Basis(Vector3.UP, _rand(0, TAU)) * Basis(Vector3.RIGHT, _rand(-0.5, 0.5))
		_parts.ball(at, Vector3(size, 0.1, size * 0.8), Surf.of([C_BEAN, Color("58ae3e"), Color("2f8a34")][k % 3], Surf.PAINTED), turn, 0)
		if k % 3 == 0:
			_parts.ball(at - out * 0.55, Vector3.ONE * 0.2, Color("ff5a4a") if k % 2 else C_WHITE, Basis.IDENTITY, 0)
		if k % 5 == 0 and p.y > 4.5:
			var hang := at - out * 0.6
			_parts.cylinder(hang - Vector3(0, 0.7, 0), 0.14, 0.1, 1.4, Color("8fce4f"), Basis(Vector3.BACK, _rand(-0.2, 0.2)), 8)

func _maze() -> void:
	# Pale gravel between the hedges.
	var g := MAZE.grow(-1.0)
	_flat_quad([Vector3(g.position.x, 0.02, g.position.y), Vector3(g.end.x, 0.02, g.position.y), Vector3(g.end.x, 0.02, g.end.y), Vector3(g.position.x, 0.02, g.end.y)], C_PATH)
	for wall: Array in HEDGES:
		_hedge(wall[0], wall[1])
	# Round trees in pots at both ways in, and a stone ring in the middle.
	for p: Vector2 in [Vector2(52.6, -49), Vector2(66.4, -49), Vector2(34, -85.4), Vector2(34, -70.6)]:
		_pot(p, 1.5, Color("c9603a"))
		_parts.cylinder(_v3(p, 3.4), 0.2, 0.24, 3.0, Surf.of(C_WOOD_DARK, Surf.BARK))
		_parts.ball(_v3(p, 5.6), Vector3.ONE * 1.7, C_HEDGE)
	for k in 20:
		var a := TAU * k / 20.0
		_parts.ball(Vector3(60.5 + cos(a) * 5.0, 0.03, -74 + sin(a) * 5.0), Vector3(0.7, 0.18, 0.5), Surf.of(C_STONE, Surf.ROCK), Basis(Vector3.UP, -a), 0)

## A clipped hedge from a to b: solid, with leaves (TownLook turns the green balls into them).
func _hedge(a: Vector2, b: Vector2, tall := 3.2) -> void:
	var d := b - a
	var yaw := atan2(d.x, d.y)
	_parts.box(_v3((a + b) * 0.5, tall * 0.3), Vector3(1.6, tall * 0.6, d.length() + 1.0), Surf.of(Color("2c7030"), Surf.LEAVES), Basis(Vector3.UP, yaw))
	_box_shape(_solids, _v3((a + b) * 0.5, tall * 0.5), Vector3(2.3, tall, d.length() + 2.0), yaw)
	var n := maxi(2, int(round(d.length() / 1.45)) + 1)
	for k in n:
		var p := a.lerp(b, float(k) / (n - 1))
		_parts.ball(_v3(p, tall * 0.55), Vector3(1.32, tall * 0.5, 1.32), C_HEDGE if k % 2 else C_GREEN)

func _pot(at: Vector2, r: float, color: Color) -> void:
	_parts.cylinder(_v3(at, r * 0.75), r, r * 0.72, r * 1.5, Surf.of(color, Surf.CERAMIC), Basis.IDENTITY, 24)
	_parts.cylinder(_v3(at, r * 1.42), r * 1.12, r * 1.12, r * 0.32, Surf.of(color.lightened(0.08), Surf.CERAMIC), Basis.IDENTITY, 24)
	_parts.cylinder(_v3(at, r * 1.56), r * 0.95, r * 0.95, 0.1, Surf.of(C_SOIL, Surf.SOIL), Basis.IDENTITY, 20)
	_round(at, r * 1.1, 4.0)

# --- Pond, leaves, washing ------------------------------------------------------------------------

func _lake() -> void:
	var block := _body("PondBlock")
	block.add_to_group(&"no_drive", true)
	var pond := Pond.new()
	pond.name = "PondWater"
	pond.radius = LAKE_R
	pond.shape_seed = 4
	pond.ducks = 3
	pond.lily_pads = 14
	pond.position = _v3(LAKE, 0.0)
	_root.add_child(pond)
	pond.owner = _root
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = LAKE_R
	cylinder.height = BLOCK_TOP
	shape.shape = cylinder
	shape.position = _v3(LAKE, BLOCK_TOP * 0.5)
	block.add_child(shape)
	shape.owner = _root
	_garden_bridge()
	# Boulders and reeds on the shore.
	for k in 26:
		var a := TAU * k / 26.0 + 0.1
		if absf(sin(a)) < 0.42:
			continue
		var p := LAKE + Vector2(cos(a), sin(a)) * (Pond.shore_radius(a, LAKE_R, 4) + 0.9)
		var r := _rand(0.6, 1.25)
		_parts.ball(_v3(p, r * 0.25), Vector3(r * 1.2, r * 0.75, r), Surf.of(C_STONE if k % 3 else Color("b8ae9c"), Surf.ROCK), Basis(Vector3.UP, _rand(0, 3)), 0)

## The wooden bridge over the pond, from west to east: the size and arch of the town's bridges.
func _garden_bridge() -> void:
	var half := BRIDGE_LENGTH * 0.5
	var n := 44
	var y := func(u: float) -> float: return BRIDGE_ARCH * (0.5 + 0.5 * cos(PI * clampf(u / half, -1.0, 1.0)))
	var at := func(u: float, d: float, up: float) -> Vector3: return Vector3(LAKE.x + u, float(y.call(u)) + up, LAKE.y + d)
	var deck := PackedVector3Array()
	var rails := PackedVector3Array()
	var rail_end := half - 4.0
	for k in n:
		var u0 := -half + BRIDGE_LENGTH * k / n
		var u1 := -half + BRIDGE_LENGTH * (k + 1) / n
		var v: Array[Vector3] = [at.call(u0, -BRIDGE_HALF, 0.0), at.call(u0, BRIDGE_HALF, 0.0), at.call(u1, BRIDGE_HALF, 0.0), at.call(u1, -BRIDGE_HALF, 0.0)]
		deck.append_array(_up_faces(v))
		var up := Vector3.UP * 0.03
		_flat_quad([v[0] + up, v[1] + up, v[2] + up, v[3] + up], C_PLANK[(k * 5) % 3], (v[1] - v[0]).cross(v[3] - v[0]).normalized())
		var under := Vector3.DOWN * 0.5
		_flat_quad([v[0] + under, v[1] + under, v[2] + under, v[3] + under], Color("613b1e"), Vector3.DOWN)
		for s: float in [-1.0, 1.0]:
			var e0: Vector3 = at.call(u0, s * BRIDGE_HALF, 0.03)
			var e1: Vector3 = at.call(u1, s * BRIDGE_HALF, 0.03)
			_flat_quad([e0, e0 + Vector3.DOWN * 0.7, e1 + Vector3.DOWN * 0.7, e1], C_LOG, Vector3(0, 0, s))
			if absf((u0 + u1) * 0.5) > rail_end:
				continue
			var r0: Vector3 = at.call(u0, s * (BRIDGE_HALF - 0.15), 0.0)
			var r1: Vector3 = at.call(u1, s * (BRIDGE_HALF - 0.15), 0.0)
			# The railing's wall reaches down to the ground: no kart on the bank gets under the deck.
			var g0 := Vector3(r0.x, 0.0, r0.z)
			var g1 := Vector3(r1.x, 0.0, r1.z)
			rails.append_array([g0, r0 + Vector3.UP * 1.3, r1 + Vector3.UP * 1.3, g0, r1 + Vector3.UP * 1.3, g1])
			for h: float in [0.6, 1.2]:
				_rod(r0 + Vector3.UP * h, r1 + Vector3.UP * h, 0.12 if h < 1.0 else 0.17, _wood(C_FENCE[2]), 8)
			if k % 4 == 0 or u1 + 0.5 > rail_end:
				_parts.box(r0 + Vector3.UP * 0.6, Vector3(0.36, 1.5, 0.36), _wood(C_LOG))
				_parts.ball(r0 + Vector3.UP * 1.5, Vector3.ONE * 0.3, BRICK_COLORS[(k / 4) % BRICK_COLORS.size()])
	_faces_shape(_drive, deck)
	_faces_shape(_solids, rails)

## Raked leaves under a rake: karts drive right through (GardenWorld lets them fly).
func _leaf_pile() -> void:
	var c := _v3(LEAVES, 0)
	var rake := c + Vector3(-10.5, 0, -3)
	_rod(rake, rake + Vector3(-3.0, 11.0, 0.5), 0.2, _wood(Color("d2a05c")))
	_parts.box(rake + Vector3(0, 0.3, 0), Vector3(0.4, 0.4, 5.0), _painted(C_GREEN.darkened(0.2)))
	for k in 9:
		_rod(rake + Vector3(0, 0.3, -2.2 + k * 0.55), rake + Vector3(0.7, 0.0, -2.2 + k * 0.55), 0.07, C_STONE_DARK, 6)
	# The hedgehog's little house of sticks.
	var hut := LEAVES + Vector2(3, -13)
	var at := _v3(hut, 0)
	for k in 12:
		var a := PI * k / 11.0
		_rod(at + Vector3(cos(a) * 3.0, 0, -0.4 + sin(a) * 0.3), at + Vector3(cos(a) * 0.3, 4.0, 0), 0.3, Surf.of(C_LOG if k % 2 else C_WOOD_DARK, Surf.WOOD_Y))
		_rod(at + Vector3(cos(a) * 3.0, 0, -4.0), at + Vector3(cos(a) * 0.3, 4.0, -4.0), 0.3, Surf.of(C_LOG if k % 2 else C_WOOD_DARK, Surf.WOOD_Y))
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var u := (k + 0.5) / 5.0
			_parts.box(at + Vector3(s * lerpf(3.0, 0.2, u), 4.0 * u + 0.1, -2.0), Vector3(1.15, 0.24, 5.0), _wood(C_PLANK[k % 3]), Basis(Vector3.BACK, s * -0.95))
	_box_shape(_solids, at + Vector3(0, 1.5, -2.0), Vector3(5.6, 3.0, 4.8))

func _washing_line() -> void:
	for p: Vector2 in LINE:
		_parts.cylinder(_v3(p, 6.5), 0.32, 0.38, 13.0, _painted(C_WHITE), Basis.IDENTITY, 14)
		_parts.box(_v3(p, 12.4), Vector3(5.4, 0.45, 0.45), _painted(C_WHITE))
		_parts.ball(_v3(p, 13.2), Vector3.ONE * 0.5, C_RED)
		_round(p, 0.6, 12.0)
	# A basket with pegs.
	var basket := Vector2(83, -36)
	_parts.cylinder(_v3(basket, 1.5), 2.3, 1.8, 3.0, Surf.of(Color("c98d52"), Surf.LINEN), Basis.IDENTITY, 24)
	for k in 5:
		_parts.ball(_v3(basket + Vector2.from_angle(k * 1.3) * 1.1, 3.1), Vector3(1.0, 0.7, 0.9), Surf.of(BRICK_COLORS[k], Surf.LINEN))
	_round(basket, 2.4, 4.0)

# --- Terrace, house, fence ------------------------------------------------------------------------

func _terrace() -> void:
	var x0 := -HOUSE_X
	var rows := 27
	for k in rows:
		var z0 := lerpf(TERRACE_Z, G_HI.y, float(k) / rows)
		var z1 := lerpf(TERRACE_Z, G_HI.y, float(k + 1) / rows) - 0.07
		var cut := x0 + fposmod(k * 37.0, 60.0) + 20.0
		for part: Array in [[x0, cut - 0.05, 0], [cut, HOUSE_X, 1]]:
			_flat_quad([Vector3(part[0], 0.07, z0), Vector3(part[1], 0.07, z0), Vector3(part[1], 0.07, z1), Vector3(part[0], 0.07, z1)], C_PLANK[(k * 5 + int(part[2])) % 3])
	_flat_quad([Vector3(x0, 0.055, TERRACE_Z), Vector3(HOUSE_X, 0.055, TERRACE_Z), Vector3(HOUSE_X, 0.055, G_HI.y), Vector3(x0, 0.055, G_HI.y)], Color("613b1e"))
	# A big table to drive under, with chairs, a cloth and a parasol.
	var t := Vector3(36, 0, 87)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_parts.box(t + Vector3(s.x * 9.0, 4.4, s.y * 5.0), Vector3(1.0, 8.8, 1.0), _painted(C_WHITE))
		_round(Vector2(t.x + s.x * 9.0, t.z + s.y * 5.0), 0.8, 8.0)
	_parts.box(t + Vector3(0, 9.0, 0), Vector3(21, 0.7, 13), _painted(C_WHITE))
	_parts.box(t + Vector3(0, 9.42, 0), Vector3(21.4, 0.14, 13.4), Surf.of(Color("ff6f61"), Surf.LINEN))
	for k in 11:
		for s: float in [-1.0, 1.0]:
			_parts.box(t + Vector3(-9.7 + k * 1.95, 8.7, s * 6.75), Vector3(1.95, 1.5, 0.12), Surf.of(Color("ff6f61") if k % 2 else C_WHITE, Surf.LINEN))
	_parts.cylinder(t + Vector3(-5, 11.2, 0), 1.3, 1.0, 3.4, Surf.of(Color("9fd8ff"), Surf.CERAMIC), Basis.IDENTITY, 20)
	_parts.ball(t + Vector3(5.5, 10.0, 2), Vector3(2.4, 0.5, 2.4), Surf.of(C_WHITE, Surf.CERAMIC))
	for k in 5:
		_parts.ball(t + Vector3(5.5 + cos(k * 1.26) * 1.2, 10.8, 2 + sin(k * 1.26) * 1.2), Vector3.ONE * 0.75, C_RED if k % 2 else C_YELLOW)
	_rod(t + Vector3(0, 9, 0), t + Vector3(0, 23, 0), 0.35, _wood(C_LOG))
	_parts.tent_roof(t + Vector3(0, 19, 0), 14.0, 5.0, [Color("ffc81e"), C_WHITE] as Array[Color], 16, 1.3)
	for s: float in [-1.0, 1.0]:
		var chair := t + Vector3(s * 16.5, 0, 0)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_parts.box(chair + Vector3(q.x * 2.1, 2.7, q.y * 2.1), Vector3(0.6, 5.4, 0.6), _painted(C_BLUE))
		_parts.box(chair + Vector3(0, 5.5, 0), Vector3(5.2, 0.6, 5.2), _painted(C_BLUE))
		_parts.box(chair + Vector3(0, 6.0, 0), Vector3(4.4, 0.6, 4.4), Surf.of(C_YELLOW, Surf.LINEN))
		for k in 3:
			_parts.box(chair + Vector3(s * 2.2, 7.4 + k * 1.7, 0), Vector3(0.4, 1.1, 5.0), _painted(C_BLUE))
		for q: float in [-1.0, 1.0]:
			_parts.box(chair + Vector3(s * 2.2, 8.4, q * 2.3), Vector3(0.5, 6.0, 0.5), _painted(C_BLUE))
		_box_shape(_solids, chair + Vector3(0, 2.5, 0), Vector3(5.0, 5.0, 5.0))
	# The kettle barbecue.
	var grill := Vector3(-44, 0, 91)
	for k in 3:
		var a := TAU * k / 3.0
		_rod(grill + Vector3(cos(a) * 2.6, 0, sin(a) * 2.6), grill + Vector3(cos(a) * 1.4, 5.0, sin(a) * 1.4), 0.2, Surf.of(C_STONE_DARK, Surf.METAL))
	_parts.ball(grill + Vector3(0, 6.4, 0), Vector3(3.1, 2.3, 3.1), Color("e3241b"))
	_parts.cylinder(grill + Vector3(0, 6.5, 0), 3.2, 3.2, 0.3, Surf.of(C_STONE, Surf.METAL), Basis.IDENTITY, 28)
	_parts.box(grill + Vector3(0, 9.0, 0), Vector3(1.8, 0.4, 0.4), _wood(C_WOOD_DARK))
	_round(Vector2(grill.x, grill.z), 3.0, 8.0)
	# Pots with flowers along the front edge, left and right of the way out.
	for p: Vector2 in [Vector2(-14, 74.5), Vector2(14, 74.5), Vector2(-54, 76), Vector2(54, 76), Vector2(-20, 95), Vector2(20, 95)]:
		_pot(p, 2.2, Color("d0693f"))
		for k in 3:
			var a := TAU * k / 3.0
			_place(_flowers, ["tulip_red", "daisy", "tulip_yellow"][k], _v3(p + Vector2.from_angle(a) * 1.0, 3.2), a, 0.72)

## The back of our house: it stands behind the start, the glass door in the middle.
func _house_front() -> void:
	var z := G_HI.y + 1.0
	var tall := 34.0
	var wall := Surf.of(C_WALL, Surf.PLASTER)
	_parts.box(Vector3(0, tall * 0.5, z + 2.0), Vector3(HOUSE_X * 2.0, tall, 4.0), wall)
	_parts.box(Vector3(0, tall + 0.4, z + 0.2), Vector3(HOUSE_X * 2.0 + 4.0, 1.4, 8.4), _painted(C_WHITE))
	_parts.box(Vector3(0, 1.0, z - 0.2), Vector3(HOUSE_X * 2.0 + 0.4, 2.0, 0.6), Surf.of(C_STONE, Surf.COBBLE))
	_box_shape(_solids, Vector3(0, 8, z + 1.0), Vector3(HOUSE_X * 2.0, 16, 2.4))
	var frame := _painted(C_WHITE)
	var glass := Color("9fd6ff")
	var window := func(x: float, y: float, w: float, h: float, bars: int) -> void:
		_parts.box(Vector3(x, y, z - 0.1), Vector3(w, h, 0.3), glass)
		_windows.append(Vector4(x, y, w, h))
		_parts.box(Vector3(x, y + h * 0.5 + 0.3, z - 0.3), Vector3(w + 1.8, 0.9, 0.7), frame)
		_parts.box(Vector3(x, y - h * 0.5 - 0.3, z - 0.5), Vector3(w + 2.2, 0.8, 1.2), frame)
		for k in bars + 1:
			_parts.box(Vector3(x - w * 0.5 + w * k / bars, y, z - 0.3), Vector3(0.7, h, 0.6), frame)
	# Terrace door with two wings, a step and a mat.
	window.call(0.0, 12.0, 26.0, 22.0, 2)
	_parts.box(Vector3(0, 12, z - 0.3), Vector3(26, 0.7, 0.6), frame)
	for s: float in [-1.0, 1.0]:
		_parts.cylinder(Vector3(s * 1.4, 10.5, z - 0.9), 0.2, 0.2, 2.4, Surf.of(C_YELLOW, Surf.METAL))
	_parts.box(Vector3(0, 0.12, 97.4), Vector3(15, 0.12, 4.4), Surf.of(Color("b5533c"), Surf.WOOL))
	for x: float in [-41.0, -26.5, 26.5, 41.0]:
		window.call(x, 13.0, 8.6, 11.0, 2)
	for x: float in [-41.0, -20.5, 0.0, 20.5, 41.0]:
		window.call(x, 27.5, 8.0, 8.0, 2)
		for s: float in [-1.0, 1.0]:
			_parts.box(Vector3(x + s * 6.3, 27.5, z - 0.3), Vector3(3.4, 9.0, 0.5), _painted(Color("3f9fd0")))
			for k in 6:
				_parts.box(Vector3(x + s * 6.3, 24.3 + k * 1.3, z - 0.6), Vector3(2.7, 0.35, 0.3), _painted(Color("2f87b8")))
	for x: float in [-41.0, -26.5, 26.5, 41.0]:
		_parts.box(Vector3(x, 6.6, z - 1.4), Vector3(9.4, 1.6, 2.0), _wood(C_WOOD))
		for k in 9:
			_parts.ball(Vector3(x - 4.0 + k, 7.7 + 0.25 * (k % 2), z - 1.6 - 0.3 * (k % 2)), Vector3.ONE * 0.75, BRICK_COLORS[(k * 2) % BRICK_COLORS.size()] if k % 3 else Color("58ae3e"))
	# The roof in rows of tiles, gutter, chimney.
	var rows := 9
	for k in rows:
		var u := float(k) / rows
		_parts.box(Vector3(0, tall + 1.6 + u * 15.0, z - 3.0 + u * 17.0), Vector3(HOUSE_X * 2.0 + 6.0 - 0.6 * (k % 2), 0.9, 3.0), _painted(C_ROOF if k % 2 else C_ROOF.darkened(0.12)),
			Basis(Vector3.RIGHT, -0.72))
	_parts.cylinder(Vector3(0, tall + 0.2, z - 4.2), 0.7, 0.7, HOUSE_X * 2.0 + 6.0, Surf.of(C_STONE, Surf.METAL), Basis(Vector3.BACK, PI * 0.5), 12)
	_parts.box(Vector3(30, tall + 15, z + 10), Vector3(5, 13, 5), Surf.of(Color("b5533c"), Surf.COBBLE))
	# Two wall lamps beside the door (GardenWorld lights them at bedtime).
	for s: float in [-1.0, 1.0]:
		_parts.box(Vector3(s * 16.8, 17.0, z - 0.5), Vector3(0.7, 2.4, 0.7), Surf.of(C_BLACK, Surf.METAL))
		_parts.ball(Vector3(s * 16.8, 16.0, z - 1.4), Vector3(0.9, 1.2, 0.9), Surf.of(Color("ffe2a0"), Surf.GLOW))

## Tall boards round the garden (solid).
func _fence() -> void:
	var tall := 9.0
	var side := func(a: Vector2, b: Vector2) -> void:
		var d := b - a
		var yaw := atan2(d.x, d.y)
		var inward := Vector3(d.y, 0, -d.x).normalized()
		if inward.dot(Vector3(-a.x, 0, -a.y)) < 0.0:
			inward = -inward
		var n := int(round(d.length() / 2.7))
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var h := tall + 0.35 * sin(k * 2.4)
			var color: Color = C_FENCE[(k * 7 + k / 5) % 3]
			_plank(_v3(p, h * 0.5), Vector3(0.5, h, d.length() / n - 0.14), color, yaw)
			_parts.cylinder(_v3(p, h), 1.24, 1.24, 0.5, Surf.of(color, Surf.WOOD_Y), Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5), 12)
		for h: float in [2.2, 6.8]:
			_plank(_v3((a + b) * 0.5, h) - inward * 0.5, Vector3(0.5, 0.9, d.length()), C_LOG, yaw)
		_box_shape(_solids, _v3((a + b) * 0.5, 5.0) - inward * 0.4, Vector3(1.4, 10, d.length() + 2.0), yaw)
	var lo := G_LO
	var hi := G_HI
	side.call(Vector2(lo.x, lo.y), Vector2(hi.x, lo.y))
	side.call(Vector2(lo.x, lo.y), Vector2(lo.x, hi.y))
	side.call(Vector2(hi.x, lo.y), Vector2(hi.x, hi.y))
	side.call(Vector2(lo.x, hi.y), Vector2(-HOUSE_X, hi.y))
	side.call(Vector2(HOUSE_X, hi.y), Vector2(hi.x, hi.y))
	# Sunflowers look over the lawn from the fence, bushes between them.
	for spec: Array in [[lo.x + 3.0, -34.0, PI * 0.5], [lo.x + 3.0, -26.5, PI * 0.5], [lo.x + 3.2, 28.0, PI * 0.5], [lo.x + 2.8, 34.0, PI * 0.5],
			[hi.x - 3.0, 18.0, -PI * 0.5], [hi.x - 3.4, 24.0, -PI * 0.5], [hi.x - 2.8, 52.0, -PI * 0.5], [hi.x - 3.2, -12.0, -PI * 0.5]]:
		_place(_flowers, "sunflower", Vector3(spec[0], 0, spec[1]), float(spec[2]) + _rand(-0.25, 0.25), _rand(0.85, 1.12))
	for x: float in [-6.0, 10.0, 16.0, 29.0]:
		_place(_flowers, "sunflower", Vector3(x, 0, lo.y + 3.0), _rand(-0.25, 0.25), _rand(0.85, 1.1))

# --- Flowers, trees, small things -------------------------------------------------------------------

func _beds() -> void:
	for bed: Array in BEDS:
		var c: Vector2 = bed[0]
		var r: Vector2 = bed[1]
		var n := 36
		for k in n:
			var a := TAU * k / n
			var b := TAU * (k + 1) / n
			_flat_quad([_v3(c, 0.024), _v3(c, 0.024), _v3(c + Vector2(cos(a), sin(a)) * r, 0.024), _v3(c + Vector2(cos(b), sin(b)) * r, 0.024)], C_SOIL)
			_parts.ball(_v3(c + Vector2(cos(a), sin(a)) * (r + Vector2(0.3, 0.3)), 0.05), Vector3(0.75, 0.22, 0.55), Surf.of(C_WHITE.darkened(0.08) if k % 2 else C_STONE, Surf.ROCK), Basis(Vector3.UP, -a), 0)
		var kinds: Array = bed[2]
		var many := int(r.x * r.y * 0.17)
		for k in many:
			# Evenly over the bed (golden angle), no two in one place.
			var p := c + Vector2.from_angle(k * 2.39996) * r * sqrt((k + 0.5) / many) * 0.88
			_place(_flowers, kinds[k % kinds.size()], _v3(p, 0.0), _rand(0, TAU), _rand(0.8, 1.15))

func _garden_trees() -> void:
	for k in BIG_TREES.size():
		var p: Vector2 = BIG_TREES[k]
		if _on_path(p, 1.6):
			push_error("Garten: a tree at %s stands on a path." % p)
		var h := _rand(11.0, 15.0)
		_parts.cylinder(_v3(p, 2.7), 0.6, 0.65, 5.4, C_WOOD_DARK)
		_parts.ball(_v3(p, h * 0.62), Vector3(3.6, h * 0.38, 3.6), C_HEDGE if k % 3 else C_GREEN)
		_round(p, 0.9, 6.0)
	# Bushes along the fence.
	for spec: Array in [[Vector2(-88, -48), Vector2(-88, -40)], [Vector2(-88, 50), Vector2(-88, 72)], [Vector2(88, 34), Vector2(88, 48)],
			[Vector2(88, -40), Vector2(88, -20)], [Vector2(-18, -100), Vector2(-12, -100)], [Vector2(-88, 95), Vector2(-64, 95)], [Vector2(64, 95), Vector2(88, 95)]]:
		var a: Vector2 = spec[0]
		var b: Vector2 = spec[1]
		var n := int(a.distance_to(b) / 3.0) + 1
		for k in n:
			_parts.ball(_v3(a.lerp(b, float(k) / maxi(n - 1, 1)), 1.7), Vector3(2.0, _rand(1.6, 2.4), 2.0), C_HEDGE if k % 2 else C_GREEN)
		_box_shape(_solids, _v3((a + b) * 0.5, 1.6), Vector3(3.4, 3.2, a.distance_to(b) + 3.0), atan2((b - a).x, (b - a).y))

func _little_things() -> void:
	for p: Vector2 in TOADSTOOLS:
		var size := _rand(0.7, 1.05)
		_place(_models, "toadstool", _v3(p, 0), _rand(0, TAU), size)
		_place(_models, "toadstool", _v3(p + Vector2(2.6, 1.1), 0), _rand(0, TAU), size * 0.5)
		_round(p, 1.0 * size, 3.0)
	# The hose from the house to the sprinkler, flat on the lawn.
	var hose := _smooth([Vector2(-24, 99), Vector2(-24, 80), Vector2(-34, 70), Vector2(-36, 56), Vector2(-30, 46), Vector2(-32, 36), Vector2(SPRINKLER.x - 1.0, SPRINKLER.y)], 0.9)
	for k in hose.size() - 1:
		_rod(_v3(hose[k], 0.16), _v3(hose[k + 1], 0.16), 0.2, Color("2fc04a"), 8)
	_parts.cylinder(_v3(SPRINKLER, 0.4), 0.5, 1.1, 0.8, C_BLUE, Basis.IDENTITY, 20)
	_parts.ball(_v3(SPRINKLER, 0.95), Vector3(0.45, 0.35, 0.45), C_YELLOW)
	_round(SPRINKLER, 1.0, 1.4)
	# A wheelbarrow with earth by the patch and a stack of flowerpots by the terrace.
	var barrow := Vector3(-38, 0, -47.0)
	var turn := Basis(Vector3.UP, 0.6)
	_parts.box(barrow + Vector3(0, 2.3, 0), Vector3(3.4, 1.9, 4.6), Surf.of(Color("2fa35a"), Surf.PAINTED), turn)
	_parts.ball(barrow + Vector3(0, 3.1, 0), Vector3(1.6, 0.9, 2.2), Surf.of(C_SOIL, Surf.SOIL), turn)
	_parts.cylinder(barrow + turn * Vector3(0, 1.0, 3.0), 1.0, 1.0, 0.7, C_BLACK, turn * Basis(Vector3.BACK, PI * 0.5), 20)
	_parts.cylinder(barrow + turn * Vector3(0, 1.0, 3.0), 0.5, 0.5, 0.76, C_YELLOW, turn * Basis(Vector3.BACK, PI * 0.5), 16)
	for s: float in [-1.0, 1.0]:
		_rod(barrow + turn * Vector3(s * 1.0, 1.1, 3.0), barrow + turn * Vector3(s * 1.5, 2.2, -5.0), 0.17, _wood(C_LOG))
		_rod(barrow + turn * Vector3(s * 1.2, 0, -1.6), barrow + turn * Vector3(s * 1.2, 1.6, -1.6), 0.16, _wood(C_LOG))
	_round(Vector2(barrow.x, barrow.z), 2.7, 4.0)

func _life() -> void:
	var life := GardenWorld.new()
	life.name = "GardenWorld"
	life.tree = _v3(TREE, 0)
	life.leaves = _v3(LEAVES, 0)
	life.pond = _v3(LAKE, 0)
	life.pond_radius = LAKE_R
	life.sprinkler = _v3(SPRINKLER, 0)
	life.washing = PackedVector3Array([_v3(LINE[0], 12.4), _v3(LINE[1], 12.4)])
	life.tunnel = Rect2(TUNNEL)
	life.hut = Vector3(HUT.get_center().x, DECK_Y, HUT.get_center().y)
	life.windows = _windows
	life.house_z = G_HI.y + 1.0 - 0.28
	var beds := PackedVector3Array()
	for bed: Array in BEDS:
		beds.append(_v3(bed[0], 0))
	life.beds = beds
	_root.add_child(life)
	life.owner = _root
	# The gnomes and the sprinkler's water are the Gartenrunde's.
	var garden := GardenLife.new()
	garden.name = "GardenLife"
	garden.sprinkler = _v3(SPRINKLER, 0)
	garden.sprinkler_reach = 15.0
	garden.gnomes = GNOMES.size()
	var puddles: Array[Vector4] = []
	for p: Vector2 in [SPRINKLER + Vector2(5, 13), SPRINKLER + Vector2(-9, 9)]:
		puddles.append(Vector4(p.x, 0.0, p.y, 3.0))
	garden.puddles = puddles
	_root.add_child(garden)
	garden.owner = _root
	for k in GNOMES.size():
		var spec: Array = GNOMES[k]
		var gnome := (load(MODELS % str(spec[0])) as PackedScene).instantiate() as Node3D
		gnome.name = "Gnome%d" % k
		gnome.transform = Transform3D(Basis(Vector3.UP, spec[2]), _v3(spec[1], 0))
		garden.add_child(gnome)
		gnome.owner = _root
		_round(spec[1], 1.2, 5.0)
	for p in puddles:
		_parts.cylinder(Vector3(p.x, 0.02, p.z), p.w, p.w, 0.04, Color("6cc0f2"), Basis.IDENTITY, 32)

# --- Markers, files --------------------------------------------------------------------------------

func _garden_markers() -> void:
	var spots := _node("Spots")
	for i in G_STARTS.size():
		_marker(spots, "Start%d" % i, _v3(G_STARTS[i], 0.0), PI)
	for i in G_PARKING.size():
		_marker(spots, "Park%d" % i, _v3(G_PARKING[i], 0.0), PI)
	var finds := _node("Finds")
	for spec: Array in G_FINDS:
		_marker(finds, spec[0], _v3(spec[1], spec[2]), 0.0).set_meta("for", spec[3])
	var friends := _node("Friends")
	for spec: Array in G_FRIENDS:
		var m := _marker(friends, spec[0], _v3(spec[3], 0.0), spec[4])
		m.set_meta("model", spec[1])
		m.set_meta("height", spec[2])

## Turbo arrows: on the way from the house, on the long bend in the east, down the lawn.
func _garden_pads() -> void:
	var pads := _node("BoostPads")
	for spec: Array in [[0, 0.09], [0, 0.4], [0, 0.72], [3, 0.55]]:
		var line: PackedVector2Array = _path_lines[spec[0]][1]
		var k := int(line.size() * float(spec[1]))
		var d := _dir(line, k)
		var pad := BoostPad.new()
		pad.name = "Pad%d" % (pads.get_child_count() + 1)
		pad.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), _v3(line[k], 0.06))
		pads.add_child(pad)
		pad.owner = _root

func _save() -> void:
	_ground_st.index()
	_ground_st.set_material(_vertex_mat())
	ResourceSaver.save(_ground_st.commit(), "res://scenes/worlds/garten_ground.res")
	ResourceSaver.save(_parts.build().mesh, "res://scenes/worlds/garten_things.res")
	# The names TownLook looks for: it draws the lawn and turns green balls into leaves.
	for spec: Array in [["GroundMesh", "res://scenes/worlds/garten_ground.res"], ["TownMesh", "res://scenes/worlds/garten_things.res"]]:
		var node := MeshInstance3D.new()
		node.name = spec[0]
		node.mesh = load(spec[1])
		_root.add_child(node)
		node.owner = _root
