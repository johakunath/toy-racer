class_name OpenRoomDecor extends TrackRoom
## What makes the open living room (tools/open_room.gd) look lived in: the padded sofa, the toy
## kitchen, the workbench, dad's desk, the laid dining table, real shelves, lamps and fairy lights.
## All of it goes into one mesh (scenes/worlds/wohnzimmer_offen_things.res); a RoomLife node adds
## the cartoon on dad's screen, the glowing bulbs and the steam. Nothing here has collision: the
## solid boxes stay in OpenRoom, and everything built here stands inside or on top of them.
## One metre in the game is 5 cm in the room.

const OUT_MESH := "res://scenes/worlds/wohnzimmer_offen_things.res"
const KNOTS: Array[Color] = [Color("e8483f"), Color("3b8beb"), Color("f2b90f"), Color("3fbf5f")]

static var C_STEEL_SOFT := Surf.of(Color("c3ccd8"), Surf.METAL)
static var C_BLACK_SOFT := Color("26272e")
static var C_WHITE_PLASTIC := Color("f3f2ee")
static var C_PLATE := Surf.of(Color("fbf8f0"), Surf.CERAMIC)
static var C_VELVET_RED := Surf.of(Color("7d1a35"), Surf.LINEN)
static var C_VELVET_LIGHT := Surf.of(Color("8a2140"), Surf.LINEN)
static var C_OAK_ROOM := Surf.of(Color("cfa56e"), Surf.VENEER_X)
static var C_CARTON := Surf.of(Color("c99a5e"), Surf.PAPER)
static var C_CARTON_DARK := Surf.of(Color("a87c45"), Surf.PAPER)

## Toy parts that can be moved, turned and scaled as a group (a mug built big, set down small).
class MovedParts extends ToyParts:
	var pre := Transform3D.IDENTITY

	func add(arrays: Array, xform: Transform3D, color: Color) -> void:
		super.add(arrays, pre * xform, color)

static func dress(root: Node3D) -> void:
	OpenRoomDecor.new()._dress(root)

func _dress(root: Node3D) -> void:
	_root = root
	_rng.seed = 811
	_ground = OpenRoom.FLOOR_Y
	_parts = MovedParts.new(0.5, 0.35)
	_parts.thrifty = true
	_toys = Node3D.new()
	_toys.name = "RoomToys"
	root.add_child(_toys)
	_toys.owner = root
	_moving = RoomLife.new()
	_moving.name = "RoomLife"
	for part: Callable in [_big_sofa, _board, _low_table, _play_kitchen, _workbench, _toy_chest, _play_table, _tent_trim, _play_wall, _dads_desk, _dining_table, _shelves, _veranda_bench, _plant_corner, _rattan_lamp]:
		var before := _parts.triangles
		part.call()
		print("  %s: %d" % [part.get_method(), _parts.triangles - before])
	ResourceSaver.save(_parts.build().mesh, OUT_MESH, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "RoomThings"
	body.mesh = load(OUT_MESH)
	root.add_child(body)
	body.owner = root
	root.add_child(_moving)
	_moving.owner = root
	print("room things: %d triangles, %d bulbs" % [_parts.triangles, _moving.bulbs.size()])

# --- Helpers ----------------------------------------------------------------------------------

## What is built until _set_free() stands at `at`, `size` times as big.
func _set_down(at: Vector3, size := 1.0, yaw := 0.0) -> void:
	(_parts as MovedParts).pre = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)

func _set_free() -> void:
	(_parts as MovedParts).pre = Transform3D.IDENTITY

## A rounded block from corner `a` to corner `b` (heights over the floor). `soft` = edge radius.
func _span(a: Vector3, b: Vector3, color: Color, soft := -1.0) -> void:
	var size := (b - a).abs()
	var c := (a + b) * 0.5 + Vector3(0, _ground, 0)
	if soft > 0.0:
		_parts.add(BevelBox.arrays(size, soft, 3), Transform3D(Basis.IDENTITY, c), color)
	else:
		_parts.box(c, size, color)

## A ring with only as many corners as its size needs.
static func _hoop(inner: float, outer: float) -> Array:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 32 if outer > 1.5 else 20
	mesh.ring_segments = 10 if outer - inner > 0.5 else 6
	return mesh.get_mesh_arrays()

## Thin things here are seen from afar: fewer corners, no ball at every joint.
func _tube(parts: ToyParts, a: Vector3, b: Vector3, r: float, color: Color) -> void:
	if a.distance_to(b) > 0.01:
		parts.cylinder((a + b) * 0.5, r, r, a.distance_to(b) + r * 0.5, color, _along(b - a), 6 if r < 0.2 else 10)

func _brick(at: Vector3, yaw: float, color: Color, studs: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_parts.box(at + Vector3(0, 0.6, 0), Vector3(studs * 0.95, 1.2, 1.9), color, turn)
	for x in studs:
		for z: float in [-0.475, 0.475]:
			_parts.cylinder(at + turn * Vector3((x - (studs - 1) * 0.5) * 0.95, 1.32, z), 0.3, 0.3, 0.26, color, Basis.IDENTITY, 10)

func _small_mug(at: Vector3, color: Color, yaw := 0.0) -> void:
	var k := 0.38
	_set_down(at, k, yaw)
	_mug(Vector3.ZERO, color)
	_set_free()
	_moving.steam[-1] = at + Vector3(0, 5.8 * k, 0)

## Books from `x0` to `x1` along `way`, standing on `y`, their backs to the reader (`face`).
func _row_of_books(from: Vector3, way: Vector3, face: Vector3, long: float, high: float, deep: float) -> void:
	var u := 0.0
	var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP))
	while u < long - 0.7:
		var thick := minf(_rng.randf_range(0.55, 1.25), long - u)
		var tall := high * _rng.randf_range(0.68, 0.96)
		var c := TOYS[_rng.randi_range(0, 5)].lerp(Color("6a5446"), _rng.randf_range(0.0, 0.4))
		var lean := 0.0
		if _rng.randf() < 0.08 and u + thick + 1.2 < long:
			lean = -0.2
			thick = 0.8
		_parts.box(from + way * (u + thick * 0.5 + absf(lean) * tall * 0.5) + Vector3(0, tall * 0.5, 0) + face * _rng.randf_range(-0.25, 0.15), Vector3(thick - 0.06, tall, deep), Surf.of(c, Surf.BOOK), turn * Basis(Vector3.BACK, lean))
		u += thick + absf(lean) * tall

## A woven basket.
func _basket(at: Vector3, size: Vector3) -> void:
	var tone := Surf.of(Color("c98d52"), Surf.WOOL)
	_parts.box(at + Vector3(0, size.y * 0.5, 0), size, tone)
	_parts.box(at + Vector3(0, size.y - 0.15, 0), size + Vector3(0.24, -size.y + 0.4, 0.24), Surf.of(Color("a8703c"), Surf.WOOL))

func _handle(a: Vector3, b: Vector3, out: Vector3, color: Color) -> void:
	_pole(a + out, b + out, 0.13, color)
	_pole(a, a + out, 0.1, color)
	_pole(b, b + out, 0.1, color)

# --- Sofa corner ------------------------------------------------------------------------------

