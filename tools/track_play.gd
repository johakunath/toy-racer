class_name TrackPlay extends TrackGarden
## The playground of Spielplatz-Runde, called by tools/build_round_track.gd when a track's config has
## "play": climbing net, tower with two roofs, open slide, tube slide with a looping (also the rail
## the karts ride, Track.tubes), seesaw plank over the jump, swings above the road, wobbly bridge,
## sandbox, big tree, benches, climbing dome, merry-go-round. Still things go into one mesh
## (<id>_play.res); what moves is a PlayLife node. Nothing here has collision.

const C_YELLOW := Color("ffc400")
const C_RED := Color("e3241b")
const C_BLUE := Color("1f6fe0")
const C_GREEN := Color("2fb84a")
const C_ORANGE := Color("ff7412")
const C_PURPLE := Color("8e44d8")
const C_CREAM := Color("f6f2e6")
static var C_ROPE := Surf.of(Color("1d58c4"), Surf.WOOL)
static var C_ROPE_RED := Surf.of(Color("d8261c"), Surf.WOOL)
static var C_ROPE_TAN := Surf.of(Color("d9b071"), Surf.WOOL)
static var C_POST := Surf.of(Color("c08040"), Surf.WOOD_X)
static var C_POST_DARK := Surf.of(Color("8f5a2a"), Surf.WOOD_X)
static var C_STEEL := Surf.of(Color("c3ccd8"), Surf.METAL)
static var C_SAND := Surf.of(Color("edc577"), Surf.SAND)
static var C_CASTLE := Surf.of(Color("dcae5c"), Surf.SAND)
static var C_BARK := Surf.of(Color("6f4a2c"), Surf.BARK)

const TUBE_R := 2.0
const TUBE_SEAT := 1.82      ## the tube's middle this far above the rail the karts ride

var _length := 0.0
var _edge := 4.2             ## centre line to the outside of the barrier
var _life: PlayLife
var _toys: Node3D

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	if not cfg.has("play"):
		return
	var play := TrackPlay.new()
	play._setup(builder)
	play._build(root, cfg)

func _build(root: Node3D, cfg: Dictionary) -> void:
	var p: Dictionary = cfg["play"]
	var id: String = cfg["id"]
	_length = _count * _step
	_parts = ToyParts.new(0.5, 0.35)
	_leaves = Node3D.new()
	_leaves.name = "PlayLeaves"
	root.add_child(_leaves)
	_leaves.owner = root
	_toys = Node3D.new()
	_toys.name = "PlayToys"
	root.add_child(_toys)
	_toys.owner = root
	_life = PlayLife.new()
	_life.name = "PlayLife"
	_mats(p.get("mats", []))
	_net(p["net"][0], p["net"][1])
	for roof: Array in p["roofs"]:
		_roof(roof[0], roof[1], roof[2])
	_railing(p["net"][1], p["slide"][0])
	_slide(p["slide"][0], p["slide"][1])
	_tube_slide(root as Track, cfg["tube"], p["tube_way"])
	_plank(root, float(cfg["jump"]), id)
	_swings(p["swings"])
	_bridge(p["bridge"][0], p["bridge"][1])
	_sandbox(p["sandbox"][0], p["sandbox"][1])
	_big_tree(p["tree"])
	_bench(p["bench"])
	_dome(p["dome"])
	_seesaw_toys(p["seesaw"])
	_life.carousel = Vector3(p["carousel"].x, _ground, p["carousel"].y)
	for spring: Array in p["springers"]:
		_life.springers.append(Vector4(spring[0].x, _ground, spring[0].y, spring[1]))
	if p.has("park"):
		TrackPark.add_park(root, _b, id, p["park"])
	root.add_child(_life)
	_life.owner = root
	var path := "res://scenes/tracks/%s_play.res" % id
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "PlayThings"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root

# --- Helpers -------------------------------------------------------------------------------

