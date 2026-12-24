class_name TrackFarm extends TrackPlay
## The farm round the Kurvenkurs, called by tools/build_round_track.gd when a track's config has
## "farm": red barn with silo, windmill tower, fences, ploughed field, scarecrow, mud hole, hay
## (<id>_farm.res). The animals, the corn, the windmill's sails and the tractor are a FarmLife node.
## No collision anywhere: the karts stay between the track's own walls.
##
## "farm": {"barn": [middle, yaw], "silo": middle, "mill": [middle, yaw], "corn": [middle, half size],
##   "scarecrow": middle, "field": [middle, half size], "mud": [middle, radius], "coop": [middle, yaw],
##   "fences": [[half size or radius, middle, painted white] ...], "bales": [[middle, yaw, kind] ...]
##   (kind 0 lying roll, 1 standing roll, 2 stack), "wagon": [middle, yaw],
##   "sunflowers": [[from, to, count] ...], "animals": [[kind, middle, yaw, size] ...]}

static var C_BARN := Surf.of(Color("c8281f"), Surf.PAINTED)
static var C_BARN_DARK := Surf.of(Color("ad2019"), Surf.PAINTED)
static var C_TRIM := Surf.of(Color("f7f1e3"), Surf.PAINTED)
static var C_ROOF := Surf.of(Color("5d6470"), Surf.PAINTED)
static var C_ROOF_DARK := Surf.of(Color("4c525e"), Surf.PAINTED)
static var C_HAY := Surf.of(Color("e8bf55"), Surf.WOOL)
static var C_HAY_DARK := Surf.of(Color("c99a38"), Surf.WOOL)
static var C_TWINE := Surf.of(Color("d8432e"), Surf.PAINTED)
static var C_FENCE := Surf.of(Color("b07a44"), Surf.WOOD_X)
static var C_SILO := Surf.of(Color("cfd6de"), Surf.METAL)
static var C_MILL := Surf.of(Color("fbf3e2"), Surf.PLASTER)
static var C_CAP := Surf.of(Color("2a6fb8"), Surf.PAINTED)
static var C_YARD := Surf.of(Color("bfa684"), Surf.COBBLE)
static var C_DIRT := Surf.of(Color("6d4527"), Surf.SOIL)
static var C_RIDGE := Surf.of(Color("80522f"), Surf.SOIL)
static var C_SPROUT := Surf.of(Color("6cc03a"), Surf.LEAVES)
const DARK := Color("2b1c18")

var _farm: FarmLife

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	if not cfg.has("farm"):
		return
	var farm := TrackFarm.new()
	farm._setup(builder)
	farm._build(root, cfg)

## Where no tree may stand (grass still grows there): like "bare".
static func no_trees(cfg: Dictionary) -> Array:
	var spots := []
	if cfg.has("farm"):
		var f: Dictionary = cfg["farm"]
		spots.append_array([[f["barn"][0], 13.0], [f["silo"], 5.0], [f["mill"][0], 11.0], [f["coop"][0], 4.0], [f["wagon"][0], 5.0]])
		for fence: Array in f["fences"]:
			spots.append([fence[1], fence[0]])
		for animal: Array in f["animals"]:
			spots.append([animal[1], 3.0])
		for bale: Array in f["bales"]:
			spots.append([bale[0], 3.0])
	return spots

