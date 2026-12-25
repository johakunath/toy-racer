class_name TrackForest extends TrackPlay
## The animals' forest of the Waldkurs, called by tools/tile_road.gd: a village of tree houses with
## rope bridges over the road, a hollow log to drive through, toadstool houses, a waterfall into
## the pond, the picnic table, the sleeping bear's bed. Still things go into waldkurs_forest.res;
## what lives and moves is a ForestLife node. Nothing here has collision.

static var C_OAK := Surf.of(Color("7d5434"), Surf.BARK)
static var C_BOARD := Surf.of(Color("b9854c"), Surf.WOOD_X)
static var C_BOARD_DARK := Surf.of(Color("93633a"), Surf.WOOD_X)
static var C_WALL := Surf.of(Color("d8a566"), Surf.WOOD_Y)
static var C_WALL_DARK := Surf.of(Color("c08d50"), Surf.WOOD_Y)
static var C_THATCH := Surf.of(Color("d9a441"), Surf.WOOL)
static var C_WINDOW := Surf.of(Color("ffc85a"), Surf.GLOW)
static var C_MOSS := Surf.of(Color("6f9f2e"), Surf.GRASS)
static var C_LOG_IN := Surf.of(Color("a8794c"), Surf.WOOD_X)
static var C_CUT := Surf.of(Color("e6bd80"), Surf.PLASTER)
static var C_CUT_DARK := Surf.of(Color("c4904f"), Surf.PLASTER)
static var C_CLIFF := Surf.of(Color("9d938c"), Surf.ROCK)
static var C_CLIFF_DARK := Surf.of(Color("7f7672"), Surf.ROCK)
static var C_TOADSTEM := Surf.of(Color("fff1d8"), Surf.PLASTER)
static var C_ROPE_OLD := Surf.of(Color("d9b071"), Surf.WOOL)
const ROOFS: Array[Color] = [Color("d8432e"), Color("e8881e"), Color("3f8f4a"), Color("7a4fc0"), Color("2f7fc8")]

const DECK := 6.4            ## height of the tree houses' floor
const DECK_R := 2.9
## The village: [middle, colour of the roof (index), height of the tree]
const HOUSES := [[Vector2(41.2, 12.0), 0, 15.0], [Vector2(56.0, 12.5), 1, 14.0], [Vector2(30.0, 26.1), 2, 16.0], [Vector2(17.5, 11.2), 3, 14.5], [Vector2(30.0, 41.0), 4, 14.0]]
const BRIDGES := [[3, 2], [2, 0], [0, 1], [2, 4]]
const ZIP := [1, 4]          ## the rope slide runs from this house to that one
const LOG := [224.0, 240.0]  ## the hollow log, metres along the track
const LOG_R := 5.3
const LOG_Y := 1.0           ## its middle above the road
const BEAR := [Vector2(-7.6, 3.7), PI * 0.5, 1.45]
const OAK := [Vector2(3.7, 62.0), PI, 1.9]     ## the old tree with a face
const FEAST := [Vector2(47.0, 41.2), 0.0]
## Toadstool houses: [middle, size, colour]
const TOADSTOOLS := [[Vector2(77.5, 41.0), 1.25, "e3241b"], [Vector2(83.0, 49.5), 1.6, "e8731e"], [Vector2(76.5, 56.5), 1.1, "8e44d8"], [Vector2(11.2, 31.0), 1.0, "e3241b"], [Vector2(27.0, 11.2), 0.95, "2f7fe8"]]
## [animal, middle, yaw, size]
const ANIMALS := [
	["deer", Vector2(31.6, -5.6), 0.5, 1.0], ["deer", Vector2(27.6, -7.2), 0.1, 0.8], ["deer", Vector2(30.6, -9.8), 1.1, 0.55],
	["fox", Vector2(10.8, 24.5), -1.4, 1.0], ["badger", Vector2(80.0, 45.2), -1.7, 1.25], ["squirrel", Vector2(74.6, 46.0), -1.5, 1.2],
	["fox", Vector2(-3.5, 33.5), 1.5, 1.05], ["squirrel", Vector2(56.6, 20.0), -1.9, 1.1], ["badger", Vector2(12.6, 40.6), 0.5, 1.15],
	["squirrel", Vector2(24.6, 26.0), -2.4, 1.1],
]

var _life_f: ForestLife
var _pond := Vector3.ZERO

static func add(root: Node3D, builder: Object, _cfg: Dictionary) -> void:
	var forest := TrackForest.new()
	forest._setup(builder)
	forest._build(root, {"id": builder.get("_id"), "pond": builder.get("_pond")})

## Where nothing else may stand: x, z, radius.
static func spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h: Array in HOUSES:
		out.append(Vector3(h[0].x, h[0].y, 4.4))
	for t: Array in TOADSTOOLS:
		out.append(Vector3(t[0].x, t[0].y, 3.0 * float(t[1])))
	for a: Array in ANIMALS:
		out.append(Vector3(a[1].x, a[1].y, 2.0))
	out.append_array([Vector3(BEAR[0].x, BEAR[0].y, 8.5), Vector3(OAK[0].x, OAK[0].y, 9.0), Vector3(FEAST[0].x, FEAST[0].y, 5.5), Vector3(79, 48, 9.0),
		Vector3(29.5, -7.5, 6.5), Vector3(3.75, 23, 8.0), Vector3(3.75, 31, 8.0), Vector3(3.7, 57, 5.0)])
	return out