func _big_sofa() -> void:
	var east := OpenRoom.X1 - 0.4
	# Body, feet, seat cushions, back cushions, arm. It has our dark grey.
	_span(Vector3(27.2, 5.0, -25.0), Vector3(east, 10.0, 21.0), C_SOFA, 0.7)
	_span(Vector3(13.0, 5.0, 5.0), Vector3(28.4, 10.0, 21.0), C_SOFA, 0.7)
	_span(Vector3(26.9, 0.0, -25.5), Vector3(29.3, 5.0, -19.7), Surf.of(Color("3f8fe0"), Surf.FOAM), 0.5)
	for k in 3:
		var z := -14.0 + k * 13.9
		_parts.add(BevelBox.arrays(Vector3(11.4, 2.9, 13.7), 0.95, 4), Transform3D(Basis.IDENTITY, _spot(32.9, z, 11.2)), C_SOFA_LIGHT)
		_pole(_spot(27.35, z - 6.0, 11.4), _spot(27.35, z + 6.0, 11.4), 0.13, C_SOFA)
		_cushion(_spot(40.0, z, 17.2), Vector3(4.8, 11.0, 13.6), Color(C_SOFA_LIGHT.r, C_SOFA_LIGHT.g, C_SOFA_LIGHT.b), Basis(Vector3.BACK, -0.1), 0.42)
	_parts.add(BevelBox.arrays(Vector3(14.0, 2.9, 15.6), 0.95, 4), Transform3D(Basis.IDENTITY, _spot(20.1, 13.1, 11.2)), C_SOFA_LIGHT)
	_span(Vector3(27.0, 9.6, -25.2), Vector3(east, 16.4, -21.0), C_SOFA, 1.5)
	_span(Vector3(41.0, 9.6, -21.0), Vector3(east, 19.4, 21.0), C_SOFA, 0.8)
	# Cushions: our dark ones, a teal and a mustard one.
	for c: Array in [[36.8, -17.0, "3c3e42", 0.12, 7.0], [36.9, -9.6, "1f7f86", -0.1, 6.2], [36.8, 5.4, "3c3e42", 0.08, 6.4], [38.6, 14.6, "e0a021", -0.12, 6.4]]:
		_cushion(_spot(c[0], c[1], 12.9 + float(c[4]) * 0.44), Vector3(2.4, c[4], c[4]), Color(c[2]), Basis(Vector3.BACK, -0.32) * Basis(Vector3.RIGHT, c[3]), 0.47)
	# The blue knitted throw over the chaise, hanging down in front with its fringe.
	for k in 8:
		var x := 15.2 + k * 1.25
		var tone := Surf.of([Color("4f7fc8"), Color("dfe9f7"), Color("3a66b0"), Color("4f7fc8")][k % 4], Surf.WOOL)
		_span(Vector3(x, 12.6, 4.6), Vector3(x + 1.24, 12.86, 15.0), tone)
		_span(Vector3(x, 7.4, 4.4), Vector3(x + 1.24, 12.8, 4.7), tone)
		for t in 3:
			_rope(_spot(x + 0.2 + t * 0.42, 4.55, 7.5), _spot(x + 0.2 + t * 0.42, 4.55, 6.7), 0.06, tone)
	# Film night: popcorn, the picture book, his bricks.
	# Everything stands along the back, so the seat is free to drive on.
	_set_down(_spot(37.4, 18.6, 12.65), 0.62)
	_popcorn(Vector3.ZERO)
	_set_free()
	_book(_spot(37.6, 0.6, 12.65), Vector3(3.4, 0.6, 4.6), 0.1, Color("1f8a92"))
	_book(_spot(37.5, 0.8, 13.25), Vector3(3.0, 0.5, 4.0), -0.15, Color("e8476a"))
	for k in 4:
		_brick(_spot(36.4 + (k % 2) * 1.9, -3.4 + int(k / 2.0) * 2.0 - 1.4, 12.65), k * 0.7, KNOTS[k % 4], 2)
	_toy("robbe", _spot(37.4, 10.2, 12.6), 5.2, -PI * 0.5 - 0.1, ToyMotion.Kind.ROCK, 0.05, 0.3)

## The climbing board from his gym set: beech with a rainbow of felt strips, and hooks on the sofa.
func _board() -> void:
	var from := Vector3(0, 0, OpenRoom.BOARD_Z.x)
	var rise := OpenRoom.SEAT_Y / (OpenRoom.BOARD_Z.y - OpenRoom.BOARD_Z.x)
	var tilt := Basis(Vector3.RIGHT, -atan(rise))
	var long := (OpenRoom.BOARD_Z.y - OpenRoom.BOARD_Z.x) / cos(atan(rise))
	var x := OpenRoom.BOARD_X
	var mid := (x.x + x.y) * 0.5
	var on := func(side: float, up: float, along: float) -> Vector3:
		return Vector3(side, OpenRoom.FLOOR_Y, 0) + from + tilt * Vector3(0, up, along)
	_parts.add(BevelBox.arrays(Vector3(x.y - x.x - 0.3, OpenRoom.BOARD_THICK, long), 0.16, 2), Transform3D(tilt, on.call(mid, -OpenRoom.BOARD_THICK * 0.5, long * 0.5)), C_BEECH)
	var rainbow: Array[Color] = [Color("e8483f"), Color("ff9a2a"), Color("ffd23a"), Color("58b85a"), Color("3f8fe0"), Color("8a5cd0")]
	var count := 18
	for k in count:
		var along := 1.2 + (long - 2.4) * (k + 0.5) / count
		_parts.add(BevelBox.arrays(Vector3(x.y - x.x - 1.5, 0.1, (long - 2.4) / count - 0.55), 0.045, 1), Transform3D(tilt, on.call(mid + 0.15, 0.03, along)), Surf.of(rainbow[k % 6], Surf.WOOL))
	# The round rail on the open side, on turned posts.
	var side := x.x + 0.2
	for k in 9:
		var along := 0.8 + (long - 1.6) * k / 8.0
		var foot: Vector3 = on.call(side, 0.0, along)
		_parts.cylinder(foot + Vector3(0, 0.55, 0), 0.15, 0.2, 1.1, C_BEECH, Basis.IDENTITY, 10)
		_parts.ball(foot + Vector3(0, 1.3, 0), Vector3.ONE * 0.32, rainbow[k % 6])
	_parts.cylinder(on.call(side, 1.1, long * 0.5), 0.17, 0.17, long - 1.4, Surf.of(Color("e8483f"), Surf.PAINTED), tilt * Basis(Vector3.RIGHT, PI * 0.5), 12)
	# Two trestles carry it, open to drive through.
	for along: float in [long * 0.52, long * 0.8]:
		var under: Vector3 = on.call(mid, -OpenRoom.BOARD_THICK, along)
		for q: float in [x.x + 0.5, x.y - 0.5]:
			_parts.cylinder(Vector3(q, (under.y + OpenRoom.FLOOR_Y) * 0.5, under.z), 0.26, 0.32, under.y - OpenRoom.FLOOR_Y, C_BEECH, Basis.IDENTITY, 12)
		_parts.box(under + Vector3(0, -0.35, 0), Vector3(x.y - x.x - 0.6, 0.6, 0.6), C_BEECH)

func _low_table() -> void:
	# On the coffee table: cocoa, cookies, the newspaper, crayons.
	var y := 9.4
	_small_mug(_spot(14.4, -2.2, y), Color("e8476a"), 0.6)
	_set_down(_spot(16.4, -5.4, y), 0.42)
	_cookies(Vector3.ZERO)
	_set_free()
	for k in 3:
		_span(Vector3(13.2 + 0.1 * k, y + 0.16 * k, -11.2 + 0.1 * k), Vector3(17.0 - 0.1 * k, y + 0.14 + 0.16 * k, -8.0), Surf.of(Color("f3f0e6"), Surf.PAPER))
	for k in 6:
		_span(Vector3(13.6, y + 0.48, -10.8 + k * 0.45), Vector3(16.4 - 0.9 * (k % 3), y + 0.5, -10.65 + k * 0.45), Surf.of(Color("6a6f7c"), Surf.PAPER))

# --- Play corner ------------------------------------------------------------------------------

