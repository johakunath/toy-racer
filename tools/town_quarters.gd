class_name TownQuarters extends TrackPark
## The quarters of Spielzeugstadt between its houses: a zoo to drive through, an airfield, a puppet
## theatre, a gumball machine, a tower of stacking rings, a balloon, lamps and post boxes along the
## pavements, garden fences, and a skyline of giant building blocks behind the hedge.
## Called by tools/build_town.gd; the houses and halls themselves are not touched here. What moves is
## done by TownQuartersLife. Everything low along the streets is made of rubber (it tips over and
## stands up again, no collider), only what is big has a collider.

const FOLDER := "res://scenes/worlds/spielzeugstadt_%s.res"
const ZOO := Vector2(-88, 86)
const ZOO_IN := 7.0                    ## radius of the plaza the karts drive on
const ZOO_OUT := 13.6
const ZOO_GATES := [-0.72, -2.24]      ## angles of the two gates (0 = east, -PI/2 = north)
const RUNWAY := Rect2(117.5, 18, 9, 47)
const TOWER := Vector2(110.5, 41)
const HANGAR := Vector2(110.5, 56)
const HELIPAD := Vector2(118, 7)
const GUMBALLS := Vector2(110.5, 26)
const THEATRE := Vector2(12, -75)
const RINGS := Vector2(-113, 12)
const BALLOON := Vector2(60, 60)
## No trees here: [middle, radius] (tools/build_town.gd reads it).
const CLEAR := [[ZOO, 14.5], [Vector2(-76, 90), 5.0], [Vector2(122, 24), 9.0], [Vector2(122, 38), 9.0], [Vector2(122, 52), 9.0], [Vector2(122, 63), 8.0],
	[HELIPAD, 5.5], [TOWER, 6.0], [HANGAR, 8.0], [GUMBALLS, 6.0], [Vector2(12, -70), 9.5], [RINGS, 6.5], [BALLOON, 5.5]]

const PAVE := Color("d8cdb8")          ## (TownLook knows these three)
const SANDY := Color("dcbf8c")
const TARMAC := Color("5a5d6b")
const LINE := Color("f4f6fb")
const TOY_COLORS: Array[Color] = [Color("e3241b"), Color("ffc21e"), Color("1f7fe0"), Color("2fae4a"), Color("ff8a1e"), Color("9b4de0"), Color("ff5fa8"), Color("22bfc4")]