func _build(root: Node3D, cfg: Dictionary) -> void:
	_length = _count * _step
	_pond = cfg["pond"]
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_garden_rng.seed = 1225
	_garden_root = root
	_garden_plants = _group(root, "ForestPlants")
	_leaves = _group(root, "VillageLeaves")
	_toys = _group(root, "ForestToys")
	_life_f = ForestLife.new()
	_life_f.name = "ForestLife"
	for h: Array in HOUSES:
		_tree_house(h[0], ROOFS[h[1]], h[2])
	for b: Array in BRIDGES:
		_rope_bridge(HOUSES[b[0]][0], HOUSES[b[1]][0])
	_zip_line(HOUSES[ZIP[0]][0], HOUSES[ZIP[1]][0])
	_hollow_log(root)
	for t: Array in TOADSTOOLS:
		_toadstool_house(t[0], t[1], Color(t[2]))
	_waterfall(root, cfg["id"])
	_bear_bed()
	_smiling_oak(root)
	_feast()
	for a: Array in ANIMALS:
		_animal(a[0], _garden_v3(a[1]), a[2], a[3])
	for k in 9:   # a ring of toadstools round the deer's clearing
		var a := TAU * k / 9.0
		_garden_plant("toadstool", Vector2(29.0, -8.6) + Vector2(cos(a) * 3.8, sin(a) * 5.2), a * 3.0, _garden_rng.randf_range(0.14, 0.3))
	root.add_child(_life_f)
	_life_f.owner = root
	var path := "res://scenes/tracks/%s_forest.res" % cfg["id"]
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "Forest"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	print("forest: %d triangles, %d animals" % [_parts.triangles, _life_f.names.size()])

func _group(root: Node3D, title: String) -> Node3D:
	var node := Node3D.new()
	node.name = title
	root.add_child(node)
	node.owner = root
	return node

func _animal(kind: String, at: Vector3, yaw: float, size: float) -> void:
	_life_f.names.append(kind)
	_life_f.places.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at))

## A cone or trunk piece from a (radius ra) to b (radius rb).
func _limb(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, sides := 16) -> void:
	_parts.cylinder((a + b) * 0.5, rb, ra, a.distance_to(b), color, _along(b - a), sides)

# --- The village in the trees ----------------------------------------------------------------

func _tree_house(p: Vector2, roof: Color, tall: float) -> void:
	_need_clear(p, 1.6, "The tree house")
	var foot := _garden_v3(p)
	var rng := _garden_rng
	# The oak: a trunk with roots, strong boughs, a wide crown above the roof.
	_limb(foot - Vector3(0, 0.3, 0), foot + Vector3(0, 2.0, 0), 1.7, 1.15, C_OAK, 20)
	_limb(foot + Vector3(0, 2.0, 0), foot + Vector3(0, tall, 0), 1.15, 0.75, C_OAK, 20)
	for k in 6:
		var a := TAU * k / 6.0 + p.x
		var out := Vector3(cos(a), 0, sin(a))
		_limb(foot + out * 0.9 + Vector3(0, 0.9, 0), foot + out * 2.5 + Vector3(0, -0.1, 0), 0.5, 0.16, C_OAK, 10)
	for k in 6:
		var a := TAU * k / 6.0 + p.y
		var out := Vector3(cos(a), 0, sin(a))
		_limb(foot + Vector3(0, tall - 2.6, 0), foot + out * 3.4 + Vector3(0, tall + 0.4, 0), 0.45, 0.18, C_OAK, 10)
		_leaf_ball(foot + out * rng.randf_range(3.0, 3.8) + Vector3(0, tall + rng.randf_range(0.4, 1.4), 0), Vector3(2.5, 1.9, 2.5) * rng.randf_range(0.9, 1.1))
	_leaf_ball(foot + Vector3(0, tall + 2.2, 0), Vector3(3.6, 2.7, 3.6))
	# The round deck: boards like slices of a cake, a ring beam under it, struts to the trunk.
	var deck := foot + Vector3(0, DECK, 0)
	var n := 22
	for k in n:
		var a := TAU * (k + 0.5) / n
		var turn := Basis(Vector3.UP, -a)
		_parts.box(deck + Vector3(cos(a), 0, sin(a)) * (DECK_R * 0.5 + 0.35), Vector3(DECK_R - 0.5, 0.16, DECK_R * TAU / n * 0.93), C_BOARD if k % 2 else C_BOARD_DARK, turn)
	_parts.cylinder(deck - Vector3(0, 0.05, 0), 1.7, 1.7, 0.18, C_BOARD_DARK, Basis.IDENTITY, 20)
	_parts.cylinder(deck - Vector3(0, 0.2, 0), DECK_R - 0.25, DECK_R - 0.4, 0.22, C_BOARD_DARK, Basis.IDENTITY, 28)
	for k in 6:
		var a := TAU * k / 6.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		_limb(deck + out * 0.9 - Vector3(0, 2.1, 0), deck + out * (DECK_R - 0.5) - Vector3(0, 0.25, 0), 0.14, 0.12, C_BOARD_DARK, 8)
	# The hut round the trunk, its door toward the start, round windows lit from inside.
	var r := 1.95
	var walls := 18
	for k in walls:
		var a := TAU * k / walls
		_parts.box(deck + Vector3(cos(a) * r, 1.2, sin(a) * r), Vector3(0.14, 2.3, r * TAU / walls * 0.97), C_WALL if k % 2 else C_WALL_DARK, Basis(Vector3.UP, -a))
	_parts.cylinder(deck + Vector3(0, 0.22, 0), r + 0.12, r + 0.14, 0.24, C_BOARD_DARK, Basis.IDENTITY, 24)
	for k in 4:
		var a := TAU * k / 4.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var face := _along(out)
		var at := deck + out * (r + 0.02) + Vector3(0, 1.3, 0)
		if k == 1:
			var turn := Basis(Vector3.UP, -a)
			_parts.box(deck + out * (r + 0.05) + Vector3(0, 0.95, 0), Vector3(0.2, 1.7, 1.1), Surf.of(roof, Surf.PAINTED), turn)
			_parts.ball(deck + out * (r + 0.2) + Vector3(0, 0.95, 0) + Vector3(-sin(a), 0, cos(a)) * 0.36, Vector3.ONE * 0.09, C_YELLOW)
			continue
		_parts.cylinder(at, 0.62, 0.62, 0.2, Surf.of(Color("fff1d8"), Surf.PAINTED), face, 20)
		_parts.cylinder(at + out * 0.05, 0.48, 0.48, 0.2, C_WINDOW, face, 20)
		_parts.box(at + out * 0.14, Vector3(0.1, 0.1, 1.0), Surf.of(Color("fff1d8"), Surf.PAINTED), Basis(Vector3.UP, -a))
		_parts.box(at + out * 0.14, Vector3(0.1, 1.0, 0.1), Surf.of(Color("fff1d8"), Surf.PAINTED), Basis(Vector3.UP, -a))
	# A pointed roof in rings of shingles, a little chimney.
	var top := deck + Vector3(0, 2.25, 0)
	var rings := 6
	for k in rings:
		var u0 := float(k) / rings
		var u1 := float(k + 1) / rings
		var tone := roof if k % 2 == 0 else roof.lightened(0.16)
		_parts.cylinder(top + Vector3(0, 2.5 * (u0 + u1) * 0.5, 0), lerpf(3.0, 0.75, u1), lerpf(3.0, 0.75, u0) + 0.16, 2.5 / rings + 0.05, Surf.of(tone, Surf.PAINTED), Basis.IDENTITY, 26)
	var pipe := top + Vector3(1.5, 1.5, -1.0)
	_parts.cylinder(pipe, 0.24, 0.26, 1.5, C_CLIFF, Basis.IDENTITY, 12)
	_parts.cylinder(pipe + Vector3(0, 0.8, 0), 0.32, 0.32, 0.14, C_CLIFF_DARK, Basis.IDENTITY, 12)
	_life_f.chimneys.append(pipe + Vector3(0, 1.0, 0))
	_life_f.decks.append(deck + Vector3(0, 0.1, 0))
	_life_f.lamps.append(deck + Vector3(0, 1.4, 0))
	# The railing; open where a bridge begins (the posts there belong to the bridge).
	var gates: Array[float] = []
	for b: Array in BRIDGES + [ZIP]:
		for e in 2:
			if (HOUSES[b[e]][0] as Vector2) == p:
				gates.append(((HOUSES[b[1 - e]][0] as Vector2) - p).angle())
	var posts := 16
	var before := Vector3.ZERO
	for k in posts + 1:
		var a := TAU * k / posts
		var open := gates.any(func(g: float) -> bool: return absf(angle_difference(g, a)) < 0.42)
		var at := deck + Vector3(cos(a), 0, sin(a)) * (DECK_R - 0.1)
		if open:
			before = Vector3.ZERO
			continue
		if k < posts:
			_pole(at, at + Vector3(0, 1.0, 0), 0.07, C_BOARD_DARK)
		if before != Vector3.ZERO:
			_sag(before + Vector3(0, 0.95, 0), at + Vector3(0, 0.95, 0), 0.05, 0.06, C_ROPE_OLD, 3)
			_sag(before + Vector3(0, 0.5, 0), at + Vector3(0, 0.5, 0), 0.04, 0.04, C_ROPE_OLD, 3)
		before = at
	# Steps wind up round the trunk.
	var steps := 19
	var from := gates[0] + 0.75 - TAU * 1.15
	for k in steps:
		var u := (k + 1.0) / (steps + 1.0)
		var a := from + TAU * 1.15 * u
		var out := Vector3(cos(a), 0, sin(a))
		_parts.box(foot + out * 1.85 + Vector3(0, DECK * u, 0), Vector3(1.5, 0.12, 0.5), C_BOARD if k % 2 else C_BOARD_DARK, Basis(Vector3.UP, -a))
		if k % 3 == 0:
			_pole(foot + out * 2.5 + Vector3(0, DECK * u, 0), foot + out * 2.5 + Vector3(0, DECK * u + 0.9, 0), 0.045, C_BOARD_DARK)
	for k in 3:   # lanterns under the deck
		var a := gates[0] + 1.6 + k * 1.5
		_lantern(deck + Vector3(cos(a), -0.3, sin(a)) * Vector3(DECK_R - 0.35, 1, DECK_R - 0.35), 0.5)