## A thin rope or bar: six sides, no ball at the joint (nets have hundreds of them).
func _rope(a: Vector3, b: Vector3, r: float, color: Color, parts: ToyParts = null) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var ids := PackedInt32Array()
	for k in 7:
		var ang := TAU * k / 6.0
		var n := Vector3(cos(ang), 0, sin(ang))
		verts.append(n * r + Vector3(0, -0.5, 0))
		verts.append(n * r + Vector3(0, 0.5, 0))
		normals.append(n)
		normals.append(n)
	for k in 6:
		var i := k * 2
		ids.append_array([i, i + 1, i + 3, i, i + 3, i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = ids
	var basis := _along(d)
	basis.y *= d.length()
	(parts if parts else _parts).add(arrays, Transform3D(basis, (a + b) * 0.5), color)

## A round pole from a to b with rounded ends.
func _pole(a: Vector3, b: Vector3, r: float, color: Color) -> void:
	_parts.cylinder((a + b) * 0.5, r, r, a.distance_to(b), color, _along(b - a), 14)

## A sagging rope from a to b.
func _sag(a: Vector3, b: Vector3, r: float, drop: float, color: Color, pieces := 6) -> void:
	var prev := a
	for k in range(1, pieces + 1):
		var u := float(k) / pieces
		var p := a.lerp(b, u) + Vector3(0, -drop * 4.0 * u * (1.0 - u), 0)
		_rope(prev, p, r, color)
		prev = p

## One of his toys, `height` metres tall.
func _toy(id: String, at: Vector3, height: float, yaw: float, kind := ToyMotion.Kind.ROCK, amount := 0.05, speed := 0.35) -> void:
	var motion := ToyMotion.new()
	motion.name = "Toy_%s_%d" % [id, _toys.get_child_count()]
	motion.kind = kind
	motion.amount = amount
	motion.speed = speed
	motion.phase = _toys.get_child_count() * 0.73
	motion.toy_look = true
	motion.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height / 0.7), at)
	_toys.add_child(motion)
	motion.owner = _toys.owner
	var model := (load("res://assets/models/toys/%s.glb" % id) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	motion.add_child(model)
	model.owner = _toys.owner

func _need_clear(at: Vector2, r: float, what: String) -> void:
	if _b == null:
		return  # no road here (the Sandkasten borrows these toys)
	if not _b.call("_is_clear", Vector3(at.x, 0, at.y), r):
		push_error("The playground's %s at %s stands on the road; move it." % [what, at])
		_b.set("_problems", int(_b.get("_problems")) + 1)

## Round rubber mats on the lawn under the things to play on: [middle, radius, colour, dot colour].
func _mats(list: Array) -> void:
	for mat: Array in list:
		var at: Vector2 = mat[0]
		var r: float = mat[1]
		_need_clear(at, r - 1.0, "rubber mat")
		var c := Vector3(at.x, _ground, at.y)
		_parts.cylinder(c + Vector3(0, 0.05, 0), r, r + 0.12, 0.16, Surf.of(mat[2], Surf.RUBBER), Basis.IDENTITY, 48)
		_parts.cylinder(c + Vector3(0, 0.06, 0), r * 0.62, r * 0.62, 0.16, Surf.of(mat[3], Surf.RUBBER), Basis.IDENTITY, 40)

# --- Climbing net, tower, open slide -------------------------------------------------------

## The climb: a rope net lying over the boards, and nets hanging between posts on both sides.
func _net(s0: float, s1: float) -> void:
	var i0 := _slice(s0)
	var n := _slice(s1) - i0
	for k in range(4, n + 1, 2):
		var i := i0 + k
		if _pos[i].y < 0.35:
			continue
		_rope(_at(i, -3.35, 0.035), _at(i, 3.35, 0.035), 0.065, C_ROPE_RED)
	for d: float in [-3.0, -1.8, -0.6, 0.6, 1.8, 3.0]:
		for k in range(4, n, 2):
			var i := i0 + k
			if _pos[i].y >= 0.35:
				_rope(_at(i, d, 0.045), _at(i + 2, d, 0.045), 0.06, C_ROPE)
	var every := 6
	var top := 2.5
	for side: float in [-1.0, 1.0]:
		var d := side * (_edge + 0.35)
		for k in range(0, n - every + 1, every):
			var i := i0 + k
			var j := i + every
			var foot := _lawn(i, d)
			var a := _at(i, d, 0.0)
			_pole(foot, a + Vector3(0, top + 0.3, 0), 0.2, C_POST)
			_parts.ball(a + Vector3(0, top + 0.42, 0), Vector3.ONE * 0.3, [C_RED, C_YELLOW, C_BLUE, C_GREEN][(k / every) % 4])
			if _pos[i].y < 0.5:
				continue
			var b := _at(j, d, 0.0)
			# The net: a diamond mesh between the posts.
			for h: float in [0.6, top]:
				_rope(a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.075, C_ROPE)
			var cells := 4
			for c in cells:
				for up in 2:
					var y0 := lerpf(0.6, top, up / 2.0)
					var y1 := lerpf(0.6, top, (up + 1) / 2.0)
					var p := a.lerp(b, float(c) / cells)
					var q := a.lerp(b, float(c + 1) / cells)
					_rope(p + Vector3(0, y0, 0), q + Vector3(0, y1, 0), 0.05, C_ROPE_RED)
					_rope(p + Vector3(0, y1, 0), q + Vector3(0, y0, 0), 0.05, C_ROPE_RED)

## A tower roof standing over the road at s on four thick posts: a pointed roof with a flag.
func _roof(s: float, color: Color, trim: Color) -> void:
	var i := _slice(s)
	var fwd := _forward(i)
	var right := _right[posmod(i, _count)]
	var c := _at(i, 0.0, 0.0)
	var half_w := _edge + 0.75
	var half_l := 3.6
	var eaves := 6.4
	for side: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			var p := c + right * side * half_w + fwd * e * half_l
			var foot := Vector3(p.x, _ground, p.z)
			_pole(foot, p + Vector3(0, eaves, 0), 0.42, C_POST)
			_parts.cylinder(foot + Vector3(0, 0.35, 0), 0.62, 0.7, 0.7, Surf.of(Color("b9bcc4"), Surf.ROCK), Basis.IDENTITY, 16)
			_parts.cylinder(p + Vector3(0, 0.1, 0), 0.55, 0.55, 0.5, trim, Basis.IDENTITY, 16)
		# Braces and a beam along the eaves.
		var a := c + right * side * half_w - fwd * (half_l + 0.6) + Vector3(0, eaves, 0)
		_pole(a, a + fwd * (half_l * 2.0 + 1.2), 0.3, C_POST_DARK)
	for e: float in [-1.0, 1.0]:
		var a := c - right * (half_w + 0.6) + fwd * e * half_l + Vector3(0, eaves + 0.35, 0)
		_pole(a, a + right * (half_w * 2.0 + 1.2), 0.3, C_POST_DARK)
		# A row of flags under the front and back beam.
		for k in 9:
			var x := lerpf(-half_w + 0.7, half_w - 0.7, k / 8.0)
			var tip := c + right * x + fwd * e * (half_l + 0.05) + Vector3(0, eaves - 0.35 + 0.3 * absf(x / half_w), 0)
			_pennant(tip, right * 0.42, Vector3(0, -0.85, 0), fwd * e, [C_RED, C_YELLOW, C_BLUE, C_GREEN, C_ORANGE][k % 5])
	var turn := Basis(right, Vector3.UP, right.cross(Vector3.UP).normalized())
	_pyramid(c + Vector3(0, eaves + 0.55, 0), turn, half_w + 1.3, half_l + 1.5, 4.6, color)
	var peak := c + Vector3(0, eaves + 5.0, 0)
	_pole(peak, peak + Vector3(0, 2.6, 0), 0.09, C_STEEL)
	_parts.ball(peak + Vector3(0, 2.7, 0), Vector3.ONE * 0.24, C_YELLOW)
	_pennant(peak + Vector3(0, 2.35, 0) + fwd * 0.9, Vector3(0, 0.55, 0), fwd * 1.3, right, trim)

## A triangle flag seen from both sides: its base's middle at `at`, half base `half`, tip at + point.
func _pennant(at: Vector3, half: Vector3, point: Vector3, normal: Vector3, color: Color) -> void:
	for face: float in [1.0, -1.0]:
		var lift := normal * 0.015 * face
		_tri(at - half + lift, at + half + lift, at + point + lift, normal * face, Surf.of(color, Surf.SATIN))

func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([a, b, c] if (c - a).cross(b - a).dot(n) > 0.0 else [a, c, b])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([n, n, n])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	_parts.add(arrays, Transform3D.IDENTITY, color)

## A four-sided roof of planks, each side in steps so it looks boarded.
func _pyramid(base: Vector3, turn: Basis, hx: float, hz: float, height: float, color: Color) -> void:
	var steps := 7
	for k in steps:
		var u0 := float(k) / steps
		var u1 := float(k + 1) / steps
		var y0 := height * u0
		var y1 := height * u1 + 0.06
		var w0 := 1.0 - u0
		var w1 := 1.0 - u1 * 0.97
		var shade := color if k % 2 == 0 else color.darkened(0.1)
		var lo := [Vector3(-hx * w0, y0, -hz * w0), Vector3(hx * w0, y0, -hz * w0), Vector3(hx * w0, y0, hz * w0), Vector3(-hx * w0, y0, hz * w0)]
		var hi := [Vector3(-hx * w1, y1, -hz * w1), Vector3(hx * w1, y1, -hz * w1), Vector3(hx * w1, y1, hz * w1), Vector3(-hx * w1, y1, hz * w1)]
		for f in 4:
			var g := (f + 1) % 4
			var n: Vector3 = ((lo[f] as Vector3) + (lo[g] as Vector3)).normalized()
			n = turn * (Vector3(n.x, 0.0, n.z).normalized() + Vector3(0, 0.9, 0)).normalized()
			var a: Vector3 = base + turn * (lo[f] as Vector3)
			var b: Vector3 = base + turn * (lo[g] as Vector3)
			var c: Vector3 = base + turn * (hi[g] as Vector3)
			var d: Vector3 = base + turn * (hi[f] as Vector3)
			var paint := Surf.of(shade, Surf.PAINTED)
			_tri(a, b, c, n, paint)
			_tri(a, c, d, n, paint)
			# The lower edge of each row of boards.
			_tri(a, b, b - Vector3(0, 0.16, 0), turn * Vector3(n.x, 0, n.z).normalized(), paint)
			_tri(a, b - Vector3(0, 0.16, 0), a - Vector3(0, 0.16, 0), turn * Vector3(n.x, 0, n.z).normalized(), paint)
	# The ceiling under it, seen when driving through.
	var under := Surf.of(Color("e7b87a"), Surf.WOOD_X)
	_parts.box(base + Vector3(0, -0.05, 0), Vector3(hx * 2.0 - 0.3, 0.12, hz * 2.0 - 0.3), under, turn)

## Painted boards and bars along the tower's platform between the two roofs.
func _railing(s0: float, s1: float) -> void:
	var i0 := _slice(s0) + 5
	var i1 := _slice(s1) - 5
	var gaps: Array = _b.get("_gaps")
	var colors := [C_BLUE, C_YELLOW, C_GREEN, C_RED]
	var number := 0
	for side: float in [-1.0, 1.0]:
		var d := side * (_edge + 0.2)
		for i in range(i0, i1 - 3, 4):
			var open := false
			for gap: Array in gaps:
				if side == float(gap[2]) and i * _step > float(gap[0]) - 4.0 and i * _step < float(gap[1]) + 1.0:
					open = true
			if open:
				continue
			var a := _at(i, d, 0.0)
			var b := _at(i + 4, d, 0.0)
			_pole(a - Vector3(0, 0.4, 0), a + Vector3(0, 2.0, 0), 0.16, C_POST)
			var yaw := atan2(b.x - a.x, b.z - a.z)
			var mid := (a + b) * 0.5
			if number % 3 == 0:
				# A painted panel with a round porthole.
				_parts.box(mid + Vector3(0, 1.15, 0), Vector3(0.14, 1.4, a.distance_to(b) - 0.36), Surf.of(colors[number / 3 % 4], Surf.PAINTED), Basis(Vector3.UP, yaw))
				var out := _right[posmod(i + 2, _count)] * side
				_parts.cylinder(mid + Vector3(0, 1.2, 0), 0.52, 0.52, 0.2, C_CREAM, _along(out), 24)
				_parts.cylinder(mid + Vector3(0, 1.2, 0), 0.4, 0.4, 0.23, Color("8fd3ff"), _along(out), 24)
			else:
				_pole(a + Vector3(0, 1.85, 0), b + Vector3(0, 1.85, 0), 0.1, C_POST_DARK)
				for bar in 5:
					var p := a.lerp(b, (bar + 0.5) / 5.0)
					_rope(p + Vector3(0, 0.3, 0), p + Vector3(0, 1.85, 0), 0.06, C_STEEL)
			number += 1

## The open slide: high rounded walls along the yellow road, and a hoop to dive under at its top.
func _slide(s0: float, s1: float) -> void:
	var i0 := _slice(s0)
	var i1 := _slice(s1)
	for side: float in [-1.0, 1.0]:
		var out := side * (_edge + 0.05)
		for i in range(i0, i1, 2):
			var u := float(i - i0) / (i1 - i0)
			var v := float(i + 2 - i0) / (i1 - i0)
			var ha := 1.25 * smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.9, 1.0, u)) + 0.35
			var hb := 1.25 * smoothstep(0.0, 0.06, v) * (1.0 - smoothstep(0.9, 1.0, v)) + 0.35
			var a := _at(i, out, 0.0)
			var b := _at(i + 2, out, 0.0)
			var n := _right[i] * -side
			var color := Color("ffb000") if (i >> 2) % 2 == 0 else Color("ffbe1e")
			for face: float in [1.0, -1.0]:
				var lift := n * 0.05 * face
				_tri(a + lift - Vector3(0, 0.5, 0), b + lift - Vector3(0, 0.5, 0), b + lift + Vector3(0, hb, 0), n * face, color)
				_tri(a + lift - Vector3(0, 0.5, 0), b + lift + Vector3(0, hb, 0), a + lift + Vector3(0, ha, 0), n * face, color)
			_tube(_parts, a + Vector3(0, ha, 0), b + Vector3(0, hb, 0), 0.17, C_ORANGE)

