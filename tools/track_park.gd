class_name TrackPark extends TrackPlay
## What fills the lawns of Spielplatz-Runde (config "play" -> "park", called by tools/track_play.gd):
## a fence of giant crayons all round, bouncy castle, pirate ship, marble run, splash area with
## the tipping bucket, trampolines, ball pit, climbing rocket, kiosk, football pitch, and the chime
## bars that play a song when somebody drives past. Still things go into <id>_park.res; what moves
## is a ParkLife node. Nothing here has collision.

const CRAYONS: Array[Color] = [Color("e3241b"), Color("ff7412"), Color("ffc400"), Color("2fb84a"), Color("14b8c8"), Color("1f6fe0"), Color("8e44d8"), Color("ff5fa8")]
static var C_CREAM_PAINT := Surf.of(Color("fff4e0"), Surf.PAINTED)
static var C_CONE_WOOD := Surf.of(Color("e8b878"), Surf.WOOD_Y)
static var C_HULL := Surf.of(Color("a8642c"), Surf.WOOD_Z)
static var C_HULL_LIGHT := Surf.of(Color("c98544"), Surf.WOOD_Z)
static var C_SAIL := Surf.of(Color("fff6e4"), Surf.LINEN)
static var C_SAIL_RED := Surf.of(Color("e3392b"), Surf.LINEN)
static var C_WET := Surf.of(Color("2aa7e8"), Surf.RUBBER)

## "Alle meine Entchen": semitones over C and length in quavers.
const SONG := [[0, 1], [2, 1], [4, 1], [5, 1], [7, 2], [7, 2], [9, 1], [9, 1], [9, 1], [9, 1], [7, 4], [9, 1], [9, 1], [9, 1], [9, 1], [7, 4],
	[5, 1], [5, 1], [5, 1], [5, 1], [4, 2], [4, 2], [2, 1], [2, 1], [2, 1], [2, 1], [0, 4]]
const NOTE_COLOR := {0: Color("e3241b"), 2: Color("ff7a12"), 4: Color("ffc81e"), 5: Color("35b84a"), 7: Color("1f7fe8"), 9: Color("8e44d8")}

var _park: ParkLife
var _root: Node3D
var _id := ""

static func add_park(root: Node3D, builder: Object, id: String, cfg: Dictionary) -> void:
	var park := TrackPark.new()
	park._setup(builder)
	park._build_park(root, id, cfg)

func _build_park(root: Node3D, id: String, p: Dictionary) -> void:
	_root = root
	_id = id
	_length = _count * _step
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_garden_rng.seed = 531
	_toys = Node3D.new()
	_toys.name = "ParkToys"
	root.add_child(_toys)
	_toys.owner = root
	_park = ParkLife.new()
	_park.name = "ParkLife"
	_bouncy_castle(p["castle"][0], p["castle"][1])
	_ship(p["ship"][0], p["ship"][1])
	_marble_run(p["marbles"][0], p["marbles"][1])
	_splash_area(p["splash"])
	for at: Vector2 in p["trampolines"]:
		_trampoline(at)
	_ball_pit(p["balls"])
	_rocket(p["rocket"][0], p["rocket"][1])
	_kiosk(p["kiosk"][0], p["kiosk"][1])
	_football(p["football"][0], p["football"][1])
	_chimes(p["song"][0], p["song"][1])
	for kite: Array in p["kites"]:
		_kite(kite[0], kite[1])
	_crayon_fence(p["fence"], p["fence_gaps"])
	root.add_child(_park)
	_park.owner = root
	_store("ParkThings", "park", _parts)
	print("playground: %d triangles" % _parts.triangles)