func _lantern(at: Vector3, drop: float) -> void:
	_rope(at, at - Vector3(0, drop, 0), 0.025, C_ROPE_OLD)
	var c := at - Vector3(0, drop + 0.26, 0)
	_parts.ball(c, Vector3(0.2, 0.24, 0.2), C_WINDOW)
	_parts.cylinder(c + Vector3(0, 0.24, 0), 0.1, 0.2, 0.12, C_BOARD_DARK, Basis.IDENTITY, 12)
	_parts.cylinder(c - Vector3(0, 0.23, 0), 0.16, 0.12, 0.08, C_BOARD_DARK, Basis.IDENTITY, 12)

## Planks on two ropes from deck to deck, with railings of rope and lanterns under it.
func _rope_bridge(from: Vector2, to: Vector2) -> void:
	var way := (to - from).normalized()
	var a := _garden_v3(from + way * (DECK_R - 0.15), DECK + 0.05)
	var b := _garden_v3(to - way * (DECK_R - 0.15), DECK + 0.05)
	var side := Vector3(-way.y, 0, way.x)
	var long := a.distance_to(b)
	var drop := 0.045 * long
	var at := func(u: float) -> Vector3: return a.lerp(b, u) + Vector3(0, -drop * 4.0 * u * (1.0 - u), 0)
	var planks := int(long / 0.42)
	for k in planks:
		var u := (k + 0.5) / planks
		var d: Vector3 = (at.call(u + 0.01) - at.call(u - 0.01)).normalized()
		var turn := Basis(side, d.cross(side).normalized() * signf(d.cross(side).y), d).orthonormalized()
		_parts.box(at.call(u), Vector3(1.5, 0.09, 0.32), C_BOARD if k % 2 else C_BOARD_DARK, turn)
	for s: float in [-1.0, 1.0]:
		for e: Vector3 in [a, b]:
			_pole(e + side * s * 0.78 - Vector3(0, 0.1, 0), e + side * s * 0.78 + Vector3(0, 1.25, 0), 0.1, C_OAK)
			_parts.ball(e + side * s * 0.78 + Vector3(0, 1.32, 0), Vector3.ONE * 0.15, C_BOARD)
		var pieces := 12
		for k in pieces:
			var p: Vector3 = at.call(float(k) / pieces) + side * s * 0.76
			var q: Vector3 = at.call(float(k + 1) / pieces) + side * s * 0.76
			_rope(p, q, 0.05, C_ROPE_OLD)
			var lift := func(u: float) -> Vector3: return Vector3(0, 1.1 - 0.22 * sin(PI * u), 0)
			_rope(p + lift.call(float(k) / pieces), q + lift.call(float(k + 1) / pieces), 0.055, C_ROPE_OLD)
			if k:
				_rope(p, p + lift.call(float(k) / pieces), 0.03, C_ROPE_OLD)
	for u: float in [0.25, 0.5, 0.75]:
		_lantern(at.call(u) + side * (0.7 if u == 0.5 else -0.7), 0.35)
	var walk := PackedVector3Array()
	for k in 17:
		walk.append(at.call(k / 16.0) + Vector3(0, 0.08, 0))
	_life_f.bridges.append(walk)