# --- Tube slide ----------------------------------------------------------------------------

## The rail from the tower round the looping back to the road, the tube round it, and the ride's
## data for the game. `way`: [[Vector3 point], ...] before and after the looping in world metres.
func _tube_slide(track: Track, tube: Dictionary, way: Dictionary) -> void:
	var side: float = tube["side"]
	var i0 := _slice(tube["from"])
	var i1 := _slice(tube["to"])
	var curve := Curve3D.new()
	curve.bake_interval = 0.1
	var before: Array[Vector3] = [_at(i0, side * 2.3, 0.0), _at(i0 + 9, side * 5.0, -0.05)]
	for p: Vector3 in way["down"]:
		before.append(p)
	var after: Array[Vector3] = []
	for p: Vector3 in way["out"]:
		after.append(p)
	after.append(_at(i1 - 13, side * 5.4, 0.12))
	after.append(_at(i1, side * 1.9, 0.0))
	var pts := PackedVector3Array()
	pts.append_array(_smooth_way(before, _forward(i0), Vector3(-1, 0, 0)))
	# The looping: out of the last point of "down", moving over by `shift` so the tube passes itself.
	var foot := before[-1]
	var r: float = way["radius"]
	var shift := after[0] - foot
	var loop_from := pts.size()
	for k in range(1, 80):
		var e := k / 80.0
		var a := TAU * e
		pts.append(foot + Vector3(-1, 0, 0) * sin(a) * r + Vector3.UP * r * (1.0 - cos(a)) + shift * smoothstep(0.0, 1.0, e))
	var loop_to := pts.size()
	pts.append_array(_smooth_way(after, Vector3(-1, 0, 0), _forward(i1)))
	var lengths := PackedFloat32Array([0.0])
	for k in range(1, pts.size()):
		lengths.append(lengths[-1] + pts[k].distance_to(pts[k - 1]))
	var total := lengths[-1]
	# Evenly spaced points, and the kart's up at each: toward the looping's middle inside it.
	var rail := PackedVector3Array()
	var ups := PackedVector3Array()
	var n := int(total / 0.5)
	var at := 0
	var in_loop := PackedFloat32Array()
	for k in n + 1:
		var d := total * k / n
		while at < pts.size() - 2 and lengths[at + 1] < d:
			at += 1
		var u := clampf((d - lengths[at]) / maxf(lengths[at + 1] - lengths[at], 0.0001), 0.0, 1.0)
		rail.append(pts[at].lerp(pts[at + 1], u))
		var up := Vector3.UP
		var e := (at + u - loop_from) / float(loop_to - loop_from)
		if e > 0.0 and e < 1.0:
			var a := TAU * e
			up = (Vector3.UP * cos(a) + Vector3(1, 0, 0) * sin(a)).normalized()
		in_loop.append(clampf(e, 0.0, 1.0))
		ups.append(up)
	var top := 0.0
	for k in n + 1:
		if in_loop[k] < 0.45:
			top = float(k) / n
	var ride := tube.duplicate()
	ride["points"] = rail
	ride["ups"] = ups
	ride["top"] = top
	track.tubes = [ride]
	print("tube slide: %.0f m, looping top at %.2f of the ride, %.0f m/s" % [total, top, total / float(tube["seconds"])])
	_tube_shell(track, rail, ups, in_loop)
	# Arrows on the road before the mouth: blue to the tube, yellow straight on to the open slide.
	for step in 3:
		var i := i0 - 4 - step * 4
		_arrow(i, side * 1.9, side * 0.55, C_BLUE)
		_arrow(i, -side * 1.5, 0.0, C_YELLOW)