## Saves a mesh beside the scene and puts it into the track.
func _store(title: String, file: String, parts: ToyParts, at := Transform3D.IDENTITY) -> void:
	var path := "res://scenes/tracks/%s_%s.res" % [_id, file]
	ResourceSaver.save(parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = load(path)
	node.transform = at
	_root.add_child(node)
	node.owner = _root

func _place(at: Vector2, yaw: float, r: float, what: String) -> Transform3D:
	_need_clear(at, r, what)
	return Transform3D(Basis(Vector3.UP, yaw), _garden_v3(at))

func _smile(parts: ToyParts, x: Transform3D, r: float, eyes := true) -> void:
	var turn := x.basis.orthonormalized()
	if eyes:
		for s: float in [-1.0, 1.0]:
			parts.ball(x * Vector3(s * 0.42 * r, 0.3 * r, 0), Vector3(0.24, 0.3, 0.09) * r, Color("ffffff"), turn)
			parts.ball(x * Vector3(s * 0.38 * r, 0.27 * r, 0.07 * r), Vector3(0.12, 0.17, 0.05) * r, Color("1c1d24"), turn)
			parts.ball(x * Vector3(s * 0.38 * r + 0.05 * r, 0.35 * r, 0.115 * r), Vector3(0.04, 0.05, 0.02) * r, Color("ffffff"), turn)
	var before := Vector3.ZERO
	for k in 13:
		var a := lerpf(-1.05, 1.05, k / 12.0)
		var p := Vector3(sin(a) * 0.52 * r, -0.1 * r - cos(a) * 0.34 * r + 0.1 * r, 0.04 * r)
		if k:
			_tube(parts, x * before, x * p, 0.05 * r, Color("7a1420"))
		before = p

# --- Fence of crayons ------------------------------------------------------------------------

func _crayon_fence(out: float, gaps: Array) -> void:
	var line := PackedVector2Array()
	for k in range(0, _count, 8):
		line.append(Vector2(_pos[k].x, _pos[k].z))
	var hull := Geometry2D.offset_polygon(Geometry2D.convex_hull(line), out, Geometry2D.JOIN_ROUND)[0]
	hull.append(hull[0])
	var walk := 0.0
	var k := 0
	var rail := Surf.of(Color("fff4e0"), Surf.PAINTED)
	var before := Vector3.INF
	for i in hull.size() - 1:
		var long := hull[i].distance_to(hull[i + 1])
		while walk < long:
			var p := hull[i].lerp(hull[i + 1], walk / long)
			walk += 1.42
			k += 1
			if gaps.any(func(g: Array) -> bool: return p.distance_to(g[0]) < float(g[1])):
				before = Vector3.INF
				continue
			var tall := 3.1 + 0.55 * sin(k * 0.52)
			_crayon(_garden_v3(p), 0.52, tall, CRAYONS[k % CRAYONS.size()], Basis(Vector3.UP, k * 0.3) * Basis(Vector3.RIGHT, 0.03 * sin(k * 2.1)))
			if k % 3 == 0:
				var at := _garden_v3(p, 1.15)
				if before != Vector3.INF:
					_rope(before, at, 0.13, rail)
					_rope(before + Vector3(0, 0.95, 0), at + Vector3(0, 0.95, 0), 0.13, rail)
				before = at
		walk -= long

func _crayon(foot: Vector3, r: float, tall: float, color: Color, turn: Basis) -> void:
	var paint := Surf.of(color, Surf.PAINTED)
	_parts.cylinder(foot + turn * Vector3(0, tall * 0.5, 0), r, r, tall, paint, turn, 6)
	_parts.cylinder(foot + turn * Vector3(0, tall * 0.62, 0), r * 1.02, r * 1.02, 0.12, Color("fff4e0"), turn, 6)
	_parts.cylinder(foot + turn * Vector3(0, tall + 0.36, 0), r * 0.36, r, 0.72, C_CONE_WOOD, turn, 10)
	_parts.cylinder(foot + turn * Vector3(0, tall + 0.92, 0), 0.03, r * 0.37, 0.42, paint, turn, 10)

# --- Bouncy castle ------------------------------------------------------------------------------

## Blown up from fat tubes; its own mesh, because it breathes when somebody lands.
func _bouncy_castle(at: Vector2, yaw: float) -> void:
	var x := _place(at, yaw, 8.0, "bouncy castle")
	var was := _parts
	_parts = ToyParts.new(0.35, 0.6)
	_parts.thrifty = true
	var a: Array[Color] = [Color("e3241b"), Color("ffc400"), Color("1f6fe0"), Color("ffc400")]
	for k in 9:      # the floor
		var u := (k - 4) * 1.42
		_tube(_parts, Vector3(u, 0.75, -4.4), Vector3(u, 0.75, 4.2), 0.82, a[k % 2])
	for k in 9:      # back wall
		var u := (k - 4) * 1.42
		_tube(_parts, Vector3(u, 0.9, -4.9), Vector3(u, 4.6 + 0.5 * cos(u * 0.35), -4.9), 0.8, a[2 + k % 2])
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var v := -3.6 + k * 1.75
			_tube(_parts, Vector3(s * 6.4, 0.9, v), Vector3(s * 6.4, 3.0, v), 0.86, a[(k + 1) % 2])
		for z: float in [-5.0, 4.9]:     # corner towers with hats
			var high := 5.4 if z > 0.0 else 6.8
			_tube(_parts, Vector3(s * 6.6, 0.6, z), Vector3(s * 6.6, high, z), 1.25, a[2])
			for r in 3:
				_parts.ball(Vector3(s * 6.6, 1.2 + r * high * 0.33, z), Vector3(1.32, 0.3, 1.32), a[1])
			_parts.cylinder(Vector3(s * 6.6, high + 2.0, z), 0.06, 1.6, 2.7, a[0], Basis.IDENTITY, 24)
			_parts.ball(Vector3(s * 6.6, high + 0.75, z), Vector3(1.62, 0.42, 1.62), a[1])
			_parts.ball(Vector3(s * 6.6, high + 3.4, z), Vector3.ONE * 0.42, a[1])
	# The gate: an arch from tower to tower with a face on it.
	var before := Vector3.ZERO
	for k in 13:
		var ang := PI * k / 12.0
		var p := Vector3(cos(ang) * 6.0, 4.6 + sin(ang) * 2.8, 5.0)
		if k:
			_tube(_parts, before, p, 0.95, a[0] if k % 2 else a[1])
		before = p
	_parts.ball(Vector3(0, 7.9, 5.1), Vector3(2.3, 2.0, 1.1), Color("2fb84a"))
	for s: float in [-1.0, 1.0]:
		_parts.ball(Vector3(s * 1.35, 9.6, 5.0), Vector3(0.6, 0.85, 0.5), Color("2fb84a"))
	_smile(_parts, Transform3D(Basis(Vector3.RIGHT, -0.05).scaled(Vector3.ONE), Vector3(0, 7.9, 6.12)), 2.1)
	for k in 5:
		_parts.cylinder(Vector3((k - 2) * 0.55, 9.9 - absf(k - 2) * 0.14, 5.0), 0.02, 0.3, 0.9, a[1], Basis.IDENTITY, 12)
	for step: Array in [[5.6, 0.62], [6.8, 0.4]]:
		_tube(_parts, Vector3(-3.4, step[1], step[0]), Vector3(3.4, step[1], step[0]), step[1], a[2] if float(step[0]) < 6.0 else a[1])
	_smile(_parts, Transform3D(Basis.IDENTITY, Vector3(0, 3.0, -4.05)), 1.6)
	_store("BouncyCastle", "castle", _parts, x)
	_parts = was
	# The fan that blows it up, with its hose.
	var fan := x * Vector3(-9.4, 0.85, -3.0)
	_parts.cylinder(fan, 0.8, 0.8, 0.9, C_YELLOW, x.basis * Basis(Vector3.BACK, PI * 0.5), 20)
	_parts.box(fan - Vector3(0, 0.75, 0), Vector3(1.3, 0.2, 1.5), Surf.of(Color("2f3440"), Surf.METAL), x.basis)
	_tube(_parts, fan, x * Vector3(-7.4, 0.8, -3.0), 0.5, C_YELLOW)
	_park.castle = x
	for shoe: Array in [[-2.0, 9.0, C_RED], [-1.2, 9.2, C_RED], [1.4, 9.1, C_BLUE], [2.1, 8.8, C_BLUE]]:
		_parts.ball(x * Vector3(shoe[0], 0.3, shoe[1]), Vector3(0.28, 0.3, 0.55), shoe[2], x.basis)

# --- Pirate ship ----------------------------------------------------------------------------------

func _ship(at: Vector2, yaw: float) -> void:
	var x := _place(at, yaw, 5.5, "pirate ship")
	var turn := x.basis
	_parts.cylinder(x.origin + Vector3(0, 0.04, 0), 5.6, 5.8, 0.2, C_SAND, turn * Basis.from_scale(Vector3(1.0, 1.0, 1.85)), 44)
	# The hull: strakes between ribs, open deck, both ends rising.
	var half := func(t: float, h: float) -> float: return (1.15 + 1.75 * smoothstep(0.0, 1.0, h)) * pow(1.0 - pow(absf(t), 2.8), 0.55) + 0.06
	var edge := func(t: float) -> float: return 3.0 + 2.2 * pow(absf(t), 2.4) + (0.9 if t < -0.45 else 0.0) * smoothstep(-0.45, -0.6, t)
	var ribs := 26
	var rows := 7
	for s: float in [-1.0, 1.0]:
		for i in ribs:
			var t0 := lerpf(-1.0, 1.0, float(i) / ribs)
			var t1 := lerpf(-1.0, 1.0, float(i + 1) / ribs)
			for j in rows:
				var v: Array[Vector3] = []
				var n: Array[Vector3] = []
				for q: Array in [[t0, j], [t1, j], [t1, j + 1], [t0, j + 1]]:
					var h := float(q[1]) / rows
					var t: float = q[0]
					v.append(x * Vector3(s * float(half.call(t, h)), 0.2 + h * float(edge.call(t)), t * 8.4))
					n.append((turn * Vector3(s, -0.35 * (1.0 - h), pow(absf(t), 3.0) * signf(t) * 1.6)).normalized())
				var color := C_HULL if j % 2 else C_HULL_LIGHT
				if j == rows - 1:
					color = Surf.of(Color("d8301f"), Surf.PAINTED)
				_parts.patch(v, n, color, true)
			_rope(x * Vector3(s * float(half.call(t0, 1.0)), 0.25 + float(edge.call(t0)), t0 * 8.4), x * Vector3(s * float(half.call(t1, 1.0)), 0.25 + float(edge.call(t1)), t1 * 8.4), 0.15, C_YELLOW)
	for i in 21:     # deck boards
		var t := lerpf(-0.9, 0.9, i / 20.0)
		_parts.box(x * Vector3(0, 2.35 + (1.35 if t < -0.5 else 0.0), t * 8.4), Vector3(2.0 * float(half.call(t, 0.72)), 0.14, 0.74), C_WOOD if i % 2 else C_WOOD_DARK, turn)
	_parts.box(x * Vector3(0, 3.1, -4.25), Vector3(4.6, 1.5, 0.2), C_HULL_LIGHT, turn)   # wall of the aft deck, with a door
	_parts.box(x * Vector3(0, 3.0, -4.12), Vector3(1.1, 1.3, 0.12), C_GREEN, turn)
	for s: float in [-1.0, 1.0]:
		for k in 4:     # portholes
			var t := -0.42 + k * 0.28
			var out := float(half.call(t, 0.56))
			var spot := x * Vector3(s * (out + 0.03), 2.05, t * 8.4)
			var face := turn * _along(Vector3(s, -0.12, 0))
			_parts.cylinder(spot, 0.44, 0.44, 0.16, C_YELLOW, face, 18)
			_parts.cylinder(spot + turn * Vector3(s * 0.05, 0, 0), 0.31, 0.31, 0.14, Surf.of(Color("ffd880"), Surf.GLOW), face, 18)
	# Masts, yards and round-bellied sails.
	for mast: Array in [[1.2, 12.4, 3.6, 4.0], [-4.9, 9.6, 2.6, 2.7]]:
		var z: float = mast[0]
		_pole(x * Vector3(0, 1.0, z), x * Vector3(0, mast[1], z), 0.24, C_POST_DARK)
		_parts.ball(x * Vector3(0, float(mast[1]) + 0.2, z), Vector3.ONE * 0.34, C_YELLOW)
		var top: float = float(mast[1]) - 1.8
		_pole(x * Vector3(-float(mast[2]), top, z + 0.3), x * Vector3(float(mast[2]), top, z + 0.3), 0.15, C_POST_DARK)
		_pole(x * Vector3(-float(mast[2]) * 1.1, top - float(mast[3]), z + 0.3), x * Vector3(float(mast[2]) * 1.1, top - float(mast[3]), z + 0.3), 0.15, C_POST_DARK)
		_sail(x, Vector3(0, top, z + 0.35), mast[2], mast[3])
		_park.flags.append(x * Transform3D(Basis.IDENTITY, Vector3(0, float(mast[1]) - 0.5, z)))
	# Crow's nest, nets up to it, the anchor chain and the bowsprit.
	_parts.turned(x * Vector3(0, 0, 1.2) + Vector3(0, 8.9 + 2.1, 0), PackedVector2Array([Vector2(0.6, 0.0), Vector2(0.95, 0.15), Vector2(1.15, 1.0)]), [C_HULL, C_HULL_LIGHT] as Array[Color], 14, true)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			_rope(x * Vector3(s * 2.85, 3.3, -0.4 + k * 0.8), x * Vector3(s * 0.5, 10.6, 1.05 + k * 0.07), 0.06, C_ROPE_TAN)
		for k in 9:
			var u := (k + 0.7) / 10.0
			_rope(x * Vector3(s * lerpf(2.85, 0.5, u), lerpf(3.3, 10.6, u), lerpf(-0.4, 1.05, u)), x * Vector3(s * lerpf(2.85, 0.5, u), lerpf(3.3, 10.6, u), lerpf(2.8, 1.33, u)), 0.05, C_ROPE_TAN)
	_pole(x * Vector3(0, 4.6, 7.4), x * Vector3(0, 6.6, 11.2), 0.2, C_POST_DARK)
	_rope(x * Vector3(0, 6.5, 11.0), x * Vector3(0, 12.2, 1.2), 0.04, C_ROPE_TAN)
	_parts.ball(x * Vector3(0, 4.0, 8.5), Vector3(0.6, 0.75, 0.75), C_YELLOW, turn)      # a duck as figurehead
	_parts.ball(x * Vector3(0, 4.85, 8.9), Vector3.ONE * 0.52, C_YELLOW, turn)
	_parts.ball(x * Vector3(0, 4.75, 9.45), Vector3(0.24, 0.1, 0.26), C_ORANGE, turn)
	for s: float in [-1.0, 1.0]:
		_parts.ball(x * Vector3(s * 0.26, 5.0, 9.3), Vector3.ONE * 0.09, Color("1c1d24"))
	# A slide over the side into the sand, a ladder on the other side.
	var chute := func(u: float) -> Vector3: return Vector3(2.6 + u * 4.2, 3.2 - 2.9 * smoothstep(0.0, 0.9, u), -1.6)
	for k in 12:
		var p: Vector3 = chute.call(k / 12.0)
		var q: Vector3 = chute.call((k + 1) / 12.0)
		_parts.box(x * ((p + q) * 0.5), Vector3((q - p).length() + 0.06, 0.12, 1.3), C_YELLOW, turn * Basis(Vector3.BACK, atan2(q.y - p.y, q.x - p.x)))
		for s: float in [-0.7, 0.7]:
			_rope(x * (p + Vector3(0, 0.3, s)), x * (q + Vector3(0, 0.3, s)), 0.13, C_ORANGE)
	for k in 7:
		_rope(x * Vector3(-2.5 - (6 - k) * 0.12, 0.4 + k * 0.45, -2.1), x * Vector3(-2.5 - (6 - k) * 0.12, 0.4 + k * 0.45, -1.1), 0.07, C_POST)
	_park.wheel = x * Transform3D(Basis.IDENTITY, Vector3(0, 4.9, -5.9))
	_toy("katze", x * Vector3(0, 3.85, -6.9), 2.0, yaw)
	_toy("hase", x * Vector3(0, 11.1, 1.2), 1.8, yaw + 0.6, ToyMotion.Kind.ROCK, 0.1, 0.6)
	_toy("dino", x * Vector3(-0.9, 2.45, 4.2), 1.9, yaw - 0.7, ToyMotion.Kind.HOP, 0.3, 0.9)
	_toy("elch", x * Vector3(0.8, 2.45, -1.4), 2.0, yaw + 1.3, ToyMotion.Kind.HOP, 0.25, 0.7)
	var chest := x * Vector3(-4.6, 0.6, 4.4)
	_parts.box(chest, Vector3(1.5, 0.9, 1.0), C_HULL, turn)
	_parts.cylinder(chest + Vector3(0, 0.5, -0.35), 0.5, 0.5, 1.5, C_HULL_LIGHT, turn * Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, PI * 0.5), 16)
	for k in 12:
		_parts.ball(chest + Vector3(sin(k * 2.4) * 0.5, 0.5 + 0.06 * (k % 3), cos(k * 2.4) * 0.3), Vector3(0.17, 0.07, 0.17), Surf.of(Color("ffcf3a"), Surf.METAL))