func _zip_line(from: Vector2, to: Vector2) -> void:
	var way := (to - from).normalized()
	var a := _garden_v3(from + way * (DECK_R - 0.3), DECK + 2.6)
	var b := _garden_v3(to - way * (DECK_R - 0.3), DECK + 1.7)
	for e: Vector3 in [a, b]:
		var foot := Vector3(e.x, _ground + DECK, e.z)
		_pole(foot, e + Vector3(0, 0.1, 0), 0.11, C_OAK)
	_sag(a, b, 0.05, 0.9, Surf.of(Color("6b6f7a"), Surf.METAL), 14)
	_life_f.zip_from = a
	_life_f.zip_to = b

# --- The hollow log ----------------------------------------------------------------------------

func _hollow_log(root: Node3D) -> void:
	var i0 := _slice(LOG[0])
	var i1 := _slice(LOG[1])
	var sides := 30
	var low := -asin(LOG_Y / LOG_R) - 0.06      # the angle where it meets the ground
	var ring := func(i: int, u: float, r: float, knob: float) -> Vector3:
		var a := lerpf(low, PI - low, u)
		var bump := knob * (0.16 * sin(a * 7.0 + i * 0.05) + 0.12 * sin(a * 3.0 + i * 0.11) + 0.05 * sin(a * 19.0 + i * 0.02))
		return _at(i, cos(a) * (r + bump), LOG_Y + sin(a) * (r + bump))
	var step := 6
	for i in range(i0, i1, step):
		var j := mini(i + step, i1)
		for k in sides:
			var u0 := float(k) / sides
			var u1 := float(k + 1) / sides
			for skin: Array in [[LOG_R + 0.85, 1.0, 1.0, C_OAK], [LOG_R, 0.35, -1.0, C_LOG_IN]]:
				var v: Array[Vector3] = [ring.call(i, u0, skin[0], skin[1]), ring.call(i, u1, skin[0], skin[1]), ring.call(j, u1, skin[0], skin[1]), ring.call(j, u0, skin[0], skin[1])]
				var normals: Array[Vector3] = []
				for q: Array in [[i, u0], [i, u1], [j, u1], [j, u0]]:
					var a := lerpf(low, PI - low, q[1])
					normals.append((_right[posmod(q[0], _count)] * cos(a) + Vector3.UP * sin(a)) * skin[2])
				_parts.patch(v, normals, skin[3])
	for end: Array in [[i0, -1.0], [i1, 1.0]]:   # the sawn ends with their rings
		var out := _forward(end[0]) * float(end[1])
		for k in sides:
			for band in 4:
				var r0 := LOG_R + 0.85 * band / 4.0
				var r1 := LOG_R + 0.85 * (band + 1) / 4.0
				var knob0 := lerpf(0.35, 1.0, band / 4.0)
				var knob1 := lerpf(0.35, 1.0, (band + 1) / 4.0)
				var v: Array[Vector3] = [ring.call(end[0], float(k) / sides, r0, knob0), ring.call(end[0], float(k + 1) / sides, r0, knob0),
					ring.call(end[0], float(k + 1) / sides, r1, knob1), ring.call(end[0], float(k) / sides, r1, knob1)]
				var normals: Array[Vector3] = [out, out, out, out]
				_parts.patch(v, normals, C_CUT if band % 2 == 0 else C_CUT_DARK)
	# Moss, toadstools and a broken branch on top; mushrooms that glow inside.
	var rng := _garden_rng
	for k in 34:
		var i := rng.randi_range(i0 + 2, i1 - 2)
		var a := PI * 0.5 + rng.randf_range(-1.05, 1.05)
		var at := _at(i, cos(a) * (LOG_R + 0.84), LOG_Y + sin(a) * (LOG_R + 0.84))
		var up := (_right[posmod(i, _count)] * cos(a) + Vector3.UP * sin(a))
		_parts.ball(at, Vector3(rng.randf_range(0.7, 1.5), 0.24, rng.randf_range(0.7, 1.5)), C_MOSS, _along(up))
	for k in 8:
		var i := rng.randi_range(i0 + 3, i1 - 3)
		var a := PI * 0.5 + rng.randf_range(-0.9, 0.9)
		var at := _at(i, cos(a) * (LOG_R + 0.8), LOG_Y + sin(a) * (LOG_R + 0.8))
		_small_toadstool(at, _along(_right[posmod(i, _count)] * cos(a) * 0.5 + Vector3.UP), rng.randf_range(0.8, 1.7), Color("e3241b") if k % 3 else Color("e8881e"))
	var stub := _at((i0 + i1) / 2 + 5, LOG_R * 0.55, LOG_Y + LOG_R * 0.95)
	_limb(stub, stub + _right[i0] * 1.3 + Vector3(0, 2.6, 0), 0.75, 0.42, C_OAK, 14)
	_parts.cylinder(stub + _right[i0] * 1.31 + Vector3(0, 2.62, 0), 0.38, 0.4, 0.06, C_CUT, _along(_right[i0] * 1.3 + Vector3(0, 2.6, 0)), 14)
	_leaf_ball(stub + _right[i0] * 1.1 + Vector3(0.4, 3.2, 0.5), Vector3(0.9, 0.7, 0.9))
	var glows: Array[Color] = [Color("12c4ac"), Color("ff4fae"), Color("5fc52a"), Color("ffab1e")]
	for k in 26:
		var i := i0 + 3 + int((i1 - i0 - 6) * k / 25.0)
		var s := 1.0 if k % 2 else -1.0
		var a := rng.randf_range(0.02, 0.5)
		if k % 5 == 0:
			a = rng.randf_range(0.9, 1.3)
		var at := _at(i, s * cos(a) * (LOG_R - 0.05), LOG_Y + sin(a) * (LOG_R - 0.05))
		var inward := (-_right[posmod(i, _count)] * s * cos(a) + Vector3.UP * (0.75 if a < 0.6 else -0.6)).normalized()
		_small_toadstool(at, _along(inward), rng.randf_range(0.7, 1.3), glows[k % 4], true)
	for k in 6:   # a row of lanterns under the roof
		var i := int(lerpf(i0 + 3, i1 - 3, k / 5.0))
		_lantern(_at(i, 0.9 if k % 2 else -0.9, LOG_Y + LOG_R - 0.1), 0.22)
	var log_house := Tunnel.new()
	log_house.name = "HollowLog"
	log_house.entry_point = _pos[posmod(i0, _count)]
	log_house.exit_point = _pos[posmod(i1, _count)]
	root.add_child(log_house)
	log_house.owner = root
	for k in 3:
		var lamp := OmniLight3D.new()
		lamp.name = "Lamp%d" % (k + 1)
		lamp.position = _at(lerpf(i0, i1, (k + 0.5) / 3.0), 0.0, 3.6)
		lamp.light_color = [Color("8affe0"), Color("ffc890"), Color("ffa8e8")][k]
		lamp.light_energy = 1.5
		lamp.omni_range = 8.5
		log_house.add_child(lamp)
		lamp.owner = root