## The red play kitchen: oven, cupboard, sink, hob, a shelf with cups, a clock.
func _play_kitchen() -> void:
	var red := Surf.of(Color("d1302e"), Surf.PAINTED)
	var dark_red := Surf.of(Color("a92421"), Surf.PAINTED)
	var white := Surf.of(Color("f6f4ee"), Surf.PAINTED)
	var x0 := OpenRoom.X0
	var z0 := OpenRoom.GLASS_Z + 1.6
	var z1 := z0 + 6.0
	_span(Vector3(x0, 0.0, z0), Vector3(-29.0, 10.0, z1 - 0.3), red)
	_span(Vector3(x0, 0.0, z0), Vector3(-29.0, 0.9, z1), dark_red)
	_span(Vector3(x0, 10.0, z0), Vector3(-28.8, 10.8, z1 + 0.3), white)
	_span(Vector3(x0, 10.8, z0), Vector3(-29.0, 21.0, z0 + 0.6), white)
	for k in 12:   # tiles
		for q in 5:
			if (k + q) % 2:
				_span(Vector3(x0 + 0.9 + k * 1.1, 11.0 + q * 1.15, z0 + 0.6), Vector3(x0 + 1.95 + k * 1.1, 12.05 + q * 1.15, z0 + 0.68), Surf.of(Color("9fd3dc"), Surf.CERAMIC))
	for x: float in [x0 + 0.4, -29.4]:
		_span(Vector3(x - 0.4, 10.8, z0), Vector3(x + 0.4, 21.0, z1 - 1.4), red)
	_span(Vector3(x0 + 0.1, 17.0, z0 + 0.1), Vector3(-29.1, 17.6, z1 - 1.0), white)
	_span(Vector3(x0, 20.6, z0 + 0.1), Vector3(-28.9, 21.2, z1 - 1.0), red)
	# Oven with a warm window, knobs and a handle.
	_span(Vector3(-41.9, 1.4, z1 - 0.3), Vector3(-37.3, 7.4, z1 + 0.1), white)
	_span(Vector3(-41.2, 2.3, z1 + 0.05), Vector3(-38.0, 5.6, z1 + 0.16), C_BLACK_SOFT)
	_span(Vector3(-40.9, 2.6, z1 + 0.1), Vector3(-38.3, 5.3, z1 + 0.2), Surf.of(Color("ff9a3c"), Surf.GLOW))
	for q in 3:
		_span(Vector3(-40.9, 3.2 + q * 0.7, z1 + 0.18), Vector3(-38.3, 3.28 + q * 0.7, z1 + 0.24), C_STEEL_SOFT)
	_handle(_spot(-41.2, z1 + 0.1, 6.5), _spot(-38.0, z1 + 0.1, 6.5), Vector3(0, 0, 0.55), C_STEEL_SOFT)
	for k in 4:
		_parts.cylinder(_spot(-41.4 + k * 1.2, z1 + 0.05, 8.7), 0.42, 0.46, 0.5, C_BLACK_SOFT, Basis(Vector3.RIGHT, PI * 0.5), 18)
		_parts.box(_spot(-41.4 + k * 1.2, z1 + 0.34, 8.9), Vector3(0.12, 0.42, 0.1), white)
	# Two cupboard doors with round knobs.
	for k in 2:
		var x := -36.6 + k * 3.8
		_span(Vector3(x, 1.4, z1 - 0.3), Vector3(x + 3.5, 9.2, z1 + 0.05), white)
		_span(Vector3(x + 0.5, 1.9, z1), Vector3(x + 3.0, 8.7, z1 + 0.12), red)
		_parts.ball(_spot(x + (2.6 if k == 0 else 0.9), z1 + 0.4, 5.6), Vector3.ONE * 0.36, C_GOLD)
	# Hob with a pot and a pan, sink with a tap.
	_span(Vector3(-42.4, 10.8, z0 + 1.0), Vector3(-37.2, 10.95, z1 - 0.4), C_BLACK_SOFT)
	for c: Vector2 in [Vector2(-41.1, z0 + 2.2), Vector2(-38.6, z0 + 4.2)]:
		_parts.add(_hoop(0.7, 0.95), Transform3D(Basis.from_scale(Vector3(1, 0.4, 1)), _spot(c.x, c.y, 10.98)), Surf.of(Color("ff5a2c"), Surf.GLOW))
	_parts.cylinder(_spot(-41.1, z0 + 2.2, 12.0), 1.25, 1.2, 2.0, Surf.of(Color("3b8beb"), Surf.CERAMIC), Basis.IDENTITY, 28)
	_parts.cylinder(_spot(-41.1, z0 + 2.2, 13.1), 1.1, 1.3, 0.3, Surf.of(Color("2a6ac0"), Surf.CERAMIC), Basis.IDENTITY, 28)
	_parts.ball(_spot(-41.1, z0 + 2.2, 13.5), Vector3.ONE * 0.28, C_BLACK_SOFT)
	_moving.steam.append(_spot(-41.1, z0 + 2.2, 13.8))
	_parts.cylinder(_spot(-38.6, z0 + 4.2, 11.3), 1.3, 1.1, 0.5, C_BLACK_SOFT, Basis.IDENTITY, 28)
	_pole(_spot(-37.4, z0 + 4.4, 11.4), _spot(-35.4, z0 + 5.0, 11.8), 0.16, C_BLACK_SOFT)
	_parts.ball(_spot(-38.6, z0 + 4.2, 11.6), Vector3(0.95, 0.14, 0.85), Color("fffdf2"))
	_parts.ball(_spot(-38.5, z0 + 4.2, 11.72), Vector3(0.36, 0.2, 0.36), Color("ffb400"))
	_span(Vector3(-35.6, 10.7, z0 + 1.8), Vector3(-31.6, 10.95, z1 - 0.6), C_STEEL_SOFT)
	_span(Vector3(-35.2, 10.75, z0 + 2.2), Vector3(-32.0, 11.0, z1 - 1.0), Surf.of(Color("8fc4e8"), Surf.METAL))
	_pole(_spot(-33.6, z0 + 1.5, 10.8), _spot(-33.6, z0 + 1.5, 13.4), 0.2, C_STEEL_SOFT)
	_pole(_spot(-33.6, z0 + 1.5, 13.4), _spot(-33.6, z0 + 3.2, 13.2), 0.18, C_STEEL_SOFT)
	# Ladles on a rail, cups on the shelf, a clock, vegetables.
	_pole(_spot(-37.0, z0 + 1.1, 16.4), _spot(-30.4, z0 + 1.1, 16.4), 0.1, C_STEEL_SOFT)
	for k in 4:
		var x := -36.4 + k * 1.7
		_pole(_spot(x, z0 + 1.2, 16.3), _spot(x, z0 + 1.2, 13.6), 0.1, C_BEECH)
		_parts.ball(_spot(x, z0 + 1.25, 13.3), Vector3(0.55, 0.65, 0.2) if k % 2 else Vector3(0.4, 0.8, 0.14), KNOTS[k])
	for k in 5:
		_parts.cylinder(_spot(-42.0 + k * 1.7, z0 + 2.6, 18.3), 0.62, 0.5, 1.3, Surf.of(TOYS[(k + 1) % 6], Surf.CERAMIC), Basis.IDENTITY, 20)
	_parts.cylinder(_spot(-31.6, z0 + 1.6, 19.2), 1.35, 1.35, 0.4, C_GOLD, Basis(Vector3.RIGHT, PI * 0.5), 32)
	_parts.cylinder(_spot(-31.6, z0 + 1.72, 19.2), 1.15, 1.15, 0.4, white, Basis(Vector3.RIGHT, PI * 0.5), 32)
	_pole(_spot(-31.6, z0 + 2.0, 19.2), _spot(-31.6, z0 + 2.0, 20.0), 0.06, C_BLACK_SOFT)
	_pole(_spot(-31.6, z0 + 2.0, 19.2), _spot(-31.0, z0 + 2.0, 19.4), 0.06, C_BLACK_SOFT)
	_basket(_spot(-30.6, z1 - 1.8, 10.8), Vector3(2.6, 1.1, 2.6))
	for k in 6:
		_parts.ball(_spot(-31.2 + (k % 3) * 0.7, z1 - 2.3 + int(k / 3.0) * 0.9, 12.1), Vector3.ONE * 0.48, [Color("e8282a"), Color("ff8a1e"), Color("5fae3a")][k % 3])
	_toy("dino", _spot(-36.4, z1 - 1.4, 10.9), 3.2, 0.5, ToyMotion.Kind.ROCK, 0.06, 0.35)