## A smooth way through `points` (Catmull-Rom), leaving along `first` and arriving along `last`.
static func _smooth_way(points: Array[Vector3], first: Vector3, last: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		var reach := a.distance_to(b)
		var ta := first * reach if k == 0 else (b - points[k - 1]).normalized() * reach
		var tb := last * reach if k == points.size() - 2 else (points[k + 2] - a).normalized() * reach
		for j in 24:
			var u := j / 24.0
			var u2 := u * u
			var u3 := u2 * u
			out.append(a * (2 * u3 - 3 * u2 + 1) + ta * (u3 - 2 * u2 + u) + b * (-2 * u3 + 3 * u2) + tb * (u3 - u2))
	out.append(points[-1])
	return out

## The tube: a solid gutter to slide in, see-through above it so the kart shows, rings where the pieces join,
## legs down to the lawn. It starts beyond the road's edge and ends before the road again.
func _tube_shell(root: Node3D, rail: PackedVector3Array, ups: PackedVector3Array, in_loop: PackedFloat32Array) -> void:
	var first := 0
	var last := rail.size() - 1
	while _road_distance(rail[first]) < _edge + 0.1 and first < 40:
		first += 1
	while _road_distance(rail[last]) < _edge + 0.1 and last > rail.size() - 40:
		last -= 1
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid := {}
	var sides := 24
	var frames: Array[Transform3D] = []
	for k in range(first, last + 1):
		var fwd := (rail[mini(k + 1, rail.size() - 1)] - rail[maxi(k - 1, 0)]).normalized()
		var up := (ups[k] - fwd * ups[k].dot(fwd)).normalized()
		frames.append(Transform3D(Basis(up.cross(fwd).normalized(), up, fwd), rail[k] + up * TUBE_SEAT))
	var piece := 9
	for f in frames.size() - 1:
		var k := first + f
		var part := f / piece
		var looping := in_loop[k] > 0.0 and in_loop[k] < 1.0
		var color := (C_RED if part % 2 == 0 else C_YELLOW) if looping else (C_BLUE if part % 2 == 0 else Color("2f8df0"))
		for s in sides:
			var a0 := TAU * s / sides - PI * 0.5
			var a1 := TAU * (s + 1) / sides - PI * 0.5
			var lower := sin((a0 + a1) * 0.5) < -0.72
			var v: Array[Vector3] = []
			var ns: Array[Vector3] = []
			for pick: Array in [[f, a0], [f, a1], [f + 1, a1], [f + 1, a0]]:
				var x: Transform3D = frames[pick[0]]
				var dir := x.basis * Vector3(cos(pick[1]), sin(pick[1]), 0)
				v.append(x.origin + dir * TUBE_R)
				ns.append(dir)
			if lower:
				if not solid.has(color):
					solid[color] = []
				(solid[color] as Array).append([v, ns])
			else:
				for idx: int in [0, 1, 2, 0, 2, 3]:
					glass.set_color(Color(color.lightened(0.25), 1.0))
					glass.set_normal(ns[idx])
					glass.add_vertex(v[idx])
		if f % piece == 0 or f == frames.size() - 2:
			_ring(frames[f], C_CREAM if not looping else C_CREAM)
	for color: Color in solid:
		_shell_faces(solid[color], color)
	# Big mouths: a wide ring in and out.
	for f: int in [0, frames.size() - 1]:
		for k in 24:
			var a := TAU * k / 24.0
			var b := TAU * (k + 1) / 24.0
			var x := frames[f]
			_tube(_parts, x * Vector3(cos(a) * (TUBE_R + 0.15), sin(a) * (TUBE_R + 0.15), 0), x * Vector3(cos(b) * (TUBE_R + 0.15), sin(b) * (TUBE_R + 0.15), 0), 0.3, C_ORANGE)
	# Legs under the pieces that are up in the air.
	for f in range(6, frames.size() - 4, 16):
		var k := first + f
		var x := frames[f]
		if in_loop[k] > 0.02 and in_loop[k] < 0.98:
			continue
		var low := x.origin - Vector3(0, TUBE_R, 0)
		if low.y - _ground > 0.7 and _road_distance(low) > _edge + 0.8:
			_pole(Vector3(low.x, _ground, low.z), low + Vector3(0, -0.18, 0), 0.24, C_STEEL)
			_parts.cylinder(Vector3(low.x, _ground + 0.15, low.z), 0.5, 0.6, 0.3, C_ORANGE, Basis.IDENTITY, 16)
	# Two tall masts hold the looping from behind (the cameras watch from the road's side).
	var hi := 0
	for f in frames.size():
		if frames[f].origin.y > frames[hi].origin.y:
			hi = f
	var peak := frames[hi].origin
	for e: float in [-1.0, 1.0]:
		var foot := Vector3(peak.x + e * 4.4, _ground, peak.z - 7.4)
		_pole(foot, Vector3(foot.x, peak.y + 1.2, foot.z), 0.36, C_STEEL)
		_pole(Vector3(foot.x, peak.y, foot.z), peak + Vector3(e * 0.9, 0, -TUBE_R + 0.2), 0.22, C_STEEL)
		_pole(Vector3(foot.x, peak.y * 0.5, foot.z), Vector3(peak.x - e * 4.4, peak.y, foot.z), 0.14, C_STEEL)
		_parts.ball(Vector3(foot.x, peak.y + 1.5, foot.z), Vector3.ONE * 0.55, C_YELLOW)
		_parts.cylinder(foot + Vector3(0, 0.25, 0), 0.8, 0.95, 0.5, C_ORANGE, Basis.IDENTITY, 20)
	glass.index()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = Color(1, 1, 1, 0.24)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.08
	mat.metallic_specular = 0.7
	glass.set_material(mat)
	var path := "res://scenes/tracks/%s_tube.res" % _b.get("_id")
	ResourceSaver.save(glass.commit(), path, ResourceSaver.FLAG_COMPRESS)
	var node := MeshInstance3D.new()
	node.name = "TubeGlass"
	node.mesh = load(path)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	node.owner = root

func _road_distance(p: Vector3) -> float:
	return _b.call("_distance_to_line", p)

## The lower half's faces, seen from inside and outside.
func _shell_faces(faces: Array, color: Color) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var ids := PackedInt32Array()
	for face: Array in faces:
		var v: Array[Vector3] = face[0]
		var ns: Array[Vector3] = face[1]
		for out: float in [1.0, -1.0]:
			var base := verts.size()
			for k in 4:
				verts.append(v[k] + ns[k] * (0.09 if out > 0.0 else 0.0))
				normals.append(ns[k] * out)
			var order := [0, 1, 2, 0, 2, 3]
			if (v[2] - v[0]).cross(v[1] - v[0]).dot(ns[0] * out) < 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for k: int in order:
				ids.append(base + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = ids
	_parts.add(arrays, Transform3D.IDENTITY, color)

## A flange round the tube.
func _ring(x: Transform3D, color: Color) -> void:
	for k in 24:
		var a := TAU * k / 24.0
		var b := TAU * (k + 1) / 24.0
		var r := TUBE_R + 0.1
		var p := x * Vector3(cos(a) * r, sin(a) * r, 0)
		var q := x * Vector3(cos(b) * r, sin(b) * r, 0)
		_rope(p, q, 0.1, color)

## A painted arrow lying on the road at slice i, d sideways, leaning `lean` sideways per metre.
func _arrow(i: int, d: float, lean: float, color: Color) -> void:
	var h := 0.03
	var turned := atan(lean)
	var put := func(across: float, along: float) -> Vector3:
		var x := across * cos(turned) + along * sin(turned)
		var z := along * cos(turned) - across * sin(turned)
		var j := i + int(floor(z / _step))
		var u: float = z / _step - floor(z / _step)
		return _at(j, d + x, h).lerp(_at(j + 1, d + x, h), u)
	var paint := Surf.of(color, Surf.PAINTED)
	_tri(put.call(-0.3, 0.0), put.call(0.3, 0.0), put.call(0.3, 1.0), Vector3.UP, paint)
	_tri(put.call(-0.3, 0.0), put.call(0.3, 1.0), put.call(-0.3, 1.0), Vector3.UP, paint)
	_tri(put.call(-0.8, 1.0), put.call(0.8, 1.0), put.call(0.0, 2.0), Vector3.UP, paint)

# --- Seesaw, swings, bridge ----------------------------------------------------------------

## The seesaw's plank follows the jump ramp like a bent board. It is its own node, so PlayLife can
## make it bounce when a kart takes off.
func _plank(root: Node3D, lip_s: float, id: String) -> void:
	var lip := _slice(lip_s)
	var from := lip - int(round(12.0 / _step))
	var mid := (from + lip) / 2
	var pivot := _at(mid, 0.0, 0.0)
	var parts := ToyParts.new(0.4, 0.5)
	var half := 3.55
	for i in range(from, lip):
		var color := Color("d8420a") if ((i - from) / 4) % 2 == 0 else Color("eb9c00")
		var a := [_at(i, -half, 0.02), _at(i, half, 0.02), _at(i + 1, half, 0.02), _at(i + 1, -half, 0.02)]
		var down := Vector3(0, -0.28, 0)
		for face: Array in [[a[0], a[1], a[2], a[3], Vector3.UP], [a[0] + down, a[1] + down, a[2] + down, a[3] + down, Vector3.DOWN],
				[a[0], a[3], a[3] + down, a[0] + down, -_right[i]], [a[1], a[2], a[2] + down, a[1] + down, _right[i]]]:
			_quad_into(parts, face[0] - pivot, face[1] - pivot, face[2] - pivot, face[3] - pivot, face[4], Surf.of(color, Surf.PAINTED))
		if (i - from) % 2 == 1:
			parts.box(_at(i, 0.0, 0.04) - pivot, Vector3(5.6, 0.06, 0.2), Color("2a2b33"), Basis(_right[i], Vector3.UP, _right[i].cross(Vector3.UP).normalized()))
	var end := _at(lip, 0.0, 0.02) - pivot
	parts.box(end + Vector3(0, -0.14, 0), Vector3(half * 2.0, 0.3, 0.2), C_RED, Basis(_right[lip], Vector3.UP, _right[lip].cross(Vector3.UP).normalized()))
	var path := "res://scenes/tracks/%s_plank.res" % id
	ResourceSaver.save(parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var plank := MeshInstance3D.new()
	plank.name = "SeesawPlank"
	plank.mesh = load(path)
	plank.position = pivot
	root.add_child(plank)
	plank.owner = root
	_life.plank_axis = _right[mid]
	_life.plank_s = lip_s
	# Its stand on both sides of the road, the axle, and the two handles with their seats.
	var fwd := _forward(mid)
	for side: float in [-1.0, 1.0]:
		var hub := _at(mid, side * (_edge + 0.7), 0.0)
		hub.y = pivot.y + 1.0
		for e: float in [-1.0, 1.0]:
			_pole(Vector3(hub.x, _ground, hub.z) + fwd * e * 1.7, hub, 0.26, C_PURPLE)
		_parts.ball(hub, Vector3.ONE * 0.5, C_YELLOW)
		for where: int in [from + 1, lip - 1]:
			var grip := _at(where, side * (_edge + 0.35), 0.4)
			_pole(grip, grip + Vector3(0, 1.5, 0), 0.12, C_BLUE)
			_pole(grip + Vector3(0, 1.5, 0) - _right[where] * 0.7, grip + Vector3(0, 1.5, 0) + _right[where] * 0.7, 0.13, C_RED)

static func _quad_into(parts: ToyParts, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, color: Color) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([a, b, c, d])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([n, n, n, n])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3] if (c - a).cross(b - a).dot(n) > 0.0 else [0, 2, 1, 0, 3, 2])
	parts.add(arrays, Transform3D.IDENTITY, color)

## A swing frame over the road: two A-stands with a bar across; PlayLife hangs the swings on it.
func _swings(s: float) -> void:
	var i := _slice(s)
	var fwd := _forward(i)
	var right := _right[i]
	var c := _at(i, 0.0, 0.0)
	var high := 11.6
	var half := _edge + 2.6
	for side: float in [-1.0, 1.0]:
		var hub := c + right * side * half + Vector3(0, high, 0)
		for e: float in [-1.0, 1.0]:
			var foot := Vector3(hub.x, _ground, hub.z) + fwd * e * 4.6 + right * side * 0.9
			_pole(foot, hub, 0.32, C_RED if e < 0.0 else C_BLUE)
			_parts.cylinder(foot + Vector3(0, 0.12, 0), 0.6, 0.7, 0.3, Color("2a2b33"), Basis.IDENTITY, 16)
		var a := hub.lerp(Vector3(hub.x, _ground, hub.z) + fwd * 4.6 + right * side * 0.9, 0.55)
		var b := hub.lerp(Vector3(hub.x, _ground, hub.z) - fwd * 4.6 + right * side * 0.9, 0.55)
		_pole(a, b, 0.2, C_YELLOW)
		_parts.ball(hub, Vector3.ONE * 0.6, C_YELLOW)
	_pole(c - right * (half + 0.5) + Vector3(0, high, 0), c + right * (half + 0.5) + Vector3(0, high, 0), 0.36, C_YELLOW)
	for d: float in [-3.1, 0.0, 3.1]:
		_life.swings.append(Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP).normalized()), c + right * d + Vector3(0, high - 0.3, 0)))