func _sail(x: Transform3D, top: Vector3, half: float, tall: float) -> void:
	var cols := 10
	var rows := 8
	var at := func(u: float, v: float) -> Vector3:
		return top + Vector3((u * 2.0 - 1.0) * half * (1.0 + 0.1 * v), -v * tall, 1.15 * sin(PI * v) * (1.0 - pow(absf(u * 2.0 - 1.0), 3.0)))
	for i in cols:
		for j in rows:
			var v: Array[Vector3] = []
			var n: Array[Vector3] = []
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var u := float(q[0]) / cols
				var w := float(q[1]) / rows
				v.append(x * at.call(u, w))
				var du: Vector3 = at.call(u + 0.01, w) - at.call(u - 0.01, w)
				var dv: Vector3 = at.call(u, w + 0.01) - at.call(u, w - 0.01)
				n.append((x.basis * dv.cross(du)).normalized())
			_parts.patch(v, n, C_SAIL if (j / 2) % 2 == 0 else C_SAIL_RED, true)

# --- Marble run --------------------------------------------------------------------------------------

## Four painted chutes to and fro; the balls run in ParkLife along the same line.
func _marble_run(at: Vector2, yaw: float) -> void:
	var x := _place(at, yaw, 4.0, "marble run")
	var half := 11.0
	var runs := [[9.6, 8.0, C_RED], [7.3, 5.7, C_YELLOW], [5.0, 3.4, C_BLUE], [2.7, 1.1, C_GREEN]]
	var way := PackedVector3Array()
	for k in runs.size():
		var s := 1.0 if k % 2 == 0 else -1.0
		var a := Vector3(s * half, runs[k][0], 0)
		var b := Vector3(-s * half, runs[k][1], 0)
		_chute(x, a, b, Surf.of(runs[k][2], Surf.PAINTED))
		way.append(a + Vector3(0, 0.68, 0))
		way.append(b + Vector3(0, 0.68, 0))
		if k < 3:     # the bend that drops it into the next one
			for q in 3:
				var ang := PI * (q + 1) / 4.0
				way.append(b + Vector3(-s * sin(ang) * 1.0, 0.68 - 0.7 * (1.0 - cos(ang)) * 0.5, 0))
			var bend := b + Vector3(-s * 0.25, -0.1, 0)
			_parts.cylinder(x * bend, 1.35, 1.35, 1.9, Surf.of(runs[k + 1][2], Surf.PAINTED), x.basis * Basis(Vector3.RIGHT, PI * 0.5), 26)
			for z: float in [-0.99, 0.99]:
				_parts.cylinder(x * (bend + Vector3(0, 0, z)), 0.9, 0.9, 0.12, C_CREAM_PAINT, x.basis * Basis(Vector3.RIGHT, PI * 0.5), 26)
				_parts.ball(x * (bend + Vector3(0, 0, z * 1.05)), Vector3(0.34, 0.34, 0.1), runs[k][2], x.basis)
	for k in 5:     # posts in pairs
		var u := lerpf(-half + 1.6, half - 1.6, k / 4.0)
		for z: float in [-1.25, 1.25]:
			_pole(x * Vector3(u, 0, z), x * Vector3(u, 10.6 + (0.8 if k % 2 == 0 else 0.0), z), 0.2, C_POST)
			_parts.ball(x * Vector3(u, 10.8 + (0.8 if k % 2 == 0 else 0.0), z), Vector3.ONE * 0.36, CRAYONS[(k * 2 + int(z > 0.0)) % 8])
		for y: float in [1.6, 5.2, 8.8]:
			_rope(x * Vector3(u, y - 1.0, -1.25), x * Vector3(u, y - 1.0, 1.25), 0.1, C_POST_DARK)
	# The lift at the end of the last chute, and the funnel on top.
	var lift := Vector3(half + 2.0, 0, 0)
	_parts.cylinder(x * (lift + Vector3(0, 0.3, 0)), 1.7, 1.9, 0.6, Surf.of(C_PURPLE, Surf.PAINTED), x.basis, 28)
	_parts.turned(x * (lift + Vector3(0, 10.6, 0)), PackedVector2Array([Vector2(1.0, 0.0), Vector2(1.7, 0.7), Vector2(0.1, 2.6)]), [C_RED, C_CREAM] as Array[Color], 12)
	_parts.ball(x * (lift + Vector3(0, 13.4, 0)), Vector3.ONE * 0.4, C_YELLOW)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		_pole(x * (lift + Vector3(cos(a) * 1.35, 0.4, sin(a) * 1.35)), x * (lift + Vector3(cos(a) * 1.35, 10.8, sin(a) * 1.35)), 0.13, C_CREAM_PAINT)
	_chute(x, lift + Vector3(-0.6, 10.2, 0), Vector3(half, 9.6, 0), Surf.of(C_RED, Surf.PAINTED))
	way.append(Vector3(half + 1.6, 1.3, 0)) if runs.size() % 2 == 1 else way.append(Vector3(half + 0.6, 1.5, 0))
	_park.lift = x * Transform3D(Basis.IDENTITY, lift + Vector3(0, 0.6, 0))
	_park.marble_frame = x
	_park.marble_way = way
	for k in 2:
		_park.pinwheels.append(x * Transform3D(Basis.IDENTITY, Vector3(-4.2 + k * 8.4, 6.6, 1.7)))
	_toy("robbe", x * Vector3(-13.6, 0, 2.0), 2.4, yaw + 0.5, ToyMotion.Kind.HOP, 0.3, 0.8)
	_toy("schnecke", x * Vector3(5.4, 0, 3.4), 2.2, yaw, ToyMotion.Kind.ROCK, 0.08, 0.5)