## The green workbench with its tool wall.
func _workbench() -> void:
	var green := Surf.of(Color("23683c"), Surf.PAINTED)
	var grey := Surf.of(Color("8f939c"), Surf.PAINTED)
	var z0 := OpenRoom.GLASS_Z + 1.6
	var z1 := z0 + 6.0
	_span(Vector3(-29.0, 0, z0), Vector3(-17.0, 9.0, z1 - 0.3), grey)
	_span(Vector3(-29.2, 9.0, z0), Vector3(-16.8, 10.0, z1 + 0.3), Surf.of(Color("d9a566"), Surf.VENEER_X))
	_span(Vector3(-29.0, 10.0, z0), Vector3(-17.0, 23.0, z0 + 0.8), green)
	for k in 3:
		_span(Vector3(-28.4 + k * 3.8, 5.6, z1 - 0.3), Vector3(-24.9 + k * 3.8, 8.4, z1 + 0.05), green)
		_handle(_spot(-27.6 + k * 3.8, z1, 7.2), _spot(-25.7 + k * 3.8, z1, 7.2), Vector3(0, 0, 0.4), C_STEEL_SOFT)
	_span(Vector3(-28.4, 0.8, z1 - 0.3), Vector3(-17.6, 5.0, z1 - 0.1), C_BLACK_SOFT)
	for k in 4:
		_basket(_spot(-26.9 + k * 2.6, z1 - 1.2, 0.9), Vector3(2.2, 2.6, 2.0))
	for a in 13:   # holes in the tool wall
		for b in 13:
			_parts.cylinder(_spot(-28.4 + a * 0.9, z0 + 0.82, 11.0 + b * 0.92), 0.11, 0.11, 0.06, Color("123c22"), Basis(Vector3.RIGHT, PI * 0.5), 8)
	var z := z0 + 1.15
	# Hammer, saw, screwdriver, spanner, tape.
	_pole(_spot(-27.4, z, 14.0), _spot(-27.4, z, 19.0), 0.24, Surf.of(Color("e6b878"), Surf.WOOD_Y))
	_parts.cylinder(_spot(-27.4, z, 19.3), 0.55, 0.55, 2.4, Color("e8483f"), Basis(Vector3.BACK, PI * 0.5), 18)
	_parts.box(_spot(-24.6, z, 16.0), Vector3(1.3, 4.4, 0.12), C_STEEL_SOFT, Basis(Vector3.BACK, 0.08))
	for k in 9:
		_parts.box(_spot(-25.3 + 0.04 * k, z, 14.0 + k * 0.48), Vector3(0.36, 0.3, 0.12), C_STEEL_SOFT, Basis(Vector3.BACK, 0.8))
	_parts.add(_hoop(0.42, 0.95), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), _spot(-24.8, z, 19.2)), Color("f2b90f"))
	_pole(_spot(-21.9, z, 14.0), _spot(-21.9, z, 16.8), 0.13, C_STEEL_SOFT)
	_parts.cylinder(_spot(-21.9, z, 18.0), 0.48, 0.4, 2.6, Color("3b8beb"), Basis.IDENTITY, 12)
	_pole(_spot(-19.6, z, 14.6), _spot(-19.6, z, 18.6), 0.3, Color("f08a24"))
	for y: float in [14.2, 19.2]:
		_parts.add(_hoop(0.4, 0.85), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), _spot(-19.6, z, y)), Color("f08a24"))
	# On top: a red toolbox, a drill, a vice, big plastic screws.
	_span(Vector3(-28.4, 10.0, z0 + 1.6), Vector3(-24.4, 12.2, z0 + 4.0), Color("d8261c"), 0.2)
	_handle(_spot(-27.6, z0 + 2.8, 12.2), _spot(-25.2, z0 + 2.8, 12.2), Vector3(0, 0.8, 0), C_BLACK_SOFT)
	_parts.box(_spot(-22.4, z0 + 3.0, 12.4), Vector3(2.8, 1.3, 1.1), Color("f2b90f"))
	_parts.box(_spot(-21.8, z0 + 3.0, 11.1), Vector3(0.9, 2.2, 0.9), C_BLACK_SOFT, Basis(Vector3.BACK, 0.16))
	_parts.cylinder(_spot(-24.2, z0 + 3.0, 12.4), 0.14, 0.4, 0.9, C_STEEL_SOFT, Basis(Vector3.BACK, PI * 0.5), 14)
	for k in 2:
		_span(Vector3(-20.0 + k * 1.2, 10.0, z1 - 1.8), Vector3(-19.3 + k * 1.2, 12.0, z1 - 0.2), Color("3b8beb"))
	_pole(_spot(-20.6, z1 - 1.0, 11.0), _spot(-17.0, z1 - 1.0, 11.0), 0.2, C_STEEL_SOFT)
	for k in 5:
		var at := _spot(-27.6 + k * 1.3, z1 - 1.1 + 0.3 * sin(k * 2.0), 10.0)
		_parts.cylinder(at + Vector3(0, 0.6, 0), 0.2, 0.24, 1.2, KNOTS[k % 4], Basis.IDENTITY, 12)
		_parts.cylinder(at + Vector3(0, 1.3, 0), 0.46, 0.46, 0.3, KNOTS[k % 4], Basis.IDENTITY, 6)

func _toy_chest() -> void:
	# The clear box is full to the brim: bricks, balls, blocks.
	for k in 34:
		var x := -35.2 + _rng.randf() * 8.4
		var z := 28.3 + _rng.randf() * 5.4
		var y := 0.2 + (k / 34.0) * 4.6
		if k % 4 == 3:
			_parts.ball(_spot(x, z, y + 0.9), Vector3.ONE * 0.9, TOYS[k % 6])
		else:
			_brick(_spot(clampf(x, -34.4, -27.6), z, y), k * 0.9, TOYS[(k * 5) % 6], 2 + k % 3)
	_letter_block(_spot(-33.6, 30.6, 5.0), 2.0, 0.5, 0)
	_toy("jumbo", _spot(-29.6, 31.4, 4.9), 3.4, 0.6, ToyMotion.Kind.ROCK, 0.05, 0.3)
	# The open cardboard box: tape, flaps, a passenger looking out.
	var c := Vector3(-19.0, 0, 29.0)
	for s: float in [-1.0, 1.0]:
		_span(Vector3(c.x + s * 3.5, 0, c.z - 3.5), Vector3(c.x + s * 3.2, 8.0, c.z + 3.5), C_CARTON)
		_span(Vector3(c.x - 3.5, 0, c.z + s * 3.5), Vector3(c.x + 3.5, 8.0, c.z + s * 3.2), C_CARTON)
		_parts.box(_spot(c.x + s * 4.6, c.z, 7.4), Vector3(2.8, 0.2, 6.8), C_CARTON, Basis(Vector3.BACK, -s * 0.65))
		_parts.box(_spot(c.x, c.z + s * 4.5, 7.2), Vector3(6.8, 0.2, 2.8), C_CARTON, Basis(Vector3.RIGHT, s * 0.75))
		_span(Vector3(c.x - 0.6, 0.1, c.z + s * 3.52), Vector3(c.x + 0.6, 7.9, c.z + s * 3.56), C_CARTON_DARK)
		for a: float in [-1.0, 1.0]:   # "this way up"
			_parts.box(_spot(c.x + 2.0 + a * 0.3, c.z + s * 3.55, 5.4), Vector3(0.9, 0.24, 0.06), Color("3a2a1c"), Basis(Vector3.BACK, -a * 0.8))
			_span(Vector3(c.x + 1.88, 3.2, c.z + s * 3.52), Vector3(c.x + 2.12, 5.4, c.z + s * 3.58), Color("3a2a1c"))
	_span(Vector3(c.x - 3.2, 4.4, c.z - 3.2), Vector3(c.x + 3.2, 4.8, c.z + 3.2), C_CARTON_DARK)
	_toy("schnecke", _spot(c.x, c.z, 4.8), 5.4, 0.7, ToyMotion.Kind.NOD, 0.08, 0.4)

## The round activity table: gears that fit together, beads on a wire, a wheel.
func _play_table() -> void:
	var c := Vector2(-15.0, 17.0)
	for k in 3:
		var a := TAU * k / 3.0
		var p := c + Vector2(cos(a), sin(a)) * 4.0
		_parts.cylinder(_spot(p.x, p.y, 4.0), 0.85, 0.7, 8.0, Color("2fa0e0"), Basis.IDENTITY, 20)
		_parts.cylinder(_spot(p.x, p.y, 0.4), 0.95, 1.05, 0.8, Color("ffc81e"), Basis.IDENTITY, 20)
	_parts.cylinder(_spot(c.x, c.y, 8.6), 5.7, 5.5, 1.3, Color("f08a24"), Basis.IDENTITY, 48)
	_parts.add(_hoop(5.2, 5.8), Transform3D(Basis.IDENTITY, _spot(c.x, c.y, 9.3)), Color("ffc81e"))
	_parts.cylinder(_spot(c.x, c.y, 9.3), 5.2, 5.2, 0.12, Color("fff3d6"), Basis.IDENTITY, 48)
	for g: Array in [[-2.2, 1.6, 1.5, 0, 10], [0.7, 2.4, 1.3, 1, 9], [2.7, 0.3, 1.4, 3, 9]]:
		var at := _spot(c.x + g[0], c.y + g[1], 9.75)
		_parts.cylinder(at, g[2], g[2], 0.6, KNOTS[g[3]], Basis.IDENTITY, 28)
		for q in int(g[4]):
			var a := TAU * q / int(g[4])
			_parts.box(at + Vector3(cos(a), 0, sin(a)) * (float(g[2]) + 0.12), Vector3(0.5, 0.6, 0.42), KNOTS[g[3]], Basis(Vector3.UP, -a))
		_parts.cylinder(at + Vector3(0, 0.5, 0), 0.34, 0.42, 0.7, C_TRIM, Basis.IDENTITY, 16)
	# Bead maze: two bent wires with wooden beads.
	for w in 2:
		var tone := KNOTS[w * 2]
		var before := Vector3.INF
		for k in 25:
			var u := k / 24.0
			var p := _spot(c.x - 3.2 + u * 5.6, c.y - 2.4 - w * 1.0 + 0.8 * sin(u * 9.0 + w), 9.4 + 3.4 * sin(u * PI) * (0.75 + 0.35 * sin(u * 12.0 + w * 2.0)))
			if before != Vector3.INF:
				_tube(_parts, before, p, 0.09, tone)
			if k in [5, 7, 9, 15, 17]:
				_parts.ball(p, Vector3.ONE * 0.42, Surf.of(TOYS[(k + w) % 6], Surf.PAINTED))
			before = p