## The wobbly bridge: tall posts at both ends and sagging ropes with hangers. The loose boards,
## which bounce under the karts, are laid by PlayLife.
func _bridge(s0: float, s1: float) -> void:
	var i0 := _slice(s0)
	var i1 := _slice(s1)
	_life.bridge = Vector2(s0, s1)
	for i: int in [i0, i1]:
		for side: float in [-1.0, 1.0]:
			var p := _at(i, side * (_edge + 0.1), 0.0)
			_pole(Vector3(p.x, _ground, p.z), p + Vector3(0, 3.6, 0), 0.36, C_POST)
			_parts.cylinder(p + Vector3(0, 3.7, 0), 0.0, 0.55, 0.7, C_RED, Basis.IDENTITY, 16)
			for h: float in [0.9, 2.9]:
				_parts.cylinder(p + Vector3(0, h, 0), 0.43, 0.43, 0.28, C_ROPE_TAN, Basis.IDENTITY, 14)
		# A string of flags across at the way on and off, high above the karts.
	for side: float in [-1.0, 1.0]:
		var d := side * (_edge + 0.1)
		var n := i1 - i0
		for rope: Array in [[2.9, 1.5, 0.12], [0.9, 0.35, 0.1]]:
			var prev := _at(i0, d, rope[0])
			for k in range(1, n + 1):
				var u := float(k) / n
				var p := _at(i0 + k, d, float(rope[0]) - float(rope[1]) * 4.0 * u * (1.0 - u))
				_rope(prev, p, rope[2], C_ROPE_TAN)
				prev = p
		for k in range(1, n, 1):
			var u := float(k) / n
			var hi := _at(i0 + k, d, 2.9 - 1.5 * 4.0 * u * (1.0 - u))
			_rope(hi, _at(i0 + k, side * (_half + 0.1), 0.0), 0.05, C_ROPE_TAN)