## For what stands far away behind the hedge: plain boxes, few corners, nothing tiny.
class FarParts extends ToyParts:
	static var _plain := {}

	func box(at: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
		if not _plain.has("box"):
			var cube := BoxMesh.new()
			cube.size = Vector3.ONE
			_plain["box"] = cube.get_mesh_arrays()
		add(_plain["box"], Transform3D(basis * Basis.from_scale(size), at), Surf.of(color, Surf.along(Surf.kind_of(color), size)))

	func cylinder(at: Vector3, top: float, bottom: float, height: float, color: Color, basis := Basis.IDENTITY, sides := 12) -> void:
		sides = 5 if maxf(top, bottom) < 0.4 else mini(sides, 18)
		var key := "%.2f/%d" % [top / bottom, sides]
		if not _plain.has(key):
			var can := CylinderMesh.new()
			can.top_radius = top / bottom
			can.bottom_radius = 1.0
			can.height = 1.0
			can.radial_segments = sides
			can.rings = 0
			can.cap_bottom = false
			_plain[key] = can.get_mesh_arrays()
		add(_plain[key], Transform3D(basis * Basis.from_scale(Vector3(bottom, height, bottom)), at), color)

	func ball(at: Vector3, radii: Vector3, color: Color, basis := Basis.IDENTITY, _detail := 1) -> void:
		var r := radii[radii.max_axis_index()]
		if r > 0.2:
			super(at, radii, color, basis, 0 if r < 1.6 else 1)

var _town: Object
var _c := {}                            ## the town builder's constants
var _live_in: TownQuartersLife
var _dice := RandomNumberGenerator.new()
var C_WOOD_LIGHT := Surf.of(Color("e2b87a"), Surf.WOOD_X)

static func add_to(root: Node3D, town: Object) -> void:
	var q := TownQuarters.new()
	q._raise(root, town)

func _raise(root: Node3D, town: Object) -> void:
	_root = root
	_town = town
	_c = (town.get_script() as Script).get_script_constant_map()
	_dice.seed = 2512
	_toys = Node3D.new()
	_toys.name = "QuarterToys"
	root.add_child(_toys)
	_toys.owner = root
	_leaves = Node3D.new()
	_leaves.name = "QuarterLeaves"
	root.add_child(_leaves)
	_leaves.owner = root
	_live_in = TownQuartersLife.new()
	_live_in.name = "QuartersLife"
	var river := PackedVector3Array()
	for p: Vector2 in _town.call("_smooth", _c["RIVER"], 4.0):
		river.append(Vector3(p.x, 0.05, p.y))
	_live_in.river = river
	for street: Array in _c["STREETS"]:
		_pavement(_town.call("_smooth", street, 1.0))
	_front_gardens()
	_fresh()
	_zoo()
	_keep("Zoo", "zoo")
	_fresh()
	_airfield()
	_keep("Airfield", "airfield")
	_fresh()
	_gumballs()
	_theatre()
	_ring_tower()
	_balloon_basket()
	_keep("Sights", "sights")
	for side in 4:
		_parts = FarParts.new(0.5, 0.35)
		_skyline(side)
		_keep("Skyline%d" % side, "skyline%d" % side, false)
	root.add_child(_live_in)
	_live_in.owner = root

func _fresh() -> void:
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true

func _keep(title: String, file: String, shadow := true) -> void:
	print("%s: %d triangles" % [title, _parts.triangles])
	ResourceSaver.save(_parts.build().mesh, FOLDER % file, ResourceSaver.FLAG_COMPRESS)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = load(FOLDER % file)
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	node.owner = _root

# --- Helpers --------------------------------------------------------------------------------------

func _wall(center: Vector3, size: Vector3, yaw: float) -> void:
	_town.call("_box_shape", _town.get("_solids"), center, size, yaw)

func _post(at: Vector3, r: float, high: float) -> void:
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = high
	shape.shape = cyl
	shape.position = at + Vector3(0, high * 0.5, 0)
	(_town.get("_solids") as Node).add_child(shape)
	shape.owner = _root

## A slice of a ring on the ground (r0 = 0: a disc), painted into the town's ground.
func _floor(at: Vector2, r0: float, r1: float, from: float, to: float, y: float, color: Color) -> void:
	var n := maxi(3, ceili(absf(to - from) * 9.0))
	for k in n:
		var a := Vector2.from_angle(lerpf(from, to, float(k) / n))
		var b := Vector2.from_angle(lerpf(from, to, float(k + 1) / n))
		var v: Array[Vector3] = [_v(at + a * r0, y), _v(at + a * r1, y), _v(at + b * r1, y), _v(at + b * r0, y)]
		_town.call("_flat_quad", v, color)

func _slab(rect: Rect2, y: float, color: Color) -> void:
	var v: Array[Vector3] = [_v(rect.position, y), _v(Vector2(rect.end.x, rect.position.y), y), _v(rect.end, y), _v(Vector2(rect.position.x, rect.end.y), y)]
	_town.call("_flat_quad", v, color)

static func _v(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

static func _paint(color: Color) -> Color:
	return Surf.of(color, Surf.PAINTED)

## Room for something small beside a street: away from the jobs of the Kiez-Einsatz, halls, houses,
## rails, water, other streets and everything that has its place.
func _room(p: Vector2, r: float) -> bool:
	for spot: Array in _c["CLEAR"]:
		if (spot[0] as Vector2).distance_to(p) < float(spot[1]) + r:
			return false
	if float(_town.call("_hill_h", p)) > 0.02 or p.x < -128 or p.x > 128 or p.y < -108 or p.y > 108:
		return false
	var rail: Array = _c["RAIL"]
	for k in rail.size():
		if Geometry2D.get_closest_point_to_segment(p, rail[k], rail[(k + 1) % rail.size()]).distance_to(p) < 3.2 + r:
			return false
	for street: Array in _c["STREETS"]:
		for k in street.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, street[k], street[k + 1]).distance_to(p) < 4.2 + r:
				return false
	for q in _live_in.river:
		if Vector2(q.x, q.z).distance_to(p) < 8.4 + r:
			return false
	for b: Dictionary in _town.get("_bridges"):
		if (b["at"] as Vector2).distance_to(p) < 22.0:
			return false
	if p.distance_to(_c["ROUNDABOUT"]) < 12.8 + r:
		return false
	for id: String in ["FIRE_STATION", "SHOP", "CAR_WASH", "PAINT_SHOP"]:
		if (_c[id][0] as Vector2).distance_to(p) < 13.0 + r:
			return false
	if p.distance_to(_c["SPIRAL"]) < 14.5 + r or p.distance_to(_c["CAR_PARK"][0]) < 16.5 + r:
		return false
	for f: Array in _c["FINDS"]:
		if (f[1] as Vector2).distance_to(p) < 4.0:
			return false
	for f: Array in _c["FRIENDS"]:
		if (f[3] as Vector2).distance_to(p) < 6.0:
			return false
	for s: Vector2 in (_c["STARTS"] as Array) + (_c["PARKING"] as Array):
		if s.distance_to(p) < 5.0:
			return false
	return true

# --- Along the streets --------------------------------------------------------------------------------

func _pavement(line: PackedVector2Array) -> void:
	var next := {-1.0: 6.0, 1.0: 13.0}
	var turn := {-1.0: 0, 1.0: 1}
	for k in range(2, line.size() - 2):
		for side: float in [-1.0, 1.0]:
			if k < float(next[side]):
				continue
			var way := (line[k + 1] - line[k - 1]).normalized()
			var p := line[k] + way.orthogonal() * side * 5.1
			if not _room(p, 0.5):
				next[side] = k + 1.0
				continue
			var kinds := [TownQuartersLife.Kind.LAMP, TownQuartersLife.Kind.TUB, TownQuartersLife.Kind.LAMP, TownQuartersLife.Kind.POST_BOX, TownQuartersLife.Kind.LAMP, TownQuartersLife.Kind.HYDRANT, TownQuartersLife.Kind.LAMP, TownQuartersLife.Kind.BIN]
			var toward := way.orthogonal() * -side      # looks at the street
			_live_in.stand(kinds[int(turn[side]) % kinds.size()], Transform3D(Basis(Vector3.UP, atan2(toward.x, toward.y)), _v(p, 0.03)))
			turn[side] = int(turn[side]) + 1
			next[side] = k + 10.5

## White fences, tulips and a post box in front of the houses nobody has a job at.
func _front_gardens() -> void:
	var houses: Array = _c["HOUSES"]
	var count := 0
	for k in range(3, houses.size()):
		var c: Vector2 = houses[k][0]
		var size: Vector3 = houses[k][1]
		var turn := Basis(Vector3.UP, houses[k][2])
		var front := size.z * 0.5 + 6.0
		var half := size.x * 0.5 + 2.0
		for i in 13:     # along the front, with a gate in the middle; then the two sides
			var x := -half + half * 2.0 * i / 12.0
			if absf(x) < 1.7:
				continue
			_fence_panel(c, turn, Vector3(x, 0, front), 0.0)
		for s: float in [-1.0, 1.0]:
			for i in 3:
				_fence_panel(c, turn, Vector3(s * (half + 0.6), 0, front - 1.0 - i * 1.9), PI * 0.5)
			for i in 5:
				var at := turn * Vector3(s * (2.6 + i * 0.95), 0, front - 1.2 - 0.7 * (i % 2))
				if absf(s * (2.6 + i * 0.95)) < half - 0.4 and _room(c + Vector2(at.x, at.z), 0.2):
					_live_in.stand([TownQuartersLife.Kind.TULIP_RED, TownQuartersLife.Kind.TULIP_YELLOW, TownQuartersLife.Kind.TULIP_PINK][count % 3], Transform3D(turn * Basis(Vector3.UP, i * 1.3), _v(c) + at))
					count += 1

func _fence_panel(c: Vector2, turn: Basis, at: Vector3, more: float) -> void:
	var p := turn * at
	if _room(c + Vector2(p.x, p.z), 0.6):
		_live_in.stand(TownQuartersLife.Kind.FENCE, Transform3D(turn * Basis(Vector3.UP, more), _v(c) + p))

# --- The zoo ---------------------------------------------------------------------------------------------

func _zoo() -> void:
	var gate := 0.56             # half the width of a gate as an angle
	_floor(ZOO, 0.0, ZOO_IN, 0.0, TAU, 0.032, PAVE)
	for a: float in ZOO_GATES:
		_floor(ZOO, ZOO_IN, 14.6, a - 0.33, a + 0.33, 0.032, PAVE)
	var from: float = ZOO_GATES[0] + gate
	var to: float = ZOO_GATES[1] - gate + TAU
	# Four enclosures from the east round the south to the west, log fences all round them.
	var cut := [from, lerpf(from, to, 0.27), lerpf(from, to, 0.52), lerpf(from, to, 0.75), to]
	_floor(ZOO, ZOO_IN, ZOO_OUT, cut[0], cut[2], 0.03, SANDY)
	_floor(ZOO, ZOO_IN, ZOO_OUT, cut[2], cut[3], 0.03, LINE)
	_log_ring(ZOO_IN + 0.3, from, to, 1.0)
	_log_ring(ZOO_OUT, from, to, 1.7)
	for a: float in cut:
		_log_line(ZOO + Vector2.from_angle(a) * (ZOO_IN + 0.5), ZOO + Vector2.from_angle(a) * (ZOO_OUT - 0.2), 1.35)
	# The island between the gates: the sign, a balloon seller, somebody with an ice cream.
	_floor(ZOO, ZOO_IN + 1.0, 11.8, ZOO_GATES[1] + 0.5, ZOO_GATES[0] - 0.5, 0.034, SANDY)
	_live_in.balloons = _v(ZOO + Vector2.from_angle(-1.33) * 9.6, 0.0)
	_toy("hase", _v(ZOO + Vector2.from_angle(-1.46) * 9.2), 2.0, 0.3, ToyMotion.Kind.HOP, 0.2, 0.7)
	_toy("loewenjunges", _v(ZOO + Vector2.from_angle(-1.62) * 9.0), 2.0, -0.2, ToyMotion.Kind.ROCK, 0.08, 0.6)
	for a: float in ZOO_GATES:
		_zoo_gate(a)
	var spot := func(a: float, r: float) -> Vector2: return ZOO + Vector2.from_angle(a) * r
	var look := func(kind: String, p: Vector2, size: float, turn := 0.0) -> void:
		var d := ZOO - p
		_live_in.names.append(kind)
		_live_in.places.append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y) + turn).scaled(Vector3.ONE * size), _v(p, 0.03)))
	# Elephants with a shower and a ball.
	var a0 := lerpf(cut[0], cut[1], 0.36)
	look.call("elephant", spot.call(a0, 10.4), 0.95, 0.15)
	look.call("elephant", spot.call(lerpf(cut[0], cut[1], 0.82), 9.7), 0.55, -0.2)
	var ball := _v(spot.call(lerpf(cut[0], cut[1], 0.68), 11.9), 0.95)
	_parts.ball(ball, Vector3.ONE * 0.95, TOY_COLORS[0])
	_parts.cylinder(ball, 0.97, 0.97, 0.4, Color("fff6e8"), Basis(Vector3.RIGHT, 0.5), 28)
	# Giraffes and zebras under an umbrella tree.
	look.call("giraffe", spot.call(lerpf(cut[1], cut[2], 0.3), 11.0), 1.0, 0.1)
	look.call("giraffe", spot.call(lerpf(cut[1], cut[2], 0.55), 12.0), 0.7, -0.3)
	look.call("zebra", spot.call(lerpf(cut[1], cut[2], 0.6), 9.4), 0.95, 0.7)
	look.call("zebra", spot.call(lerpf(cut[1], cut[2], 0.85), 10.8), 0.95, -0.5)
	var trunk := _v(spot.call(lerpf(cut[1], cut[2], 0.88), 12.6))
	_pole(trunk, trunk + Vector3(0.3, 3.6, 0), 0.26, C_WOOD)
	_pole(trunk + Vector3(0.3, 3.5, 0), trunk + Vector3(1.6, 5.4, 0.5), 0.15, C_WOOD)
	_pole(trunk + Vector3(0.3, 3.5, 0), trunk + Vector3(-1.4, 5.2, -0.4), 0.15, C_WOOD)
	_leaf_ball(trunk + Vector3(1.6, 5.7, 0.5), Vector3(2.4, 0.8, 2.1))
	_leaf_ball(trunk + Vector3(-1.4, 5.5, -0.4), Vector3(2.0, 0.7, 1.8))
	# Penguins: an iceberg with a slide into the pool.
	var mid := lerpf(cut[2], cut[3], 0.5)
	_pond("PenguinPool", spot.call(lerpf(cut[2], cut[3], 0.5), 9.3), 1.75, 0)
	var peak := _v(spot.call(mid, 12.4))
	var ice := Surf.of(Color("dff2ff"), Surf.CERAMIC)
	for b: Array in [[Vector3(0, 1.1, 0), 1.35, 2.2], [Vector3(-1.2, 0.8, 0.5), 1.0, 1.6], [Vector3(1.4, 0.6, -0.3), 0.9, 1.2], [Vector3(0.3, 2.3, 0.4), 0.6, 1.1]]:
		var at: Vector3 = peak + Basis(Vector3.UP, atan2(ZOO.x - peak.x, ZOO.y - peak.z)) * (b[0] as Vector3)
		_parts.cylinder(at, float(b[1]) * 0.72, b[1], b[2], ice if b[2] > 1.2 else Surf.of(Color("bfe3fa"), Surf.CERAMIC), Basis(Vector3.UP, at.x), 6)
	_live_in.ice_top = peak + Vector3(0, 2.3, 0)
	_live_in.ice_pool = _v(spot.call(mid, 9.3), 0.1)
	var down := (_live_in.ice_pool - peak)
	var side := down.cross(Vector3.UP).normalized()
	for k in 10:
		var u0 := k / 10.0
		var u1 := (k + 1) / 10.0
		var p0 := _live_in.slide_at(u0)
		var p1 := _live_in.slide_at(u1)
		_parts.patch([p0 - side * 0.55, p0 + side * 0.55, p1 + side * 0.55, p1 - side * 0.55] as Array[Vector3], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP] as Array[Vector3], Surf.of(Color("9fd8f8"), Surf.CERAMIC), true)
		for s: float in [-1.0, 1.0]:
			_tube(_parts, p0 + side * s * 0.6 + Vector3(0, 0.1, 0), p1 + side * s * 0.6 + Vector3(0, 0.1, 0), 0.13, ice)
	look.call("penguin", spot.call(lerpf(cut[2], cut[3], 0.12), 8.6), 0.95, 0.3)
	look.call("penguin", spot.call(lerpf(cut[2], cut[3], 0.86), 9.0), 0.75, -0.4)
	look.call("penguin", spot.call(lerpf(cut[2], cut[3], 0.9), 11.4), 1.0, 0.0)
	# Crocodile and flamingos.
	_pond("CrocodilePool", spot.call(lerpf(cut[3], cut[4], 0.42), 10.4), 2.7, 4)
	_live_in.names.append("crocodile")
	_live_in.places.append(Transform3D(Basis(Vector3.UP, 0.9).scaled(Vector3.ONE * 0.8), _v(spot.call(lerpf(cut[3], cut[4], 0.42), 10.4), -0.12)))
	look.call("flamingo", spot.call(lerpf(cut[3], cut[4], 0.84), 8.7), 1.0, 0.4)
	look.call("flamingo", spot.call(lerpf(cut[3], cut[4], 0.9), 10.6), 1.1, -0.3)
	look.call("flamingo", spot.call(lerpf(cut[3], cut[4], 0.8), 12.4), 0.9, 0.9)