## Fairy lights round the tent's roof inside, pennants over its door, stars on the cloth.
func _tent_trim() -> void:
	var c := Vector2(-2.0, -16.0)
	var y := 16.2
	var corners := [Vector2(-9.4, -8.4), Vector2(9.4, -8.4), Vector2(9.4, 8.4), Vector2(-9.4, 8.4)]
	for k in 4:
		var a: Vector2 = c + corners[k]
		var b: Vector2 = c + corners[(k + 1) % 4]
		_bulb_line(_spot(a.x, a.y, y), _spot(b.x, b.y, y), 1.3, 1.5)
	var front := c.y + 10.5
	_sag(_spot(c.x - 11.0, front, 17.2), _spot(c.x + 11.0, front, 17.2), 0.08, 1.6, C_ROPE_TAN, 10)
	for k in 10:
		var u := (k + 0.5) / 10.0
		var at := _spot(c.x - 11.0 + 22.0 * u, front + 0.04, 17.2 - 6.4 * u * (1.0 - u))
		for n: float in [-1.0, 1.0]:
			_tri(at + Vector3(-0.85, 0, 0), at + Vector3(0.85, 0, 0), at + Vector3(0, -2.0, 0), Vector3(0, 0, n), Surf.of(TOYS[k % 6], Surf.LINEN))
	for k in 12:
		var p := Vector2(_rng.randf_range(-9.0, 9.0), _rng.randf_range(-8.0, 8.0))
		_parts.cylinder(_spot(c.x + p.x, c.y + p.y, 17.52), 0.8, 0.8, 0.08, Surf.of([Color("ffe08a"), Color("fff6e0"), Color("e89ab4")][k % 3], Surf.LINEN), Basis.IDENTITY, 5)

## On the wall of the play corner: a giraffe to measure how tall he is, and a map of the world
## with animals.
func _play_wall() -> void:
	var x := OpenRoom.X0 + 0.12
	var turn := Basis(Vector3.UP, PI * 0.5)
	var at := func(z: float, y: float, out := 0.0) -> Vector3: return _spot(x + out, z, y)
	var yellow := Surf.of(Color("f7c531"), Surf.PAINTED)
	var brown := Surf.of(Color("a8652a"), Surf.PAINTED)
	# The giraffe, standing on the skirting board.
	var tall := func(z: float, y: float, out := 0.0) -> Vector3: return at.call(z, y + 2.5, out)
	_parts.box(tall.call(-6.0, 14.0), Vector3(2.4, 19.0, 0.3), yellow, turn)
	_parts.ball(tall.call(-3.0, 5.6), Vector3(4.6, 3.1, 0.3), yellow, turn)
	for z: float in [-6.4, -4.4, -1.4, 0.3]:
		_parts.box(tall.call(z, 1.8), Vector3(1.1, 3.4, 0.3), yellow, turn)
		_parts.box(tall.call(z, 0.4), Vector3(1.2, 0.8, 0.34), brown, turn)
	_parts.ball(tall.call(-6.7, 24.2), Vector3(2.4, 1.5, 0.3), yellow, turn * Basis(Vector3.BACK, 0.2))
	_parts.ball(tall.call(-8.4, 23.8, 0.06), Vector3(1.0, 0.8, 0.32), Surf.of(Color("ffe9b0"), Surf.PAINTED), turn)
	_parts.ball(tall.call(-6.9, 24.7, 0.2), Vector3(0.34, 0.4, 0.2), C_BLACK_SOFT, turn)
	_parts.ball(tall.call(-6.8, 24.85, 0.36), Vector3.ONE * 0.12, C_TRIM)
	for z: float in [-5.6, -4.9]:
		_parts.box(tall.call(z, 26.1), Vector3(0.22, 1.8, 0.24), brown, turn)
		_parts.ball(tall.call(z, 27.1), Vector3(0.36, 0.36, 0.24), brown, turn)
	for k in 9:
		_parts.ball(tall.call(-6.5 + 1.0 * (k % 2), 8.6 + k * 1.62, 0.1), Vector3(0.52, 0.62, 0.18), brown, turn)
	for c: Array in [[-3.4, 7.4], [-1.4, 6.6], [-2.2, 4.6], [0.0, 5.0], [-4.2, 5.2]]:
		_parts.ball(tall.call(c[0], c[1], 0.1), Vector3(0.7, 0.6, 0.18), brown, turn)
	# The ruler with his height at every birthday, one star each.
	_parts.box(tall.call(-8.9, 11.2, 0.04), Vector3(1.5, 22.0, 0.24), C_TRIM, turn)
	for k in 22:
		var long := 0.9 if k % 5 == 0 else 0.5
		_parts.box(tall.call(-8.25 - long * 0.5, 0.8 + k, 0.18), Vector3(long, 0.12, 0.06), C_BLACK_SOFT, turn)
	for k in 5:
		_star_on_wall(tall.call(-10.6, 8.6 + k * 2.4 - 0.12 * k * k, 0.0), 0.75, TOYS[k], turn)
	# The world map, in a beech frame.
	var mid := Vector2(16.0, 21.5)
	_parts.box(at.call(mid.x, mid.y), Vector3(23.0, 13.4, 0.3), Surf.of(Color("7cc8ee"), Surf.PAPER), turn)
	for s: float in [-1.0, 1.0]:
		_parts.box(at.call(mid.x, mid.y + s * 6.9, 0.1), Vector3(24.2, 0.8, 0.6), C_BEECH, turn)
		_parts.box(at.call(mid.x + s * 11.8, mid.y, 0.1), Vector3(0.8, 14.6, 0.6), C_BEECH, turn)
	# Lands as soft blobs: [right, up, wide, high, colour]. On this wall "right" is north.
	for c: Array in [[-7.6, 3.0, 3.0, 1.9, 3], [-6.2, 1.2, 1.7, 1.5, 3], [-4.9, -2.2, 1.6, 2.7, 5], [-5.3, -0.7, 1.4, 1.2, 5], [-3.0, 4.4, 1.3, 0.8, 4], [0.4, 2.7, 1.6, 1.2, 0], [0.9, -0.2, 2.1, 1.7, 2], [1.4, -2.1, 1.3, 2.0, 2], [4.8, 3.0, 4.4, 1.9, 1], [4.0, 1.2, 1.4, 1.2, 1], [6.3, 1.0, 1.5, 1.0, 1], [8.0, -2.7, 1.9, 1.2, 4], [0.0, -5.7, 9.0, 0.5, 0]]:
		var tint := C_TRIM if absf(float(c[1]) + 5.7) < 0.01 else Surf.of([Color("e88a7a"), Color("9ccf6a"), Color("f5c95a"), Color("7fbf6a"), Color("d9a0e0"), Color("f0a45a")][int(c[4])], Surf.PAPER)
		_parts.ball(at.call(mid.x - float(c[0]), mid.y + float(c[1]), 0.12), Vector3(c[2], c[3], 0.12), tint, turn)
	for c: Array in [[C_GOLD, -7.4, 2.6], [C_RED, 0.4, 2.4], [C_GOLD, 1.0, -0.6], [C_GOLD, 8.0, -3.0]]:
		_star_on_wall(at.call(mid.x - float(c[1]), mid.y + float(c[2]), 0.2), 0.5, c[0], turn)

func _star_on_wall(at: Vector3, r: float, color: Color, turn: Basis) -> void:
	for k in 5:
		var a := PI * 0.5 + TAU * k / 5.0
		var tip := at + turn * Vector3(cos(a) * r, sin(a) * r, 0.26)
		var left := at + turn * Vector3(cos(a + PI / 5.0) * r * 0.45, sin(a + PI / 5.0) * r * 0.45, 0.26)
		var right := at + turn * Vector3(cos(a - PI / 5.0) * r * 0.45, sin(a - PI / 5.0) * r * 0.45, 0.26)
		_tri(at + turn * Vector3(0, 0, 0.26), left, tip, turn.z, color)
		_tri(at + turn * Vector3(0, 0, 0.26), tip, right, turn.z, color)

# --- Desk, dining table -------------------------------------------------------------------------

