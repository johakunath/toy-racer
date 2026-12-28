class_name TrackFair extends TrackPlay
## The fairground of the Riesenrunde, called by tools/build_round_track.gd when a track's config has
## "fair": the stands of the Ferris wheel and the swing carousel, the dragon coaster's rails, the circus
## tent, booths and garlands over the road (<id>_fair.res). What turns and flies is a FairLife node.
## No collision anywhere: the karts stay between the track's own walls.
##
## "fair": {"wheel": [middle, yaw], "carousel": middle, "chairs": middle, "tent": [middle, yaw of its door],
##   "coaster": [Vector3 ...] (closed line of the rails, first point = station), "booths": [[s, side, out, kind] ...],
##   "garlands": [s ...], "props": [[model, middle, size, yaw] ...], "balloons": [Vector4(x, y, z, size) ...]}

static var C_RED_CLOTH := Surf.of(Color("e3242b"), Surf.LINEN)
static var C_CANVAS := Surf.of(Color("fff4dc"), Surf.LINEN)
static var C_WHITE_PAINT := Surf.of(Color("f4f1ea"), Surf.PAINTED)
static var C_RED_PAINT := Surf.of(Color("e3242b"), Surf.PAINTED)
static var C_BLUE_PAINT := Surf.of(Color("2a7de1"), Surf.PAINTED)
static var C_GOLD_PAINT := Surf.of(Color("ffbf1f"), Surf.PAINTED)
static var C_PLUM := Surf.of(Color("7a3fc0"), Surf.PAINTED)
static var C_PLATE := Surf.of(Color("cdb79a"), Surf.COBBLE)
const CLOTHS: Array = [["e3242b", "fff4dc"], ["2a7de1", "fff4dc"], ["2fae5a", "fff4dc"], ["ff8a1e", "fff4dc"], ["8a4fd8", "ffe9a8"]]
const BULBS: Array[Color] = [Color("ffd23c"), Color("ff5f8a"), Color("4fc3f7"), Color("7dff8a")]
const RAIL_STEP := 0.5

var _fair: FairLife

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	if not cfg.has("fair"):
		return
	var fair := TrackFair.new()
	fair._setup(builder)
	fair._build(root, cfg)

## Where no tree may stand: [middle, radius] like "bare", but grass still grows there.
static func no_trees(cfg: Dictionary) -> Array:
	var spots := []
	if cfg.has("fair"):
		var f: Dictionary = cfg["fair"]
		spots.append_array([[f["wheel"][0], 19.0], [f["carousel"], 12.0], [f["chairs"], 13.0], [f["tent"][0], 18.0]])
		for p in rails(f["coaster"]):
			if spots.is_empty() or (spots[-1][0] as Vector2).distance_to(Vector2(p.x, p.z)) > 3.0:
				spots.append([Vector2(p.x, p.z), 4.5])
		for prop: Array in f["props"]:
			spots.append([prop[1], 4.0])
		if f.has("rides"):
			spots.append_array(TrackRides.ride_spots(cfg))
	return spots