func _pond(title: String, at: Vector2, r: float, pads: int) -> void:
	var pond := Pond.new()
	pond.name = title
	pond.radius = r
	pond.shape_seed = 5
	pond.ducks = 0
	pond.lily_pads = pads
	pond.position = _v(at, 0.02)
	_root.add_child(pond)
	pond.owner = _root

func _log_ring(r: float, from: float, to: float, high: float) -> void:
	var n := ceili((to - from) * r / 2.6)
	for k in n:
		_log_line(ZOO + Vector2.from_angle(lerpf(from, to, float(k) / n)) * r, ZOO + Vector2.from_angle(lerpf(from, to, float(k + 1) / n)) * r, high)

## A piece of log fence with its collider.
func _log_line(a: Vector2, b: Vector2, high: float) -> void:
	_parts.cylinder(_v(a, high * 0.55), 0.2, 0.22, high * 1.1, C_WOOD, Basis.IDENTITY, 8)
	_parts.ball(_v(a, high * 1.1), Vector3(0.24, 0.14, 0.24), C_WOOD_LIGHT, Basis.IDENTITY, 0)
	for u: float in [0.42, 0.88]:
		_rope(_v(a, high * u), _v(b, high * u), 0.13, C_WOOD_LIGHT)
	var d := b - a
	_wall(_v((a + b) * 0.5, 1.5), Vector3(d.length() + 0.3, 3.0, 0.4), -d.angle())