func _small_toadstool(foot: Vector3, turn: Basis, s: float, cap: Color, glow := false) -> void:
	var up := turn.y.normalized()
	_parts.cylinder(foot + up * 0.22 * s, 0.07 * s, 0.11 * s, 0.5 * s, C_TOADSTEM, turn, 10)
	_parts.ball(foot + up * 0.46 * s, Vector3(0.32, 0.22, 0.32) * s, Surf.of(cap, Surf.PAINTED) if glow else cap, turn)
	var dots := Surf.of(cap.lightened(0.62), Surf.GLOW) if glow else Color("ffffff")
	for k in 6:
		var a := TAU * k / 5.0
		var out := 0.2 * s if k < 5 else 0.0
		_parts.ball(foot + up * (0.6 if k < 5 else 0.675) * s + (turn.x.normalized() * cos(a) + turn.z.normalized() * sin(a)) * out, Vector3(0.06, 0.035, 0.06) * s, dots, turn)

# --- Toadstool houses ----------------------------------------------------------------------------

## A round white house under a spotted cap, its door toward the road.
func _toadstool_house(p: Vector2, s: float, cap: Color) -> void:
	_need_clear(p, 1.7 * s, "The toadstool house")
	var foot := _garden_v3(p)
	var i := 0
	for k in _count:
		if Vector2(_pos[k].x, _pos[k].z).distance_squared_to(p) < Vector2(_pos[i].x, _pos[i].z).distance_squared_to(p):
			i = k
	var look := Vector2(_pos[i].x, _pos[i].z) - p
	if p.x > 70.0:
		look = Vector2(-1.0, (48.7 - p.y) * 0.06)     # these greet the karts on the home straight
	var x := Transform3D(Basis(Vector3.UP, atan2(look.x, look.y)).scaled(Vector3.ONE * s), foot)
	var put := func(at: Vector3, radii: Vector3, color: Color) -> void: _parts.ball(x * at, radii * s, color, x.basis.orthonormalized())
	var turn := x.basis.orthonormalized()
	put.call(Vector3(0, 0.75, 0), Vector3(1.72, 1.15, 1.72), C_TOADSTEM)
	_parts.cylinder(x * Vector3(0, 1.6, 0), 1.15 * s, 1.55 * s, 2.2 * s, C_TOADSTEM, turn, 28)
	_parts.cylinder(x * Vector3(0, 2.62, 0), 1.75 * s, 1.15 * s, 0.35 * s, Surf.of(Color("f3dcb4"), Surf.PLASTER), turn, 28)
	# The cap: an outer dome over a paler underside.
	put.call(Vector3(0, 2.85, 0), Vector3(2.75, 0.5, 2.75), Surf.of(Color("f7e3c4"), Surf.PLASTER))
	put.call(Vector3(0, 2.95, 0), Vector3(2.8, 1.75, 2.8), Surf.of(cap, Surf.PAINTED))
	for ring: Array in [[0.42, 5, 0.36, 0.0], [0.85, 8, 0.3, 0.3], [1.22, 11, 0.24, 0.1]]:
		for k in int(ring[1]):
			var a := TAU * k / int(ring[1]) + float(ring[3])
			var n := Vector3(sin(ring[0]) * cos(a), cos(ring[0]), sin(ring[0]) * sin(a))
			_parts.ball(x * (Vector3(0, 2.95, 0) + n * Vector3(2.8, 1.75, 2.8)), Vector3(1, 0.3, 1) * float(ring[2]) * s, Color("fffaf0"), _along(turn * (n * Vector3(1.0, 1.6, 1.0)).normalized()))
	put.call(Vector3(0, 4.72, 0), Vector3(0.4, 0.12, 0.4), Color("fffaf0"))
	# Door, step, windows with shutters, a lantern, the crooked chimney.
	var frame := Surf.of(Color("9a6532"), Surf.WOOD_Y)
	_parts.box(x * Vector3(0, 0.8, 1.52), Vector3(1.15, 1.6, 0.3) * s, frame, turn * Basis(Vector3.RIGHT, -0.12))
	_parts.cylinder(x * Vector3(0, 1.58, 1.43), 0.575 * s, 0.575 * s, 0.3 * s, frame, turn * Basis(Vector3.RIGHT, PI * 0.5 - 0.12), 20)
	_parts.box(x * Vector3(0, 0.78, 1.62), Vector3(0.88, 1.5, 0.24) * s, Surf.of(Color("2f9e6a"), Surf.PAINTED), turn * Basis(Vector3.RIGHT, -0.12))
	_parts.cylinder(x * Vector3(0, 1.52, 1.53), 0.44 * s, 0.44 * s, 0.24 * s, Surf.of(Color("2f9e6a"), Surf.PAINTED), turn * Basis(Vector3.RIGHT, PI * 0.5 - 0.12), 20)
	put.call(Vector3(0.28, 0.85, 1.78), Vector3.ONE * 0.07, C_YELLOW)
	put.call(Vector3(0, 0.02, 2.1), Vector3(0.75, 0.12, 0.5), C_CLIFF)
	put.call(Vector3(0.1, 0.0, 2.95), Vector3(0.55, 0.08, 0.42), C_CLIFF)
	for q: float in [-0.8, 0.8]:
		var out := Vector3(sin(q), 0, cos(q))
		var at := out * 1.4 + Vector3(0, 1.45, 0)
		var face := turn * _along(out + Vector3(0, 0.16, 0))
		_parts.cylinder(x * at, 0.42 * s, 0.42 * s, 0.2 * s, frame, face, 18)
		_parts.cylinder(x * (at + out * 0.05), 0.33 * s, 0.33 * s, 0.2 * s, C_WINDOW, face, 18)
		_parts.box(x * (at + out * 0.15), Vector3(0.07, 0.68, 0.07) * s, frame, turn * Basis(Vector3.UP, q))
		_parts.box(x * (at + out * 0.15), Vector3(0.68, 0.07, 0.07) * s, frame, turn * Basis(Vector3.UP, q))
	var pipe := Vector3(-1.35, 4.45, -0.6)
	_parts.cylinder(x * pipe, 0.2 * s, 0.24 * s, 1.3 * s, C_CLIFF, turn * Basis(Vector3.BACK, 0.12), 12)
	_parts.cylinder(x * (pipe + Vector3(-0.08, 0.66, 0)), 0.28 * s, 0.28 * s, 0.14 * s, C_CLIFF_DARK, turn * Basis(Vector3.BACK, 0.12), 12)
	_life_f.chimneys.append(x * (pipe + Vector3(-0.1, 0.9, 0)))
	_life_f.lamps.append(x * Vector3(0, 1.8, 2.4))
	_lantern(x * Vector3(1.15, 2.55, 1.35), 0.2)
	for k in 5:   # little ones in the front garden
		var a := 0.9 + k * 0.32 + (2.0 if k > 2 else 0.0)
		_small_toadstool(x * Vector3(cos(a) * 2.5, 0, sin(a) * 2.5) * Vector3(1, 0, 1) + Vector3(0, _ground, 0), Basis.IDENTITY, _garden_rng.randf_range(0.7, 1.4), cap.lightened(0.12))