func _build(root: Node3D, cfg: Dictionary) -> void:
	var f: Dictionary = cfg["fair"]
	_length = _count * _step
	_parts = ToyParts.new(0.4, 0.5)
	_parts.thrifty = true
	_fair = FairLife.new()
	_fair.name = "FairLife"
	var wheel: Vector2 = f["wheel"][0]
	_fair.wheel = Transform3D(Basis(Vector3.UP, float(f["wheel"][1])), Vector3(wheel.x, _ground + FairLife.WHEEL_R + 4.4, wheel.y))
	_wheel_stand(_fair.wheel)
	_fair.carousel = _plate(f["carousel"], 9.0, "The carousel")
	_fair.chairs = _plate(f["chairs"], 7.0, "The swing carousel")
	_tent(f["tent"][0], float(f["tent"][1]))
	_coaster(f["coaster"])
	for booth: Array in f["booths"]:
		_booth(root, float(booth[0]), float(booth[1]), float(booth[2]), String(booth[3]))
	for k in (f["garlands"] as Array).size():
		_garland(float(f["garlands"][k]), k)
	for prop: Array in f["props"]:
		_need_clear(prop[1], float(prop[2]) * 1.4, prop[0])
		_model(root, prop[0], Vector3(prop[1].x, _ground, prop[1].y), float(prop[3]), float(prop[2]))
	for b: Vector4 in f["balloons"]:
		_fair.balloons.append(b)
	if f.has("rides"):
		TrackRides.add_rides(root, _b, cfg["id"], f["rides"], cfg["points"])
	root.add_child(_fair)
	_fair.owner = root
	var path := "res://scenes/tracks/%s_fair.res" % cfg["id"]
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "Fair"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	print("fair: rails %.0f m, %d booths" % [_fair.rail.size() * RAIL_STEP, (f["booths"] as Array).size()])

func _model(root: Node3D, id: String, at: Vector3, yaw: float, size: float) -> void:
	var node := (load("res://assets/models/fair/%s.glb" % id) as PackedScene).instantiate() as Node3D
	node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	root.add_child(node)
	node.name = "Fair_%s_%d" % [id, node.get_index()]
	node.owner = root

func _plate(p: Vector2, r: float, what: String) -> Vector3:
	_need_clear(p, r, what)
	var at := Vector3(p.x, _ground, p.y)
	_parts.cylinder(at + Vector3(0, 0.02, 0), r + 1.2, r + 1.3, 0.16, C_PLATE, Basis.IDENTITY, 48)
	return at

func _bulb(at: Vector3, k: int, r := 0.16, parts: ToyParts = null) -> void:
	(parts if parts else _parts).ball(at, Vector3.ONE * r, Surf.of(BULBS[k % BULBS.size()], Surf.GLOW))

## Two A-frames that hold the wheel's axle, and a stage below it.
func _wheel_stand(x: Transform3D) -> void:
	var foot := Vector3(x.origin.x, _ground, x.origin.z)
	_need_clear(Vector2(foot.x, foot.z), 6.0, "The Ferris wheel")
	_parts.cylinder(foot + Vector3(0, 0.02, 0), 12.5, 12.7, 0.16, C_PLATE, Basis.IDENTITY, 56)
	for e: float in [-1.0, 1.0]:
		var hub := x * Vector3(0, 0, e * 3.0)
		for s: float in [-1.0, 1.0]:
			var low := x * Vector3(s * 8.4, 0, e * 4.8)
			low.y = _ground
			_pole(low, hub, 0.42, C_WHITE_PAINT)
			_parts.cylinder(low + Vector3(0, 0.3, 0), 0.8, 1.0, 0.6, C_BLUE_PAINT, Basis.IDENTITY, 20)
			for q in 9:
				_bulb(low.lerp(hub, 0.08 + q * 0.1) + x.basis.z * e * 0.45, q, 0.17)
		var a := x * Vector3(-8.4, 0, e * 4.8)
		var b := x * Vector3(8.4, 0, e * 4.8)
		a.y = _ground
		b.y = _ground
		_pole(a.lerp(hub, 0.42), b.lerp(hub, 0.42), 0.26, C_RED_PAINT)
		_parts.cylinder(hub, 1.25, 1.25, 0.7, C_RED_PAINT, x.basis * Basis(Vector3.RIGHT, PI * 0.5), 32)
		_star_face(hub + x.basis.z * e * 0.4, x.basis * Basis(Vector3.UP, 0.0 if e > 0.0 else PI), 1.0)
	_parts.box(foot + Vector3(0, 0.45, 0), Vector3(9.0, 0.7, 5.0), C_BLUE_PAINT, x.basis)
	_parts.box(foot + Vector3(0, 0.84, 0), Vector3(9.3, 0.12, 5.3), C_WHITE_PAINT, x.basis)
	for e: float in [-1.0, 1.0]:
		for q in 3:
			_parts.box(foot + x.basis * Vector3(e * (4.9 + q * 0.6), 0.5 - q * 0.18, 0), Vector3(0.7, 0.36, 3.0), C_WHITE_PAINT, x.basis)