## An arch of logs over the gate with ZOO on it and two monkeys swinging under it.
func _zoo_gate(a: float) -> void:
	var out := Vector2.from_angle(a)
	var side := out.orthogonal()
	var c := ZOO + out * 12.4
	var x := Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), _v(c))
	for s: float in [-1.0, 1.0]:
		var foot := c + side * s * 4.7
		_post(_v(foot), 0.45, 5.0)
		_parts.cylinder(_v(foot, 3.4), 0.38, 0.48, 6.8, C_WOOD, Basis.IDENTITY, 14)
		_parts.ball(_v(foot, 6.9), Vector3.ONE * 0.62, TOY_COLORS[1])
		_parts.cylinder(_v(foot, 0.25), 0.8, 0.95, 0.5, Surf.of(Color("a3a8b6"), Surf.COBBLE), Basis.IDENTITY, 14)
	_pole(x * Vector3(-4.9, 5.7, 0), x * Vector3(4.9, 5.7, 0), 0.24, C_WOOD_LIGHT)
	_pole(x * Vector3(-4.9, 6.35, 0), x * Vector3(4.9, 6.35, 0), 0.2, C_WOOD_LIGHT)
	var board := x * Transform3D(Basis.IDENTITY, Vector3(0, 7.3, 0))
	_parts.box(board.origin, Vector3(6.6, 2.3, 0.35), _paint(Color("2fae4a")), board.basis)
	_parts.box(board.origin, Vector3(6.9, 2.6, 0.22), _paint(Color("fff6e8")), board.basis)
	for face: float in [1.0, -1.0]:
		var f := board * Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI), Vector3(0, 0, face * 0.2))
		var white := Color("fffdf6")
		for bar: Array in [[Vector3(-2.0, 0.62, 0), Vector3(1.4, 0.3, 0.16), 0.0], [Vector3(-2.0, -0.62, 0), Vector3(1.4, 0.3, 0.16), 0.0], [Vector3(-2.0, 0, 0), Vector3(1.6, 0.3, 0.16), 0.78]]:
			_parts.box(f * (bar[0] as Vector3), bar[1], white, f.basis * Basis(Vector3.BACK, bar[2]))
		for o: float in [0.0, 2.0]:
			for k in 12:
				var u := TAU * k / 12.0
				var w := TAU * (k + 1) / 12.0
				_tube(_parts, f * Vector3(o + cos(u) * 0.62, sin(u) * 0.62, 0.02), f * Vector3(o + cos(w) * 0.62, sin(w) * 0.62, 0.02), 0.17, TOY_COLORS[1] if o == 0.0 else TOY_COLORS[4])
			_smile(_parts, f * Transform3D(Basis.IDENTITY, Vector3(o, 0, 0.02)), 0.4)
	for s: float in [-2.2, 2.2]:
		_live_in.monkeys.append(x * Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(s, 5.6, 0)))

# --- The airfield ----------------------------------------------------------------------------------------------

