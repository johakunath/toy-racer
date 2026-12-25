class_name TrackXmasRoom extends TrackPlay
## The Christmas room round the Weihnachtsrunde, called by tools/build_round_track.gd when a track's
## config has "xmas_room": a gingerbread village on cotton-wool snow, a gingerbread castle, the brick
## fireplace with stockings, a snow globe, the Advent wreath, candle arches and stars in the windows
## (<id>_room.res). What moves and burns is an XmasLife node. The tree, presents, train and looping
## belong to tools/track_xmas.gd. No collision anywhere: the karts stay between the track's walls.
##
## "xmas_room": {"village": middle, "castle": middle, "fire": z on the west wall, "globe": middle,
##   "wreath": middle, "snowmen": middle, "pyramid": middle, "machine": [middle, yaw], "guards": [[middle, yaw] ...], "stars": [Vector3 ...], "horse": middle}

static var C_COTTON := Surf.of(Color("f4f8ff"), Surf.PLUSH)
static var C_BISCUIT := Surf.of(Color("c07a3e"), Surf.SOIL)
static var C_BISCUIT_DARK := Surf.of(Color("8a4f28"), Surf.SOIL)
static var C_ICING := Surf.of(Color("fffaf2"), Surf.CERAMIC)
static var C_CANDY := Surf.of(Color("e3202c"), Surf.CERAMIC)
static var C_CHOC := Surf.of(Color("5a2f1a"), Surf.CERAMIC)
static var C_FIR := Surf.of(Color("1c7a3c"), Surf.NEEDLES)
static var C_FIR_LIGHT := Surf.of(Color("2f9a4c"), Surf.NEEDLES)
static var C_GLOWING := Surf.of(Color("ffc23a"), Surf.GLOW)
static var C_SHINE := Surf.of(Color("ffc81e"), Surf.BAUBLE)
static var C_WAX := Surf.of(Color("d8202a"), Surf.CERAMIC)
static var C_WHITE_WOOD := Surf.of(Color("fbf4e6"), Surf.PAINTED)
static var C_WOODY := Surf.of(Color("a8683a"), Surf.VENEER_X)
const GUMS: Array[Color] = [Color("ff4f6d"), Color("ffc62e"), Color("3fbf5f"), Color("3b8beb"), Color("b04de0"), Color("ff8a1e")]
const LIGHTS: Array[Color] = [Color("ffd23a"), Color("ff5c5c"), Color("5fe07a"), Color("5fc8ff")]

var _xmas: XmasLife
var _node: Node3D
var _roll := RandomNumberGenerator.new()

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	if not cfg.has("xmas_room"):
		return
	var room := TrackXmasRoom.new()
	room._setup(builder)
	room._build(root, cfg)

func _build(root: Node3D, cfg: Dictionary) -> void:
	var x: Dictionary = cfg["xmas_room"]
	_roll.seed = 24
	_node = root
	_length = _count * _step
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_xmas = XmasLife.new()
	_xmas.name = "XmasLife"
	_village(x["village"])
	_castle(x["castle"])
	_fireplace(float(x["fire"]))
	_globe(x["globe"])
	_wreath(x["wreath"])
	_snowmen(x["snowmen"])
	_christmas_pyramid(x["pyramid"])
	_gift_machine(x["machine"][0], x["machine"][1])
	for g: Array in x["wall_gifts"]:      # [middle, size, height it stands at]
		_need_clear(g[0], float(g[1]) * 0.75, "A big present")
		XmasLife.gift(_parts, _spot(g[0], g[2]), Vector3(1.0, _roll.randf_range(0.8, 1.05), 0.95) * float(g[1]), Basis(Vector3.UP, _roll.randf_range(-0.5, 0.5)), _roll.randi() % 6)
	_windows()
	_wall_lights()
	for star: Vector3 in x["stars"]:
		_paper_star(star + Vector3(0, _ground, 0), 2.6)
		_rope(star + Vector3(0, _ground + 2.6, 0), Vector3(star.x, _ground + LivingRoom.WALL_HEIGHT, star.z), 0.05, C_ICING)
	for k in (x["guards"] as Array).size():
		var guard: Array = x["guards"][k]
		_need_clear(guard[0], 1.6, "A nutcracker")
		_figure("nutcracker", _spot(guard[0]), float(guard[1]), 1.0)
	var horse: Vector2 = x["horse"]
	_need_clear(horse, 5.0, "The rocking horse")
	_xmas.horse = _spot(horse)
	root.add_child(_xmas)
	_xmas.owner = root
	var path := "res://scenes/tracks/%s_room.res" % cfg["id"]
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "ChristmasRoom"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	print("christmas room: %d figures, %d flames, %d bulbs" % [_xmas.figures, _xmas.flames.size(), _bulbs])

var _bulbs := 0

func _spot(p: Vector2, h := 0.0) -> Vector3:
	return Vector3(p.x, _ground + h, p.y)

func _figure(id: String, at: Vector3, yaw: float, size: float) -> void:
	var node := (load("res://assets/models/xmas/%s.glb" % id) as PackedScene).instantiate() as Node3D
	node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	_node.add_child(node)
	node.name = "Figure%d" % _xmas.figures
	node.owner = _node
	_xmas.figures += 1

func _glowing(at: Vector3, r: float, k: int) -> void:
	_parts.ball(at, Vector3.ONE * r, Surf.of(LIGHTS[k % LIGHTS.size()], Surf.GLOW))
	_bulbs += 1

