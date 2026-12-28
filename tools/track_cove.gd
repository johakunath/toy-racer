class_name TrackCove extends TrackPark
## What fills the dunes and the water of Sandburg-Strand (config "beach" -> "cove", called by
## tools/track_beach.gd): the stranded galleon with its octopus and a treasure chest, a sea serpent
## of sand, a tiki party, beach volleyball, the ice cream van with sun loungers, a galleon at sea,
## ducks and a shark in the moat. Still things go into <id>_cove.res; what moves is a CoveLife node.
## Nothing here has collision. `sand` knows how high the beach is.

static var C_STRAW := Surf.of(Color("e0b658"), Surf.LINEN)
static var C_STRAW_DARK := Surf.of(Color("c2933c"), Surf.LINEN)
static var C_BAMBOO := Surf.of(Color("d9b45c"), Surf.WOOD_Y)
static var C_BAMBOO_DARK := Surf.of(Color("a97f36"), Surf.WOOD_Y)
static var C_TOTEM := Surf.of(Color("8a5226"), Surf.WOOD_Y)
static var C_COIN := Surf.of(Color("ffcf3a"), Surf.METAL)
static var C_FIRE := Surf.of(Color("ff9a2a"), Surf.GLOW)
static var C_FIRE_TIP := Surf.of(Color("ffe27a"), Surf.GLOW)
static var C_SAND_WET := Surf.of(Color("c99a55"), Surf.SAND)
static var C_SAND_PALE := Surf.of(Color("ecc583"), Surf.SAND)
static var C_CORAL_PAINT := Surf.of(Color("ff5a3c"), Surf.PAINTED)

var sand: TrackBeach
var _cove: CoveLife

func build_cove(root: Node3D, builder: Object, id: String, c: Dictionary) -> void:
	_setup(builder)
	_root = root
	_id = id
	_length = _count * _step
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_toys = Node3D.new()
	_toys.name = "CoveToys"
	root.add_child(_toys)
	_toys.owner = root
	_cove = CoveLife.new()
	_cove.name = "CoveLife"
	_wreck(c["wreck"][0], c["wreck"][1])
	_chest(c["chest"][0], c["chest"][1])
	_serpent(c["serpent"])
	_tiki(c["tiki"][0], c["tiki"][1])
	_volleyball(c["volley"][0], c["volley"][1])
	_cafe(c["cafe"][0], c["cafe"][1])
	for kite: Vector3 in c["kites"]:
		_cove.kites.append(Vector4(kite.x, sand._h(Vector2(kite.x, kite.y)), kite.y, kite.z))
	for s: float in c["fish"]:
		var i := _slice(s)
		_cove.leaps.append(Transform3D(Basis(_right[i], Vector3.UP, _right[i].cross(Vector3.UP)), _pos[i]))
	_cove.whale_from = c["whale"][0]
	_cove.whale_to = c["whale"][1]
	for p: Vector2 in c["ducks"]:
		_cove.moat_ducks.append(Vector3(p.x, Shore.SEA_Y, p.y))
	_cove.shark_way = PackedVector3Array([Vector3(c["shark"][0].x, Shore.SEA_Y, c["shark"][0].y), Vector3(c["shark"][1].x, Shore.SEA_Y, c["shark"][1].y)])
	# The galleon that sails past out there has its own mesh: CoveLife rocks it.
	var here := _parts
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_galleon(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.5), Vector3(0, -1.6, 0)), false)
	_store("Galleon", "galleon", _parts, Transform3D(Basis(Vector3.UP, c["galleon"][1]), Vector3(c["galleon"][0].x, Shore.SEA_Y, c["galleon"][0].y)))
	_parts = here
	root.add_child(_cove)
	_cove.owner = root
	_store("CoveThings", "cove", _parts)
	print("cove: %d triangles" % _parts.triangles)

func _spot(p: Vector2, yaw: float, r: float, what: String) -> Transform3D:
	_need_clear(p, r, what)
	return sand._on_sand(p, yaw)

func _on(x: Transform3D, at: Vector3) -> Vector3:
	var p := x * at
	p.y = sand._h(Vector2(p.x, p.z)) + at.y
	return p

# --- Galleons ----------------------------------------------------------------------------------------