# --- Waterfall -------------------------------------------------------------------------------------

## Rocks behind the pond (seen from the road), the brook falls over them in two steps.
func _waterfall(root: Node3D, id: String) -> void:
	if _pond.z <= 0.0:
		return
	var c := Vector2(_pond.x, _pond.y)
	var near := 0
	for k in _count:
		if Vector2(_pos[k].x, _pos[k].z).distance_squared_to(c) < Vector2(_pos[near].x, _pos[near].z).distance_squared_to(c):
			near = k
	var back := (c - Vector2(_pos[near].x, _pos[near].z)).normalized()
	var side := Vector2(-back.y, back.x)
	var shore := _pond.z * 0.93
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var at := func(along: float, out: float, y: float) -> Vector3: return _garden_v3(c + side * along + back * (shore + out), y)
	# Terraces of boulders: low in front, 12 m high behind, open in the middle for the water.
	for row in 5:
		for k in 11:
			var along := (k - 5) * 2.5 + rng.randf_range(-0.6, 0.6) + (1.2 if row % 2 else 0.0)
			var height := (1.6 + row * 2.5) * (1.0 - pow(absf(along) / 17.0, 2.0) * 0.75)
			var gap := absf(along) < 1.9
			var out := 1.0 + row * 1.9 + rng.randf_range(-0.4, 0.4) + pow(absf(along) / 9.0, 2.0) * -1.2
			if gap:
				out += 0.9
				height -= 0.5
			var r := rng.randf_range(1.7, 2.4)
			_mossy_rock(at.call(along, out, height * 0.5 - 0.4), Vector3(r, height * 0.5 + 0.9, r * 0.95), C_CLIFF if (row + k) % 3 else C_CLIFF_DARK,
				Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.14, 0.14)), row > 0 and not gap and rng.randf() < 0.6)
	for k in 9:
		var along := (k - 4) * 3.0
		if absf(along) > 1.0:
			_leaf_ball(at.call(along, 8.5 + rng.randf(), 11.4 - absf(along) * 0.5), Vector3(1.4, 1.1, 1.4) * rng.randf_range(0.8, 1.3))
	# The water: [out, height] from the top over two falls into the pond.
	var path: Array[Vector2] = [Vector2(12.0, 11.7), Vector2(9.4, 11.5), Vector2(7.7, 11.1), Vector2(7.0, 10.0), Vector2(6.6, 7.2), Vector2(6.1, 6.2), Vector2(4.4, 5.9), Vector2(3.0, 5.6), Vector2(2.3, 4.6), Vector2(1.8, 1.6), Vector2(1.2, 0.35), Vector2(-0.9, 0.12)]
	var curve := Curve2D.new()
	for q in path.size():
		var pull := (path[mini(q + 1, path.size() - 1)] - path[maxi(q - 1, 0)]) * 0.18
		curve.add_point(path[q], -pull, pull)
	var long := curve.get_baked_length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var n := int(long / 0.3)
	for k in n + 1:
		var s := long * k / n
		var p := curve.sample_baked(s)
		var d := (curve.sample_baked(minf(s + 0.1, long)) - curve.sample_baked(maxf(s - 0.1, 0.0))).normalized()
		var steep := clampf(-d.y, 0.0, 1.0)
		var up := Vector3(back.x * -d.y * -1.0, 0, back.y * -d.y * -1.0) + Vector3(0, absf(d.x), 0)
		up = (Vector3(-back.x, 0, -back.y) * steep + Vector3.UP * absf(d.x)).normalized()
		rows.append([at.call(0.0, p.x, p.y), up, 1.5 + 0.35 * sin(s * 0.9) + smoothstep(0.7, 1.0, float(k) / n) * 0.9, s, smoothstep(0.35, 0.9, steep)])
	var wide := Vector3(side.x, 0, side.y)
	for k in n:
		for corner: Array in [[k, -1], [k, 0], [k + 1, -1], [k, 0], [k + 1, 0], [k + 1, -1], [k, 0], [k, 1], [k + 1, 0], [k, 1], [k + 1, 1], [k + 1, 0]]:
			var row: Array = rows[corner[0]]
			var q: float = corner[1]
			st.set_normal(row[1])
			st.set_color(Color(row[4], 0, 0))
			st.set_uv(Vector2(q * 0.5 + 0.5, row[3]))
			st.add_vertex((row[0] as Vector3) + wide * q * float(row[2]) + (row[1] as Vector3) * (0.16 if q == 0.0 else 0.0))
	st.index()
	var file := "res://scenes/tracks/%s_brook.res" % id
	ResourceSaver.save(st.commit(), file, ResourceSaver.FLAG_COMPRESS)
	var node := MeshInstance3D.new()
	node.name = "Brook"
	node.mesh = load(file)
	root.add_child(node)
	node.owner = root
	_life_f.fall_foot = at.call(0.0, 0.6, 0.4)
	_life_f.rainbow = Transform3D(Basis(Vector3(side.x, 0, side.y), Vector3.UP, Vector3(-back.x, 0, -back.y)), at.call(0.0, -1.5, 0.0))
	# The beaver on his dam.
	var dam: Vector3 = at.call(-6.5, -3.4, 0.0)
	for k in 14:
		var a := rng.randf() * PI
		var b: Vector3 = dam + Vector3(rng.randf_range(-1.6, 1.6), 0.1 + (k / 5) * 0.28, rng.randf_range(-1.0, 1.0))
		var d := Vector3(cos(a), rng.randf_range(-0.1, 0.1), sin(a)) * rng.randf_range(1.2, 2.0)
		_limb(b - d, b + d, 0.17, 0.13, C_OAK, 8)
	var to_road := -back
	_animal("beaver", dam + Vector3(0, 0.85, 0), atan2(to_road.x, to_road.y), 1.2)
	print("waterfall into the pond at %s, seen from s=%.0f" % [c, near * _step])