func _cane(foot: Vector3, height: float, r: float, way := Vector3.ZERO) -> void:
	var n := maxi(3, roundi(height / (r * 3.2)))
	for k in n:
		_parts.cylinder(foot + Vector3(0, height * (k + 0.5) / n, 0), r, r, height / n + 0.01, C_CANDY if k % 2 == 0 else C_ICING, Basis.IDENTITY, 14)
	if way == Vector3.ZERO:
		return
	var top := foot + Vector3(0, height, 0)
	var last := top
	for k in range(1, 9):
		var a := PI * 1.1 * k / 8.0
		var p := top + way * r * 4.0 * (1.0 - cos(a)) + Vector3(0, sin(a) * r * 4.0, 0)
		_pole(last, p, r, C_CANDY if (n + k / 2) % 2 == 0 else C_ICING)
		_parts.ball(p, Vector3.ONE * r, C_CANDY if (n + k / 2) % 2 == 0 else C_ICING)
		last = p

## A ring of thick wool, fir or icing: `r` to the middle of the roll, `thick` its half width.
func _roll_ring(at: Vector3, frame: Basis, r: float, thick: float, color: Color) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = r - thick
	ring.outer_radius = r + thick
	ring.rings = 48
	ring.ring_segments = 14
	_parts.add(ring.get_mesh_arrays(), Transform3D(frame, at), color)

# --- Gingerbread -----------------------------------------------------------------------------

func _snow(p: Vector2, r: Vector2, high: float) -> void:
	_parts.ball(_spot(p, -high * 0.55), Vector3(r.x, high * 1.55, r.y), C_COTTON)
	for k in 26:   # a soft, uneven edge
		var a := TAU * k / 26.0 + _roll.randf_range(-0.08, 0.08)
		var size := _roll.randf_range(1.6, 3.2)
		_parts.ball(_spot(p + Vector2(cos(a) * (r.x - 3.0), sin(a) * (r.y - 2.4))), Vector3(size * 1.5, size * 0.42, size * 1.3), C_COTTON)

func _village(p: Vector2) -> void:
	_need_clear(p, 14.0, "The gingerbread village")
	_snow(p, Vector2(24, 15), 1.1)
	_parts.ball(_spot(p + Vector2(-5, -6), -1.0), Vector3(12.5, 4.6, 7.5), C_COTTON)
	_parts.ball(_spot(p + Vector2(9, -9), -1.0), Vector3(8.5, 3.0, 5.5), C_COTTON)
	_house(_spot(p + Vector2(-6, -6.5), 3.0), Vector3(5.4, 4.0, 4.6), 0.15, 0)
	_house(_spot(p + Vector2(-15.5, -1), 0.5), Vector3(4.6, 3.4, 4.0), 0.75, 1)
	_house(_spot(p + Vector2(8.5, -9), 1.5), Vector3(4.6, 3.8, 4.2), -0.25, 2)
	_house(_spot(p + Vector2(17.5, -3.5), 0.5), Vector3(4.4, 3.4, 4.0), -0.8, 3)
	_house(_spot(p + Vector2(-9.5, 7.5), 0.6), Vector3(4.2, 3.2, 3.8), 2.7, 4)
	# The frozen pond: his toys skate here (XmasLife).
	var pond := _spot(p + Vector2(5.5, 4.5), 1.12)
	_parts.cylinder(pond, 5.6, 5.6, 0.1, Surf.of(Color("a9dcf5"), Surf.BAUBLE), Basis.IDENTITY, 48)
	for k in 30:
		var a := TAU * k / 30.0
		_parts.ball(pond + Vector3(cos(a) * 5.9, -0.05, sin(a) * 5.9), Vector3(0.95, 0.42, 0.95) * _roll.randf_range(0.85, 1.2), C_COTTON)
	_xmas.pond = pond + Vector3(0, 0.05, 0)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		_lantern(pond + Vector3(cos(a) * 7.0, -0.25, sin(a) * 7.0))
	for at: Vector2 in [Vector2(-12, -8.5), Vector2(1.5, -10.5), Vector2(14, -8.5), Vector2(-19.5, 3), Vector2(14.5, 5.5), Vector2(-4, 2.5), Vector2(-15, 6), Vector2(20, 1.5), Vector2(3, -4.5)]:
		_snow_fir(_spot(p + at, 0.4 if absf(at.y) < 7.0 else 0.8), _roll.randf_range(4.2, 6.4))
	for at: Vector2 in [Vector2(-1.5, 9.5), Vector2(13.5, 9), Vector2(-20.5, -3), Vector2(-13, 10)]:
		_lollipop(_spot(p + at, 0.3), _roll.randf_range(4.0, 5.2), _roll.randi())
	_figure("gingerbread_man", _spot(p + Vector2(-2.6, 7.2), 0.75), 0.2, 0.85)
	_figure("gingerbread_man", _spot(p + Vector2(12.4, 0.2), 0.8), 0.7, 0.8)
	_figure("snowman_small", _spot(p + Vector2(-20.5, 5.5), 0.3), -0.7, 0.75)

func _lantern(foot: Vector3) -> void:
	_cane(foot, 2.2, 0.1)
	_parts.ball(foot + Vector3(0, 2.5, 0), Vector3(0.36, 0.42, 0.36), C_GLOWING)
	_parts.cylinder(foot + Vector3(0, 2.95, 0), 0.05, 0.42, 0.3, C_CHOC, Basis.IDENTITY, 14)

func _snow_fir(foot: Vector3, tall: float) -> void:
	_parts.cylinder(foot + Vector3(0, tall * 0.08, 0), tall * 0.05, tall * 0.06, tall * 0.2, C_CHOC)
	for k in 4:
		var y := tall * (0.14 + k * 0.2)
		var r := tall * (0.3 - k * 0.062)
		_parts.cylinder(foot + Vector3(0, y + tall * 0.16, 0), 0.02, r, tall * 0.34, C_FIR if k % 2 == 0 else C_FIR_LIGHT, Basis.IDENTITY, 18)
		for q in 7:
			var a := TAU * (q + k * 0.5) / 7.0
			_parts.ball(foot + Vector3(cos(a) * r * 0.86, y + 0.12, sin(a) * r * 0.86), Vector3(r * 0.26, r * 0.12, r * 0.26), C_COTTON)
	_parts.ball(foot + Vector3(0, tall * 1.0, 0), Vector3.ONE * tall * 0.05, C_SHINE)