func _dads_desk() -> void:
	var y := 15.0
	# Two screens on their feet; the left one runs a cartoon.
	for k in 2:
		var turn := Basis(Vector3.UP, PI * 0.5 + 0.15 - k * 0.3)
		var at := _spot(-41.0, 44.6 + k * 14.0, y)
		_parts.cylinder(at + Vector3(0.6, 0.15, 0), 1.9, 2.0, 0.3, C_BLACK_SOFT, Basis.IDENTITY, 28)
		_pole(at + Vector3(0, 0.2, 0), at + Vector3(0, 6.0, 0), 0.3, C_BLACK_SOFT)
		_parts.box(at + Vector3(0, 6.8, 0) + turn.z * 0.2, Vector3(12.4, 7.6, 0.6), C_BLACK_SOFT, turn)
		if k == 0:
			_moving.screen = Transform3D(turn.scaled(Vector3.ONE * 0.27), at + Vector3(0, 6.8, 0) + turn.z * 0.55)
		else:
			_parts.box(at + Vector3(0, 6.8, 0) + turn.z * 0.48, Vector3(11.8, 7.0, 0.08), Surf.of(Color("3a4fc0"), Surf.GLOW), turn)
			for q in 4:
				_parts.box(at + Vector3(0, 8.9 - q * 1.35, 0) + turn * Vector3(-1.6 + 0.8 * (q % 2), 0, 0.54), Vector3(7.0 - 1.6 * (q % 2), 0.5, 0.06), Surf.of([Color("9fd6ff"), Color("ffd23c"), Color("7dff8a"), Color("ff9fc0")][q], Surf.GLOW), turn)
	# Keyboard with coloured lights between the keys, mouse, mug, pencils, headphones, books.
	_span(Vector3(-35.4, y, 44.0), Vector3(-31.4, y + 0.3, 54.0), C_BLACK_SOFT)
	_span(Vector3(-35.2, y + 0.3, 44.2), Vector3(-31.6, y + 0.36, 53.8), Surf.of(Color("7a5cff"), Surf.GLOW))
	for a in 5:
		for b in 13:
			if a == 4 and b > 3 and b < 9:
				continue
			_parts.box(_spot(-34.9 + a * 0.72, 44.6 + b * 0.74, y + 0.52), Vector3(0.62, 0.34, 0.64), Color("33353f") if (a + b) % 7 else Color("e8483f"))
	_span(Vector3(-32.35, y + 0.36, 47.4), Vector3(-31.7, y + 0.68, 51.0), Color("33353f"))
	_span(Vector3(-36.0, y, 55.4), Vector3(-31.0, y + 0.08, 60.6), Surf.of(Color("2f4f8a"), Surf.LINEN))
	_parts.ball(_spot(-33.4, 57.6, y + 0.4), Vector3(1.15, 0.6, 0.75), C_WHITE_PLASTIC)
	_small_mug(_spot(-31.6, 62.4, y), Color("2f8a57"), 1.2)
	_set_down(_spot(-40.6, 63.4, y), 0.5)
	_pencils(Vector3.ZERO)
	_set_free()
	_book(_spot(-38.8, 40.0, y), Vector3(3.6, 0.7, 3.0), 0.2, Color("d9662b"))
	_book(_spot(-38.8, 40.0, y + 0.7), Vector3(3.3, 0.5, 2.7), -0.1, Color("1f5fa8"))
	_set_down(_spot(-38.8, 40.0, y + 1.2), 0.9)
	_parts.add(_hoop(1.1, 1.4), Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 1.0, 0)), C_BLACK_SOFT)
	for s: float in [-1.0, 1.0]:
		_parts.cylinder(Vector3(s * 1.2, 0.4, 0.4), 0.7, 0.7, 0.5, Surf.of(Color("33353f"), Surf.PLUSH), Basis(Vector3.BACK, PI * 0.5), 18)
	_set_free()
	# Desk lamp.
	var lamp := _spot(-41.4, 51.6, y)
	_parts.cylinder(lamp + Vector3(0, 0.2, 0), 1.2, 1.3, 0.4, C_GOLD, Basis.IDENTITY, 24)
	_pole(lamp, lamp + Vector3(-0.4, 5.0, 0), 0.14, C_GOLD)
	_pole(lamp + Vector3(-0.4, 5.0, 0), lamp + Vector3(2.4, 8.4, 0), 0.14, C_GOLD)
	_parts.cylinder(lamp + Vector3(3.0, 8.1, 0), 0.5, 1.4, 1.6, C_GOLD, Basis(Vector3.BACK, 0.5), 24)
	_parts.ball(lamp + Vector3(3.2, 7.4, 0), Vector3.ONE * 0.6, Surf.of(Color("ffe2a0"), Surf.GLOW))
	# The PC under the desk: a window with glowing fans, seen when driving past.
	var x := OpenRoom.X0
	_span(Vector3(x, 0, 43.0), Vector3(x + 4.5, 9.0, 51.0), C_BLACK_SOFT, 0.2)
	for k in 3:
		var at := _spot(x + 4.6, 44.8 + 2.35 * k, 6.4 - 2.0 * float(k == 1))
		_parts.add(_hoop(0.75, 1.0), Transform3D(Basis(Vector3.BACK, PI * 0.5), at), Surf.of([Color("3ee0ff"), Color("ff5c8a"), Color("7dff5a")][k], Surf.GLOW))
		for q in 5:
			_parts.box(at + Basis(Vector3.RIGHT, q * TAU / 5.0) * Vector3(0, 0.4, 0), Vector3(0.06, 0.7, 0.24), Color("4a4d5a"), Basis(Vector3.RIGHT, q * TAU / 5.0))
	# The white desk chair.
	var c := Vector2(-22.0, 46.0)
	var white := Color("e4e6ea")
	for k in 5:
		var a := TAU * k / 5.0
		var foot := _spot(c.x + sin(a) * 4.7, c.y + cos(a) * 4.7, 1.3)
		_tube(_parts, _spot(c.x, c.y, 1.8), foot, 0.42, white)
		_parts.cylinder(foot + Vector3(0, -0.75, 0), 0.55, 0.55, 0.5, C_BLACK_SOFT, Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.5), 16)
	_parts.cylinder(_spot(c.x, c.y, 5.4), 0.5, 0.75, 7.4, C_STEEL_SOFT, Basis.IDENTITY, 18)
	var cloth := Color("dfe1e6")
	_cushion(_spot(c.x, c.y, 10.0), Vector3(9.2, 2.2, 9.0), cloth)
	_cushion(_spot(c.x + 5.0, c.y, 17.6), Vector3(1.9, 11.6, 8.0), cloth, Basis(Vector3.BACK, -0.12))
	_cushion(_spot(c.x + 6.2, c.y, 25.6), Vector3(1.6, 2.8, 5.4), cloth, Basis(Vector3.BACK, -0.12))
	_pole(_spot(c.x + 4.4, c.y, 9.4), _spot(c.x + 6.6, c.y, 24.4), 0.35, white)
	for s: float in [-1.0, 1.0]:
		_pole(_spot(c.x + 1.0, c.y + s * 4.4, 9.6), _spot(c.x + 1.0, c.y + s * 5.2, 13.2), 0.24, white)
		_parts.box(_spot(c.x + 0.4, c.y + s * 5.2, 13.5), Vector3(5.0, 0.7, 1.1), C_BLACK_SOFT)