## A galleon, bow at +z, 17 m long before `x` scales it. The stranded one has a hole in its side
## (+x), one broken mast and a torn sail.
func _galleon(x: Transform3D, stranded: bool) -> void:
	var turn := x.basis.orthonormalized()
	var big := x.basis.get_scale().x
	var half := func(t: float, h: float) -> float: return (0.9 + 2.1 * smoothstep(0.0, 1.0, h)) * (pow(1.0 - pow(absf(t), 2.8), 0.55) if t > 0.0 else 1.0 - 0.38 * pow(-t, 3.0)) + 0.06
	var edge := func(t: float) -> float: return 3.3 + 2.2 * pow(absf(t), 2.4) + (1.4 if t < -0.45 else 0.0) * smoothstep(-0.45, -0.6, t)
	var ribs := 30
	var rows := 9
	var stripe := C_CORAL_PAINT if stranded else C_BLUE
	for s: float in [-1.0, 1.0]:
		for i in ribs:
			var t0 := lerpf(-1.0, 1.0, float(i) / ribs)
			var t1 := lerpf(-1.0, 1.0, float(i + 1) / ribs)
			for j in rows:
				if stranded and s > 0.0:      # the hole, with a ragged rim
					var ragged := 0.16 + 0.05 * sin(j * 2.6 + i)
					if absf((t0 + t1) * 0.5 - 0.22) < ragged and j > 1 and j < rows - 2 + (i % 2):
						continue
				var v: Array[Vector3] = []
				var n: Array[Vector3] = []
				for q: Array in [[t0, j], [t1, j], [t1, j + 1], [t0, j + 1]]:
					var h := float(q[1]) / rows
					var t: float = q[0]
					v.append(x * Vector3(s * float(half.call(t, h)), h * float(edge.call(t)), t * 8.4))
					n.append((turn * Vector3(s, -0.35 * (1.0 - h), pow(absf(t), 3.0) * signf(t) * 1.6)).normalized())
				var color := C_HULL if j % 2 else C_HULL_LIGHT
				if j == rows - 2:
					color = stripe
				_parts.patch(v, n, color, true)
			for top: Array in [[1.0, 0.17, C_YELLOW], [(rows - 2.0) / rows, 0.09, C_YELLOW]]:
				if stranded and s > 0.0 and float(top[0]) < 1.0:
					continue
				_rope(x * Vector3(s * float(half.call(t0, top[0])), float(top[0]) * float(edge.call(t0)) + 0.04, t0 * 8.4), x * Vector3(s * float(half.call(t1, top[0])), float(top[0]) * float(edge.call(t1)) + 0.04, t1 * 8.4), float(top[1]) * big, top[2])
	for i in 21:
		var t := lerpf(-0.9, 0.9, i / 20.0)
		if stranded and i in [12, 13, 15]:
			continue
		_parts.box(x * Vector3(0, 2.45 + (1.6 if t < -0.5 else 0.0), t * 8.4), Vector3((1.88 if t > -0.4 else 1.62) * float(half.call(t, 0.72)), 0.14, 0.74) * big, C_WOOD if i % 2 else C_WOOD_DARK, turn)
	_parts.box(x * Vector3(0, 3.2, -4.25), Vector3(4.7, 1.7, 0.2) * big, C_HULL_LIGHT, turn)
	_parts.box(x * Vector3(0, 3.1, -4.12), Vector3(1.1, 1.4, 0.12) * big, C_GREEN, turn)
	# The stern: a painted board with three lit windows and a lantern.
	var tall: float = edge.call(-1.0)
	var back := -turn.z
	for j in rows:
		var h0 := float(j) / rows
		var h1 := float(j + 1) / rows
		var w0: float = half.call(-1.0, h0)
		var w1: float = half.call(-1.0, h1)
		_parts.patch([x * Vector3(-w0, h0 * tall, -8.4), x * Vector3(w0, h0 * tall, -8.4), x * Vector3(w1, h1 * tall, -8.4), x * Vector3(-w1, h1 * tall, -8.4)] as Array[Vector3],
			[back, back, back, back] as Array[Vector3], stripe if j in [3, 7] else (C_HULL if j % 2 else C_HULL_LIGHT), true)
	var rail: float = half.call(-1.0, 1.0)
	_rope(x * Vector3(-rail, tall + 0.04, -8.4), x * Vector3(rail, tall + 0.04, -8.4), 0.17 * big, C_YELLOW)
	for k in 3:
		_parts.box(x * Vector3((k - 1) * 1.05, 0.62 * tall, -8.42), Vector3(0.8, 1.2, 0.14) * big, C_YELLOW, turn)
		_parts.box(x * Vector3((k - 1) * 1.05, 0.62 * tall, -8.47), Vector3(0.6, 1.0, 0.14) * big, Surf.of(Color("ffd880"), Surf.GLOW), turn)
	_parts.ball(x * Vector3(0, tall + 0.6, -8.4), Vector3(0.35, 0.45, 0.35) * big, Surf.of(Color("ffd880"), Surf.GLOW), turn)
	for s: float in [-1.0, 1.0]:
		for k in 5:     # portholes with little cannons of brass
			var t := -0.44 + k * 0.24
			if stranded and s > 0.0 and k > 1:
				continue
			var spot := x * Vector3(s * (float(half.call(t, 0.5)) + 0.03), 1.9, t * 8.4)
			var face := turn * _along(Vector3(s, 0.0, 0))
			_parts.cylinder(spot, 0.46 * big, 0.46 * big, 0.16 * big, C_YELLOW, face, 18)
			_parts.cylinder(spot + turn * Vector3(s * 0.3 * big, 0, 0), 0.26 * big, 0.22 * big, 0.8 * big, C_COIN, face, 16)
	var masts := [[0.9, 12.8, 3.9, 4.4], [-5.0, 10.2, 2.7, 2.9]] if not stranded else [[-4.6, 10.4, 2.8, 3.0]]
	for mast: Array in masts:
		var z: float = mast[0]
		_pole(x * Vector3(0, 1.0, z), x * Vector3(0, mast[1], z), 0.25 * big, C_POST_DARK)
		_parts.ball(x * Vector3(0, float(mast[1]) + 0.2, z), Vector3.ONE * 0.36 * big, C_YELLOW)
		var top: float = float(mast[1]) - 1.6
		for bar: Array in [[1.0, 0.0], [1.1, float(mast[3])]]:
			_pole(x * Vector3(-float(mast[2]) * float(bar[0]), top - float(bar[1]), z + 0.3), x * Vector3(float(mast[2]) * float(bar[0]), top - float(bar[1]), z + 0.3), 0.15 * big, C_POST_DARK)
		_sail(x, Vector3(0, top, z + 0.35), mast[2], mast[3])
		if stranded:
			_cove.flags.append(Transform3D(turn, x * Vector3(0, float(mast[1]) - 0.4, z)))
		for s: float in [-1.0, 1.0]:
			for k in 5:
				_rope(x * Vector3(s * 2.8, 3.4 + (1.6 if z < -4.0 else 0.0), z - 1.2 + k * 0.6), x * Vector3(s * 0.4, float(mast[1]) - 2.0, z), 0.05 * big, C_ROPE_TAN)
	if stranded:       # dark behind the hole, broken boards round it
		_parts.box(x * Vector3(0.0, 1.55, 0.22 * 8.4), Vector3(2.5, 1.7, 4.6) * big, Surf.of(Color("20120a"), Surf.SAND), turn)
		for k in 15:
			var a := TAU * k / 15.0
			var t := 0.22 + cos(a) * 0.2
			var h := clampf(0.5 + sin(a) * 0.36, 0.1, 0.9)
			var rim := Vector3(float(half.call(t, h)) + 0.05, h * float(edge.call(t)), t * 8.4)
			_pole(x * (rim + Vector3(0, sin(a) * 0.35, cos(a) * 0.35)), x * (rim + Vector3(0.35 + 0.25 * (k % 3), -sin(a) * (0.25 + 0.2 * (k % 2)), -cos(a) * 0.3)), 0.13 * big, C_CONE_WOOD if k % 2 else C_HULL_LIGHT)
	if stranded:       # the stump, and the rest of the mast over the rail down to the sand
		_pole(x * Vector3(0, 1.0, 1.2), x * Vector3(0.1, 5.2, 1.3), 0.27 * big, C_POST_DARK)
		for k in 5:
			var a := TAU * k / 5.0
			_pole(x * Vector3(0.1 + cos(a) * 0.14, 5.1, 1.3 + sin(a) * 0.14), x * Vector3(0.1 + cos(a) * 0.2, 5.6 + 0.3 * (k % 2), 1.3 + sin(a) * 0.2), 0.06 * big, C_WOOD)
	_pole(x * Vector3(0, 4.9, 7.4), x * Vector3(0, 7.0, 11.4), 0.2 * big, C_POST_DARK)
	_parts.ball(x * Vector3(0, 4.3, 8.6), Vector3(0.55, 0.7, 0.7) * big, C_COIN, turn)
	_star_at(x * Transform3D(Basis.IDENTITY, Vector3(0, 4.4, 9.35)), 0.9)