func _build(root: Node3D, cfg: Dictionary) -> void:
	var f: Dictionary = cfg["farm"]
	_length = _count * _step
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_garden_rng.seed = 1224
	_garden_root = root
	_garden_plants = Node3D.new()
	_garden_plants.name = "FarmPlants"
	root.add_child(_garden_plants)
	_garden_plants.owner = root
	_farm = FarmLife.new()
	_farm.name = "FarmLife"
	_farm_barn(f["barn"][0], float(f["barn"][1]))
	_farm_silo(f["silo"])
	_farm_mill(f["mill"][0], float(f["mill"][1]))
	_farm_coop(f["coop"][0], float(f["coop"][1]))
	_farm_field(f["field"][0], f["field"][1])
	_farm_scarecrow(f["scarecrow"])
	_farm_mud(f["mud"][0], float(f["mud"][1]))
	_farm_wagon(f["wagon"][0], float(f["wagon"][1]))
	for fence: Array in f["fences"]:
		_farm_fence(fence[0], fence[1], fence[2])
	for bale: Array in f["bales"]:
		_need_clear(bale[0], 1.6, "hay")
		_farm_hay(_garden_v3(bale[0]), float(bale[1]), int(bale[2]))
	for row: Array in f["sunflowers"]:
		for k in int(row[2]):
			var p: Vector2 = (row[0] as Vector2).lerp(row[1], (k + 0.5) / int(row[2]))
			var to_road := _farm_to_road(p)
			_garden_plant("sunflower", p, atan2(to_road.x, to_road.y) + _garden_rng.randf_range(-0.3, 0.3), _garden_rng.randf_range(0.5, 0.68))
	_farm_island()
	_farm.corn = Vector4(f["corn"][0].x, f["corn"][0].y, f["corn"][1].x, f["corn"][1].y)
	_need_clear_box(f["corn"][0], f["corn"][1], "corn")
	_farm.ground = _ground
	for animal: Array in f["animals"]:
		_need_clear(animal[1], 1.6 * float(animal[3]), animal[0])
		_farm.names.append(animal[0])
		_farm.places.append(Transform3D(Basis(Vector3.UP, float(animal[2])).scaled(Vector3.ONE * float(animal[3])), _garden_v3(animal[1], -0.45 if animal[0] == "pig" and (animal[1] as Vector2).distance_to(f["mud"][0]) < float(f["mud"][1]) - 1.0 else 0.0)))
	root.add_child(_farm)
	_farm.owner = root
	var path := "res://scenes/tracks/%s_farm.res" % cfg["id"]
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "Farm"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	print("farm: %d triangles, %d animals" % [_parts.triangles, _farm.names.size()])

func _need_clear_box(c: Vector2, half: Vector2, what: String) -> void:
	for x in range(-4, 5):
		for z in range(-4, 5):
			_need_clear(c + half * Vector2(x, z) * 0.25, 0.4, what)