## A boulder; the moss is the same shape, a little smaller and pushed up, so it lies on the top only.
func _mossy_rock(at: Vector3, radii: Vector3, color: Color, turn: Basis, moss: bool) -> void:
	_parts.ball(at, radii, color, turn)
	if moss:
		_parts.ball(at + Vector3(0, 0.1 * radii.length() * 0.6, 0), radii * 0.965, C_MOSS, turn)

# --- Bear, oak, picnic -------------------------------------------------------------------------------

func _bear_bed() -> void:
	var c := _garden_v3(BEAR[0])
	var straw: Array[Color] = [Surf.of(Color("d9772a"), Surf.WOOL), Surf.of(Color("c9972e"), Surf.WOOL), Surf.of(Color("b85a26"), Surf.WOOL)]
	for k in 26:   # he lies in a bed of leaves
		var a := TAU * k / 26.0
		var r := Vector2(6.4, 4.3)
		_parts.ball(c + Vector3(cos(a) * r.x, 0.12, sin(a) * r.y), Vector3(1.15, 0.5 + 0.14 * sin(k * 2.3), 0.95), straw[k % 3], Basis(Vector3.UP, a))
	_parts.cylinder(c + Vector3(0, 0.1, 0), 4.6, 4.8, 0.3, straw[1], Basis.from_scale(Vector3(1.35, 1, 0.92)), 32)
	_life_f.bear = Transform3D(Basis(Vector3.UP, BEAR[1]).scaled(Vector3.ONE * float(BEAR[2])), c + Vector3(0, 0.2, 0))
	# The log he forgot to fetch, a honey pot, and rocks behind him.
	var pot := c + Vector3(4.4, 0.0, -5.0)
	_parts.cylinder(pot + Vector3(0, 0.7, 0), 0.75, 0.6, 1.4, Surf.of(Color("c8641e"), Surf.CERAMIC), Basis.IDENTITY, 20)
	_parts.cylinder(pot + Vector3(0, 1.45, 0), 0.85, 0.85, 0.18, Surf.of(Color("a84e14"), Surf.CERAMIC), Basis.IDENTITY, 20)
	_parts.ball(pot + Vector3(0, 1.5, 0), Vector3(0.7, 0.2, 0.7), Color("ffb81e"))
	for k in 3:
		_parts.ball(pot + Vector3(cos(k * 1.2 + 0.4) * 0.72, 1.2 - 0.2 * k, sin(k * 1.2 + 0.4) * 0.72), Vector3(0.13, 0.34, 0.13), Color("ffb81e"))
	for r: Array in [[-7.5, 4.0, 3.2], [-9.0, -0.5, 4.0], [-7.0, -4.6, 2.7]]:
		_mossy_rock(c + Vector3(r[0], r[2] * 0.35, r[1]), Vector3(r[2], r[2] * 0.95, r[2] * 1.05), C_CLIFF, Basis(Vector3.UP, r[1]), true)