func _star_at(x: Transform3D, r: float) -> void:
	var n := x.basis.z.normalized()
	for k in 5:
		var a := PI * 0.5 + TAU * k / 5.0
		var tip := x * Vector3(cos(a) * r, sin(a) * r, 0)
		var mid := x * Vector3(0, 0, 0.22 * r)
		for s: float in [-1.0, 1.0]:
			var dent := x * Vector3(cos(a + s * TAU / 10.0) * r * 0.48, sin(a + s * TAU / 10.0) * r * 0.48, 0)
			_tri(mid, dent, tip, (n + (tip - x.origin).normalized().cross(n) * s * -0.4).normalized(), C_COIN)

func _wreck(p: Vector2, yaw: float) -> void:
	var foot := _spot(p, yaw, 9.0, "wreck")
	var x := foot * Transform3D((Basis(Vector3.BACK, -0.24) * Basis(Vector3.RIGHT, -0.07)).scaled(Vector3.ONE * 1.45), Vector3(0, -1.5, 0))
	_galleon(x, true)
	# Sand has drifted up against the hull.
	for k in 9:
		var t := (k - 4) / 4.0
		var at := _on(foot, Vector3(-3.4 + 0.8 * absf(t), -0.7, t * 11.0))
		_parts.ball(at, Vector3(3.6, 1.9, 3.0), C_SAND_PALE, foot.basis, 2)
	for k in 6:
		_parts.ball(_on(foot, Vector3(5.0 + 0.5 * sin(k * 2.0), -0.5, (k - 2.5) * 3.6)), Vector3(2.3, 0.95, 2.4), C_SAND_PALE, foot.basis, 2)
	# Planks and barrels lie about.
	for b: Array in [[7.0, -5.4, 0.5], [8.4, -3.9, 1.3], [6.2, 7.6, 2.2]]:
		_barrel(_on(foot, Vector3(b[0], 0.75, b[1])), foot.basis * Basis(Vector3.UP, b[2]) * Basis(Vector3.RIGHT, PI * 0.5 if b[2] > 1.0 else 0.0))
	for b: Array in [[8.0, 1.0, 0.4], [9.4, 3.2, 1.2], [7.4, 5.0, -0.6]]:
		_parts.box(_on(foot, Vector3(b[0], 0.14, b[1])), Vector3(0.6, 0.16, 3.2), C_HULL_LIGHT, foot.basis * Basis(Vector3.UP, b[2]) * Basis(Vector3.RIGHT, 0.05))
	_cove.octopus = Transform3D(foot.basis, x * Vector3(0.5, 2.5, 3.3))
	_cove.parrot = Transform3D(foot.basis * Basis(Vector3.UP, PI * 0.5), x * Vector3(0, 11.0, -4.6))
	_toy("dino", x * Vector3(0, 4.15, -6.4), 2.3, yaw + PI * 0.5, ToyMotion.Kind.HOP, 0.3, 0.8)
	_toy("katze", _on(foot, Vector3(8.6, 0.0, -1.6)), 2.1, yaw + 2.2, ToyMotion.Kind.NOD, 0.1, 0.5)