# --- Things on the lawn --------------------------------------------------------------------

## The sandbox: a log border, sand with dunes and hollows, giant moulds, a bucket, a spade, sand
## castles and toys digging.
func _sandbox(mid: Vector2, half: Vector2) -> void:
	for x: float in [-1.0, 0.0, 1.0]:
		_need_clear(mid + Vector2(x * (half.x - half.y), 0), half.y + 0.4, "sandbox")
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.09
	var high := func(x: float, z: float) -> float:
		var rim := minf(half.x - absf(x), half.y - absf(z))
		return 0.25 + (0.55 + noise.get_noise_2d(x + 40.0, z) * 1.1) * smoothstep(0.0, 5.0, rim)
	var cell := 0.8
	var nx := int(half.x * 2.0 / cell)
	var nz := int(half.y * 2.0 / cell)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var ids := PackedInt32Array()
	for iz in nz + 1:
		for ix in nx + 1:
			var x := -half.x + 2.0 * half.x * ix / nx
			var z := -half.y + 2.0 * half.y * iz / nz
			verts.append(Vector3(mid.x + x, _ground + float(high.call(x, z)), mid.y + z))
			normals.append(Vector3(float(high.call(x - 0.4, z)) - float(high.call(x + 0.4, z)), 0.8, float(high.call(x, z - 0.4)) - float(high.call(x, z + 0.4))).normalized())
	for iz in nz:
		for ix in nx:
			var a := iz * (nx + 1) + ix
			ids.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = ids
	_parts.add(arrays, Transform3D.IDENTITY, C_SAND)
	var on := func(x: float, z: float, y := 0.0) -> Vector3:
		return Vector3(mid.x + x, _ground + float(high.call(x, z)) + y, mid.y + z)
	# The border: thick round logs, a seat board at each corner.
	for side: float in [-1.0, 1.0]:
		_pole(Vector3(mid.x - half.x, _ground + 0.55, mid.y + side * half.y), Vector3(mid.x + half.x, _ground + 0.55, mid.y + side * half.y), 0.6, C_POST)
		_pole(Vector3(mid.x + side * half.x, _ground + 0.55, mid.y - half.y), Vector3(mid.x + side * half.x, _ground + 0.55, mid.y + half.y), 0.6, C_POST)
		for e: float in [-1.0, 1.0]:
			_parts.box(Vector3(mid.x + side * (half.x - 0.9), _ground + 1.25, mid.y + e * (half.y - 0.9)), Vector3(4.2, 0.3, 4.2), [C_RED, C_BLUE, C_YELLOW, C_GREEN][int(side + 1.0 + (e + 1.0) * 0.5)])
	_bucket(on.call(half.x * 0.62, -1.5, -0.3), 2.3, C_RED, 0.35)
	_spade(on.call(half.x * 0.36, half.y * 0.35, 0.0), C_BLUE)
	# A castle from upturned buckets.
	_sand_castle(on.call(-half.x * 0.2, -half.y * 0.15), 1.0)
	# Moulds: a star, a fish and a shell, bright plastic, half full of sand.
	_star_mould(on.call(-half.x * 0.62, half.y * 0.45, 0.25), 1.9, C_YELLOW)
	_star_mould(on.call(half.x * 0.08, -half.y * 0.62, 0.25), 1.5, C_GREEN)
	_fish_mould(on.call(-half.x * 0.78, -half.y * 0.42, 0.3), C_PURPLE)
	_toy("hase", on.call(-half.x * 0.42, half.y * 0.3, -0.15), 3.4, -0.6, ToyMotion.Kind.NOD, 0.08, 0.5)
	_toy("loewenjunges", on.call(half.x * 0.2, half.y * 0.05, -0.15), 3.3, 0.5, ToyMotion.Kind.ROCK, 0.06, 0.4)
	_toy("traktor", on.call(half.x * 0.82, half.y * 0.3, -0.05), 2.6, -0.7, ToyMotion.Kind.NOD, 0.02, 1.2)