func _lollipop(foot: Vector3, tall: float, k: int) -> void:
	_pole(foot, foot + Vector3(0, tall * 0.7, 0), 0.13, C_ICING)
	var frame := Basis(Vector3.UP, _roll.randf_range(-0.6, 0.6))
	var at := foot + Vector3(0, tall * 0.78, 0)
	var r := tall * 0.24
	for q in 4:
		var color: Color = Surf.of(GUMS[absi(k) % 6], Surf.CERAMIC) if q % 2 == 0 else C_ICING
		var part := r * (1.0 - q * 0.25)
		_parts.cylinder(at, part, part, 0.4 + q * 0.07, color, frame * Basis(Vector3.RIGHT, PI * 0.5), 28)

## Biscuit walls, an icing roof with gumdrops, lit windows and a chocolate door on its +z side.
func _house(at: Vector3, size: Vector3, yaw: float, look: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var w := size.x
	var h := size.y
	var d := size.z
	var put := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	_parts.box(put.call(0, h * 0.5 - 0.4, 0), Vector3(w, h + 0.8, d), C_BISCUIT, turn)
	var rise := w * 0.5
	for e: float in [-1.0, 1.0]:   # gables
		var a: Vector3 = put.call(-w * 0.5, h, e * d * 0.5)
		var b: Vector3 = put.call(w * 0.5, h, e * d * 0.5)
		_tri(a, b, put.call(0, h + rise, e * d * 0.5), turn.z * e, C_BISCUIT)
		for s: float in [-1.0, 1.0]:   # icing drips along the gable
			for q in 6:
				var u := (q + 0.5) / 6.0
				_parts.ball(put.call(s * w * 0.5 * (1.0 - u) * 1.06, h + rise * u - 0.12, e * (d * 0.5 + 0.32)), Vector3(0.3, 0.24 + 0.14 * (q % 2), 0.16), C_ICING, turn)
	var slope := atan2(rise, w * 0.5)
	var long := Vector2(w * 0.5, rise).length() + 0.7
	var gum := look
	for s: float in [-1.0, 1.0]:
		var tilt := turn * Basis(Vector3.BACK, -s * slope)
		var mid: Vector3 = put.call(s * (w * 0.25 + 0.18), h + rise * 0.5 + 0.02, 0)
		_parts.box(mid, Vector3(long, 0.34, d + 1.0), C_BISCUIT_DARK, tilt)
		_parts.box(mid + tilt.y * 0.24, Vector3(long - 0.05, 0.24, d + 1.1), C_ICING, tilt)
		for r in 3:
			for q in 4:
				var on := mid + tilt * Vector3((r - 1) * long * 0.3, 0.4, (q - 1.5 + 0.25 * (r % 2)) * d * 0.27)
				_parts.ball(on, Vector3(0.28, 0.22, 0.28), Surf.of(GUMS[gum % 6], Surf.CERAMIC), tilt)
				gum += 1
		for q in 9:   # drips along the eaves
			_parts.ball(put.call(s * (w * 0.5 + 0.38), h - 0.3 - 0.12 * (q % 3), (q - 4.0) * d / 8.2), Vector3(0.2, 0.3 + 0.12 * (q % 3), 0.24), C_ICING, turn)
	for q in 6:
		_parts.ball(put.call(0, h + rise + 0.42, (q - 2.5) * (d + 0.6) / 5.6), Vector3.ONE * 0.3, Surf.of(GUMS[(q + look) % 6], Surf.CERAMIC))
	# Door and windows; a candy-cane frame.
	var door: Vector3 = put.call(0, h * 0.27, d * 0.5 + 0.06)
	_parts.box(door, Vector3(w * 0.25, h * 0.56, 0.16), C_CHOC, turn)
	_parts.ball(door + turn * Vector3(w * 0.07, 0, 0.14), Vector3.ONE * 0.1, C_SHINE)
	for s: float in [-1.0, 1.0]:
		_cane(door + turn * Vector3(s * w * 0.17, -h * 0.27, 0.16), h * 0.6, 0.11)
		_window_pane(put.call(s * w * 0.33, h * 0.55, d * 0.5 + 0.05), turn, w * 0.17)
		_window_pane(put.call(s * (w * 0.5 + 0.05), h * 0.55, 0), turn * Basis(Vector3.UP, s * PI * 0.5), w * 0.22)
		_cane(put.call(s * w * 0.5, 0, d * 0.5), h, 0.16)
	_parts.cylinder(put.call(0, h + rise * 0.42, d * 0.5 + 0.06), w * 0.1, w * 0.1, 0.12, C_GLOWING, turn * Basis(Vector3.RIGHT, PI * 0.5), 20)
	_roll_ring(put.call(0, h + rise * 0.42, d * 0.5 + 0.1), turn * Basis(Vector3.RIGHT, PI * 0.5), w * 0.11, 0.08, C_ICING)
	# The chimney with a cap of snow.
	_parts.box(put.call(w * 0.27, h + rise * 0.95, -d * 0.2), Vector3(0.85, 1.7, 0.85), C_CHOC, turn)
	_parts.ball(put.call(w * 0.27, h + rise * 0.95 + 0.9, -d * 0.2), Vector3(0.62, 0.3, 0.62), C_COTTON)

func _window_pane(at: Vector3, frame: Basis, size: float) -> void:
	_parts.box(at, Vector3(size, size * 1.15, 0.1), C_GLOWING, frame)
	_parts.box(at + frame.z * 0.05, Vector3(0.09, size * 1.15, 0.12), C_ICING, frame)
	_parts.box(at + frame.z * 0.05, Vector3(size, 0.09, 0.12), C_ICING, frame)
	for e: float in [-1.0, 1.0]:
		_parts.box(at + frame * Vector3(e * size * 0.55, 0, 0.05), Vector3(0.14, size * 1.35, 0.16), C_ICING, frame)
		_parts.box(at + frame * Vector3(0, e * size * 0.62, 0.05), Vector3(size * 1.25, 0.14, 0.16), C_ICING, frame)

func _castle(p: Vector2) -> void:
	_need_clear(p, 9.5, "The gingerbread castle")
	_snow(p, Vector2(12.5, 12.5), 1.0)
	var at := _spot(p, 0.6)
	# It looks at the sofa, where the karts come by.
	_house(at, Vector3(8.6, 7.0, 7.2), PI * 0.5, 0)
	var spire: Array[Color] = [C_CANDY, C_ICING]
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		var foot := at + Vector3(cos(a) * 7.0, 0, sin(a) * 7.0)
		var tall := 11.0 if k == 0 or k == 3 else 14.0
		_parts.turned(foot, PackedVector2Array([Vector2(2.1, -0.5), Vector2(1.95, 0.6), Vector2(1.8, tall - 1.2), Vector2(2.3, tall)]), [C_BISCUIT] as Array[Color], 1)
		for q in 14:
			var b := TAU * q / 14.0
			_parts.ball(foot + Vector3(cos(b) * 2.35, tall - 0.1 - 0.16 * (q % 2), sin(b) * 2.35), Vector3(0.42, 0.5 + 0.22 * (q % 2), 0.42), C_ICING)
		for q in 9:
			var y := tall + q * 0.62
			var r := 2.75 * (1.0 - q / 9.0)
			_parts.cylinder(foot + Vector3(0, y + 0.31, 0), 2.75 * (1.0 - (q + 1) / 9.0) + 0.01, r, 0.63, spire[q % 2], Basis.IDENTITY, 28)
		_parts.ball(foot + Vector3(0, tall + 5.8, 0), Vector3.ONE * 0.5, C_SHINE)
		for y: float in [3.6, 7.6]:
			for look: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
				_window_pane(foot + look * 1.88 + Vector3(0, y, 0), Basis(Vector3.UP, atan2(look.x, look.z)), 0.95)
	_cane(at + Vector3(11.0, -0.5, 3.4), 5.0, 0.32, Vector3(0, 0, -1))
	_cane(at + Vector3(11.0, -0.5, -3.4), 5.0, 0.32, Vector3(0, 0, 1))
	_figure("gingerbread_man", at + Vector3(9.4, -0.2, 6.4), 1.3, 0.9)
	for z: float in [-8.6, 9.6]:
		_snow_fir(at + Vector3(6.5, -0.4, z), 6.0)

# --- Fireplace ---------------------------------------------------------------------------------

## On the west wall, looking along +x: the karts see it at the end of the long north straight.
func _fireplace(z: float) -> void:
	var wall := LivingRoom.ROOM_LO.x
	var at := Vector3(wall, _ground, z)
	var deep := 6.0
	var wide := 34.0
	var hole := Vector2(15.0, 13.0)
	var top := 54.0
	var brick: Array[Color] = [Color("a8443a"), Color("96392f"), Color("b65445"), Color("8c3a33")]
	_parts.box(at + Vector3(deep * 0.5 - 0.3, top * 0.5 + hole.y * 0.5, 0), Vector3(deep - 0.4, top - hole.y, wide - 0.4), Surf.of(Color("d9c3a6"), Surf.PLASTER))
	for e: float in [-1.0, 1.0]:
		var side := (wide - hole.x) * 0.5
		_parts.box(at + Vector3(deep * 0.5 - 0.3, hole.y * 0.5, e * (hole.x + side) * 0.5), Vector3(deep - 0.4, hole.y + 0.4, side - 0.4), Surf.of(Color("d9c3a6"), Surf.PLASTER))
	_parts.box(at + Vector3(0.4, hole.y * 0.5, 0), Vector3(0.6, hole.y, hole.x + 1.0), Surf.of(Color("241a18"), Surf.ROCK))
	var long := 3.3
	var high := 1.5
	var row := 0
	var y := 0.0
	while y < top - 0.5:
		var u := -wide * 0.5 - (long * 0.5 if row % 2 else 0.0)
		while u < wide * 0.5 - 0.1:
			var a := maxf(u, -wide * 0.5)
			var b := minf(u + long, wide * 0.5)
			u += long
			if y < hole.y - 0.4:
				if a > -hole.x * 0.5 and b < hole.x * 0.5:
					continue
				if a < -hole.x * 0.5 and b > -hole.x * 0.5:
					b = -hole.x * 0.5
				if b > hole.x * 0.5 and a < hole.x * 0.5:
					a = hole.x * 0.5
			if b - a < 0.35:
				continue
			_parts.box(at + Vector3(deep - 0.35, y + high * 0.5, (a + b) * 0.5), Vector3(0.7, high - 0.16, b - a - 0.16), Surf.of(brick[_roll.randi() % 4], Surf.ROCK))
		y += high
		row += 1
	_parts.box(at + Vector3(deep * 0.5, top + 0.6, 0), Vector3(deep + 1.2, 1.2, wide + 1.2), C_WHITE_WOOD)
	# The white frame and the mantelpiece.
	for e: float in [-1.0, 1.0]:
		_parts.box(at + Vector3(deep + 0.5, 9.0, e * 10.6), Vector3(1.6, 18.0, 3.2), C_WHITE_WOOD)
		_parts.box(at + Vector3(deep + 0.8, 0.9, e * 10.6), Vector3(2.4, 1.8, 4.0), C_WHITE_WOOD)
		_parts.box(at + Vector3(deep + 0.8, 17.4, e * 10.6), Vector3(2.4, 1.2, 4.0), C_WHITE_WOOD)
	_parts.box(at + Vector3(deep + 0.4, 15.6, 0), Vector3(1.4, 3.6, 18.2), C_WHITE_WOOD)
	_parts.box(at + Vector3(deep + 1.6, 18.7, 0), Vector3(5.4, 1.1, 27.0), C_WHITE_WOOD)
	_parts.box(at + Vector3(deep + 4.0, 0.25, 0), Vector3(9.0, 0.5, 27.0), Surf.of(Color("6d6a72"), Surf.ROCK))
	# Logs and embers; the flames come from XmasLife.
	for k in 5:
		var turned := Basis(Vector3.UP, 0.25 * (k - 2)) * Basis(Vector3.RIGHT, PI * 0.5)
		_parts.cylinder(at + Vector3(3.1 + 0.7 * (k % 2), 1.1 + 0.9 * (k / 3), (k % 3 - 1) * 0.8), 0.62, 0.66, 8.0 - k * 0.6, Surf.of(Color("6b4022"), Surf.BARK), turned, 14)
	for k in 16:
		_parts.ball(at + Vector3(_roll.randf_range(2.0, 4.8), 0.65, _roll.randf_range(-4.2, 4.2)), Vector3(0.55, 0.3, 0.6), Surf.of(Color("ff5a14"), Surf.GLOW))
	for k in 3:
		_xmas.flames.append(Vector4(wall + 3.6, _ground + 0.9, z + (k - 1) * 2.9, 7.4 if k == 1 else 5.6))
	_xmas.hearth = at + Vector3(deep + 3.0, 6.0, 0)
	# Four stockings, a fir garland with lights and candles on the shelf, a wreath above.
	var wool: Array[Color] = [Color("d8202a"), Color("1f8a48"), Color("d8202a"), Color("2a6fd0")]
	for k in 4:
		var hook := at + Vector3(deep + 4.4, 18.2, (k - 1.5) * 5.4)
		var color := Surf.of(wool[k], Surf.WOOL)
		_parts.cylinder(hook + Vector3(0, -0.7, 0), 1.25, 1.2, 1.4, Surf.of(Color("fbf7ee"), Surf.PLUSH), Basis.IDENTITY, 22)
		_parts.cylinder(hook + Vector3(0, -3.0, 0), 1.08, 1.0, 3.6, color, Basis.IDENTITY, 22)
		_parts.ball(hook + Vector3(0, -4.9, 0.15), Vector3(1.05, 1.15, 1.15), color)
		_parts.ball(hook + Vector3(0, -5.2, 1.35), Vector3(0.95, 0.85, 1.3), color)
		_parts.ball(hook + Vector3(0, -5.15, 2.1), Vector3(0.9, 0.8, 0.75), Surf.of(Color("fbf7ee"), Surf.WOOL))
	for k in 27:
		var u := (k - 13) / 13.0
		var p := at + Vector3(deep + 3.9, 19.6 - 1.1 * absf(sin(u * PI * 2.0)), u * 13.2)
		_parts.ball(p, Vector3(1.0, 0.85, 1.0), C_FIR if k % 2 else C_FIR_LIGHT)
		if k % 2 == 0:
			_glowing(p + Vector3(0.95, 0.1, 0), 0.24, k / 2)
		elif k % 4 == 1:
			_parts.ball(p + Vector3(0.9, -0.3, 0), Vector3.ONE * 0.45, Surf.of(GUMS[k % 6], Surf.BAUBLE))
	for k in 5:
		if k != 2:
			_candle(at + Vector3(deep + 1.2, 19.3, (k - 2) * 5.6), 0.65, 3.0 + (k % 2) * 1.2, C_ICING if k % 2 else C_WAX, 1.2)
	_fir_ring(at + Vector3(deep + 0.7, 34.0, 0), Basis(Vector3.BACK, PI * 0.5), 5.4, 1.35)
	_ribbon_bow(at + Vector3(deep + 2.2, 28.8, 0), Basis(Vector3.UP, PI * 0.5), 1.5)
	# A round rug before it: the cat sleeps there (tools/track_xmas.gd).
	for q in 5:
		var tones: Array[Color] = [Color("fbf4e6"), Color("c22830"), Color("fbf4e6"), Color("1f7a46"), Color("c22830")]
		_parts.cylinder(at + Vector3(23.0, 0.05 + q * 0.03, 4.0), 12.0 - q * 2.1, 12.0 - q * 2.1, 0.1, Surf.of(tones[q], Surf.WOOL), Basis.IDENTITY, 64)

func _candle(foot: Vector3, r: float, tall: float, color: Color, flame: float) -> void:
	_parts.cylinder(foot + Vector3(0, tall * 0.5, 0), r, r, tall, color, Basis.IDENTITY, 22)
	_parts.ball(foot + Vector3(0, tall, 0), Vector3(r, r * 0.18, r), Surf.of(Color("ffb35a"), Surf.GLOW))
	_rope(foot + Vector3(0, tall, 0), foot + Vector3(0, tall + r * 0.5, 0), r * 0.08, C_CHOC)
	_xmas.flames.append(Vector4(foot.x, foot.y + tall + r * 0.25, foot.z, flame * r * 2.2))

func _fir_ring(at: Vector3, frame: Basis, r: float, thick: float) -> void:
	_roll_ring(at, frame, r, thick * 0.8, C_FIR)
	var n := int(r * 26.0)
	for k in n:   # tufts of twigs, pointing every way
		var a := TAU * k / n
		var out := frame * Vector3(cos(a), 0, sin(a))
		var lean := (out * _roll.randf_range(-0.7, 1.0) + frame.y * _roll.randf_range(0.2, 1.0) + frame * Vector3(-sin(a), 0, cos(a)) * 0.9).normalized()
		var foot := at + out * r + lean * thick * 0.35
		var y := lean
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		_parts.cylinder(foot + lean * thick * 0.8, 0.02, thick * 0.26, thick * 1.5, C_FIR if k % 2 else C_FIR_LIGHT, Basis(x, y, x.cross(y)), 9)
	for k in 14:
		var a := TAU * k / 14.0
		var on := at + frame * Vector3(cos(a) * r, thick * 0.95, sin(a) * r)
		if k % 2 == 0:
			_parts.ball(on, Vector3.ONE * thick * 0.42, Surf.of([Color("e3202c"), Color("ffc81e"), Color("f4f6fb")][k / 2 % 3], Surf.BAUBLE))
		else:
			_glowing(on, 0.22, k)

func _ribbon_bow(at: Vector3, frame: Basis, size: float) -> void:
	var red := Surf.of(Color("e3202c"), Surf.SATIN)
	for s: float in [-1.0, 1.0]:
		_parts.ball(at + frame * Vector3(s * size, size * 0.25, 0), Vector3(size, size * 0.55, size * 0.4), red, frame * Basis(Vector3.BACK, s * 0.35))
		_parts.box(at + frame * Vector3(s * size * 0.45, -size * 1.1, 0), Vector3(size * 0.5, size * 2.0, 0.12), red, frame * Basis(Vector3.BACK, s * 0.3))
	_parts.ball(at, Vector3(size * 0.38, size * 0.38, size * 0.45), red)

# --- Snow globe, Advent wreath, snowmen -----------------------------------------------------------

func _globe(p: Vector2) -> void:
	_need_clear(p, 9.0, "The snow globe")
	var at := _spot(p)
	_parts.turned(at, PackedVector2Array([Vector2(8.8, 0.0), Vector2(8.9, 0.8), Vector2(8.0, 1.3), Vector2(7.6, 2.8), Vector2(8.2, 3.4), Vector2(8.0, 4.0), Vector2(0.1, 4.05)]), [C_WOODY] as Array[Color], 1)
	_roll_ring(at + Vector3(0, 3.6, 0), Basis.IDENTITY, 8.1, 0.3, C_SHINE)
	for k in 16:
		var a := TAU * k / 16.0
		_parts.ball(at + Vector3(cos(a) * 7.85, 2.1, sin(a) * 7.85), Vector3.ONE * 0.5, Surf.of(GUMS[k % 2 * 3], Surf.BAUBLE))
	_parts.ball(at + Vector3(0, 3.6, 0), Vector3(7.7, 2.6, 7.7), C_COTTON)
	_house(at + Vector3(-2.2, 5.7, -1.2), Vector3(3.4, 2.6, 3.0), 1.2, 3)
	for q: Vector3 in [Vector3(1.8, 5.6, -3.4), Vector3(-1.0, 5.5, 3.8), Vector3(-5.2, 4.7, 2.0)]:
		_snow_fir(at + q, 4.0)
	_figure("snowman_small", at + Vector3(3.0, 5.4, 1.2), 1.35, 0.72)
	_xmas.globe = at + Vector3(0, 11.0, 0)
	_xmas.globe_r = 8.9

func _wreath(p: Vector2) -> void:
	_need_clear(p, 9.0, "The Advent wreath")
	var at := _spot(p)
	_parts.cylinder(at + Vector3(0, 0.15, 0), 9.6, 9.8, 0.3, C_WOODY, Basis.IDENTITY, 56)
	_fir_ring(at + Vector3(0, 1.8, 0), Basis.IDENTITY, 6.6, 1.9)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		var foot := at + Vector3(cos(a) * 6.6, 3.0, sin(a) * 6.6)
		_parts.cylinder(foot, 1.7, 1.5, 0.4, C_SHINE, Basis.IDENTITY, 28)
		_candle(foot, 1.25, 6.0, C_WAX, 1.25)
		_ribbon_bow(at + Vector3(cos(a + PI * 0.25) * 8.4, 2.0, sin(a + PI * 0.25) * 8.4), Basis(Vector3.UP, PI * 0.25 - a), 1.1)
	_xmas.wreath = at + Vector3(0, 11.0, 0)

## A Christmas pyramid from the Ore Mountains, 24 m high: floors on arches, candles round its foot.
## The discs with the figures and the wings on top turn in XmasLife.
func _christmas_pyramid(p: Vector2) -> void:
	_need_clear(p, 10.5, "The Christmas pyramid")
	var at := _spot(p)
	_parts.turned(at, PackedVector2Array([Vector2(9.2, 0.0), Vector2(9.2, 0.7), Vector2(8.6, 0.8), Vector2(8.6, 1.4), Vector2(0.1, 1.45)]), [C_WOODY] as Array[Color], 8)
	_roll_ring(at + Vector3(0, 1.45, 0), Basis.IDENTITY, 8.6, 0.2, C_SHINE)
	for k in XmasLife.FLOORS.size():
		var floor: Vector2 = XmasLife.FLOORS[k]
		var r := floor.x + 0.75
		var tall := (XmasLife.FLOORS[k + 1].y if k + 1 < XmasLife.FLOORS.size() else floor.y + 3.6) - floor.y - 0.45
		var posts := 8 - k
		for q in posts:
			var a := TAU * (q + 0.5) / posts
			var foot := at + Vector3(cos(a) * r, floor.y - 0.1, sin(a) * r)
			_parts.cylinder(foot + Vector3(0, tall * 0.5, 0), 0.2, 0.2, tall, C_CANDY if k % 2 else C_WHITE_WOOD, Basis.IDENTITY, 14)
			for y: float in [0.25, tall * 0.5, tall - 0.3]:
				_parts.ball(foot + Vector3(0, y, 0), Vector3(0.34, 0.24, 0.34), C_SHINE)
			# A little arch from post to post.
			var b := TAU * (q + 1.5) / posts
			var there := at + Vector3(cos(b) * r, floor.y - 0.1, sin(b) * r)
			var last := foot + Vector3(0, tall * 0.62, 0)
			for j in range(1, 9):
				var u := j / 8.0
				var here := foot.lerp(there, u) + Vector3(0, tall * (0.62 + 0.33 * sin(PI * u)), 0)
				_pole(last, here, 0.13, C_WOODY)
				last = here
			_glowing(foot.lerp(there, 0.5) + Vector3(0, tall * 0.8, 0), 0.2, q)
		_parts.turned(at + Vector3(0, floor.y + tall - 0.1, 0), PackedVector2Array([Vector2(r + 0.45, 0.0), Vector2(r + 0.55, 0.2), Vector2(r + 0.45, 0.45), Vector2(maxf(r - 1.7, 0.1), 0.5)]), [C_WOODY] as Array[Color], posts, true)
		_roll_ring(at + Vector3(0, floor.y + tall + 0.36, 0), Basis.IDENTITY, r + 0.45, 0.11, C_SHINE)
	for q in 8:        # candles on curved arms round the foot
		var a := TAU * q / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var last := at + out * 8.4 + Vector3(0, 0.9, 0)
		for j in range(1, 7):
			var u := j / 6.0
			var here := at + out * (8.4 + 1.9 * sin(u * PI * 0.5)) + Vector3(0, 0.9 + 1.5 * u * u, 0)
			_pole(last, here, 0.17, C_WOODY)
			last = here
		_parts.cylinder(last + Vector3(0, 0.1, 0), 0.72, 0.5, 0.25, C_SHINE, Basis.IDENTITY, 20)
		_candle(last + Vector3(0, 0.2, 0), 0.45, 2.5, C_WAX, 1.5)
	_xmas.pyramid = at

## Toys ride in on the left, presents come out on the right.
func _gift_machine(p: Vector2, yaw: float) -> void:
	_need_clear(p, 7.0, "The present machine")
	var x := Transform3D(Basis(Vector3.UP, yaw), _spot(p))
	var red := Surf.of(Color("e3202c"), Surf.PAINTED)
	var green := Surf.of(Color("1f8f4a"), Surf.PAINTED)
	# The belt on its frame.
	_parts.box(x * Vector3(0, 1.55, 0), Vector3(19.0, 0.5, 2.7), green, x.basis)
	for s: float in [-1.0, 1.0]:
		_parts.box(x * Vector3(0, 1.72, s * 1.42), Vector3(19.2, 0.3, 0.2), C_SHINE, x.basis)
		for k in 6:
			_parts.box(x * Vector3(-8.6 + k * 3.44, 0.7, s * 1.1), Vector3(0.35, 1.5, 0.35), C_WHITE_WOOD, x.basis)
	for s: float in [-1.0, 1.0]:
		_parts.cylinder(x * Vector3(s * 9.5, 1.55, 0), 0.42, 0.42, 2.9, C_SHINE, x.basis * Basis(Vector3.RIGHT, PI * 0.5), 20)
	# The machine: striped like candy, a door on either side, a big ribbon, lamps, a dial.
	for k in 7:
		_parts.box(x * Vector3(-2.4 + k * 0.8, 3.5, 0), Vector3(0.81, 5.4, 4.2), red if k % 2 == 0 else C_WHITE_WOOD, x.basis)
	_parts.box(x * Vector3(0, 6.35, 0), Vector3(6.2, 0.4, 4.7), green, x.basis)
	_parts.box(x * Vector3(0, 0.55, 0), Vector3(6.2, 1.1, 4.7), green, x.basis)
	for s: float in [-1.0, 1.0]:
		_parts.box(x * Vector3(s * 2.75, 3.3, 0), Vector3(0.3, 3.2, 2.9), C_SHINE, x.basis)
		_parts.box(x * Vector3(s * 2.86, 3.2, 0), Vector3(0.2, 2.8, 2.5), Surf.of(Color("2a1210"), Surf.SATIN), x.basis)
		for q in 6:
			_parts.box(x * Vector3(s * 2.98, 3.75, -1.03 + q * 0.41), Vector3(0.06, 1.7, 0.34), red if q % 2 else C_WHITE_WOOD, x.basis)
		_ribbon_bow(x * Vector3(0, 7.5, s * 0.9), x.basis, 1.1)
		for q in 15:
			_glowing(x * Vector3(-2.9 + q * 0.414, 6.35, s * 2.4), 0.16, q)
		_parts.cylinder(x * Vector3(0, 4.1, s * 2.12), 1.35, 1.35, 0.2, C_SHINE, x.basis * Basis(Vector3.RIGHT, PI * 0.5), 32)
		_parts.cylinder(x * Vector3(0, 4.1, s * 2.18), 1.15, 1.15, 0.2, C_ICING, x.basis * Basis(Vector3.RIGHT, PI * 0.5), 32)
		for e: float in [-1.0, 1.0]:       # a face for the machine
			_parts.ball(x * Vector3(e * 0.42, 4.4, s * 2.32), Vector3(0.18, 0.25, 0.08), Color("1c1d24"), x.basis)
			_parts.ball(x * Vector3(e * 0.75, 3.95, s * 2.3), Vector3(0.2, 0.14, 0.06), Surf.of(Color("ff9aa8"), Surf.CERAMIC), x.basis)
		var last := Vector3.ZERO
		for q in 9:
			var a := lerpf(-1.1, 1.1, q / 8.0)
			var here := x * Vector3(sin(a) * 0.55, 4.05 - cos(a) * 0.45, s * 2.32)
			if q:
				_pole(last, here, 0.06, Color("a01420"))
			last = here
	_parts.cylinder(x * Vector3(-1.8, 7.4, -1.2), 0.5, 0.42, 2.0, C_SHINE, Basis.IDENTITY, 20)
	_parts.cylinder(x * Vector3(-1.8, 8.4, -1.2), 0.66, 0.66, 0.3, red, Basis.IDENTITY, 20)
	# The heap at the end of the belt.
	var roll := RandomNumberGenerator.new()
	roll.seed = 9
	for g: Array in [[11.6, 0.0, 0.0, 2.2], [13.6, 0.0, 1.2, 1.9], [12.2, 0.0, -2.2, 1.8], [13.9, 0.0, -1.1, 2.1], [11.5, 0.0, 2.4, 1.7], [12.6, 2.0, -0.6, 1.7], [12.9, 1.9, 1.0, 1.6], [15.6, 0.0, 0.3, 1.6]]:
		XmasLife.gift(_parts, x * Vector3(g[0], g[1], g[2]), Vector3(g[3], float(g[3]) * roll.randf_range(0.8, 1.05), float(g[3]) * roll.randf_range(0.85, 1.1)), x.basis * Basis(Vector3.UP, roll.randf_range(-0.6, 0.6)), roll.randi() % 6)
	_xmas.machine = x

func _snowmen(p: Vector2) -> void:
	_need_clear(p, 9.0, "The snowmen")
	_snow(p, Vector2(10.5, 13.0), 1.0)
	_figure("snowman", _spot(p + Vector2(1.0, -2.0), 0.7), -PI * 0.5, 1.35)
	_figure("snowman_small", _spot(p + Vector2(-2.0, 4.6), 0.6), -PI * 0.5 - 0.3, 1.0)
	_snow_fir(_spot(p + Vector2(4.5, -9.5), 0.2), 9.0)
	_snow_fir(_spot(p + Vector2(5.0, 9.0), 0.3), 7.0)
	for k in 7:
		_parts.ball(_spot(p + Vector2(-5.0 + (k % 3) * 1.2 - (0.6 if k > 5 else 0.0), -7.0 + (k / 3) * 1.1), 0.9 + (0.9 if k > 5 else 0.0)), Vector3.ONE * 0.75, C_COTTON)

# --- Windows and walls ------------------------------------------------------------------------------

## A candle arch (Schwibbogen) on each window sill and a shining star above it.
func _windows() -> void:
	var z := LivingRoom.ROOM_LO.y + 1.9
	for x: float in [-36.0, 30.0]:
		var at := Vector3(x, _ground + 16.6, z)
		_parts.box(at + Vector3(0, 0.4, 0), Vector3(22.0, 0.8, 2.0), C_WOODY)
		var last := Vector3.INF
		for k in 25:
			var a := PI * k / 24.0
			var p := at + Vector3(cos(a) * 10.0, 0.8 + sin(a) * 9.0, 0)
			if last != Vector3.INF:
				_pole(last, p, 0.42, C_WOODY)
			last = p
		for k in 7:
			var a := PI * (k + 0.5) / 7.0
			var p := at + Vector3(cos(a) * 10.0, 1.1 + sin(a) * 9.0, 0)
			_parts.cylinder(p + Vector3(0, 0.9, 0), 0.32, 0.32, 1.7, C_ICING, Basis.IDENTITY, 14)
			_parts.ball(p + Vector3(0, 2.25, 0), Vector3(0.36, 0.62, 0.36), C_GLOWING)
		for q: Array in [[-4.6, 4.2], [4.6, 4.6], [0.0, 6.4]]:
			_parts.cylinder(at + Vector3(q[0], 0.8 + float(q[1]) * 0.5, 0), 0.05, float(q[1]) * 0.36, q[1], C_WOODY, Basis.IDENTITY, 12)
		_paper_star(at + Vector3(0, 27.0, 0.8), 3.6)
		_rope(at + Vector3(0, 30.0, 0.8), at + Vector3(0, 42.0, 0.8), 0.06, C_ICING)

## A star of many points that shines from inside.
func _paper_star(at: Vector3, r: float) -> void:
	var ways: Array[Vector3] = []
	var g := (1.0 + sqrt(5.0)) * 0.5
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			ways.append_array([Vector3(0, s, t * g), Vector3(s, t * g, 0), Vector3(t * g, 0, s)])
			for u: float in [-1.0, 1.0]:
				ways.append(Vector3(s, t, u))
	_parts.ball(at, Vector3.ONE * r * 0.36, C_GLOWING)
	for k in ways.size():
		var y := ways[k].normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		var color := Surf.of(Color("ffd98a") if k % 2 == 0 else Color("ff6a4a"), Surf.GLOW)
		_parts.cylinder(at + y * r * 0.62, 0.02, r * 0.24, r * 0.76, color, Basis(x, y, x.cross(y)), 5)

## Fir garlands with lights hang along the walls.
func _wall_lights() -> void:
	var lo := LivingRoom.ROOM_LO + Vector2(1.0, 1.0)
	var hi := LivingRoom.ROOM_HI - Vector2(1.0, 1.0)
	for wall: Array in [[Vector2(lo.x, -46.0), Vector2(lo.x, hi.y)], [Vector2(lo.x, hi.y), hi], [hi, Vector2(hi.x, lo.y)]]:
		var a: Vector2 = wall[0]
		var b: Vector2 = wall[1]
		var n := maxi(1, roundi(a.distance_to(b) / 21.0))
		for k in n:
			var p := _spot(a.lerp(b, float(k) / n), 45.0)
			var q := _spot(a.lerp(b, float(k + 1) / n), 45.0)
			for j in 22:
				var u := (j + 0.5) / 22.0
				var at := p.lerp(q, u) - Vector3(0, 7.0 * 4.0 * u * (1.0 - u), 0)
				_parts.ball(at, Vector3(0.85, 0.75, 0.85), C_FIR if j % 2 else C_FIR_LIGHT)
				if j % 2 == 0:
					_glowing(at + Vector3(0, -0.8, 0), 0.42, j / 2 + k)
			_ribbon_bow(p + Vector3(0, 0.2, 0), Basis(Vector3.UP, atan2(-(b - a).y, (b - a).x)), 1.8)