func _barrel(at: Vector3, turn: Basis) -> void:
	for s: float in [-1.0, 1.0]:
		_parts.cylinder(at + turn * Vector3(0, s * 0.42, 0), 0.62 if s > 0 else 0.8, 0.8 if s > 0 else 0.62, 0.84, C_HULL_LIGHT, turn, 18)
		_parts.cylinder(at + turn * Vector3(0, s * 0.45, 0), 0.79, 0.79, 0.12, C_POST_DARK, turn, 18)
	_parts.cylinder(at, 0.83, 0.83, 0.12, C_POST_DARK, turn, 18)

## The chest's lid opens in CoveLife when a kart comes near.
func _chest(p: Vector2, yaw: float) -> void:
	var x := _spot(p, yaw, 3.0, "treasure chest")
	_parts.cylinder(x.origin + Vector3(0, -0.05, 0), 3.6, 4.4, 0.7, C_SAND_WET, x.basis, 28)
	x.origin.y += 0.3
	_parts.box(x * Vector3(0, 0.9, 0), Vector3(3.6, 1.8, 2.2), C_HULL, x.basis)
	for k in 3:
		_parts.box(x * Vector3((k - 1) * 1.6, 0.92, 0), Vector3(0.28, 1.9, 2.32), C_COIN, x.basis)
	_parts.box(x * Vector3(0, 1.75, 0), Vector3(3.75, 0.18, 2.34), C_COIN, x.basis)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 90:       # a heap of coins, some spilt on the sand
		var spilt := k > 58
		var r := rng.randf_range(2.0, 3.6) if spilt else rng.randf() * 1.0
		var a := rng.randf() * TAU
		var at := Vector3(cos(a) * r * (1.0 if spilt else 1.5), 0.12 if spilt else 1.8 + 0.7 * (1.0 - r) + rng.randf() * 0.1, sin(a) * r * (1.0 if spilt else 0.85))
		_parts.cylinder(x * at, 0.24, 0.24, 0.08, C_COIN, x.basis * Basis(Vector3(1, 0, 0.4).normalized(), rng.randf_range(-0.5, 0.5)), 14)
	for gem: Array in [[-0.6, 2.35, 0.3, "e3241b"], [0.5, 2.4, 0.2, "2fb84a"], [0.0, 2.55, -0.2, "1f7fe8"], [2.6, 0.35, 1.2, "8e44d8"]]:
		_parts.ball(x * Vector3(gem[0], gem[1], gem[2]), Vector3(0.26, 0.3, 0.26), Surf.of(Color(gem[3]), Surf.CERAMIC), x.basis, 0)
	_cove.chest = x * Transform3D(Basis.IDENTITY, Vector3(0, 1.8, -1.1))

# --- The sea serpent of sand -------------------------------------------------------------------------