func _airfield() -> void:
	_slab(RUNWAY, 0.03, TARMAC)
	var mid := RUNWAY.get_center()
	for s: float in [-1.0, 1.0]:
		_slab(Rect2(mid.x + s * 4.0 - 0.12, RUNWAY.position.y + 1.0, 0.24, RUNWAY.size.y - 2.0), 0.036, LINE)
		for k in 6:      # the keys at both ends
			_slab(Rect2(mid.x - 3.0 + k * 1.1, mid.y + s * 20.5 - 1.6, 0.6, 3.2), 0.036, LINE)
		for k in 9:
			var at := _v(Vector2(mid.x + s * 4.9, RUNWAY.position.y + 1.5 + k * 5.5))
			_parts.cylinder(at + Vector3(0, 0.12, 0), 0.24, 0.3, 0.24, Color("3a3d48"), Basis.IDENTITY, 10)
			_parts.ball(at + Vector3(0, 0.27, 0), Vector3(0.2, 0.17, 0.2), Surf.of(Color("ffd75e") if k % 2 else Color("6fe08a"), Surf.GLOW))
	for k in 6:
		_slab(Rect2(mid.x - 0.16, mid.y - 15.5 + k * 5.6, 0.32, 2.8), 0.036, LINE)
	_slab(Rect2(104.5, 48.5, 13.0, 14.0), 0.031, PAVE)
	_live_in.runway = Vector4(mid.x, 0.0, RUNWAY.position.y + 3.0, RUNWAY.end.y - 4.0)
	# The control tower: striped foot, glass room, a friendly face, a radar dish (TownQuartersLife).
	var c := _v(TOWER)
	_post(c, 2.6, 6.0)
	_parts.turned(c, PackedVector2Array([Vector2(2.5, 0.0), Vector2(1.9, 3.0), Vector2(1.7, 7.2)]), [_paint(Color("e3241b")), _paint(Color("fff6e8"))] as Array[Color], 12)
	_parts.cylinder(c + Vector3(0, 7.4, 0), 3.0, 2.0, 0.7, _paint(Color("fff6e8")), Basis.IDENTITY, 24)
	_parts.cylinder(c + Vector3(0, 8.9, 0), 3.1, 2.6, 2.3, Color("7fc4ee"), Basis.IDENTITY, 24)
	for k in 8:
		var a := TAU * k / 8.0
		_pole(c + Vector3(cos(a) * 2.64, 7.75, sin(a) * 2.64), c + Vector3(cos(a) * 3.14, 10.05, sin(a) * 3.14), 0.1, _paint(Color("fff6e8")))
	_parts.cylinder(c + Vector3(0, 10.3, 0), 2.9, 3.6, 0.5, _paint(Color("1f7fe0")), Basis.IDENTITY, 28)
	_parts.ball(c + Vector3(0, 10.5, 0), Vector3(2.7, 0.8, 2.7), _paint(Color("1f7fe0")))
	_smile(_parts, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -0.05), c + Vector3(2.3, 4.6, 0)), 1.7)
	_live_in.radar = c + Vector3(0, 11.3, 0)
	_parts.box(c + Vector3(0.9, 1.1, 2.15), Vector3(1.3, 2.2, 0.4), _paint(Color("1f7fe0")), Basis(Vector3.UP, 0.4))
	# The hangar: half a barrel, striped, open toward the runway.
	var h := _v(HANGAR)
	var ribs := 9
	for k in ribs:
		var x0 := -4.5 + k
		for j in 14:
			var a0 := PI * j / 14.0
			var a1 := PI * (j + 1) / 14.0
			var n0 := Vector3(0, sin(a0), cos(a0))
			var n1 := Vector3(0, sin(a1), cos(a1))
			var o := h + Vector3(x0, 0, 0)
			_parts.patch([o + n0 * 5.0, o + n1 * 5.0, o + n1 * 5.0 + Vector3.RIGHT, o + n0 * 5.0 + Vector3.RIGHT] as Array[Vector3], [n0, n1, n1, n0] as Array[Vector3], _paint(TOY_COLORS[1]) if k % 2 else _paint(Color("fff6e8")), true)
	for j in 14:
		var a0 := PI * j / 14.0
		var a1 := PI * (j + 1) / 14.0
		_tube(_parts, h + Vector3(4.55, sin(a0) * 5.05, cos(a0) * 5.05), h + Vector3(4.55, sin(a1) * 5.05, cos(a1) * 5.05), 0.24, _paint(Color("e3241b")))
		_parts.patch([h + Vector3(-4.4, 0, 0), h + Vector3(-4.4, sin(a0) * 5.0, cos(a0) * 5.0), h + Vector3(-4.4, sin(a1) * 5.0, cos(a1) * 5.0), h + Vector3(-4.4, 0, 0)] as Array[Vector3], [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT] as Array[Vector3], _paint(Color("9cc8ea")), true)
	for s: float in [-1.0, 1.0]:
		_wall(h + Vector3(0, 2.0, s * 4.8), Vector3(9.4, 4.0, 0.9), 0.0)
	_wall(h + Vector3(3.6, 2.0, 0), Vector3(1.0, 4.0, 9.0), 0.0)      # the plane inside is not for bumping into
	_live_in.parked = Transform3D(Basis(Vector3.UP, PI * 0.5), h + Vector3(0.4, 0.05, 0))
	# The helicopter's pad and the windsock.
	_floor(HELIPAD, 0.0, 4.4, 0.0, TAU, 0.031, TARMAC)
	_floor(HELIPAD, 3.5, 3.9, 0.0, TAU, 0.037, LINE)
	for r: Rect2 in [Rect2(-1.5, -1.8, 0.6, 3.6), Rect2(0.9, -1.8, 0.6, 3.6), Rect2(-0.9, -0.3, 1.8, 0.6)]:
		_slab(Rect2(r.position + HELIPAD, r.size), 0.037, LINE)
	_live_in.helipad = _v(HELIPAD, 0.03)
	var sock := _v(Vector2(128.4, 20.0))
	_pole(sock, sock + Vector3(0, 5.6, 0), 0.12, C_CREAM_PAINT)
	_live_in.windsock = sock + Vector3(0, 5.4, 0)
	for q: Array in [["duplojunge", Vector2(114.5, 46.8), 2.3, 1.2], ["baer", Vector2(115.2, 34.0), 2.2, 1.7], ["schnecke", Vector2(115.0, 36.4), 1.7, 1.4]]:
		_toy(q[0], _v(q[1]), q[2], q[3], ToyMotion.Kind.HOP, 0.22, 0.6)

# --- Gumball machine, theatre, rings, balloon --------------------------------------------------------------------------