func _star_face(at: Vector3, frame: Basis, r: float) -> void:
	for k in 5:
		var a := PI * 0.5 + TAU * k / 5.0
		var tip := at + frame * Vector3(cos(a), sin(a), 0) * r
		var l := at + frame * Vector3(cos(a + TAU / 10.0), sin(a + TAU / 10.0), 0) * r * 0.45
		var q := at + frame * Vector3(cos(a - TAU / 10.0), sin(a - TAU / 10.0), 0) * r * 0.45
		var mid := at + frame.z * 0.15
		_tri(mid, l, tip, frame.z, C_GOLD_PAINT)
		_tri(mid, tip, q, frame.z, C_GOLD_PAINT)

# --- Circus ----------------------------------------------------------------------------------

func _tent(p: Vector2, yaw: float) -> void:
	var at := _plate(p, 14.5, "The circus tent")
	var cloth: Array[Color] = [C_RED_CLOTH, C_CANVAS]
	_parts.turned(at, PackedVector2Array([Vector2(12.8, 0.1), Vector2(12.5, 5.2)]), cloth, 24)
	_parts.tent_roof(at + Vector3(0, 5.2, 0), 14.0, 8.2, cloth, 24, 1.1)
	# A small tent sits on the big one, with a flag.
	_parts.turned(at, PackedVector2Array([Vector2(3.4, 9.2), Vector2(3.2, 12.2)]), cloth, 12)
	_parts.tent_roof(at + Vector3(0, 12.0, 0), 3.9, 3.6, cloth, 12, 0.7)
	_pole(at + Vector3(0, 15.4, 0), at + Vector3(0, 19.0, 0), 0.11, C_GOLD_PAINT)
	_pennant(at + Vector3(0, 18.2, 0), Vector3(0, 0.75, 0), Vector3(2.6, 0, 0.4), Vector3(0, 0, 1), Surf.of(Color("ffc21e"), Surf.LINEN))
	for k in 24:
		var a := TAU * (k + 0.5) / 24.0
		_bulb(at + Vector3(cos(a) * 14.1, 5.4, sin(a) * 14.1), k, 0.24)
	for k in 12:
		var a := TAU * k / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		_pole(at + out * 13.7, at + out * 13.7 + Vector3(0, 5.3, 0), 0.16, C_GOLD_PAINT)
		_rope(at + out * 13.8 + Vector3(0, 5.2, 0), at + out * 16.6 + Vector3(0, 0.1, 0), 0.06, C_CANVAS)
		_parts.cylinder(at + out * 16.6 + Vector3(0, 0.25, 0), 0.08, 0.12, 0.6, C_RED_PAINT)
	# The door: a dark opening, curtains tied to its sides, a golden arch with a star.
	var frame := Basis(Vector3.UP, yaw)
	var door := at + frame * Vector3(0, 0, 12.75)
	_parts.box(door + Vector3(0, 2.2, 0), Vector3(4.6, 4.2, 0.5), Surf.of(Color("2a1538"), Surf.LINEN), frame)
	for e: float in [-1.0, 1.0]:
		for q in 5:
			var top := door + frame * Vector3(e * (0.25 + q * 0.5), 4.25, 0.42)
			var tied := door + frame * Vector3(e * (1.75 + q * 0.14), 2.0, 0.5)
			var low := door + frame * Vector3(e * (1.5 + q * 0.24), 0.15, 0.46)
			_pole(top, tied, 0.27, C_PLUM)
			_pole(tied, low, 0.27, C_PLUM)
		_pole(door + frame * Vector3(e * 2.75, 0, 0.5), door + frame * Vector3(e * 2.75, 4.6, 0.5), 0.26, C_GOLD_PAINT)
	_pole(door + frame * Vector3(-2.75, 4.6, 0.5), door + frame * Vector3(2.75, 4.6, 0.5), 0.34, C_GOLD_PAINT)
	_star_face(door + frame * Vector3(0, 5.7, 1.75), frame, 1.3)