## Humps out of the beach along +x, the head at the far end looks back at the karts that come.
func _serpent(p: Array) -> void:
	var from: Vector2 = p[0]
	var way := Vector2.from_angle(p[1])
	var dir := Vector3(way.x, 0, way.y)
	var out := Vector3(-way.y, 0, way.x)
	for hump: Array in [[4.0, 2.4, 0.95], [12.5, 3.2, 1.25], [23.0, 3.9, 1.5]]:
		_need_clear(from + way * float(hump[0]), float(hump[1]) + float(hump[2]), "sand serpent")
		var mid := Vector3(from.x + way.x * float(hump[0]), _ground, from.y + way.y * float(hump[0]))
		var r: float = hump[1]
		var fat: float = hump[2]
		for k in 17:
			var a := lerpf(-0.25, PI + 0.25, k / 16.0)
			var at := mid + dir * cos(a) * -r + Vector3(0, sin(a) * r * 1.15 - 0.2, 0)
			var run := (dir * sin(a) + Vector3(0, cos(a) * 1.15, 0)).normalized()
			_parts.ball(at, Vector3(fat, fat, r * 0.36), C_WALL_SAND(k), _facing(run), 2)
			if k % 2 == 0 and k > 1 and k < 15:
				_scale_shell(at + (at - mid).normalized() * fat * 0.92, (at - mid).normalized(), run, fat * 0.62, k)
		for s: float in [-1.0, 1.0]:
			_parts.cylinder(mid + dir * r * s + Vector3(0, 0.05, 0), fat * 1.5, fat * 2.2, 0.6, C_SAND_WET, Basis.IDENTITY, 24)
	# Tail: a fan that sticks out of the sand.
	var tail := Vector3(from.x - way.x * 3.2, _ground, from.y - way.y * 3.2)
	for k in 7:
		var u := k / 6.0
		_parts.ball(tail - dir * u * 1.6 + Vector3(0, u * 3.0, 0), Vector3.ONE * lerpf(0.75, 0.35, u), C_WALL_SAND(k), Basis.IDENTITY, 2)
	for s: float in [-1.0, 1.0]:
		_parts.ball(tail - dir * 2.2 + out * s * 0.8 + Vector3(0, 3.7, 0), Vector3(0.95, 0.5, 0.3), C_SAND_PALE, Basis(out, Vector3.UP, out.cross(Vector3.UP)) * Basis(Vector3.BACK, s * 0.6), 2)
	# Neck and head.
	var neck := from + way * 32.5
	_need_clear(neck, 3.0, "sand serpent's head")
	var foot := Vector3(neck.x, _ground, neck.y)
	_parts.cylinder(foot + Vector3(0, 0.05, 0), 2.6, 3.6, 0.7, C_SAND_WET, Basis.IDENTITY, 28)
	var top := Vector3.ZERO
	for k in 14:
		var u := k / 13.0
		top = foot + dir * (1.6 * sin(u * PI) - 0.4 * u) + Vector3(0, u * 6.4 - 0.3, 0)
		var run := (dir * (1.6 * PI * cos(u * PI) - 0.4) + Vector3(0, 6.4, 0)).normalized()
		_parts.ball(top, Vector3(1.0, 1.0, 1.0) * lerpf(1.75, 1.25, u), C_WALL_SAND(k), _facing(run), 2)
		if k % 2 == 1:
			_scale_shell(top + dir * lerpf(1.6, 1.1, u), (dir + Vector3(0, 0.25, 0)).normalized(), run, 0.85, k)
	var face := Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z) + 0.35), top + Vector3(0, 0.9, 0))
	_parts.ball(face.origin, Vector3(1.9, 1.7, 1.9), C_SAND_PALE, face.basis, 3)
	_parts.ball(face * Vector3(0, -0.45, 1.75), Vector3(1.6, 1.0, 1.5), C_SAND_PALE, face.basis, 3)
	for s: float in [-1.0, 1.0]:
		_parts.ball(face * Vector3(s * 0.55, 0.15, 3.05), Vector3(0.2, 0.16, 0.12), C_SAND_WET, face.basis)
		_parts.ball(face * Vector3(s * 0.95, 1.35, 0.95), Vector3.ONE * 0.62, Color("fffaf0"), face.basis, 2)
		_parts.ball(face * Vector3(s * 0.9, 1.4, 1.42), Vector3(0.32, 0.38, 0.2), Color("1c1d24"), face.basis, 2)
		_parts.ball(face * Vector3(s * 0.8, 1.55, 1.58), Vector3.ONE * 0.1, Color("ffffff"))
		_parts.ball(face * Vector3(s * 1.35, -0.35, 2.05), Vector3(0.36, 0.26, 0.2), Surf.of(Color("ff9d8a"), Surf.SAND), face.basis, 2)
		sand._scallop(Transform3D(face.basis * Basis(Vector3.BACK, -s * 0.9), face * Vector3(s * 1.7, 0.6, -0.3)), 1.3, TrackBeach.C_SHELL_PINK)
	var before := Vector3.ZERO
	for k in 13:
		var a := lerpf(-1.0, 1.0, k / 12.0)
		var q := face * Vector3(sin(a) * 1.35, -0.55 - 0.35 * cos(a), 1.75 + 1.42 * cos(a))
		if k:
			_tube(_parts, before, q, 0.09, Color("8a4a2a"))
		before = q
	# A pail as a hat, and the two who built it.
	_bucket_hat(face * Vector3(0.1, 1.6, -0.35), face.basis * Basis(Vector3.BACK, 0.18))
	_toy("hase", _on(Transform3D(Basis.IDENTITY, foot), Vector3(0, 0, 0) - dir * 4.6 - out * 2.0), 2.2, atan2(dir.x, dir.z), ToyMotion.Kind.HOP, 0.35, 0.8)
	_toy("schnecke", _on(Transform3D(Basis.IDENTITY, foot), dir * 4.6 + out * 1.4), 2.1, atan2(-dir.x, -dir.z), ToyMotion.Kind.ROCK, 0.08, 0.5)
	sand._spade(_on(Transform3D(Basis.IDENTITY, foot), dir * 4.0 - out * 2.4), Color("ff5a3c"))

func C_WALL_SAND(k: int) -> Color:
	return TrackBeach.C_WALL if k % 2 else C_SAND_PALE

static func _facing(run: Vector3) -> Basis:
	var side := run.cross(Vector3.UP if absf(run.y) < 0.95 else Vector3.RIGHT).normalized()
	return Basis(side, run.cross(side), run)