func _bucket(at: Vector3, r: float, color: Color, lean := 0.0) -> void:
	var tilt := Basis(Vector3(0.3, 0, 1).normalized(), lean)
	var h := r * 1.9
	_parts.cylinder(at + tilt * Vector3(0, h * 0.5, 0), r, r * 0.76, h, color, tilt, 40)
	_parts.cylinder(at + tilt * Vector3(0, h * 0.95, 0), r * 1.09, r * 1.09, h * 0.1, color.lightened(0.12), tilt, 40)
	_parts.cylinder(at + tilt * Vector3(0, h * 1.0, 0), r * 0.93, r * 0.93, 0.12, C_SAND, tilt, 32)
	_parts.ball(at + tilt * Vector3(0, h * 0.98, 0), Vector3(r * 0.85, r * 0.3, r * 0.85), C_SAND, tilt)
	var prev := at + tilt * Vector3(-r * 1.05, h * 0.9, 0)
	for k in range(1, 11):
		var a := PI * k / 10.0
		var p := at + tilt * Vector3(-cos(a) * r * 1.05, h * 0.9 + sin(a) * r * 0.5, sin(a) * r * 1.0)
		_tube(_parts, prev, p, r * 0.06, C_CREAM)
		prev = p

func _spade(at: Vector3, color: Color) -> void:
	var tilt := Basis(Vector3(1, 0, 0.4).normalized(), 0.42)
	_parts.box(at + tilt * Vector3(0, 0.2, 0), Vector3(2.0, 2.6, 0.22), color, tilt)
	_parts.ball(at + tilt * Vector3(0, 1.45, 0), Vector3(1.0, 0.45, 0.16), color, tilt)
	_pole(at + tilt * Vector3(0, 1.4, 0), at + tilt * Vector3(0, 5.4, 0), 0.2, C_YELLOW)
	_pole(at + tilt * Vector3(-0.8, 5.5, 0), at + tilt * Vector3(0.8, 5.5, 0), 0.24, color)

## Four bucket towers round a big one, with a wall between them and little flags.
func _sand_castle(at: Vector3, k: float) -> void:
	for e: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		_sand_tower(at + Vector3(e[0] * 2.7, 0, e[1] * 2.7) * k, 1.0 * k, 2.4 * k, [C_RED, C_YELLOW, C_BLUE, C_GREEN][absi(int(e[0]) + int(e[1]) * 2) % 4])
	for side: float in [-1.0, 1.0]:
		_parts.box(at + Vector3(0, 0.7, side * 2.7) * k, Vector3(4.2, 1.7, 0.9) * k, C_CASTLE)
		_parts.box(at + Vector3(side * 2.7, 0.7, 0) * k, Vector3(0.9, 1.7, 4.2) * k, C_CASTLE)
	_sand_tower(at, 1.5 * k, 4.2 * k, C_ORANGE)

func _sand_tower(at: Vector3, r: float, h: float, flag: Color) -> void:
	_parts.cylinder(at + Vector3(0, h * 0.5 - 0.2, 0), r * 0.82, r * 1.05, h + 0.4, C_CASTLE, Basis.IDENTITY, 24)
	_parts.cylinder(at + Vector3(0, h + 0.05, 0), r * 0.98, r * 0.9, 0.3 * r, C_CASTLE, Basis.IDENTITY, 24)
	for t in 8:
		var a := TAU * t / 8.0
		_parts.box(at + Vector3(cos(a) * r * 0.8, h + 0.35 * r, sin(a) * r * 0.8), Vector3(0.4, 0.45, 0.4) * r, C_CASTLE, Basis(Vector3.UP, -a))
	_rope(at + Vector3(0, h, 0), at + Vector3(0, h + r * 1.7, 0), 0.05 * r + 0.02, C_CREAM)
	_pennant(at + Vector3(0, h + r * 1.4, 0), Vector3(0, r * 0.28, 0), Vector3(r * 0.95, 0, 0), Vector3(0, 0, 1), flag)

func _star_mould(at: Vector3, r: float, color: Color) -> void:
	for t in 5:
		var a := TAU * t / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		_parts.ball(at + out * r * 0.55, Vector3(r * 0.62, r * 0.3, r * 0.3), color, Basis(Vector3.UP, -a))
	_parts.ball(at, Vector3(r * 0.55, r * 0.36, r * 0.55), color)