func _chute(x: Transform3D, a: Vector3, b: Vector3, color: Color) -> void:
	var d := (b - a).normalized()
	var up := Vector3(-d.y * signf(d.x), absf(d.x), 0)
	var pieces := 9
	for k in pieces:
		var a0 := lerpf(PI + 0.5, TAU - 0.5, float(k) / pieces)
		var a1 := lerpf(PI + 0.5, TAU - 0.5, float(k + 1) / pieces)
		for skin: Array in [[0.82, 1.0], [0.72, -1.0]]:
			var at := func(e: Vector3, ang: float) -> Vector3: return x * (e + Vector3(0, 0, cos(ang)) * float(skin[0]) + up * (0.72 + sin(ang) * float(skin[0])))
			var n0 := (x.basis * (Vector3(0, 0, cos(a0)) + up * sin(a0))) * float(skin[1])
			var n1 := (x.basis * (Vector3(0, 0, cos(a1)) + up * sin(a1))) * float(skin[1])
			_parts.patch([at.call(a, a0), at.call(b, a0), at.call(b, a1), at.call(a, a1)] as Array[Vector3], [n0, n0, n1, n1] as Array[Vector3], color)
	for z: float in [-0.68, 0.68]:
		_rope(x * (a + up * 0.35 + Vector3(0, 0, z)), x * (b + up * 0.35 + Vector3(0, 0, z)), 0.1, C_CREAM_PAINT)