func _farm_to_road(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	for q in _pos:
		var d := Vector2(q.x, q.z) - p
		if best == Vector2.ZERO or d.length_squared() < best.length_squared():
			best = d
	return best

# --- Barn, silo, coop -----------------------------------------------------------------------

const BARN := Vector2(7.0, 8.0)       ## half width (x) and half depth (z)
const WALL_H := 6.4
const ROOF_BEND := Vector2(4.6, 10.4)
const ROOF_TOP := 12.8

## Height of the gable at x.
func _farm_gable(x: float) -> float:
	x = absf(x)
	if x < ROOF_BEND.x:
		return lerpf(ROOF_TOP, ROOF_BEND.y, x / ROOF_BEND.x)
	return lerpf(ROOF_BEND.y, WALL_H, (x - ROOF_BEND.x) / (BARN.x - ROOF_BEND.x))

## A red barn with white trim; its gables look to local +z and -z, the big door is open to +z.
func _farm_barn(p: Vector2, yaw: float) -> void:
	_need_clear(p, 9.5, "The barn")
	var x := Transform3D(Basis(Vector3.UP, yaw), _garden_v3(p))
	var put := func(at: Vector3, size: Vector3, color: Color, roll := 0.0) -> void:
		_parts.box(x * at, size, color, x.basis * Basis(Vector3.BACK, roll))
	put.call(Vector3(0, 0.1, 0), Vector3(BARN.x * 2 + 2.0, 0.4, BARN.y * 2 + 5.0), C_YARD)
	# Upright boards all round.
	var n := 20
	var w := BARN.x * 2 / n
	for k in n:
		var bx := -BARN.x + (k + 0.5) * w
		var h := _farm_gable(bx) - 0.1
		var tone := C_BARN if k % 2 else C_BARN_DARK
		put.call(Vector3(bx, h * 0.5, -BARN.y), Vector3(w - 0.03, h, 0.3), tone)
		if absf(bx) < 2.8:  # over the open door
			put.call(Vector3(bx, (h + 5.4) * 0.5, BARN.y), Vector3(w - 0.03, h - 5.4, 0.3), tone)
		else:
			put.call(Vector3(bx, h * 0.5, BARN.y), Vector3(w - 0.03, h, 0.3), tone)
	n = 22
	w = BARN.y * 2 / n
	for k in n:
		for s: float in [-1.0, 1.0]:
			put.call(Vector3(s * BARN.x, WALL_H * 0.5, -BARN.y + (k + 0.5) * w), Vector3(0.3, WALL_H, w - 0.03), C_BARN if k % 2 else C_BARN_DARK)
	# Dark inside, hay on both sides of the door.
	put.call(Vector3(0, 5.0, 1.0), Vector3(BARN.x * 2 - 0.6, 9.8, 0.2), DARK)
	for q in 3:
		for s: float in [-1.0, 1.0]:
			_farm_bale(x * Vector3(s * (3.4 - 0.5 * (q % 2)), 0.9 + q * 1.15, 3.6), yaw + PI * 0.5, 1.0)
	# White trim: corners, eaves, the sliding doors with their crosses, hatches, side windows.
	for e: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			put.call(Vector3(s * BARN.x, WALL_H * 0.5, e * BARN.y), Vector3(0.6, WALL_H, 0.6), C_TRIM)
			var a := Vector3(s * BARN.x, WALL_H, e * (BARN.y + 0.2))
			var b := Vector3(s * ROOF_BEND.x, ROOF_BEND.y, e * (BARN.y + 0.2))
			var c := Vector3(0, ROOF_TOP, e * (BARN.y + 0.2))
			for line: Array in [[a, b], [b, c]]:
				_farm_strip(x, line[0], line[1], 0.55, C_TRIM)
	_farm_cross_door(x, Vector3(-4.6, 2.8, BARN.y + 0.4), Vector2(3.0, 5.2))
	_farm_cross_door(x, Vector3(4.6, 2.8, BARN.y + 0.4), Vector2(3.0, 5.2))
	put.call(Vector3(0, 5.65, BARN.y + 0.3), Vector3(13.0, 0.4, 0.5), C_TRIM)
	_farm_cross_door(x, Vector3(0, 8.9, BARN.y + 0.3), Vector2(2.6, 2.6))
	_farm_cross_door(x, Vector3(0, 2.8, -BARN.y - 0.3), Vector2(5.0, 5.2))
	_farm_cross_door(x, Vector3(0, 8.9, -BARN.y - 0.3), Vector2(2.6, 2.6))
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var at := Vector3(s * (BARN.x + 0.16), 3.6, -4.8 + k * 4.8)
			put.call(at, Vector3(0.2, 2.0, 2.0), Color("ffe08a"))
			for q: float in [-1.0, 0.0, 1.0]:
				put.call(at + Vector3(s * 0.1, 0, q), Vector3(0.2, 2.3, 0.28 if q else 0.14), C_TRIM)
				put.call(at + Vector3(s * 0.1, q, 0), Vector3(0.2, 0.28 if q else 0.14, 2.3), C_TRIM)
	# The bent roof, in rows of slates.
	for s: float in [-1.0, 1.0]:
		var bend := Vector3(s * ROOF_BEND.x, ROOF_BEND.y, 0)
		var eave := Vector3(s * (BARN.x + 0.7), WALL_H - 1.1, 0)
		_farm_roof(x, Vector3(0, ROOF_TOP, 0), bend, 5, BARN.y * 2 + 1.8)
		_farm_roof(x, bend, eave, 5, BARN.y * 2 + 1.8)
	_parts.cylinder(x * Vector3(0, ROOF_TOP + 0.35, 0), 0.32, 0.32, BARN.y * 2 + 2.0, C_ROOF_DARK, x.basis * Basis(Vector3.RIGHT, PI * 0.5), 12)
	# A little tower with a weathercock.
	put.call(Vector3(0, ROOF_TOP + 1.1, 0), Vector3(2.0, 2.0, 2.0), C_TRIM)
	for s: float in [-1.0, 1.0]:
		for q in 3:
			put.call(Vector3(s * 1.02, ROOF_TOP + 0.7 + q * 0.45, 0), Vector3(0.1, 0.2, 1.4), C_ROOF_DARK)
			put.call(Vector3(0, ROOF_TOP + 0.7 + q * 0.45, s * 1.02), Vector3(1.4, 0.2, 0.1), C_ROOF_DARK)
	_pyramid(x * Vector3(0, ROOF_TOP + 2.1, 0), x.basis, 1.5, 1.5, 1.5, C_BARN)
	_pole(x * Vector3(0, ROOF_TOP + 3.4, 0), x * Vector3(0, ROOF_TOP + 5.0, 0), 0.07, DARK)
	_farm.cock = x * Vector3(0, ROOF_TOP + 5.0, 0)

func _farm_strip(x: Transform3D, a: Vector3, b: Vector3, wide: float, color: Color) -> void:
	var d := b - a
	_parts.box(x * ((a + b) * 0.5), Vector3(d.length() + 0.2, wide, 0.4), color, x.basis * Basis(Vector3.BACK, atan2(d.y, d.x)))

func _farm_roof(x: Transform3D, a: Vector3, b: Vector3, rows: int, deep: float) -> void:
	var d := b - a
	var turn := Basis(Vector3.BACK, atan2(d.y, d.x))
	var up := turn.y if turn.y.y > 0.0 else -turn.y
	for k in rows:
		var at := a.lerp(b, (k + 0.5) / rows) + up * (0.22 + 0.05 * (rows - k) / rows)
		_parts.box(x * at, Vector3(d.length() / rows + 0.16, 0.3, deep), C_ROOF if k % 2 else C_ROOF_DARK, x.basis * turn * Basis(Vector3.BACK, 0.05 * signf(d.x)))

## A red door with a white frame and a cross.
func _farm_cross_door(x: Transform3D, at: Vector3, size: Vector2) -> void:
	_parts.box(x * at, Vector3(size.x, size.y, 0.2), C_BARN, x.basis)
	var z := 0.12 * signf(at.z)
	for s: float in [-1.0, 1.0]:
		_parts.box(x * (at + Vector3(s * (size.x * 0.5 - 0.15), 0, z)), Vector3(0.32, size.y, 0.2), C_TRIM, x.basis)
		_parts.box(x * (at + Vector3(0, s * (size.y * 0.5 - 0.15), z)), Vector3(size.x, 0.32, 0.2), C_TRIM, x.basis)
		_parts.box(x * (at + Vector3(0, 0, z * 0.8)), Vector3(size.length() - 0.5, 0.28, 0.16), C_TRIM, x.basis * Basis(Vector3.BACK, s * atan2(size.y, size.x)))

func _farm_silo(p: Vector2) -> void:
	_need_clear(p, 3.6, "The silo")
	var at := _garden_v3(p)
	_parts.cylinder(at + Vector3(0, 0.3, 0), 3.0, 3.2, 0.8, C_YARD, Basis.IDENTITY, 32)
	_parts.cylinder(at + Vector3(0, 7.2, 0), 2.6, 2.6, 13.6, C_SILO, Basis.IDENTITY, 32)
	for k in 8:
		_parts.cylinder(at + Vector3(0, 1.4 + k * 1.75, 0), 2.7, 2.7, 0.2, Surf.of(Color("a9b3bf"), Surf.METAL), Basis.IDENTITY, 32)
	_parts.ball(at + Vector3(0, 14.0, 0), Vector3(2.75, 2.1, 2.75), C_BARN)
	_parts.ball(at + Vector3(0, 16.1, 0), Vector3.ONE * 0.3, C_TRIM)
	for s: float in [-0.4, 0.4]:
		_pole(at + Vector3(s, 0.4, 2.85), at + Vector3(s, 13.6, 2.85), 0.08, C_TRIM)
	for k in 22:
		_pole(at + Vector3(-0.4, 0.9 + k * 0.58, 2.85), at + Vector3(0.4, 0.9 + k * 0.58, 2.85), 0.055, C_TRIM)

## A small wooden henhouse on legs, with a ladder.
func _farm_coop(p: Vector2, yaw: float) -> void:
	_need_clear(p, 2.4, "The henhouse")
	var x := Transform3D(Basis(Vector3.UP, yaw), _garden_v3(p))
	for k in 4:
		_pole(x * Vector3(-1.2 if k % 2 else 1.2, 0, -0.9 if k < 2 else 0.9), x * Vector3(-1.2 if k % 2 else 1.2, 1.3, -0.9 if k < 2 else 0.9), 0.13, C_FENCE)
	for k in 6:
		_parts.box(x * Vector3(-1.4 + k * 0.56, 2.1, 0), Vector3(0.53, 1.8, 2.2), Surf.of(Color("f0b43a") if k % 2 else Color("e8a62c"), Surf.PAINTED), x.basis)
	for s: float in [-1.0, 1.0]:  # the gables under the roof
		_tri(x * Vector3(s * 1.6, 2.95, -1.1), x * Vector3(s * 1.6, 2.95, 1.1), x * Vector3(s * 1.6, 3.95, 0), x.basis.x * s, Surf.of(Color("f0b43a"), Surf.PAINTED))
	_parts.box(x * Vector3(0, 2.0, 1.08), Vector3(0.9, 1.1, 0.1), DARK, x.basis)
	_parts.box(x * Vector3(0, 2.62, 1.12), Vector3(1.2, 0.16, 0.14), C_TRIM, x.basis)
	for s: float in [-1.0, 1.0]:
		_parts.box(x * Vector3(s * 0.52, 2.0, 1.12), Vector3(0.16, 1.2, 0.14), C_TRIM, x.basis)
		_parts.box(x * Vector3(0, 3.5, s * 0.78), Vector3(3.8, 0.2, 1.9), C_BARN, x.basis * Basis(Vector3.RIGHT, s * 0.62))
	_parts.box(x * Vector3(0, 0.75, 2.0), Vector3(0.7, 0.1, 2.3), C_FENCE, x.basis * Basis(Vector3.RIGHT, 0.66))
	for k in 5:
		_parts.box(x * Vector3(0, 0.3 + k * 0.28, 2.66 - k * 0.36), Vector3(0.7, 0.1, 0.1), C_TRIM, x.basis)

# --- Windmill, field, scarecrow, mud ----------------------------------------------------------

## The tower; FarmLife turns the sails on its front (local +z).
func _farm_mill(p: Vector2, yaw: float) -> void:
	_need_clear(p, 4.6, "The windmill")
	var x := Transform3D(Basis(Vector3.UP, yaw), _garden_v3(p))
	_parts.cylinder(x.origin + Vector3(0, 0.6, 0), 3.7, 3.9, 1.4, C_YARD, Basis.IDENTITY, 28)
	_parts.cylinder(x.origin + Vector3(0, 6.4, 0), 2.1, 3.5, 10.8, C_MILL, Basis.IDENTITY, 28)
	for ring: Array in [[5.4, 2.85], [11.6, 2.25]]:
		_parts.cylinder(x.origin + Vector3(0, ring[0], 0), ring[1] + 0.06, ring[1] + 0.12, 0.35, C_CAP, Basis.IDENTITY, 28)
	_parts.ball(x.origin + Vector3(0, 11.9, 0), Vector3(2.4, 2.3, 2.5), C_CAP)
	_parts.ball(x.origin + Vector3(0, 14.2, 0), Vector3.ONE * 0.35, C_GOLD_FARM)
	_parts.box(x * Vector3(0, 2.3, 3.2), Vector3(1.9, 3.2, 0.5), C_TRIM, x.basis)
	_parts.box(x * Vector3(0, 2.2, 3.4), Vector3(1.4, 2.8, 0.4), C_CAP, x.basis)
	_parts.ball(x * Vector3(0.45, 2.2, 3.64), Vector3.ONE * 0.12, C_GOLD_FARM)
	for w: Array in [[0.0, 7.6, 0.0], [1.7, 6.6, 0.0], [-1.7, 6.6, 0.0], [PI, 7.0, 0.0]]:
		var turn := x.basis * Basis(Vector3.UP, w[0])
		var out := lerpf(3.5, 2.1, (float(w[1]) - 1.0) / 10.8) + 0.02
		var at := x.origin + Vector3(0, w[1], 0) + turn.z * out
		_parts.box(at, Vector3(1.4, 1.7, 0.3), C_TRIM, turn)
		_parts.box(at + turn.z * 0.1, Vector3(1.0, 1.3, 0.3), Color("ffe08a"), turn)
		_parts.box(at + turn.z * 0.2, Vector3(0.12, 1.3, 0.2), C_TRIM, turn)
		_parts.box(at + turn.z * 0.2, Vector3(1.0, 0.12, 0.2), C_TRIM, turn)
	_farm.mill = Transform3D(x.basis, x * Vector3(0, 11.7, 3.3))
	_pole(x * Vector3(0, 11.7, 1.8), x * Vector3(0, 11.7, 3.3), 0.4, C_FENCE)

static var C_GOLD_FARM := Surf.of(Color("ffbf1f"), Surf.PAINTED)

## Furrows along x. The tractor goes round on the north part; lettuces grow in the south rows.
func _farm_field(c: Vector2, half: Vector2) -> void:
	_need_clear_box(c, half, "field")
	_parts.box(_garden_v3(c, 0.02), Vector3(half.x * 2, 0.12, half.y * 2), C_DIRT)
	var rows := int(half.y * 2 / 1.5)
	for k in rows:
		var z := c.y - half.y + (k + 0.5) * half.y * 2 / rows
		_parts.add(BevelBox.cylinder_arrays(1.0, 1.0, half.x * 2 - 0.8, 8), Transform3D(Basis(Vector3(0, 0.3, 0), Vector3(1, 0, 0), Vector3(0, 0, -0.55)), _garden_v3(Vector2(c.x, z), 0.05)), C_RIDGE)
		if z > c.y + half.y - 6.2:
			for q in int(half.x / 0.85):
				var p := Vector2(c.x - half.x + 1.2 + q * 1.7, z)
				_parts.ball(_garden_v3(p, 0.5), Vector3(0.5, 0.36, 0.5) * _garden_rng.randf_range(0.85, 1.15), C_SPROUT if (k + q) % 5 else Surf.of(Color("b04de0"), Surf.LEAVES))
	_farm.field = Vector4(c.x, c.y - 3.0, half.x - 2.5, 4.2)

func _farm_scarecrow(p: Vector2) -> void:
	_need_clear(p, 2.4, "The scarecrow")
	var to_road := _farm_to_road(p)
	var x := Transform3D(Basis(Vector3.UP, atan2(to_road.x, to_road.y)), _garden_v3(p))
	var shirt := Surf.of(Color("3b7dd8"), Surf.LINEN)
	_pole(x * Vector3.ZERO, x * Vector3(0, 6.6, 0), 0.2, C_FENCE)
	_pole(x * Vector3(-2.4, 4.9, 0), x * Vector3(2.4, 4.9, 0), 0.16, C_FENCE)
	_parts.ball(x * Vector3(0, 4.1, 0), Vector3(0.95, 1.3, 0.75), shirt, x.basis)
	for q: Array in [[-0.3, 4.4, "ffc81e"], [0.35, 3.7, "e8282a"]]:
		_parts.box(x * Vector3(q[0], q[1], 0.72), Vector3(0.5, 0.5, 0.1), Surf.of(Color(q[2]), Surf.LINEN), x.basis)
	for s: float in [-1.0, 1.0]:
		_parts.cylinder(x * Vector3(s * 1.2, 4.85, 0), 0.34, 0.5, 1.7, shirt, x.basis * Basis(Vector3.BACK, PI * 0.5 * s), 12)
		_parts.cylinder(x * Vector3(s * 0.4, 2.4, 0), 0.3, 0.4, 2.0, Surf.of(Color("7a5230"), Surf.LINEN), x.basis, 12)
		_parts.ball(x * Vector3(s * 0.33, 6.45, 0.78), Vector3.ONE * 0.13, Color("20242e"))
		for q in 5:  # straw at the cuffs
			_pole(x * Vector3(s * 2.0, 4.85, 0), x * Vector3(s * 2.75, 4.5 + q * 0.17, -0.2 + 0.1 * q), 0.05, C_HAY)
	_parts.ball(x * Vector3(0, 6.3, 0), Vector3(0.88, 0.92, 0.88), Surf.of(Color("f3d9a4"), Surf.LINEN))
	_parts.cylinder(x * Vector3(0, 6.95, 0), 1.6, 1.6, 0.14, C_HAY, x.basis, 24)
	_parts.cylinder(x * Vector3(0, 7.5, 0), 0.45, 0.88, 1.2, C_HAY, x.basis, 20)
	_parts.cylinder(x * Vector3(0, 7.12, 0), 0.9, 0.92, 0.26, C_BARN, x.basis, 20)
	_parts.cylinder(x * Vector3(0, 6.25, 1.15), 0.02, 0.14, 0.7, Color("ff8a1f"), x.basis * Basis(Vector3.RIGHT, PI * 0.5), 10)
	for q in 7:
		_parts.ball(x * Vector3(-0.36 + q * 0.12, 5.93 + 0.012 * (q - 3) * (q - 3), 0.83), Vector3.ONE * 0.05, Color("8a3a18"))
	_farm.crow = Transform3D(x.basis * Basis(Vector3.UP, 0.5), x * Vector3(2.1, 5.06, 0))

func _farm_mud(p: Vector2, r: float) -> void:
	_need_clear(p, r, "The mud")
	_parts.cylinder(_garden_v3(p, 0.03), r, r + 0.4, 0.14, C_DIRT, Basis.IDENTITY, 40)
	for k in 22:
		var a := TAU * k / 22.0
		_parts.ball(_garden_v3(p + Vector2.from_angle(a) * (r - 0.1 + 0.3 * sin(k * 2.7)), 0.02), Vector3(0.95, 0.24 + 0.1 * (k % 3), 0.7), C_RIDGE, Basis(Vector3.UP, -a))
	_farm.mud = Vector4(p.x, _ground + 0.13, p.y, r - 0.7)

# --- Fences, hay ------------------------------------------------------------------------------

func _farm_fence(size: Variant, c: Vector2, white: bool) -> void:
	var way: Array[Vector2] = []
	if size is Vector2:
		var h: Vector2 = size
		for side: Array in [[Vector2(-1, -1), Vector2(1, -1)], [Vector2(1, -1), Vector2(1, 1)], [Vector2(1, 1), Vector2(-1, 1)], [Vector2(-1, 1), Vector2(-1, -1)]]:
			var a: Vector2 = c + h * (side[0] as Vector2)
			var b: Vector2 = c + h * (side[1] as Vector2)
			var n := int(round(a.distance_to(b) / 3.0))
			for k in n:
				way.append(a.lerp(b, float(k) / n))
	else:
		var n := int(round(TAU * float(size) / 2.8))
		for k in n:
			way.append(c + Vector2.from_angle(TAU * k / n) * float(size))
	var color := C_TRIM if white else C_FENCE
	for k in way.size():
		var a := way[k]
		var b := way[(k + 1) % way.size()]
		_need_clear(a, 0.3, "A fence")
		var yaw := atan2(-(b - a).y, (b - a).x)
		_parts.box(_garden_v3(a, 0.95), Vector3(0.34, 1.95, 0.34), color, Basis(Vector3.UP, yaw))
		_parts.ball(_garden_v3(a, 1.98), Vector3(0.24, 0.16, 0.24), C_BARN if white else color)
		for h: float in [0.72, 1.45]:
			_parts.box(_garden_v3((a + b) * 0.5, h), Vector3(a.distance_to(b) + 0.1, 0.26, 0.13), color, Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.02 * sin(k * 2.1)))