## The old tree with a face: the one the crane lifts in the Einsatz, big and in autumn colours.
func _smiling_oak(root: Node3D) -> void:
	var model := (load("res://assets/models/rescue/bigtree.glb") as PackedScene).instantiate() as Node3D
	model.name = "SmilingOak"
	model.transform = Transform3D(Basis(Vector3.UP, OAK[1]).scaled(Vector3.ONE * float(OAK[2])), _garden_v3(OAK[0]))
	root.add_child(model)
	model.owner = root
	_life_f.oak = NodePath("../SmilingOak")
	var foot := _garden_v3(OAK[0])
	for ball: Array in [[0.0, 11.0, 0.0, 4.4], [4.2, 9.6, 0.6, 3.1], [-4.2, 9.8, 0.4, 3.2], [2.0, 12.6, 1.4, 3.0], [-2.2, 12.8, 1.0, 3.0], [0.0, 10.2, 3.4, 2.8]]:
		_leaf_ball(foot + Vector3(ball[0], ball[1], ball[2]), Vector3(ball[3], float(ball[3]) * 0.82, ball[3]))

## A long table set for the animals: pumpkin, bread, apples, honey, cake.
func _feast() -> void:
	var c := _garden_v3(FEAST[0])
	_need_clear(FEAST[0], 2.6, "The table")
	for k in 4:
		_parts.box(c + Vector3(0, 1.15, -0.66 + k * 0.44), Vector3(6.4, 0.14, 0.41), C_BOARD if k % 2 else C_BOARD_DARK)
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			_limb(c + Vector3(e * 2.4, 0, s * 0.8), c + Vector3(e * 2.4, 1.1, s * 0.3), 0.13, 0.13, C_BOARD_DARK, 10)
		_limb(c + Vector3(-2.7, 0.42, s * 1.75), c + Vector3(2.7, 0.42, s * 1.75), 0.34, 0.34, C_OAK, 14)
	_parts.box(c + Vector3(0, 1.235, 0), Vector3(6.5, 0.03, 0.8), Surf.of(Color("e3241b"), Surf.LINEN))
	var on := c + Vector3(0, 1.25, 0)
	var pumpkin := Surf.of(Color("f0821e"), Surf.PAINTED)
	for k in 8:
		var a := TAU * k / 8.0
		_parts.ball(on + Vector3(cos(a) * 0.26, 0.36, sin(a) * 0.26), Vector3(0.3, 0.38, 0.3), pumpkin)
	_parts.cylinder(on + Vector3(0, 0.82, 0), 0.05, 0.09, 0.26, Color("5f8f2a"))
	for k in 6:
		_parts.ball(on + Vector3(-1.4 + cos(k * 1.05) * 0.24, 0.17 + (0.22 if k == 5 else 0.0), sin(k * 1.05) * 0.24 * (0.0 if k == 5 else 1.0)), Vector3.ONE * 0.17, Color("e3241b") if k % 2 else Color("8fc42a"))
	_parts.cylinder(on + Vector3(-1.4, 0.05, 0), 0.55, 0.42, 0.12, Surf.of(Color("fff6e8"), Surf.CERAMIC), Basis.IDENTITY, 22)
	for k in 2:   # bread
		_parts.ball(on + Vector3(1.3 + k * 0.42, 0.18, 0.1 - k * 0.2), Vector3(0.24, 0.2, 0.52), Surf.of(Color("c98a3a"), Surf.WOOL), Basis(Vector3.UP, 0.4))
	_parts.cylinder(on + Vector3(2.5, 0.22, 0), 0.42, 0.42, 0.4, Surf.of(Color("7a4426"), Surf.PLASTER), Basis.IDENTITY, 24)
	_parts.cylinder(on + Vector3(2.5, 0.45, 0), 0.44, 0.44, 0.1, Color("ff9ac0"), Basis.IDENTITY, 24)
	_parts.ball(on + Vector3(2.5, 0.58, 0), Vector3.ONE * 0.1, Color("e3241b"))
	_parts.cylinder(on + Vector3(-2.55, 0.26, 0), 0.26, 0.22, 0.5, Surf.of(Color("ffb81e"), Surf.CERAMIC), Basis.IDENTITY, 18)
	for k in 5:
		for s: float in [-1.0, 1.0]:
			_parts.cylinder(on + Vector3(-2.2 + k * 1.1, 0.03, s * 0.58), 0.2, 0.16, 0.05, Surf.of(Color("fff6e8"), Surf.CERAMIC), Basis.IDENTITY, 18)
	# His toys and the forest's animals sit on the logs round it.
	var guests := [["hase", -1.9, -1.0, 1.5], ["baer", 0.0, -1.0, 1.9], ["elch", 1.9, -1.0, 1.8], ["katze", -1.0, 1.0, 1.5], ["schnecke", 1.2, 1.0, 1.4]]
	for g: Array in guests:
		_toy(g[0], c + Vector3(g[1], 0.72, float(g[2]) * 1.85), g[3], 0.0 if float(g[2]) < 0.0 else PI, ToyMotion.Kind.ROCK, 0.06, 0.4)
	for e: float in [-1.0, 1.0]:   # a string of lanterns over the table
		_pole(c + Vector3(e * 4.2, 0, 0), c + Vector3(e * 4.2, 4.2, 0), 0.1, C_OAK)
	_sag(c + Vector3(-4.2, 4.1, 0), c + Vector3(4.2, 4.1, 0), 0.03, 0.8, C_ROPE_OLD, 10)
	for k in 5:
		var u := (k + 1) / 6.0
		_lantern(c + Vector3(lerpf(-4.2, 4.2, u), 4.1 - 0.8 * 4.0 * u * (1.0 - u), 0), 0.1)
	_life_f.lamps.append(c + Vector3(0, 3.0, 0))