## The laid oak table and the four velvet tub chairs.
func _dining_table() -> void:
	var y := 15.4
	for spot: Array in [[16.0, 50.0, 0], [28.0, 50.0, 1], [16.0, 58.0, 2], [28.0, 58.0, 3]]:
		var p := Vector2(spot[0], spot[1])
		var side := signf(p.y - 54.0)
		_parts.cylinder(_spot(p.x, p.y, y + 0.05), 2.7, 2.7, 0.1, Surf.of([Color("e0a021"), Color("1f7f86")][int(spot[2]) % 2], Surf.WOOL), Basis.IDENTITY, 32)
		_parts.cylinder(_spot(p.x, p.y, y + 0.25), 2.0, 1.4, 0.3, C_PLATE, Basis.IDENTITY, 36)
		_parts.add(_hoop(1.85, 2.05), Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), _spot(p.x, p.y, y + 0.4)), Surf.of(Color("3b8beb"), Surf.CERAMIC))
		_span(Vector3(p.x + 2.9, y, p.y - 1.1), Vector3(p.x + 3.1, y + 0.12, p.y + 1.1), C_STEEL_SOFT)
		_span(Vector3(p.x - 3.1, y, p.y - 1.1), Vector3(p.x - 2.9, y + 0.12, p.y + 1.1), C_STEEL_SOFT)
		_small_mug(_spot(p.x + 2.9, p.y - side * 2.4, y), TOYS[int(spot[2])], 0.4 + float(spot[2]))
	for k in 5:   # pancakes for the first guest
		_parts.cylinder(_spot(16.0, 50.0, y + 0.55 + k * 0.26), 1.25, 1.3, 0.24, Surf.of(Color("e0a050"), Surf.SAND), Basis.IDENTITY, 24)
	_parts.ball(_spot(16.0, 50.0, y + 1.9), Vector3(0.4, 0.16, 0.4), Color("fff0b0"))
	_parts.ball(_spot(16.5, 50.4, y + 1.85), Vector3.ONE * 0.3, Color("e8282a"))
	_set_down(_spot(22.0, 54.0, y), 0.62, 0.4)
	_fruit(Vector3.ZERO)
	_set_free()
	for spot: Array in [[Vector2(16.0, 42.0), 0.0], [Vector2(28.0, 42.0), 0.0], [Vector2(16.0, 63.0), PI], [Vector2(28.0, 63.0), PI]]:
		_velvet_chair(spot[0], spot[1])
	# The high chair: rounded, with a sage cushion, a bowl and a spoon on the tray.
	var c := Vector2(-6.0, 56.0)
	for lx: float in [-3.0, 3.0]:
		for lz: float in [-3.0, 3.0]:
			_pole(_spot(c.x + lx * 1.14, c.y + lz * 1.14, 0.3), _spot(c.x + lx * 0.86, c.y + lz * 0.86, 13.4), 0.26, C_BEECH)
			_parts.ball(_spot(c.x + lx * 1.14, c.y + lz * 1.14, 0.3), Vector3.ONE * 0.36, C_WHITE_PLASTIC)
	_pole(_spot(c.x - 3.0, c.y - 3.0, 5.0), _spot(c.x + 3.0, c.y - 3.0, 5.0), 0.2, C_BEECH)
	_span(Vector3(c.x - 3.5, 13.0, c.y - 3.0), Vector3(c.x + 3.5, 14.4, c.y + 3.2), C_WHITE_PLASTIC, 0.6)
	_parts.add(BevelBox.arrays(Vector3(7.0, 7.4, 1.3), 0.6, 3), Transform3D(Basis(Vector3.RIGHT, 0.1), _spot(c.x, c.y + 3.2, 17.0)), C_WHITE_PLASTIC)
	_cushion(_spot(c.x, c.y + 2.4, 17.2), Vector3(5.4, 5.6, 1.2), Color("a8c2a8"), Basis(Vector3.RIGHT, 0.1))
	_cushion(_spot(c.x, c.y, 14.8), Vector3(5.8, 1.1, 5.0), Color("a8c2a8"))
	for s: float in [-1.0, 1.0]:
		_span(Vector3(c.x + s * 3.5, 13.6, c.y - 3.6), Vector3(c.x + s * 2.9, 16.6, c.y + 3.0), C_WHITE_PLASTIC, 0.28)
	_span(Vector3(c.x - 4.2, 16.0, c.y - 6.0), Vector3(c.x + 4.2, 16.6, c.y - 2.0), C_WHITE_PLASTIC, 0.28)
	_parts.cylinder(_spot(c.x - 0.8, c.y - 4.2, 17.0), 1.2, 0.8, 0.8, Color("ff8a1e"), Basis.IDENTITY, 24)
	_parts.ball(_spot(c.x - 0.8, c.y - 4.2, 17.3), Vector3(1.0, 0.3, 1.0), Color("ffd9a0"))
	_pole(_spot(c.x + 1.2, c.y - 4.8, 16.75), _spot(c.x + 2.9, c.y - 3.6, 16.75), 0.12, Color("3b8beb"))

func _velvet_chair(p: Vector2, yaw: float) -> void:
	_set_down(_spot(p.x, p.y), 1.0, yaw)
	for lx: float in [-1.0, 1.0]:
		for lz: float in [-1.0, 1.0]:
			_pole(Vector3(lx * 3.7, 0.0, lz * 3.7), Vector3(lx * 3.2, 8.6, lz * 3.2), 0.36, C_OAK_ROOM)
			_parts.cylinder(Vector3(lx * 3.69, 0.4, lz * 3.69), 0.42, 0.4, 0.8, C_GOLD, Basis.IDENTITY, 14)
	_parts.cylinder(Vector3(0, 9.3, 0), 5.0, 4.6, 1.8, C_VELVET_RED, Basis.IDENTITY, 40)
	_parts.add(BevelBox.cylinder_arrays(4.3, 4.5, 1.7, 40), Transform3D(Basis.IDENTITY, Vector3(0, 11.0, 0.3)), C_VELVET_LIGHT)
	_parts.ball(Vector3(0, 11.8, 0.3), Vector3(4.1, 0.55, 4.1), C_VELVET_LIGHT)
	# The back: upright velvet rolls round the seat, lower toward the front.
	for k in 15:
		var a := lerpf(-1.95, 1.95, k / 14.0)
		var top := 17.4 - 3.6 * smoothstep(0.9, 1.95, absf(a))
		var at := Vector3(sin(a) * 4.9, 0, -cos(a) * 4.9)
		_parts.cylinder(at + Vector3(0, (8.6 + top) * 0.5, 0), 0.78, 0.7, top - 8.6, C_VELVET_RED if k % 2 else C_VELVET_LIGHT, Basis.IDENTITY, 16)
		_parts.ball(at + Vector3(0, top, 0), Vector3.ONE * 0.78, C_VELVET_RED if k % 2 else C_VELVET_LIGHT)
	_set_free()

# --- Shelves on the south wall --------------------------------------------------------------------

func _shelves() -> void:
	var back := OpenRoom.Z1 - 0.2
	# The tall narrow one in the corner, open to the east: blue drawers, books above.
	var x0 := OpenRoom.X0 + 0.2
	var x1 := -35.0
	_span(Vector3(x0, 0, 66.0), Vector3(x0 + 0.5, 44.0, back), C_OAK_ROOM)
	for z: float in [66.0, back - 0.7]:
		_span(Vector3(x0, 0, z), Vector3(x1, 44.0, z + 0.7), C_OAK_ROOM)
	for y: float in [0.0, 20.4, 26.2, 32.0, 37.8, 43.3]:
		_span(Vector3(x0, y, 66.0), Vector3(x1, y + 0.7, back), C_OAK_ROOM)
	for k in 5:
		_span(Vector3(x0 + 1.0, 0.9 + k * 3.9, 66.9), Vector3(x1 + 0.1, 4.6 + k * 3.9, back - 0.9), Surf.of(Color("1f3f7a"), Surf.PAINTED), 0.16)
		_handle(_spot(x1 + 0.1, 69.6, 3.0 + k * 3.9), _spot(x1 + 0.1, 72.2, 3.0 + k * 3.9), Vector3(0.4, 0, 0), C_GOLD)
	for k in 4:
		var from := _spot(x1 - 2.6, 66.9, 21.1 + k * 5.8)
		if k == 1:
			_basket(_spot(x1 - 3.0, 68.8, 26.9), Vector3(4.6, 3.4, 3.4))
			_row_of_books(from + Vector3(0, 0, 4.2), Vector3(0, 0, 1), Vector3(1, 0, 0), 3.8, 4.8, 4.6)
		else:
			_row_of_books(from, Vector3(0, 0, 1), Vector3(1, 0, 0), 8.0, 4.9, 4.6)
	# Beside the door to the kitchen: the tall oak one with doors below, and the low one.
	var z0 := 70.5
	for case: Array in [[6.0, 21.0, 40.0], [21.2, 34.0, 21.0]]:
		_span(Vector3(case[0], 0, back - 0.4), Vector3(case[1], case[2], back), Surf.of(Color("b98f5a"), Surf.VENEER_X))
		for x: float in [case[0], float(case[1]) - 0.7]:
			_span(Vector3(x, 0, z0), Vector3(x + 0.7, case[2], back), C_OAK_ROOM)
		_span(Vector3(case[0], 0, z0), Vector3(case[1], 0.8, back), C_OAK_ROOM)
		_span(Vector3(float(case[0]) - 0.2, float(case[2]) - 0.8, z0 - 0.2), Vector3(float(case[1]) + 0.2, case[2], back), C_OAK_ROOM)
	for k in 2:
		_span(Vector3(6.8 + k * 6.8, 0.9, z0 - 0.1), Vector3(13.4 + k * 6.8, 15.8, z0 + 0.3), Surf.of(Color("dcb681"), Surf.VENEER_Y), 0.14)
		_parts.ball(_spot(12.6 + k * 1.8, z0 - 0.4, 8.6), Vector3.ONE * 0.4, C_GOLD)
	for y: float in [16.0, 24.0, 32.0]:
		_span(Vector3(6.0, y, z0), Vector3(21.0, y + 0.7, back), C_OAK_ROOM)
	_row_of_books(_spot(6.8, 73.0, 16.7), Vector3(1, 0, 0), Vector3(0, 0, -1), 13.4, 6.6, 4.0)
	_row_of_books(_spot(6.8, 73.0, 24.7), Vector3(1, 0, 0), Vector3(0, 0, -1), 6.6, 6.6, 4.0)
	_basket(_spot(17.2, 73.0, 24.7), Vector3(5.6, 4.2, 4.2))
	_row_of_books(_spot(13.2, 73.0, 32.7), Vector3(1, 0, 0), Vector3(0, 0, -1), 7.0, 6.0, 4.0)
	_set_down(_spot(9.8, 73.0, 32.7), 0.5)
	_ring_tower(Vector3.ZERO, 0.95)
	_set_free()
	_span(Vector3(21.2, 10.2, z0), Vector3(34.0, 10.9, back), C_OAK_ROOM)
	_row_of_books(_spot(22.0, 73.0, 0.8), Vector3(1, 0, 0), Vector3(0, 0, -1), 6.4, 8.4, 4.0)
	_basket(_spot(31.0, 73.0, 0.8), Vector3(4.6, 5.0, 4.4))
	_row_of_books(_spot(25.8, 73.0, 10.9), Vector3(1, 0, 0), Vector3(0, 0, -1), 7.4, 8.0, 4.0)
	_letter_block(_spot(23.8, 72.4, 10.9), 2.6, 0.3, 2)
	_letter_block(_spot(23.7, 72.5, 13.5), 2.2, -0.2, 3)
	# Board games on top of the tall one; a globe, a plant and a wooden train engine on the low one.
	var gy := 40.0
	for k in 5:
		var w := _rng.randf_range(8.5, 12.0)
		var turn := Basis(Vector3.UP, _rng.randf_range(-0.1, 0.1))
		var at := _spot(13.5 + _rng.randf_range(-0.8, 0.8), 73.2, gy + 0.8)
		_parts.box(at, Vector3(w, 1.5, 4.8), Surf.of(TOYS[(k + 2) % 6], Surf.PAPER), turn)
		_parts.box(at + turn * Vector3(0, 0, -2.42), Vector3(w * 0.55, 0.8, 0.06), Surf.of(Color("fff6dc"), Surf.PAPER), turn)
		for q in 3:
			_parts.ball(at + turn * Vector3(w * (0.34 + 0.055 * q), 0, -2.42), Vector3(0.24, 0.24, 0.08), TOYS[(k + q) % 6])
		gy += 1.55
	var globe := _spot(24.4, 73.0, 21.0)
	_parts.cylinder(globe + Vector3(0, 0.25, 0), 1.3, 1.5, 0.5, C_TABLE, Basis.IDENTITY, 24)
	_pole(globe, globe + Vector3(0, 1.4, 0), 0.2, C_GOLD)
	_parts.add(_hoop(2.45, 2.65), Transform3D(Basis(Vector3.BACK, 0.4) * Basis(Vector3.RIGHT, PI * 0.5), globe + Vector3(0, 3.8, 0)), C_GOLD)
	_parts.ball(globe + Vector3(0, 3.8, 0), Vector3.ONE * 2.3, Color("3b9be8"))
	for k in 9:
		var d := Vector3.FORWARD.rotated(Vector3.UP, k * 0.8 - 1.6).rotated(Vector3.RIGHT, 0.7 * sin(k * 2.3))
		_parts.ball(globe + Vector3(0, 3.8, 0) + d * 1.72, Vector3(0.95, 0.7, 0.95), Color("5fae3a"))
	_toy("traktor", _spot(29.4, 72.8, 21.0), 4.6, PI + 0.6, ToyMotion.Kind.ROCK, 0.03, 0.3)
	# Coloured tape on the corners of his drawings.
	for k in 4:
		var sx := -1.0 if k % 2 else 1.0
		var sy := -1.0 if k < 2 else 1.0
		_parts.box(_spot(-3.0 + sx * 7.3, back + 0.0, 25.0 + sy * 5.9), Vector3(2.6, 0.7, 0.08), Surf.of(TOYS[k], Surf.PAPER), Basis(Vector3.BACK, sx * sy * 0.75))