# --- Dragon coaster ----------------------------------------------------------------------------

## The closed line of the rails: one point every RAIL_STEP metres.
static func rails(corners: Array) -> PackedVector3Array:
	var n := corners.size()
	var fine := PackedVector3Array()
	for i in n:
		var a: Vector3 = corners[(i - 1 + n) % n]
		var b: Vector3 = corners[i]
		var c: Vector3 = corners[(i + 1) % n]
		var d: Vector3 = corners[(i + 2) % n]
		for k in 40:
			var t := k / 40.0
			fine.append(0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t))
	fine.append(fine[0])
	var out := PackedVector3Array()
	var left := 0.0
	for i in fine.size() - 1:
		var long := fine[i].distance_to(fine[i + 1])
		while left < long:
			out.append(fine[i].lerp(fine[i + 1], left / long))
			left += RAIL_STEP
		left -= long
	return out

func _coaster(corners: Array) -> void:
	var line := rails(corners)
	var n := line.size()
	for i in n:
		line[i].y += _ground
	# Lean into the bends.
	var ups := PackedVector3Array()
	for i in n:
		var bend := (line[(i + 6) % n] + line[(i - 6 + n) % n] - 2.0 * line[i]) / pow(6.0 * RAIL_STEP, 2.0)
		bend.y = 0.0
		ups.append((Vector3.UP * 9.8 + bend * 55.0).normalized())
	for turn in 6:
		var soft := ups.duplicate()
		for i in n:
			soft[i] = (ups[(i + 2) % n] + ups[i] * 2.0 + ups[(i - 2 + n) % n]).normalized()
		ups = soft
	_fair.rail = line
	_fair.rail_ups = ups
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var spine := PackedVector3Array()
	for i in n:
		var side := _rail_side(line, ups, i)
		left.append(line[i] - side * 0.85)
		right.append(line[i] + side * 0.85)
		spine.append(line[i] - ups[i] * 0.75)
		if i % 4 == 0:
			for e: float in [-1.0, 1.0]:
				_rope(line[i] + side * e * 0.85, line[i] - ups[i] * 0.75, 0.08, C_WHITE_PAINT)
			_rope(line[i] - side * 0.85, line[i] + side * 0.85, 0.08, C_WHITE_PAINT)
	_sweep(left, 0.12, C_RED_PAINT)
	_sweep(right, 0.12, C_RED_PAINT)
	_sweep(spine, 0.26, C_GOLD_PAINT)
	# Posts where neither the road nor another piece of rail is below; the rails must fly high over the road.
	var last := -99
	for i in n:
		var p := line[i]
		var near: float = _b.call("_distance_to_line", p)
		if near < _half + 2.0:
			var road: int = 0
			for j in range(0, _count, 3):
				if Vector2(_pos[j].x - p.x, _pos[j].z - p.z).length_squared() < Vector2(_pos[road].x - p.x, _pos[road].z - p.z).length_squared():
					road = j
			if p.y - _pos[road].y < 5.6:
				push_error("The coaster hangs only %.1f m over the road at %s" % [p.y - _pos[road].y, p])
				_b.set("_problems", int(_b.get("_problems")) + 1)
		if i - last < 13 or p.y - _ground < 1.4 or not _b.call("_is_clear", p, 0.8):
			continue
		var free := true
		for j in range(0, n, 2):
			if line[j].y < p.y - 1.5 and Vector2(line[j].x - p.x, line[j].z - p.z).length() < 1.9:
				free = false
		if not free:
			continue
		last = i
		var foot := Vector3(spine[i].x, _ground, spine[i].z)
		_pole(foot, spine[i], 0.24, C_BLUE_PAINT)
		_parts.cylinder(foot + Vector3(0, 0.12, 0), 0.5, 0.7, 0.3, C_WHITE_PAINT, Basis.IDENTITY, 16)
	# The station: a platform beside the first metres, with a striped roof.
	var mid := 0
	var dir := (line[2] - line[n - 2]).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var frame := Basis(side, Vector3.UP, -dir)
	var at := line[mid] + side * 3.4
	var high := line[mid].y - _ground + 0.35
	at.y = _ground + high * 0.5
	_need_clear(Vector2(at.x, at.z), 8.0, "The coaster's station")
	_parts.box(at, Vector3(3.6, high, 15.0), C_BLUE_PAINT, frame)
	_parts.box(at + Vector3(0, high * 0.5 + 0.05, 0), Vector3(3.8, 0.12, 15.2), C_WHITE_PAINT, frame)
	for z: float in [-6.6, 0.0, 6.6]:
		var post := at + frame * Vector3(1.4, 0, z)
		_pole(post, Vector3(post.x, _ground + high + 4.4, post.z), 0.16, C_GOLD_PAINT)
	for k in 10:   # the awning reaches over the rails
		var z := -7.5 + k * 1.5
		var color := C_RED_CLOTH if k % 2 == 0 else C_CANVAS
		var up := Vector3(0, high * 0.5, 0)
		_parts.patch([at + up + frame * Vector3(2.0, 4.4, z), at + up + frame * Vector3(2.0, 4.4, z + 1.5), at + up + frame * Vector3(-5.4, 5.4, z + 1.5), at + up + frame * Vector3(-5.4, 5.4, z)] as Array[Vector3],
			[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP] as Array[Vector3], color, true)
		_bulb(at + up + frame * Vector3(-5.4, 5.3, z + 0.75), k, 0.2)
	for z: float in [-7.0, 7.0]:
		var post := line[mid] + frame * Vector3(-1.9, 0, z)
		_pole(Vector3(post.x, _ground, post.z), Vector3(post.x, _ground + high + 5.4, post.z), 0.16, C_GOLD_PAINT)