## A shell stuck on as a scale of the back.
func _scale_shell(at: Vector3, up: Vector3, run: Vector3, r: float, k: int) -> void:
	var side := up.cross(run).normalized()
	var color: Color = [TrackBeach.C_SHELL_PINK, TrackBeach.C_SHELL, Surf.of(Color("7fd6d0"), Surf.CERAMIC)][(k / 2) % 3]
	for q in 5:
		var a := (q - 2) * 0.42
		var ray := (up * cos(a) + side * sin(a)).normalized()
		_parts.ball(at + ray * r * 0.5, Vector3(r * 0.2, r * 0.62, r * 0.16), color, Basis(ray.cross(run), ray, run))

func _bucket_hat(at: Vector3, turn: Basis) -> void:
	_parts.turned(at, PackedVector2Array([Vector2(1.05, 0.0), Vector2(1.0, 0.12), Vector2(0.72, 1.6), Vector2(0.05, 1.65)]), [C_RED] as Array[Color], 24, true)
	_parts.cylinder(at + Vector3(0, 0.08, 0), 1.12, 1.12, 0.18, C_YELLOW, Basis.IDENTITY, 24)
	_star_at(Transform3D(turn, at + turn * Vector3(0, 0.8, 0.95)), 0.42)

# --- Tiki party --------------------------------------------------------------------------------------

func _tiki(p: Vector2, yaw: float) -> void:
	var x := _spot(p, yaw, 9.0, "tiki party")
	# The bar: bamboo posts, two roofs of straw, a counter of canes with coconuts on it.
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var foot := x * Vector3(cos(a) * 2.9, 0, sin(a) * 2.9)
		for q in 4:
			_parts.cylinder(foot + Vector3(0, 0.6 + q * 1.15, 0), 0.19, 0.19, 1.1, C_BAMBOO, Basis.IDENTITY, 12)
			_parts.cylinder(foot + Vector3(0, 1.17 + q * 1.15, 0), 0.23, 0.23, 0.1, C_BAMBOO_DARK, Basis.IDENTITY, 12)
	_parts.tent_roof(x * Vector3(0, 4.7, 0), 4.6, 2.2, [C_STRAW, C_STRAW_DARK] as Array[Color], 30, 1.2)
	_parts.tent_roof(x * Vector3(0, 6.3, 0), 2.6, 2.0, [C_STRAW_DARK, C_STRAW] as Array[Color], 22, 0.9)
	for k in 34:
		var a := TAU * (k + 0.5) / 34.0
		if absf(angle_difference(a, -PI * 0.5)) < 0.5:
			continue        # the way in
		_parts.cylinder(x * Vector3(cos(a) * 2.6, 0.75, sin(a) * 2.6), 0.23, 0.23, 1.5, C_BAMBOO if k % 2 else C_BAMBOO_DARK, Basis.IDENTITY, 10)
	_parts.turned(x * Vector3(0, 1.5, 0), PackedVector2Array([Vector2(2.1, 0.0), Vector2(3.05, 0.0), Vector2(3.05, 0.2), Vector2(2.1, 0.2)]), [C_WOOD] as Array[Color], 30, true)
	for k in 5:
		var a := PI * 0.5 + (k - 2) * 0.55
		var at := x * Vector3(cos(a) * 2.65, 1.95, sin(a) * 2.65)
		_parts.ball(at, Vector3.ONE * 0.3, Surf.of(Color("7a4a26"), Surf.PLUSH))
		_parts.cylinder(at + Vector3(0, 0.22, 0), 0.24, 0.24, 0.08, Color("fffaf0"), Basis.IDENTITY, 16)
		_rope(at + Vector3(0, 0.2, 0), at + Vector3(0.15, 0.85, 0.05), 0.04, [C_RED, C_BLUE, C_YELLOW][k % 3])
		_parts.tent_roof(at + Vector3(-0.12, 0.6, 0), 0.3, 0.16, [C_CORAL_PAINT, C_CREAM_PAINT] as Array[Color], 6, 0.04)
	_toy("loewe", x * Vector3(0, 0.55, 0.2), 2.4, yaw, ToyMotion.Kind.ROCK, 0.09, 0.8)
	# Torches in a ring, two laughing totems at the front.
	for k in 7:
		var a := PI * 0.5 + (k - 3) * 0.78
		if k == 3:
			continue
		var at := _on(x, Vector3(cos(a) * 9.0, 0, sin(a) * 9.0))
		_parts.cylinder(at + Vector3(0, 1.5, 0), 0.1, 0.13, 3.2, C_BAMBOO, Basis.IDENTITY, 10)
		_parts.cylinder(at + Vector3(0, 3.2, 0), 0.34, 0.16, 0.6, C_BAMBOO_DARK, Basis.IDENTITY, 14)
		_cove.torches.append(at + Vector3(0, 3.5, 0))
	for s: float in [-1.0, 1.0]:
		_totem(Transform3D(x.basis * Basis(Vector3.UP, -s * 0.2), _on(x, Vector3(s * 5.6, 0, 6.2))), s)
	_garland(x * Vector3(-5.6, 5.2, 6.2), x * Vector3(5.6, 5.2, 6.2))
	# Drums; the bear plays them in CoveLife.
	for k in 3:
		var at := _on(x, Vector3(-6.0 + k * 1.3, 0, 0.6 + 0.4 * absf(k - 1.0)))
		var h := [1.5, 1.2, 1.35][k] as float
		_parts.cylinder(at + Vector3(0, h * 0.5, 0), 0.55, 0.42, h, [C_CORAL_PAINT, C_YELLOW, C_GREEN][k], Basis.IDENTITY, 20)
		_parts.cylinder(at + Vector3(0, h, 0), 0.6, 0.6, 0.12, C_CREAM_PAINT, Basis.IDENTITY, 20)
	_cove.drummer = Transform3D(x.basis, _on(x, Vector3(-4.7, 0, -0.9)))
	_cove.dance = Transform3D(x.basis, x.origin)
	_cove.limbo = Transform3D(x.basis * Basis(Vector3.UP, -0.5), _on(x, Vector3(6.4, 0, 1.2)))
	for s: float in [-1.0, 1.0]:
		var post := _cove.limbo * Vector3(s * 1.7, 0, 0)
		_parts.cylinder(post + Vector3(0, 1.5, 0), 0.11, 0.13, 3.0, C_BAMBOO, Basis.IDENTITY, 10)
		_parts.ball(post + Vector3(0, 3.1, 0), Vector3.ONE * 0.22, C_CORAL_PAINT)
	_pole(_cove.limbo * Vector3(-2.1, 1.75, 0), _cove.limbo * Vector3(2.1, 1.75, 0), 0.08, C_RED)