# --- Veranda, lamp ---------------------------------------------------------------------------------

func _veranda_bench() -> void:
	# Striped seat pads and cushions on the garden bench, and the moving box on it.
	for k in 20:
		_parts.add(BevelBox.arrays(Vector3(1.72, 1.9, 10.0), 0.6, 2), Transform3D(Basis.IDENTITY, _spot(-13.46 + k * 1.68, -49.6, 9.3)), Surf.of(Color("f3efe4") if k % 2 else Color("4f8fc0"), Surf.LINEN))
	_cushion(_spot(-11.6, -53.4, 13.4), Vector3(6.0, 6.0, 2.0), Color("e0a021"), Basis(Vector3.RIGHT, -0.28) * Basis(Vector3.BACK, 0.1), 0.47)
	_cushion(_spot(16.4, -53.4, 13.4), Vector3(6.0, 6.0, 2.0), Color("1f7f86"), Basis(Vector3.RIGHT, -0.28) * Basis(Vector3.BACK, -0.1), 0.47)
	var c := Vector3(3.0, 10.3, -50.0)
	var turn := Basis(Vector3.UP, 0.06)
	_parts.box(_spot(c.x, c.z, c.y + 5.0), Vector3(13.0, 10.0, 8.8), C_CARTON, turn)
	_parts.box(_spot(c.x, c.z, c.y + 10.02), Vector3(13.1, 0.12, 1.6), C_CARTON_DARK, turn)
	_parts.box(_spot(c.x, c.z, c.y + 8.4) + turn.z * 4.42, Vector3(1.6, 3.2, 0.1), C_CARTON_DARK, turn)
	for s: float in [-1.0, 1.0]:
		_parts.box(_spot(c.x, c.z, c.y + 7.0) + turn.x * s * 6.52, Vector3(0.1, 1.0, 2.8), Color("4a3018"), turn)
	_letter("SPIELE", _spot(c.x, c.z, c.y + 4.0) + turn.z * 4.46, 2.4, Color("3a2a1c"), turn, 0.08)
	_toy("hase", _spot(-3.0, -47.4, 10.3), 5.4, 0.3, ToyMotion.Kind.ROCK, 0.05, 0.3)
	_toy("elch", _spot(8.0, -49.8, 20.4), 6.0, 0.1, ToyMotion.Kind.ROCK, 0.05, 0.28)
	# Fairy lights along the balcony railing.
	for k in 3:
		_bulb_line(_spot(-42.0 + k * 28.0, -75.4, 19.4), _spot(-14.0 + k * 28.0, -75.4, 19.4), 2.2, 1.8)

func _plant_corner() -> void:
	# Pots with saucers, a watering can, a gnome that keeps an eye on the plants.
	for k in 3:
		var y := 6.8 + k * 10.0
		for p: Array in [[-33.6, 1.5, (k + 1) % 6], [-28.2, 1.3, (k + 4) % 6]]:
			var at := _spot(p[0], -72.0, y)
			_parts.cylinder(at + Vector3(0, 0.15, 0), float(p[1]) * 1.15, float(p[1]), 0.3, Surf.of(TOYS[p[2]], Surf.CERAMIC), Basis.IDENTITY, 28)
			_parts.cylinder(at + Vector3(0, 1.5, 0), p[1], float(p[1]) * 0.72, 2.6, Surf.of(TOYS[p[2]], Surf.CERAMIC), Basis.IDENTITY, 28)
			_parts.cylinder(at + Vector3(0, 2.75, 0), float(p[1]) * 1.1, float(p[1]) * 1.1, 0.5, Surf.of(TOYS[p[2]].lightened(0.2), Surf.CERAMIC), Basis.IDENTITY, 28)
	var can := _spot(-40.4, -71.6, 5.0)
	var tin := Surf.of(Color("35a06a"), Surf.PAINTED)
	_parts.cylinder(can + Vector3(0, 1.5, 0), 1.5, 1.8, 3.0, tin, Basis.IDENTITY, 28)
	_pole(can + Vector3(0.9, 0.9, 1.2), can + Vector3(1.8, 3.4, 2.8), 0.28, tin)
	_parts.cylinder(can + Vector3(1.95, 3.7, 3.0), 0.85, 0.4, 0.7, C_GOLD, Basis(Vector3(-0.86, 0, 0.5).normalized(), -0.9), 20)
	_parts.add(_hoop(1.2, 1.5), Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI * 0.5), can + Vector3(-0.3, 3.0, -0.5)), tin)

## The rattan lamp over the sofa corner, woven from rings, with a warm bulb inside.
func _rattan_lamp() -> void:
	var c := _spot(17.0, -6.0, OpenRoom.HEIGHT - 7.4)
	var cane := Surf.of(Color("c8915a"), Surf.WOOL)
	for k in 15:
		var a := lerpf(-1.25, 1.3, k / 14.0)
		var r := cos(a) * 6.0
		_parts.add(_hoop(maxf(r - 0.2, 0.1), r + 0.1), Transform3D(Basis.IDENTITY, c + Vector3(0, sin(a) * 5.2, 0)), cane)
	for k in 14:
		var a := TAU * k / 14.0
		var before := Vector3.INF
		for q in 11:
			var b := lerpf(-1.25, 1.3, q / 10.0)
			var p := c + Vector3(cos(a) * cos(b) * 6.0, sin(b) * 5.2, sin(a) * cos(b) * 6.0)
			if before != Vector3.INF:
				_tube(_parts, before, p, 0.12, cane)
			before = p
	_parts.ball(c, Vector3.ONE * 1.5, Surf.of(Color("ffe2a0"), Surf.GLOW))