func _gumballs() -> void:
	var c := _v(GUMBALLS)
	_floor(GUMBALLS, 0.0, 4.6, 0.0, TAU, 0.031, PAVE)
	_post(c, 2.9, 6.0)
	var red := _paint(Color("e3241b"))
	_parts.cylinder(c + Vector3(0, 0.35, 0), 2.7, 3.0, 0.7, red, Basis.IDENTITY, 32)
	_parts.cylinder(c + Vector3(0, 2.4, 0), 1.9, 2.5, 3.6, red, Basis.IDENTITY, 32)
	_parts.cylinder(c + Vector3(0, 4.4, 0), 2.5, 2.0, 0.6, Color("ffc21e"), Basis.IDENTITY, 32)
	_parts.cylinder(c + Vector3(0, 10.7, 0), 1.2, 2.1, 0.8, red, Basis.IDENTITY, 28)
	_parts.ball(c + Vector3(0, 11.3, 0), Vector3.ONE * 0.6, Color("ffc21e"))
	# The balls in the glass: rings of them, close behind the pane.
	for row in 7:
		var up := -0.82 + row * 0.24
		var r := sqrt(maxf(1.0 - up * up, 0.05)) * 2.72
		var n := maxi(5, int(TAU * r / 1.05))
		for k in n:
			var a := TAU * (k + 0.5 * (row % 2)) / n
			_parts.ball(c + Vector3(cos(a) * r, 7.5 + up * 2.85, sin(a) * r), Vector3.ONE * 0.52, TOY_COLORS[(k * 3 + row * 2) % 8], Basis.IDENTITY, 0)
	_parts.ball(c + Vector3(0, 6.9, 0), Vector3(2.4, 2.3, 2.4), Color("ff8a1e"))
	_live_in.gumballs = c
	# Smiling front with a crank and a chute, looking at the street (north).
	var x := Transform3D(Basis(Vector3.UP, PI + 0.25), c)
	_smile(_parts, x * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 2.7, 2.18)), 1.25)
	_parts.box(x * Vector3(0, 0.95, 2.6), Vector3(1.5, 1.1, 0.9), Color("ffc21e"), x.basis)
	_parts.box(x * Vector3(0, 0.95, 3.02), Vector3(1.05, 0.75, 0.12), Color("3a2030"), x.basis)
	_live_in.gum_front = x

func _theatre() -> void:
	var c := _v(THEATRE)
	_floor(THEATRE + Vector2(0, 6), 0.0, 7.4, 0.0, TAU, 0.031, PAVE)
	_wall(c + Vector3(0, 3, -0.6), Vector3(8.6, 6.0, 3.8), 0.0)
	var a := _paint(Color("e3241b"))
	var b := _paint(Color("fff6e8"))
	for k in 10:        # the striped box under the stage, and the frame round it
		_parts.box(c + Vector3(-3.78 + k * 0.84, 1.3, 1.1), Vector3(0.84, 2.6, 0.3), a if k % 2 else b)
	for s: float in [-1.0, 1.0]:
		_parts.box(c + Vector3(s * 4.1, 4.0, 1.1), Vector3(0.9, 8.0, 0.6), _paint(Color("1f7fe0")))
		_parts.box(c + Vector3(s * 4.1, 3.2, -0.8), Vector3(0.4, 6.4, 3.4), _paint(Color("1f7fe0")))
		for k in 5:      # curtains drawn to the sides
			_parts.ball(c + Vector3(s * (3.4 - k * 0.32), 4.9 - k * 0.12, 0.95), Vector3(0.24, 2.3 - k * 0.25, 0.16), Surf.of(Color("c9184a"), Surf.SATIN))
		_parts.ball(c + Vector3(s * 4.1, 8.3, 1.1), Vector3.ONE * 0.55, Color("ffc21e"))
	_parts.box(c + Vector3(0, 2.72, 1.3), Vector3(8.0, 0.28, 0.9), Color("ffc21e"))
	_parts.box(c + Vector3(0, 7.5, 1.1), Vector3(8.4, 1.3, 0.5), _paint(Color("1f7fe0")))
	for k in 7:
		_parts.ball(c + Vector3(-3.0 + k, 6.95, 1.35), Vector3(0.54, 0.7, 0.14), Surf.of(Color("c9184a"), Surf.SATIN))
	_smile(_parts, Transform3D(Basis.IDENTITY, c + Vector3(0, 8.7, 1.1)), 1.0)
	_parts.ball(c + Vector3(0, 8.7, 0.95), Vector3(1.25, 1.25, 0.3), Color("ffc21e"))
	for k in 9:
		var ray := Basis(Vector3.BACK, lerpf(-1.5, 1.5, k / 8.0))
		_parts.box(c + Vector3(0, 8.7, 0.9) + ray * Vector3(0, 1.6, 0), Vector3(0.24, 0.6, 0.18), Color("ff8a1e"), ray)
	# The painted wood behind the puppets: hills, sun and a castle.
	_parts.box(c + Vector3(0, 4.7, -1.9), Vector3(8.0, 4.6, 0.2), _paint(Color("9ed8f5")))
	for h: Array in [[-2.4, 2.2, "4db84a"], [1.6, 2.7, "3a9c44"], [3.4, 1.6, "4db84a"]]:
		_parts.ball(c + Vector3(h[0], 2.6, -1.7), Vector3(h[1], 1.5, 0.12), _paint(Color(h[2])))
	_parts.ball(c + Vector3(-2.6, 6.0, -1.75), Vector3(0.6, 0.6, 0.08), Color("ffd21e"))
	_live_in.stage = Transform3D(Basis.IDENTITY, c + Vector3(0, 2.8, 0.4))
	# Benches full of toys.
	var guests := ["hase", "robbe", "dino", "katze", "schnecke", "loewenjunges", "elch"]
	for k in 7:
		var row := k / 4
		var p := c + Vector3((-3.6 + (k % 4) * 2.4) + row * 1.2, 0.0, 5.6 + row * 3.0)
		_parts.cylinder(p + Vector3(0, 0.35, 0), 0.75, 0.62, 0.7, TOY_COLORS[k % 8], Basis.IDENTITY, 20)
		_live_in.guests.append(guests[k])
		_live_in.seats.append(p + Vector3(0, 0.7, 0))

func _ring_tower() -> void:
	var c := _v(RINGS)
	_floor(RINGS, 0.0, 5.2, 0.0, TAU, 0.031, PAVE)
	_post(c, 4.0, 5.0)
	_parts.cylinder(c + Vector3(0, 0.5, 0), 3.6, 4.0, 1.0, C_WOOD_LIGHT, Basis.IDENTITY, 40)
	_parts.cylinder(c + Vector3(0, 6.5, 0), 0.62, 0.85, 12.0, C_WOOD_LIGHT, Basis.IDENTITY, 20)
	_live_in.rings = c + Vector3(0, 1.0, 0)