func _totem(x: Transform3D, s: float) -> void:
	var paint := [Color("ff7412"), Color("14b8c8")] if s > 0 else [Color("35b56a"), Color("ff5fa8")]
	for k in 2:
		var y := 0.95 + k * 2.0
		var c := Surf.of(paint[k], Surf.PAINTED)
		_parts.cylinder(x * Vector3(0, y, 0), 0.95, 1.0, 1.9, C_TOTEM, x.basis, 22)
		_parts.cylinder(x * Vector3(0, y + 0.98, 0), 1.08, 1.08, 0.2, c, x.basis, 22)
		for e: float in [-1.0, 1.0]:
			_parts.ball(x * Vector3(e * 0.4, y + 0.38, 0.86), Vector3(0.32, 0.34, 0.16), C_CREAM_PAINT, x.basis * Basis(Vector3.UP, e * 0.4), 2)
			_parts.ball(x * Vector3(e * 0.38, y + 0.36, 1.0), Vector3(0.14, 0.17, 0.08), Color("1c1d24"), x.basis)
			_parts.ball(x * Vector3(e * 0.42, y + 0.78, 0.86), Vector3(0.36, 0.1, 0.14), c, x.basis * Basis(Vector3.BACK, e * 0.3))
			_parts.ball(x * Vector3(e * 1.05, y + 0.1, 0.1), Vector3(0.18, 0.4, 0.26), c, x.basis)
		_parts.ball(x * Vector3(0, y + 0.05, 1.05), Vector3(0.2, 0.3, 0.22), c, x.basis)
		_parts.box(x * Vector3(0, y - 0.45, 0.93), Vector3(1.05, 0.42, 0.2), Color("4a1c12"), x.basis)
		for q in 4:
			_parts.box(x * Vector3((q - 1.5) * 0.24, y - 0.34 - 0.2 * (q % 2), 1.0), Vector3(0.2, 0.2, 0.14), C_CREAM_PAINT, x.basis)
	for q in 7:      # a crown of feathers
		var a := (q - 3) * 0.32
		_parts.ball(x * Vector3(sin(a) * 1.0, 4.1 + cos(a) * 0.7, 0), Vector3(0.2, 0.75, 0.1), Surf.of(CRAYONS[q], Surf.PAINTED), x.basis * Basis(Vector3.BACK, -a))

## Flowers on a line between the totems.
func _garland(a: Vector3, b: Vector3) -> void:
	_sag(a, b, 0.04, 1.2, C_GREEN, 10)
	for k in 13:
		var u := (k + 0.5) / 13.0
		var at := a.lerp(b, u) - Vector3(0, 4.0 * 1.2 * u * (1.0 - u) + 0.12, 0)
		var c := Surf.of(CRAYONS[[0, 2, 7, 1, 6][k % 5]], Surf.PLUSH)
		for q in 5:
			var t := TAU * q / 5.0
			_parts.ball(at + Vector3(cos(t), sin(t), 0) * 0.17, Vector3(0.14, 0.14, 0.09), c, Basis.IDENTITY, 0)
		_parts.ball(at + Vector3(0, 0, 0.06), Vector3.ONE * 0.1, C_YELLOW, Basis.IDENTITY, 0)

# --- Volleyball, ice cream van ---------------------------------------------------------------------------