func _rail_side(line: PackedVector3Array, ups: PackedVector3Array, i: int) -> Vector3:
	var n := line.size()
	return (line[(i + 1) % n] - line[(i - 1 + n) % n]).cross(ups[i]).normalized()

## A closed pipe through all points.
func _sweep(line: PackedVector3Array, r: float, color: Color) -> void:
	var n := line.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var ids := PackedInt32Array()
	for i in n + 1:
		var k := i % n
		var dir := (line[(k + 1) % n] - line[(k - 1 + n) % n]).normalized()
		var x := dir.cross(Vector3.UP).normalized()
		var y := x.cross(dir)
		for q in 7:
			var a := TAU * q / 6.0
			var out := x * cos(a) + y * sin(a)
			verts.append(line[k] + out * r)
			normals.append(out)
	for i in n:
		for q in 6:
			var a := i * 7 + q
			ids.append_array([a, a + 1, a + 8, a, a + 8, a + 7])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = ids
	_parts.add(arrays, Transform3D.IDENTITY, color)

# --- Booths and garlands -------------------------------------------------------------------------

## A little stand with a striped roof beside the road; its giant sweet (or balls and stars) shows what it sells.
func _booth(root: Node3D, s: float, side: float, out: float, kind: String) -> void:
	var i := _slice(s)
	var at := _lawn(i, side * (_edge + out))
	if not _b.call("_is_clear", at, 3.2):
		push_error("The booth at s=%.0f touches the road; move it." % s)
		return
	var look := -_right[i] * side
	var frame := Basis(Vector3.UP, atan2(look.x, look.z))
	var pair: Array = CLOTHS[int(s) % CLOTHS.size()]
	var cloth: Array[Color] = [Surf.of(Color(pair[0]), Surf.LINEN), Surf.of(Color(pair[1]), Surf.LINEN)]
	_parts.cylinder(at + Vector3(0, 0.02, 0), 4.0, 4.1, 0.14, C_PLATE, Basis.IDENTITY, 36)
	_parts.turned(at, PackedVector2Array([Vector2(2.5, 0.05), Vector2(2.5, 1.35)]), cloth, 12)
	_parts.cylinder(at + Vector3(0, 1.42, 0), 2.75, 2.75, 0.16, C_WHITE_PAINT, Basis.IDENTITY, 36)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		_pole(at + Vector3(cos(a) * 2.35, 1.4, sin(a) * 2.35), at + Vector3(cos(a) * 2.35, 3.9, sin(a) * 2.35), 0.1, C_GOLD_PAINT)
	_parts.tent_roof(at + Vector3(0, 3.8, 0), 3.3, 1.9, cloth, 12, 0.6)
	for k in 12:
		var a := TAU * k / 12.0
		_bulb(at + Vector3(cos(a) * 3.35, 3.92, sin(a) * 3.35), k, 0.13)
	if kind == "balls":
		for k in 9:
			var a := TAU * k / 9.0
			_parts.ball(at + Vector3(cos(a) * 1.9, 1.85, sin(a) * 1.9), Vector3.ONE * 0.36, Surf.of(Color.from_hsv(k / 9.0, 0.75, 1.0), Surf.PAINTED))
		_star_face(at + frame * Vector3(0, 4.7, 2.6), frame, 1.0)
		_star_face(at + frame * Vector3(0, 4.7, -2.6), frame * Basis(Vector3.UP, PI), 1.0)
	else:
		_model(root, kind, at + Vector3(0, 5.2, 0), atan2(look.x, look.z) , 0.46 if kind == "popcorn" else 0.4)
		for k in 7:
			var a := TAU * k / 7.0
			_parts.cylinder(at + Vector3(cos(a) * 1.95, 1.75, sin(a) * 1.95), 0.26, 0.17, 0.5, C_RED_PAINT, Basis.IDENTITY, 14)
			_parts.ball(at + Vector3(cos(a) * 1.95, 2.08, sin(a) * 1.95), Vector3(0.28, 0.2, 0.28), Surf.of(Color("ffe9a0"), Surf.PLUSH))