# --- Splash area --------------------------------------------------------------------------------------

func _splash_area(at: Vector2) -> void:
	var x := _place(at, 0.0, 8.0, "splash area")
	var c := x.origin
	for ring: Array in [[8.8, 0.10, C_WET], [7.9, 0.13, Surf.of(Color("7fd4ff"), Surf.RUBBER)], [6.9, 0.16, C_WET], [3.0, 0.19, Surf.of(Color("ffd23a"), Surf.RUBBER)]]:
		_parts.cylinder(c + Vector3(0, float(ring[1]) * 0.5, 0), ring[0], float(ring[0]) + 0.1, ring[1], ring[2], Basis.IDENTITY, 52)
	for k in 9:       # puddles
		var a := k * 2.4
		_parts.ball(c + Vector3(cos(a) * (2.6 + k * 0.42), 0.17, sin(a) * (2.6 + k * 0.42)), Vector3(1.1, 0.04, 0.8), Surf.of(Color("bfeaff"), Surf.CERAMIC), Basis(Vector3.UP, a))
	# Three hoops that spray inward.
	for k in 3:
		var turn := Basis(Vector3.UP, 0.35 + k * 0.0)
		var z := -3.4 + k * 3.0
		var before := Vector3.ZERO
		for q in 17:
			var a := PI * q / 16.0
			var p := c + turn * Vector3(-3.6 + cos(a) * 2.6, sin(a) * 4.0 + 0.1, z)
			if q:
				_tube(_parts, before, p, 0.2, CRAYONS[(k * 2 + 1) % 8])
			before = p
			if q in [4, 8, 12]:
				_park.sprays.append(Transform3D(turn * _along(Vector3(-cos(a), -sin(a), 0)), p))
	# The bucket on its post tips over when it is full.
	var post := c + Vector3(4.2, 0, -1.6)
	for s: float in [-1.0, 1.0]:
		_pole(post + Vector3(0, 0, s * 1.75), post + Vector3(0, 7.2, s * 1.75), 0.24, C_YELLOW)
		_parts.ball(post + Vector3(0, 7.4, s * 1.75), Vector3.ONE * 0.4, C_RED)
		_pole(post + Vector3(1.9, 0, s * 1.75), post + Vector3(0, 5.0, s * 1.75), 0.18, C_YELLOW)
	_pole(post + Vector3(0, 7.9, -1.75), post + Vector3(0, 7.9, 1.75), 0.14, C_STEEL)
	_pole(post + Vector3(0, 7.9, 0), post + Vector3(0, 8.6, 0), 0.14, C_STEEL)
	_park.bucket = post + Vector3(0, 5.7, 0)
	# A whale that spouts, jets out of the ground.
	var whale := (load("res://assets/models/bath/whale.glb") as PackedScene).instantiate() as Node3D
	whale.name = "Whale"
	whale.transform = Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 0.62), c + Vector3(-0.6, 0.15, 4.6))
	_toys.add_child(whale)
	whale.owner = _toys.owner
	_park.spout = c + Vector3(-0.6, 1.9, 4.4)
	for k in 6:
		var a := TAU * k / 6.0
		_park.jets.append(c + Vector3(cos(a) * 2.2, 0.2, sin(a) * 2.2))
	_toy("robbe", c + Vector3(3.0, 0.2, -1.6), 2.2, 1.2, ToyMotion.Kind.HOP, 0.35, 0.9)
	_toy("dino", c + Vector3(-3.6, 0.2, -0.2), 2.1, 0.4, ToyMotion.Kind.HOP, 0.35, 1.1)
	_toy("loewe", c + Vector3(1.0, 0.2, 1.0), 2.2, -0.5, ToyMotion.Kind.HOP, 0.3, 0.8)