func _fish_mould(at: Vector3, color: Color) -> void:
	_parts.ball(at, Vector3(1.9, 0.6, 1.2), color)
	for e: float in [-1.0, 1.0]:
		_parts.ball(at + Vector3(2.2, 0, e * 0.6), Vector3(0.9, 0.35, 0.5), color, Basis(Vector3.UP, -e * 0.7))
	_parts.ball(at + Vector3(-1.1, 0.45, 0.35), Vector3.ONE * 0.22, C_CREAM)
	_parts.ball(at + Vector3(-1.14, 0.58, 0.37), Vector3.ONE * 0.12, Color("1c1d24"))

## The big old tree in the hairpin with a tyre on a rope. Its crown grows when the track loads.
func _big_tree(at: Vector2) -> void:
	var foot := Vector3(at.x, _ground, at.y)
	_need_clear(at, 2.0, "tree")
	_parts.cylinder(foot + Vector3(0, 4.6, 0), 0.85, 1.35, 9.4, C_BARK, Basis.IDENTITY, 18)
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		_tube(_parts, foot + Vector3(cos(a), 0.7, sin(a)) * 0.9, foot + Vector3(cos(a) * 2.6, 0.02, sin(a) * 2.6), 0.36, C_BARK)
	for k in 5:
		var a := TAU * k / 5.0
		var dir := Vector3(cos(a), 0.95 + 0.2 * sin(k * 2.0), sin(a))
		_tube(_parts, foot + Vector3(0, 6.6 + k * 0.4, 0), foot + Vector3(0, 6.6 + k * 0.4, 0) + dir * 3.8, 0.4, C_BARK)
	for ball: Array in [[0, 12.6, 0, 4.6], [3.4, 11.0, 1.2, 3.2], [-3.2, 11.2, 1.8, 3.3], [0.8, 10.8, -3.5, 3.2], [-2.0, 13.6, -1.8, 3.0], [2.4, 13.8, -0.6, 3.0], [-0.4, 10.9, 3.6, 2.9], [0, 15.2, 0, 2.8]]:
		_leaf_ball(foot + Vector3(ball[0], ball[1], ball[2]), Vector3(ball[3], ball[3] * 0.82, ball[3]))
	_life.tyre = foot + Vector3(-2.6, 8.4, 2.2)

## A long park bench with his toys watching the start straight: [Vector2 middle, yaw].
func _bench(cfg: Array) -> void:
	var at: Vector2 = cfg[0]
	var turn := Basis(Vector3.UP, float(cfg[1]))
	var c := Vector3(at.x, _ground, at.y)
	for x: float in [-5.0, 0.0, 5.0]:
		_need_clear(at + Vector2(x, 0).rotated(-float(cfg[1])), 2.0, "bench")
	for k in 4:
		_parts.box(c + turn * Vector3(0, 1.75, -0.9 + k * 0.62), Vector3(14.5, 0.22, 0.52), C_WOOD, turn)
	for k in 3:
		_parts.box(c + turn * Vector3(0, 2.6 + k * 0.72, -1.55 - k * 0.16), Vector3(14.5, 0.56, 0.2), C_WOOD, turn * Basis(Vector3.RIGHT, -0.22))
	for x: float in [-6.2, 0.0, 6.2]:
		for z: float in [-1.0, 1.0]:
			_pole(c + turn * Vector3(x, 0, z), c + turn * Vector3(x, 1.7, z), 0.2, Surf.of(Color("2f3440"), Surf.METAL))
		_pole(c + turn * Vector3(x, 1.6, -1.2), c + turn * Vector3(x, 4.4, -1.85), 0.16, Surf.of(Color("2f3440"), Surf.METAL))
	var sitting := ["baer", "elch", "katze", "dino", "robbe"]
	for k in sitting.size():
		_toy(sitting[k], c + turn * Vector3(-5.2 + k * 2.6, 1.85, 0.05), 2.7, float(cfg[1]) + (k - 2) * -0.05, ToyMotion.Kind.HOP if k % 2 else ToyMotion.Kind.ROCK, 0.25 if k % 2 else 0.07, 0.8 if k % 2 else 0.5)
	# A litter bin and a lamp beside it.
	var bin := c + turn * Vector3(9.0, 0, 0)
	_parts.cylinder(bin + Vector3(0, 1.1, 0), 0.8, 0.7, 2.2, C_GREEN, Basis.IDENTITY, 24)
	_parts.cylinder(bin + Vector3(0, 2.3, 0), 0.5, 0.9, 0.35, Surf.of(Color("2f3440"), Surf.METAL), Basis.IDENTITY, 24)

## A climbing dome of coloured bars.
func _dome(at: Vector2) -> void:
	_need_clear(at, 6.0, "climbing dome")
	var c := Vector3(at.x, _ground, at.y)
	var r := 5.6
	var rings := 4
	var spokes := 10
	var node := func(ring: int, k: int) -> Vector3:
		var up := PI * 0.5 * ring / rings
		var a := TAU * (k + (ring % 2) * 0.5) / spokes
		return c + Vector3(cos(a) * cos(up) * r, sin(up) * r * 0.95, sin(a) * cos(up) * r)
	var colors := [C_RED, C_BLUE, C_YELLOW, C_GREEN]
	for ring in rings:
		for k in spokes:
			var p: Vector3 = node.call(ring, k)
			_parts.ball(p, Vector3.ONE * 0.2, C_CREAM)
			if ring > 0:
				_rope(p, node.call(ring, k + 1), 0.1, colors[ring % 4])
			if ring == rings - 1:
				_rope(p, c + Vector3(0, r * 0.95, 0), 0.1, colors[0])
				continue
			_rope(p, node.call(ring + 1, k), 0.1, colors[(ring + 1) % 4])
			_rope(p, node.call(ring + 1, k - 1 if ring % 2 == 0 else k + 1), 0.1, colors[(ring + 1) % 4])
	_toy("loewe", c + Vector3(0, r * 0.95, 0), 3.2, 0.4, ToyMotion.Kind.ROCK, 0.08, 0.45)

## The stand of the little seesaw where two toys go up and down: [Vector2 middle, yaw].
func _seesaw_toys(cfg: Array) -> void:
	var at: Vector2 = cfg[0]
	_need_clear(at, 5.0, "seesaw")
	var c := Vector3(at.x, _ground, at.y)
	var turn := Basis(Vector3.UP, float(cfg[1]))
	for side: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			_pole(c + turn * Vector3(e * 1.3, 0, side * 0.8), c + turn * Vector3(0, 2.0, side * 0.8), 0.2, C_PURPLE)
	_pole(c + turn * Vector3(0, 2.0, -1.1), c + turn * Vector3(0, 2.0, 1.1), 0.22, C_YELLOW)
	_life.seesaw = Transform3D(turn, c + Vector3(0, 2.1, 0))