func _balloon_basket() -> void:
	var c := _v(BALLOON)
	_floor(BALLOON, 0.0, 3.6, 0.0, TAU, 0.031, PAVE)
	_parts.cylinder(c + Vector3(0, 0.5, 0), 0.9, 1.1, 1.0, Surf.of(Color("a3a8b6"), Surf.COBBLE), Basis.IDENTITY, 18)
	_post(c, 1.2, 4.0)
	_live_in.balloon = c + Vector3(0, 1.0, 0)

# --- The skyline of building blocks ---------------------------------------------------------------------------------------

func _skyline(side: int) -> void:
	var lo: Vector2 = _c["LO"]
	var hi: Vector2 = _c["HI"]
	var along := side < 2                 # north, south: along x
	var from := lo.x - 8.0 if along else lo.y
	var to := hi.x + 8.0 if along else hi.y
	var out := [lo.y, hi.y, lo.x, hi.x][side] as float
	var away := -1.0 if side % 2 == 0 else 1.0
	for row in 2:
		var u := from + _dice.randf_range(0.0, 8.0) + row * 7.0
		while u < to:
			var d := out + away * (13.0 + row * 17.0 + _dice.randf_range(0.0, 6.0))
			var p := Vector2(u, d) if along else Vector2(d, u)
			var look := (Vector2.ZERO - p) if absf(u) < 60.0 else (Vector2(u * 0.5, 0) - p if along else Vector2(0, u * 0.5) - p)
			var size := _dice.randf_range(0.85, 1.2) * (1.0 if row == 0 else 1.45)
			_block_tower(Transform3D(Basis(Vector3.UP, atan2(look.x, look.y) + _dice.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * size), _v(p)), _dice.randi() % 7)
			u += _dice.randf_range(15.0, 24.0) * (1.0 if row == 0 else 1.3)

func _any() -> Color:
	return TOY_COLORS[_dice.randi() % TOY_COLORS.size()]

func _block_tower(x: Transform3D, style: int) -> void:
	var turn := x.basis.orthonormalized()
	var k0 := x.basis.x.length()
	var cube := func(at: Vector3, size: Vector3, color: Color, lean := 0.0) -> void:
		_parts.box(x * at, size * k0, color, turn * Basis(Vector3.UP, lean))
	var can := func(at: Vector3, top: float, bottom: float, high: float, color: Color, sides := 24) -> void:
		_parts.cylinder(x * at, top * k0, bottom * k0, high * k0, color, turn, sides)
	match style:
		0:   # wooden cubes with pictures on them
			var y := 0.0
			var n := _dice.randi_range(3, 4)
			for k in n:
				var w := 8.0 - k * 1.1
				var lean := _dice.randf_range(-0.22, 0.22)
				var color := _any()
				cube.call(Vector3(0, y + w * 0.5, 0), Vector3(w, w, w), C_WOOD_LIGHT, lean)
				for q in 3:
					var f := x * Transform3D(Basis(Vector3.UP, lean + (q - 1) * PI * 0.5), Vector3(0, y + w * 0.5, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, w * 0.5))
					_picture(f, w * 0.5, color, (k + q) % 4)
				y += w
			if _dice.randf() < 0.6:
				_roof_cone(x * Vector3(0, y, 0), 3.0 * k0, 4.5 * k0, _any())
		1:   # a tower of studded bricks with windows
			var wide := _dice.randf_range(7.0, 10.0)
			var floors := _dice.randi_range(4, 7)
			var color := _any()
			var other := _any()
			for k in floors:
				cube.call(Vector3(0, 2.0 + k * 4.0, 0), Vector3(wide, 3.95, wide * 0.8), color if k % 2 == 0 else other)
				_windows(x, wide, wide * 0.8, 2.0 + k * 4.0)
			for i in 9:
				can.call(Vector3((i % 3 - 1) * wide * 0.3, floors * 4.0 + 0.4, (i / 3 - 1) * wide * 0.25), wide * 0.1, wide * 0.1, 0.9, color if floors % 2 else other, 14)
		2:   # a round tower with a pointed hat
			var high := _dice.randf_range(12.0, 22.0)
			var r := _dice.randf_range(3.2, 4.4)
			var body: Array[Color] = [_paint(_any()), _paint(Color("fff6e8"))]
			for k in 4:
				can.call(Vector3(0, high * (k + 0.5) / 4.0, 0), r, r, high / 4.0, body[k % 2], 28)
			for k in 6:
				var a := -0.9 + (k % 3) * 0.9
				var at := Vector3(sin(a) * r, high * (0.4 if k < 3 else 0.86), cos(a) * r)
				_parts.ball(x * at, Vector3(0.75, 1.0, 0.2) * k0, Surf.of(Color("ffdf7a"), Surf.GLOW), turn * Basis(Vector3.UP, a))
			_roof_cone(x * Vector3(0, high, 0), (r + 1.0) * k0, high * 0.42 * k0, _any())
			_smile(_parts, x * Transform3D(Basis.IDENTITY, Vector3(0, high * 0.63, r)), 1.9)
		3:   # stacking cups
			var y := 0.0
			var start := _dice.randi() % 8
			for k in 6:
				var r := 5.4 - k * 0.72
				can.call(Vector3(0, y + 1.9, 0), r * 0.86, r, 3.8, TOY_COLORS[(start + k) % 8], 28)
				can.call(Vector3(0, y + 0.25, 0), r + 0.25, r + 0.25, 0.5, TOY_COLORS[(start + k) % 8], 28)
				y += 3.8
			_smile(_parts, x * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 2.3, 5.05)), 2.4)
			_picture(x * Transform3D(Basis.IDENTITY, Vector3(0, y + 1.6, 0)), 1.9, Color("ffc21e"), 0)
		4:   # a pencil
			var color := _any()
			var high := _dice.randf_range(16.0, 24.0)
			can.call(Vector3(0, high * 0.5, 0), 2.8, 2.8, high, _paint(color), 6)
			can.call(Vector3(0, high + 2.4, 0), 0.75, 2.75, 4.8, C_WOOD_LIGHT, 6)
			can.call(Vector3(0, high + 5.4, 0), 0.05, 0.75, 1.3, color, 6)
			can.call(Vector3(0, 0.9, 0), 2.95, 2.95, 1.8, Surf.of(Color("c9ccd6"), Surf.METAL), 24)
		5:   # a clock tower
			var color := _any()
			var high := _dice.randf_range(15.0, 21.0)
			cube.call(Vector3(0, high * 0.5, 0), Vector3(6.0, high, 6.0), _paint(Color("fff1d8")))
			for s: float in [-1.0, 1.0]:
				cube.call(Vector3(s * 2.9, high * 0.5, 2.9), Vector3(0.9, high, 0.9), _paint(color))
			cube.call(Vector3(0, high, 0), Vector3(7.4, 0.8, 7.4), _paint(color))
			_pyramid(x * Vector3(0, high + 0.4, 0), turn, 3.9 * k0, 3.9 * k0, 6.0 * k0, _paint(color))
			_parts.ball(x * Vector3(0, high + 6.8, 0), Vector3.ONE * 0.6 * k0, Color("ffc21e"))
			var f := x * Transform3D(Basis.IDENTITY, Vector3(0, high - 3.4, 3.1))
			_parts.cylinder(f.origin, 2.3 * k0, 2.3 * k0, 0.35 * k0, Color("ffffff"), turn * Basis(Vector3.RIGHT, PI * 0.5), 32)
			for k in 12:
				var a := TAU * k / 12.0
				_parts.ball(f * Vector3(sin(a) * 1.9, cos(a) * 1.9, 0.2), Vector3(0.2, 0.2, 0.08) * k0, color, turn, 0)
			_parts.box(f * Vector3(0.35, 0.4, 0.28), Vector3(0.24, 1.3, 0.1) * k0, Color("22242e"), turn * Basis(Vector3.BACK, -0.75))
			_parts.box(f * Vector3(-0.3, 0.7, 0.28), Vector3(0.18, 1.7, 0.1) * k0, Color("22242e"), turn * Basis(Vector3.BACK, 0.4))
			_windows(x, 5.0, 6.0, high * 0.34)
		6:   # two pillars with an arch and a dome on top
			var a := _any()
			var b := _any()
			for s: float in [-1.0, 1.0]:
				cube.call(Vector3(s * 5.0, 5.0, 0), Vector3(3.4, 10.0, 4.0), _paint(a))
				can.call(Vector3(s * 5.0, 14.4, 0), 1.6, 1.6, 4.0, _paint(Color("fff6e8")), 20)
				_roof_cone(x * Vector3(s * 5.0, 16.4, 0), 2.3 * k0, 3.6 * k0, b)
			cube.call(Vector3(0, 11.2, 0), Vector3(13.6, 2.4, 4.4), _paint(b))
			_parts.ball(x * Vector3(0, 12.4, 0), Vector3(2.9, 2.9, 2.0) * k0, _paint(a), turn)
			_smile(_parts, x * Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(0, 13.7, 1.85)), 1.8)