# --- Trampoline, ball pit -------------------------------------------------------------------------------

func _trampoline(at: Vector2) -> void:
	var c := _place(at, 0.0, 3.4, "trampoline").origin
	var n := 28
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var p := c + Vector3(cos(a) * 3.1, 1.5, sin(a) * 3.1)
		_tube(_parts, p, c + Vector3(cos(b) * 3.1, 1.5, sin(b) * 3.1), 0.32, C_BLUE if (k / 4) % 2 else C_YELLOW)
		_rope(p, c + Vector3(cos(a) * 2.5, 1.46, sin(a) * 2.5), 0.05, C_STEEL)
	for k in 6:
		var a := TAU * k / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		_pole(c + out * 3.1 + Vector3(0, 1.4, 0), c + out * 3.3, 0.14, C_STEEL)
	for k in 3:
		_parts.box(c + Vector3(0, 0.35 + k * 0.42, 4.5 - k * 0.42), Vector3(1.3, 0.14, 0.42), C_WOOD)
	_park.trampolines.append(c + Vector3(0, 1.46, 0))

func _ball_pit(at: Vector2) -> void:
	var c := _place(at, 0.0, 6.2, "ball pit").origin
	var ring := PackedVector2Array()
	for k in 13:
		var a := TAU * k / 12.0
		ring.append(Vector2(5.5 + cos(a) * 0.85, 0.85 + sin(a) * 0.85))
	_parts.turned(c, ring, [C_RED, C_CREAM, C_BLUE, C_CREAM] as Array[Color], 16)
	_parts.cylinder(c + Vector3(0, 0.35, 0), 5.0, 5.0, 0.5, C_BLUE, Basis.IDENTITY, 36)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 190:
		var r := 4.7 * sqrt((k + 0.5) / 190.0)
		var a := k * 2.39996
		_parts.ball(c + Vector3(cos(a) * r, 0.95 + rng.randf_range(-0.12, 0.34) - 0.012 * r * r, sin(a) * r), Vector3.ONE * rng.randf_range(0.36, 0.44), CRAYONS[rng.randi() % 8], Basis.IDENTITY, 1)
	_toy("baer", c + Vector3(-1.6, 0.75, 0.6), 2.2, 0.3, ToyMotion.Kind.HOP, 0.7, 0.6)
	_toy("loewenjunges", c + Vector3(1.8, 0.7, -0.8), 1.9, -0.5, ToyMotion.Kind.HOP, 0.8, 0.75)
	_toy("hase", c + Vector3(0.6, 0.6, 2.6), 1.9, 0.0, ToyMotion.Kind.ROCK, 0.18, 0.7)
	# A little tower with a slide into the balls.
	var t := c + Vector3(-7.4, 0, -1.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_pole(t + Vector3(sx, 0, sz), t + Vector3(sx, 5.4, sz), 0.16, C_POST)
	_parts.box(t + Vector3(0, 2.9, 0), Vector3(2.4, 0.2, 2.4), C_WOOD)
	_pyramid(t + Vector3(0, 5.3, 0), Basis.IDENTITY, 1.7, 1.7, 1.6, C_GREEN)
	for k in 10:
		var u0 := k / 10.0
		var u1 := (k + 1) / 10.0
		var p := t + Vector3(1.1 + u0 * 3.6, 3.0 - 1.6 * smoothstep(0.0, 1.0, u0), 0)
		var q := t + Vector3(1.1 + u1 * 3.6, 3.0 - 1.6 * smoothstep(0.0, 1.0, u1), 0)
		_parts.box((p + q) * 0.5, Vector3((q - p).length() + 0.05, 0.12, 1.3), C_ORANGE, Basis(Vector3.BACK, atan2(q.y - p.y, q.x - p.x)))
		for z: float in [-0.7, 0.7]:
			_rope(p + Vector3(0, 0.3, z), q + Vector3(0, 0.3, z), 0.13, C_YELLOW)
	for k in 6:
		_rope(t + Vector3(-1.35, 0.4 + k * 0.45, -0.6), t + Vector3(-1.35, 0.4 + k * 0.45, 0.6), 0.07, C_POST_DARK)

# --- Climbing rocket ---------------------------------------------------------------------------------------

func _rocket(at: Vector2, yaw: float) -> void:
	var x := _place(at, yaw, 4.5, "climbing rocket")
	var c := x.origin
	_parts.cylinder(c + Vector3(0, 0.05, 0), 6.4, 6.6, 0.2, Surf.of(Color("ff7412"), Surf.RUBBER), Basis.IDENTITY, 44)
	_parts.cylinder(c + Vector3(0, 0.07, 0), 4.2, 4.2, 0.2, Surf.of(Color("ffd23a"), Surf.RUBBER), Basis.IDENTITY, 40)
	var body := PackedVector2Array([Vector2(1.7, 2.0), Vector2(2.3, 3.4), Vector2(2.65, 6.0), Vector2(2.6, 9.0), Vector2(2.15, 11.5)])
	_parts.turned(c, body, [Surf.of(Color("fff4e0"), Surf.PAINTED), Surf.of(Color("fff4e0"), Surf.PAINTED), Surf.of(Color("e3241b"), Surf.PAINTED)] as Array[Color], 12)
	_parts.turned(c, PackedVector2Array([Vector2(2.15, 11.5), Vector2(1.5, 13.6), Vector2(0.75, 15.2), Vector2(0.05, 16.4)]), [Surf.of(C_RED, Surf.PAINTED)] as Array[Color], 4)
	for ring: Array in [[2.3, 11.5], [2.42, 3.4], [1.85, 2.0]]:
		_parts.cylinder(c + Vector3(0, ring[1], 0), ring[0], ring[0], 0.34, C_YELLOW, Basis.IDENTITY, 32)
	_parts.cylinder(c + Vector3(0, 1.3, 0), 1.2, 1.75, 1.3, Surf.of(Color("5a6270"), Surf.METAL), Basis.IDENTITY, 28)
	_parts.ball(c + Vector3(0, 16.6, 0), Vector3.ONE * 0.36, C_YELLOW)
	for k in 4:     # fins
		var a := TAU * (k + 0.5) / 4.0
		var out := x.basis * Vector3(cos(a), 0, sin(a))
		var side := Vector3.UP.cross(out)
		for s: float in [-1.0, 1.0]:
			var off := side * 0.17 * s
			var fin: Array[Vector3] = [c + out * 2.1 + Vector3(0, 5.6, 0) + off, c + out * 4.4 + Vector3(0, 2.2, 0) + off, c + out * 4.6 + Vector3(0, 0.1, 0) + off, c + out * 1.7 + Vector3(0, 2.2, 0) + off]
			var normal := side * s
			_parts.patch(fin, [normal, normal, normal, normal] as Array[Vector3], Surf.of(C_BLUE, Surf.PAINTED), true)
		for e: Array in [[Vector3(2.1, 5.6, 0), Vector3(4.4, 2.2, 0)], [Vector3(4.4, 2.2, 0), Vector3(4.6, 0.1, 0)], [Vector3(4.6, 0.1, 0), Vector3(1.7, 2.2, 0)]]:
			_tube(_parts, c + out * float(e[0].x) + Vector3(0, e[0].y, 0), c + out * float(e[1].x) + Vector3(0, e[1].y, 0), 0.22, Surf.of(C_BLUE, Surf.PAINTED))
	for k in 3:     # round windows up the front, friends look out
		var y := 4.6 + k * 2.5
		var r: float = [2.5, 2.66, 2.5][k]
		var face := x.basis * _along(Vector3(0, 0, 1))
		_parts.cylinder(x * Vector3(0, y, r), 0.98, 0.98, 0.35, C_YELLOW, face, 26)
		_parts.cylinder(x * Vector3(0, y, r + 0.06), 0.78, 0.78, 0.35, Surf.of(Color("8fd8ff"), Surf.GLOW) if k != 1 else Color("26324a"), face, 26)
	_toy("elch", x * Vector3(0, 6.3, 2.75), 1.7, yaw, ToyMotion.Kind.ROCK, 0.12, 0.6)
	# Climbing ropes from the ring at the top to the ground, with knots.
	for k in 8:
		var a := TAU * k / 8.0 + 0.39
		if absf(sin(a) - 1.0) < 0.12:
			continue
		var out := x.basis * Vector3(cos(a), 0, sin(a))
		var p := c + out * 2.5 + Vector3(0, 11.2, 0)
		var q := c + out * 5.8 + Vector3(0, 0.1, 0)
		_rope(p, q, 0.09, C_ROPE_RED if k % 2 else C_ROPE)
		for j in 8:
			_parts.ball(p.lerp(q, (j + 0.8) / 8.5), Vector3.ONE * 0.24, C_YELLOW)
	for k in 5:
		for j in 5:     # the front stays open
			var a0 := TAU * (j + 3) / 8.0 + 0.39
			var h := 0.18 + k * 0.17
			var p := c + x.basis * Vector3(cos(a0), 0, sin(a0)) * lerpf(5.8, 2.5, h) + Vector3(0, 0.1 + 11.1 * h, 0)
			var a1 := a0 + TAU / 8.0
			_rope(p, c + x.basis * Vector3(cos(a1), 0, sin(a1)) * lerpf(5.8, 2.5, h) + Vector3(0, 0.1 + 11.1 * h, 0), 0.06, C_ROPE)
	_toy("katze", c + x.basis * Vector3(3.6, 5.6, 2.4), 1.8, yaw + 0.8, ToyMotion.Kind.ROCK, 0.12, 0.7)
	_park.rocket = c + Vector3(0, 0.9, 0)

# --- Kiosk ---------------------------------------------------------------------------------------------------

func _kiosk(at: Vector2, yaw: float) -> void:
	var x := _place(at, yaw, 6.0, "kiosk")
	var c := x.origin
	_parts.cylinder(c + Vector3(0, 0.04, 0), 8.2, 8.3, 0.16, Surf.of(Color("e8d2a8"), Surf.COBBLE), Basis.IDENTITY, 48)
	var cloth: Array[Color] = [Surf.of(Color("ff5fa8"), Surf.LINEN), Surf.of(Color("fff6e8"), Surf.LINEN)]
	_parts.turned(c, PackedVector2Array([Vector2(2.9, 0.1), Vector2(2.9, 1.6)]), [Surf.of(Color("8fe0d0"), Surf.PAINTED), Surf.of(Color("fff4e0"), Surf.PAINTED)] as Array[Color], 18)
	_parts.cylinder(c + Vector3(0, 1.68, 0), 3.2, 3.2, 0.2, C_WOOD, Basis.IDENTITY, 40)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		_pole(c + Vector3(cos(a) * 2.7, 1.6, sin(a) * 2.7), c + Vector3(cos(a) * 2.7, 4.6, sin(a) * 2.7), 0.12, C_CREAM_PAINT)
	_parts.cylinder(c + Vector3(0, 3.1, 0), 1.3, 1.3, 3.0, Surf.of(Color("8fe0d0"), Surf.PAINTED), Basis.IDENTITY, 28)
	_parts.tent_roof(c + Vector3(0, 4.5, 0), 4.2, 2.0, cloth, 16, 0.7)
	_park.ice = c + Vector3(0, 6.6, 0)
	var flavours: Array[Color] = [Color("ff8fb8"), Color("7a4426"), Color("fff1c8"), Color("9fe06a"), Color("ffb02e"), Color("8fd3ff")]
	for k in 12:    # cones on the counter, waiting
		var a := yaw + lerpf(-1.25, 1.25, k / 11.0)
		var p := c + Vector3(sin(a) * 2.95, 1.8, cos(a) * 2.95)
		_parts.cylinder(p + Vector3(0, 0.32, 0), 0.19, 0.04, 0.5, Surf.of(Color("e0a050"), Surf.LINEN), Basis.IDENTITY, 12)
		_parts.ball(p + Vector3(0, 0.66, 0), Vector3.ONE * 0.23, flavours[k % 6])
		if k % 3 == 0:
			_parts.ball(p + Vector3(0, 0.96, 0), Vector3.ONE * 0.19, flavours[(k + 2) % 6])
	_toy("maehnenloewe", x * Vector3(0, 1.75, 1.95), 2.3, yaw, ToyMotion.Kind.ROCK, 0.08, 0.5)
	# Tables under parasols, guests, a queue.
	var pairs := [[C_YELLOW, Color("fff6e8")], [Color("2fb84a"), Color("fff6e8")], [Color("1f6fe0"), Color("fff6e8")]]
	for k in 3:
		var spot: Vector3 = x * [Vector3(-5.9, 0, 3.0), Vector3(5.9, 0, 3.0), Vector3(6.0, 0, -3.0)][k]
		_pole(spot, spot + Vector3(0, 4.2, 0), 0.1, C_CREAM_PAINT)
		_parts.tent_roof(spot + Vector3(0, 3.7, 0), 2.3, 1.0, [Surf.of(pairs[k][0], Surf.LINEN), Surf.of(pairs[k][1], Surf.LINEN)] as Array[Color], 10, 0.4)
		_parts.cylinder(spot + Vector3(0, 1.2, 0), 1.0, 1.0, 0.12, C_CREAM_PAINT, Basis.IDENTITY, 26)
		for j in 3:
			var a := TAU * j / 3.0 + k
			var seat: Vector3 = spot + Vector3(cos(a) * 1.7, 0, sin(a) * 1.7)
			_parts.cylinder(seat + Vector3(0, 0.35, 0), 0.45, 0.36, 0.7, pairs[k][0], Basis.IDENTITY, 18)
			_parts.ball(spot + Vector3(cos(a) * 0.55, 1.42, sin(a) * 0.55), Vector3(0.2, 0.17, 0.2), flavours[(j + k * 2) % 6])
			if j < 2:
				_toy(["baer", "schnecke", "dino", "loewe", "hase", "robbe"][k * 2 + j], seat + Vector3(0, 0.7, 0), 1.7, atan2(-cos(a), -sin(a)), ToyMotion.Kind.ROCK, 0.08, 0.4 + 0.1 * j)
	for q: Array in [["katze", 4.9, 0.0], ["loewenjunges", 6.6, 0.4]]:
		_toy(q[0], x * Vector3(q[2], 0.1, q[1]), 2.0, yaw + PI, ToyMotion.Kind.HOP, 0.25, 0.8)
	_park.balloons = x * Vector3(-3.9, 0, 5.4)

# --- Football --------------------------------------------------------------------------------------------------

func _football(at: Vector2, half: Vector2) -> void:
	for s: float in [-1.0, 0.0, 1.0]:
		_need_clear(at + Vector2(half.x * s, 0), half.y + 1.0, "football pitch")
	var c := _garden_v3(at)
	var white := Color("fbfbf6")
	for s: float in [-1.0, 1.0]:
		_parts.box(c + Vector3(0, 0.03, s * half.y), Vector3(half.x * 2.0 + 0.24, 0.05, 0.24), white)
		_parts.box(c + Vector3(s * half.x, 0.03, 0), Vector3(0.24, 0.05, half.y * 2.0), white)
		for e: float in [-1.0, 1.0]:
			_parts.box(c + Vector3(s * (half.x - 1.6), 0.03, e * 3.4), Vector3(3.2, 0.05, 0.2), white)
			_pole(c + Vector3(s * half.x, 0, e * half.y), c + Vector3(s * half.x, 2.2, e * half.y), 0.08, C_YELLOW)
			_tri(c + Vector3(s * half.x, 2.2, e * half.y), c + Vector3(s * half.x, 1.6, e * half.y), c + Vector3(s * half.x + 0.9, 1.9, e * half.y), Vector3(0, 0, 1), C_RED)
		_parts.box(c + Vector3(s * (half.x - 3.2), 0.03, 0), Vector3(0.2, 0.05, 7.0), white)
		# The goal with its net.
		var g := c + Vector3(s * half.x, 0, 0)
		var b := Vector3(s * 1.7, 0, 0)
		for e: float in [-2.6, 2.6]:
			_pole(g + Vector3(0, 0, e), g + Vector3(0, 2.7, e), 0.15, white)
			_rope(g + Vector3(0, 2.7, e), g + b + Vector3(0, 0, e), 0.07, white)
		_pole(g + Vector3(0, 2.7, -2.6), g + Vector3(0, 2.7, 2.6), 0.15, white)
		for k in 14:
			var z := lerpf(-2.6, 2.6, k / 13.0)
			_rope(g + Vector3(0, 2.7, z), g + b + Vector3(0, 0, z), 0.025, white)
		for k in 7:
			var u := k / 6.0
			_rope(g.lerp(g + b, u) + Vector3(0, 2.7 * (1.0 - u), -2.6), g.lerp(g + b, u) + Vector3(0, 2.7 * (1.0 - u), 2.6), 0.025, white)
	_parts.box(c + Vector3(0, 0.03, 0), Vector3(0.2, 0.05, half.y * 2.0), white)
	for k in 32:
		var a := TAU * k / 32.0
		var b := TAU * (k + 1) / 32.0
		_rope(c + Vector3(cos(a) * 2.4, 0.04, sin(a) * 2.4), c + Vector3(cos(b) * 2.4, 0.04, sin(b) * 2.4), 0.1, white)
	_park.pitch = Transform3D(Basis.IDENTITY, c)
	_park.pitch_half = half

func _kite(at: Vector2, up: float) -> void:
	_need_clear(at, 1.5, "kite flyer")
	_park.kites.append(Vector4(at.x, _ground, at.y, up))

# --- The song along the road --------------------------------------------------------------------------------------

## A chime bar beside the road for every note: the faster you drive, the faster it plays.
func _chimes(from: float, step: float) -> void:
	var s := from
	for note: Array in SONG:
		var i := _slice(s)
		var tone: int = note[0]
		var foot := _lawn(i, -(_edge + 1.5))
		var across := _forward(i)
		var up := Vector3.UP
		var face := Basis(across, up, across.cross(up)).orthonormalized()
		for e: float in [-1.0, 1.0]:
			_pole(foot + across * e * 0.98, foot + across * e * 0.98 + up * 3.7, 0.1, C_CREAM_PAINT)
			_parts.ball(foot + across * e * 0.98 + up * 3.75, Vector3.ONE * 0.17, NOTE_COLOR[tone])
		_pole(foot - across * 0.98 + up * 3.5, foot + across * 0.98 + up * 3.5, 0.1, C_CREAM_PAINT)
		_park.song_at.append(Transform3D(face, foot + up * 3.4))
		_park.song_notes.append(tone)
		s += step * float(note[1])
	print("the song: %d chime bars, s=%.0f to %.0f" % [SONG.size(), from, s])