## 0: a roll lying down, 1: a roll on its end, 2: a stack of square bales.
func _farm_hay(at: Vector3, yaw: float, kind: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	match kind:
		0:
			_farm_roll(at + Vector3(0, 1.35, 0), turn * Basis(Vector3.RIGHT, PI * 0.5), 1.4, 2.2)
		1:
			_farm_roll(at + Vector3(0, 1.1, 0), turn, 1.4, 2.2)
		_:
			for k in 3:
				_farm_bale(at + turn * Vector3((k - 1) * 0.02, 0.6, (k - 1) * 1.4), yaw + 0.05 * (k - 1), 1.0)
			for k in 2:
				_farm_bale(at + turn * Vector3(0, 1.75, (k - 0.5) * 1.45), yaw - 0.06, 1.0)
			_farm_bale(at + Vector3(0, 2.9, 0), yaw + 0.25, 1.0)

func _farm_roll(at: Vector3, turn: Basis, r: float, long: float) -> void:
	_parts.cylinder(at, r, r, long, C_HAY, turn, 28)
	for s: float in [-1.0, 1.0]:
		for k in 4:  # the rolled-up rings on both ends
			_parts.cylinder(at + turn.y * s * (long * 0.5 - 0.03 + 0.02 * k), r * (0.86 - k * 0.2), r * (0.86 - k * 0.2), 0.08, C_HAY_DARK if k % 2 == 0 else C_HAY, turn, 24)
		_parts.cylinder(at + turn.y * s * long * 0.28, r + 0.02, r + 0.02, 0.09, C_TWINE, turn, 28)

func _farm_bale(at: Vector3, yaw: float, size: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_parts.box(at, Vector3(2.4, 1.15, 1.35) * size, C_HAY, turn)
	for s: float in [-0.6, 0.6]:
		_parts.box(at + turn * Vector3(s * size, 0, 0), Vector3(0.09, 1.2, 1.4) * size, C_TWINE, turn)

## Stacks of hay on the side lane's island, where the other tracks have brick towers.
func _farm_island() -> void:
	var on: Array[int] = []
	for i in _count:
		if _b.call("_has_island", i) and float(_b.call("_lane_c", i)) - float(_b.get("_lane_w")) - _half > 2.9:
			on.append(i)
	for t in 3 if on.size() else 0:
		var i := on[int(on.size() * (t + 0.5) / 3.0)]
		var mid: float = float(_b.get("_fork_side")) * (_half + float(_b.call("_lane_c", i)) - float(_b.get("_lane_w"))) * 0.5
		var along := (_pos[(i + 1) % _count] - _pos[posmod(i - 1, _count)]).normalized()
		var at := _pos[i] + _right[i] * mid
		at.y = _road_y + 0.27
		if t == 1:
			_farm_roll(at + along * 1.5 + Vector3(0, 1.2, 0), Basis(_right[i], along, _right[i].cross(along)) * Basis(Vector3.BACK, PI * 0.5), 1.2, 1.6)
			_farm_roll(at - along * 1.5 + Vector3(0, 1.2, 0), Basis(_right[i], along, _right[i].cross(along)) * Basis(Vector3.BACK, PI * 0.5), 1.2, 1.6)
			_farm_roll(at + Vector3(0, 3.1, 0), Basis(_right[i], along, _right[i].cross(along)) * Basis(Vector3.BACK, PI * 0.5), 1.2, 1.6)
			_farm.names.append("hen")
			_farm.places.append(Transform3D(Basis(Vector3.UP, atan2(-along.x, -along.z)).scaled(Vector3.ONE * 1.1), at + Vector3(0, 4.28, 0)))
		else:
			_farm_hay(at, atan2(-along.z, along.x) + PI * 0.5, 2)

## A wooden wagon full of hay.
func _farm_wagon(p: Vector2, yaw: float) -> void:
	_need_clear(p, 3.6, "The wagon")
	var x := Transform3D(Basis(Vector3.UP, yaw), _garden_v3(p))
	_parts.box(x * Vector3(0, 1.5, 0), Vector3(6.0, 0.3, 3.0), C_FENCE, x.basis)
	for s: float in [-1.0, 1.0]:
		for h: float in [2.0, 2.6]:
			_parts.box(x * Vector3(0, h, s * 1.5), Vector3(6.0, 0.36, 0.14), C_CAP, x.basis)
			_parts.box(x * Vector3(s * 3.0, h, 0), Vector3(0.14, 0.36, 3.0), C_CAP, x.basis)
		for e: float in [-1.9, 1.9]:
			_parts.box(x * Vector3(e * 1.5, 2.2, s * 1.52), Vector3(0.24, 1.5, 0.24), C_FENCE, x.basis)
			var hub := x * Vector3(e, 0.95, s * 1.75)
			var turn := x.basis * Basis(Vector3.RIGHT, PI * 0.5)
			_parts.cylinder(hub, 0.95, 0.95, 0.3, C_BARN, turn, 24)
			_parts.cylinder(hub, 0.74, 0.74, 0.34, C_FENCE, turn, 24)
			_parts.cylinder(hub, 0.24, 0.24, 0.5, C_GOLD_FARM, turn, 16)
	for k in 9:
		_parts.ball(x * Vector3(-2.2 + (k % 5) * 1.1, 2.6 + 0.5 * float(k > 4), -0.6 + 1.2 * float(k % 2)), Vector3(1.1, 0.95, 1.0), C_HAY)
	_pole(x * Vector3(3.0, 1.3, 0), x * Vector3(5.4, 0.3, 0), 0.13, C_FENCE)