func _roof_cone(at: Vector3, r: float, high: float, color: Color) -> void:
	_parts.cylinder(at + Vector3(0, high * 0.5, 0), 0.06, r, high, _paint(color), Basis.IDENTITY, 28)
	_parts.ball(at + Vector3(0, high, 0), Vector3.ONE * r * 0.14, Color("ffc21e"))

## Two or three lit windows on the front and one on each side (flat: far away behind the hedge).
func _windows(x: Transform3D, wide: float, deep: float, y: float) -> void:
	var warm := Surf.of(Color("ffe08a"), Surf.GLOW)
	var glass := Color("bfe6ff")
	for k in 3:
		_pane(x * Transform3D(Basis.IDENTITY, Vector3((k - 1) * wide * 0.3, y, deep * 0.5 + 0.06)), wide * 0.1, warm if _dice.randf() < 0.35 else glass)
	for s: float in [-1.0, 1.0]:
		_pane(x * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (wide * 0.5 + 0.06), y, 0)), wide * 0.12, warm if _dice.randf() < 0.35 else glass)

func _pane(f: Transform3D, r: float, color: Color) -> void:
	var n := f.basis.z.normalized()
	for part: Array in [[1.28, 0.0, Color("fffaf0")], [1.0, 0.05, color]]:
		var k: float = r * float(part[0])
		var z: float = part[1]
		_parts.patch([f * Vector3(-k, -k * 1.2, z), f * Vector3(k, -k * 1.2, z), f * Vector3(k, k * 1.2, z), f * Vector3(-k, k * 1.2, z)] as Array[Vector3], [n, n, n, n] as Array[Vector3], part[2])

## A star, a heart, a ball or a moon on a block's face. `f`: the middle of the face, z outward.
func _picture(f: Transform3D, r: float, color: Color, kind: int) -> void:
	var turn := f.basis.orthonormalized()
	var k := f.basis.x.length()
	match kind:
		0:
			var n := turn.z
			for i in 5:
				var a := TAU * i / 5.0
				var out := Vector3(sin(a), cos(a), 0) * r * 0.78
				var l := Vector3(sin(a - 0.63), cos(a - 0.63), 0) * r * 0.36
				var rr := Vector3(sin(a + 0.63), cos(a + 0.63), 0) * r * 0.36
				var up := Vector3(0, 0, 0.16 * r)
				_parts.patch([f * up, f * (l + Vector3(0, 0, 0.05)), f * (out + Vector3(0, 0, 0.05)), f * (rr + Vector3(0, 0, 0.05))] as Array[Vector3], [n, n, n, n] as Array[Vector3], color, true)
		1:
			for s: float in [-1.0, 1.0]:
				_parts.ball(f * Vector3(s * 0.3 * r, 0.2 * r, 0), Vector3(0.36, 0.36, 0.1) * r * k, color, turn)
			_parts.box(f * Vector3(0, 0.0, 0.02), Vector3(0.62, 0.62, 0.12) * r * k, color, turn * Basis(Vector3.BACK, PI * 0.25))
		2:
			_parts.ball(f.origin, Vector3(0.62, 0.62, 0.12) * r * k, color, turn)
			_smile(_parts, f * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.12 * r)), r * 0.62)
		3:
			for i in 9:
				var a := lerpf(-1.9, 1.9, i / 8.0)
				_parts.ball(f * Vector3((-cos(a) * 0.55 + 0.2) * r, sin(a) * 0.6 * r, 0), Vector3(1, 1, 0.6) * (0.2 - absf(a) * 0.05) * r * k, color, turn)