## Pennants and lamps on a rope over the road, between two striped posts.
func _garland(s: float, number: int) -> void:
	var i := _slice(s)
	var tops: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		var foot := _at(i, side * (_edge + 0.8), 0.0)
		foot.y = _ground
		var high := _pos[i].y + 7.6 - _ground
		for q in 6:
			_parts.cylinder(foot + Vector3(0, high * (q + 0.5) / 6.0, 0), 0.2, 0.2, high / 6.0, C_RED_PAINT if q % 2 == 0 else C_WHITE_PAINT, Basis.IDENTITY, 16)
		_parts.ball(foot + Vector3(0, high + 0.25, 0), Vector3.ONE * 0.42, C_GOLD_PAINT)
		tops.append(foot + Vector3(0, high, 0))
	var drop := 1.5
	_sag(tops[0], tops[1], 0.05, drop, C_CANVAS, 14)
	var across := (tops[1] - tops[0]).normalized()
	var fwd := _forward(i)
	for k in 13:
		var u := (k + 0.5) / 13.0
		var at := tops[0].lerp(tops[1], u) - Vector3(0, drop * 4.0 * u * (1.0 - u), 0)
		if k % 2 == 0:
			_pennant(at, across * 0.42, Vector3(0, -1.15, 0), fwd, Surf.of(FairLife.COLORS[(k / 2 + number) % 6], Surf.LINEN))
		else:
			_bulb(at - Vector3(0, 0.2, 0), k / 2 + number, 0.2)