func _volleyball(p: Vector2, yaw: float) -> void:
	var x := _spot(p, yaw, 8.0, "volleyball court")
	var h := Vector2(8.0, 4.4)
	for s: float in [-1.0, 1.0]:
		_rope(_on(x, Vector3(-h.x, 0.08, s * h.y)), _on(x, Vector3(h.x, 0.08, s * h.y)), 0.1, C_BLUE)
		_rope(_on(x, Vector3(s * h.x, 0.08, -h.y)), _on(x, Vector3(s * h.x, 0.08, h.y)), 0.1, C_BLUE)
		_parts.cylinder(x * Vector3(0, 1.9, s * 5.0), 0.16, 0.18, 4.4, C_YELLOW, Basis.IDENTITY, 14)
		_parts.ball(x * Vector3(0, 4.2, s * 5.0), Vector3.ONE * 0.26, C_CORAL_PAINT)
	for y: float in [2.3, 3.8]:
		_rope(x * Vector3(0, y, -5.0), x * Vector3(0, y, 5.0), 0.09, C_CREAM_PAINT)
	for k in 19:
		_rope(x * Vector3(0, 2.3, -4.75 + k * 0.528), x * Vector3(0, 3.8, -4.75 + k * 0.528), 0.03, C_CREAM_PAINT)
	for k in 3:
		_rope(x * Vector3(0, 2.68 + k * 0.38, -5.0), x * Vector3(0, 2.68 + k * 0.38, 5.0), 0.03, C_CREAM_PAINT)
	_cove.pitch = x
	_cove.pitch_half = h
	for k in 3:       # those who watch have a towel each
		var at := x * Vector3(-4.4 + k * 4.4, 0, -7.4)
		sand._towel(Vector2(at.x, at.z), yaw + 0.1 * (k - 1), [Color("ff8a1e"), Color("1fa3d8"), Color("ff6fa3")][k])
	_toy("maehnenloewe", _on(x, Vector3(-4.4, 0.12, -7.4)), 2.2, yaw, ToyMotion.Kind.HOP, 0.3, 0.9)
	_toy("robbe", _on(x, Vector3(0, 0.12, -7.4)), 1.9, yaw, ToyMotion.Kind.NOD, 0.12, 0.7)
	_toy("elch", _on(x, Vector3(4.4, 0.12, -7.4)), 2.3, yaw, ToyMotion.Kind.HOP, 0.35, 0.8)

func _cafe(p: Vector2, yaw: float) -> void:
	var x := _spot(p, yaw, 7.0, "ice cream van")
	var van := (load("res://assets/models/rescue/icevan.glb") as PackedScene).instantiate() as Node3D
	van.name = "IceVan"
	van.transform = Transform3D(x.basis.scaled(Vector3.ONE * 1.25), x.origin + Vector3(0, -0.55, 0))
	_toys.add_child(van)
	van.owner = _toys.owner
	for k in 3:
		var at := Vector3(6.0 + 0.6 * k, 0, -5.5 + k * 5.2)
		var foot := _on(x, at)
		_parts.cylinder(foot + Vector3(0, 2.0, 0), 0.1, 0.12, 4.4, C_CREAM_PAINT, Basis(Vector3.RIGHT, 0.08), 12)
		var cloth: Array[Color] = []
		cloth.assign([[C_CORAL_PAINT, C_CREAM_PAINT], [C_YELLOW, C_BLUE], [C_GREEN, C_CREAM_PAINT]][k])
		_parts.tent_roof(foot + Vector3(0, 3.7, 0.3), 2.5, 1.1, cloth, 12, 0.45)
		_lounger(Transform3D(x.basis * Basis(Vector3.UP, -PI * 0.5 + 0.15 * (k - 1)), _on(x, at + Vector3(0.2, 0, 1.6))), CRAYONS[k * 2])
		_toy(["schnecke", "baer", "loewenjunges"][k], _on(x, at + Vector3(0.0, 0.75, 1.6)), 1.9, yaw - PI * 0.5, ToyMotion.Kind.ROCK, 0.06, 0.4)
	_toy("hase", _on(x, Vector3(4.0, 0, 0.4)), 2.1, yaw - PI * 0.5, ToyMotion.Kind.HOP, 0.4, 1.0)

func _lounger(x: Transform3D, color: Color) -> void:
	var cloth := Surf.of(color, Surf.LINEN)
	for k in 7:
		_parts.box(x * Vector3(0, 0.62, -0.9 + k * 0.42), Vector3(1.5, 0.12, 0.4), cloth if k % 2 else C_CREAM_PAINT, x.basis)
	for k in 5:
		_parts.box(x * Vector3(0, 0.75 + k * 0.33, -1.25 - k * 0.2), Vector3(1.5, 0.12, 0.38), cloth if k % 2 else C_CREAM_PAINT, x.basis * Basis(Vector3.RIGHT, 1.03))
	for s: float in [-0.82, 0.82]:
		_rope(x * Vector3(s, 0.6, -1.2), x * Vector3(s, 0.6, 1.8), 0.08, C_WOOD)
		_rope(x * Vector3(s, 0.6, -1.2), x * Vector3(s, 2.2, -2.2), 0.08, C_WOOD)
		for z: float in [-0.8, 1.5]:
			_rope(x * Vector3(s, 0.6, z), x * Vector3(s, -0.1, z), 0.08, C_WOOD)
