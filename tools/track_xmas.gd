class_name TrackXmas extends RefCounted
## The Christmas things of Weihnachtsrunde, called by tools/build_round_track.gd for a track entry
## with "xmas": {...}: the big tree the road spirals round, the present canyon, the sofa's back and
## cushions, the toy train's level crossing, the cookie plate and the sleeping cat. Built from toy
## shapes (ToyParts) into scenes/tracks/<id>_xmas.res; lights glow (own surface). The train and
## the crossing's barriers move at runtime (scripts/track/level_crossing.gd). Nothing here has
## collision: the invisible walls keep every kart on the road.
##
##   "xmas": {
##       "tree": Vector2(x, z),   middle of the tree (the spiral's centre)
##       "presents": [s0, s1],    stacks of presents on both sides of the road
##       "sofa": side,            the sofa's back on this side of the "sofa" zone (1 right, -1 left)
##       "crossing": s,           the level crossing: rail across the road at s
##       "cookies": Vector2, "cat": Vector2   cookie plate and sleeping cat on the floor
##   }

const TREE_HEIGHT := 24.0
const TREE_RADIUS := 8.4        ## at the bottom tier; the spiral's inner barrier is at 9.8 m
const TIERS := 6
const PORTAL := 15.0            ## level crossing: metres from the road centre to each tunnel box
static var C_NEEDLES := Surf.of(Color("16793a"), Surf.NEEDLES)
static var C_TRUNK := Surf.of(Color("7a4a26"), Surf.BARK)
static var C_POT := Surf.of(Color("c8102e"), Surf.CERAMIC)
static var C_GOLD := Surf.of(Color("ffc81e"), Surf.BAUBLE)
const C_WHITE := Color("f4f6fb")
const C_RED := Color("e3241b")
const C_BLACK := Color("1c1d24")
static var C_RAIL := Surf.of(Color("c9ced8"), Surf.METAL)
static var C_SLEEPER := Surf.of(Color("8b5a2b"), Surf.WOOD_X)
static var C_SOFA := Surf.of(Color("85878c"), Surf.LINEN)   ## our dark grey sofa, in candle light
static var C_CAT := Surf.of(Color("ff8a2a"), Surf.PLUSH)
static var C_CAT_LIGHT := Surf.of(Color("ffd29a"), Surf.PLUSH)
const BAUBLES: Array[Color] = [Color("e3241b"), Color("ffc81e"), Color("2f7fe8"), Color("f4f6fb"), Color("b04de0")]
const PAPER: Array[Color] = [Color("e3241b"), Color("2f7fe8"), Color("3fb44a"), Color("ffc81e"), Color("b04de0"), Color("ff7a12"), Color("f4f6fb")]
const RIBBON: Array[Color] = [Color("ffc81e"), Color("f4f6fb"), Color("e3241b"), Color("3fb44a")]
const BULBS: Array[Color] = [Color("ffd23a"), Color("ff5c8a"), Color("3ee0ff"), Color("7dff5a"), Color("ff8a1e")]

var _b: Object
var _root: Node3D
var _pos := PackedVector3Array()
var _right := PackedVector3Array()
var _bank := PackedFloat32Array()
var _count := 0
var _step := 0.75
var _road_y := -0.15
var _floor := -0.18
var _half := 3.6
var _edge := 4.16
var _parts: ToyParts
var _glow: Array[SurfaceTool] = []
var _seed := 1

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	if not cfg.has("xmas"):
		return
	var xmas := TrackXmas.new()
	xmas._setup(builder)
	xmas._build(root, cfg)

func _setup(builder: Object) -> void:
	_b = builder
	_pos = builder.get("_pos")
	_right = builder.get("_right")
	_bank = builder.get("_bank")
	_count = builder.get("_count")
	var consts := (builder.get_script() as Script).get_script_constant_map()
	_step = consts["STEP"]
	_road_y = consts["ROAD_Y"]
	_floor = _road_y - 0.03
	_half = consts["HALF_WIDTH"]
	var barrier: Array = consts["BARRIER"]
	_edge = _half + (barrier[barrier.size() - 1] as Vector2).x

func _build(root: Node3D, cfg: Dictionary) -> void:
	var x: Dictionary = cfg["xmas"]
	_parts = ToyParts.new(0.5, 0.35)
	_parts.thrifty = true
	_root = root
	_glow.clear()
	for c in BULBS:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_glow.append(st)
	if x.has("tree"):
		var t: Vector2 = x["tree"]
		_tree(Vector3(t.x, _floor, t.y))
	_garland_lights()
	if x.has("presents"):
		_presents(float(x["presents"][0]), float(x["presents"][1]))
	if x.has("sofa"):
		_sofa_back(float(x["sofa"]))
	if x.has("crossing"):
		_crossing(root, float(x["crossing"]))
	if x.has("cookies"):
		var c: Vector2 = x["cookies"]
		_cookies(Vector3(c.x, _floor, c.y))
	if cfg.has("looping"):
		_looping(cfg["looping"])
	if x.has("cat"):
		var c: Vector2 = x["cat"]
		_cat(Vector3(c.x, _floor, c.y))
	var mesh := _parts.build().mesh as ArrayMesh
	for k in _glow.size():
		var arrays := _glow[k].commit_to_arrays()
		if (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = BULBS[k]
		glow.emission_enabled = true
		glow.emission = BULBS[k]
		glow.emission_energy_multiplier = 2.6
		mesh.surface_set_material(mesh.get_surface_count() - 1, glow)
	var path := "res://scenes/tracks/%s_xmas.res" % cfg["id"]
	ResourceSaver.save(mesh, path)
	var body := MeshInstance3D.new()
	body.name = "ChristmasThings"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root

# --- Helpers -------------------------------------------------------------------------------

func _slice(s: float) -> int:
	return posmod(int(round(s / _step)), _count)

func _at(i: int, d: float, h: float) -> Vector3:
	var k := posmod(i, _count)
	return _pos[k] + _right[k] * d + Vector3(0, _road_y + h - d * _bank[k], 0)

func _forward(i: int) -> Vector3:
	var d := _pos[posmod(i + 1, _count)] - _pos[posmod(i - 1, _count)]
	d.y = 0.0
	return d.normalized()

## A deterministic random number in [a, b] (the builder must write the same file every time).
func _rand(a: float, b: float) -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return lerpf(a, b, float(_seed % 10000) / 10000.0)

func _box(center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	_parts.box(center, size, color, Basis(Vector3.UP, yaw))

## A glowing bulb (own surface per colour, emissive).
func _bulb(at: Vector3, r: float, k: int) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 14
	sphere.rings = 7
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var st := _glow[k % _glow.size()]
	for idx: int in arrays[Mesh.ARRAY_INDEX]:
		st.set_normal(normals[idx])
		st.add_vertex(at + verts[idx] * r)

static func _along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y).normalized())

# --- The tree ------------------------------------------------------------------------------

func _tree(foot: Vector3) -> void:
	_parts.cylinder(foot + Vector3(0, 1.4, 0), 3.6, 3.0, 2.8, C_POT, Basis.IDENTITY, 24)
	_parts.cylinder(foot + Vector3(0, 2.9, 0), 3.8, 3.8, 0.3, C_GOLD, Basis.IDENTITY, 24)
	_parts.cylinder(foot + Vector3(0, 3.6, 0), 0.9, 1.0, 2.0, C_TRUNK)
	var bottom := 3.2
	var span := TREE_HEIGHT - bottom - 1.0
	# A slim dark core; the real boughs grow round it when the track loads (SurfaceLook, node FirTree).
	for k in TIERS:
		var y0 := bottom + span * k / TIERS
		var r := TREE_RADIUS * 0.5 * (1.0 - float(k) / (TIERS + 0.6))
		var h := span / TIERS * 1.7
		_parts.cylinder(foot + Vector3(0, y0 + h * 0.5, 0), 0.0, r, h, C_NEEDLES.darkened(0.2), Basis.IDENTITY, 20)
	# Shiny baubles at the tips of the boughs, wound round the tree in rows.
	var wide := func(y: float) -> float: return TREE_RADIUS * (1.0 - (y - bottom) / span) + 0.12
	for row in 9:
		var y := bottom + 0.7 + (span - 3.0) * row / 9.0
		var r: float = wide.call(y)
		var n := maxi(3, int(r * 1.9))
		for b in n:
			var a := TAU * (b + 0.37 * row) / n
			var big := 0.62 - row * 0.03 if (b + row) % 3 else 0.42
			var p := foot + Vector3(cos(a) * r, y - 0.35, sin(a) * r)
			_parts.ball(p, Vector3.ONE * big, Surf.of(BAUBLES[(b + row) % BAUBLES.size()], Surf.BAUBLE))
			_parts.cylinder(p + Vector3(0, big + 0.05, 0), 0.13, 0.13, 0.2, C_GOLD)
	# Fairy lights winding up the tree.
	var turns := 6.5
	var steps := 150
	for k in steps:
		var u := float(k) / steps
		var y := bottom + 0.6 + u * (span - 1.5)
		var r: float = float(wide.call(y)) + 0.05
		var a := TAU * turns * u
		_bulb(foot + Vector3(cos(a) * r, y, sin(a) * r), 0.17, k)
	var fir := Marker3D.new()
	fir.name = "FirTree"
	fir.position = foot + Vector3(0, 0.4, 0)
	fir.set_meta("height", TREE_HEIGHT + 0.6)
	fir.set_meta("radius", TREE_RADIUS)
	_root.add_child(fir)
	fir.owner = _root
	# The star on top: five golden points round a ball.
	var top := foot + Vector3(0, TREE_HEIGHT + 0.6, 0)
	_parts.ball(top, Vector3.ONE * 1.0, C_GOLD)
	for k in 5:
		var a := TAU * k / 5.0 + PI * 0.5
		var dir := Vector3(cos(a), sin(a), 0.0)
		_parts.cylinder(top + dir * 1.2, 0.0, 0.55, 1.6, C_GOLD, _along(dir), 8)

## Glowing bulbs on top of both barriers wherever the road is a green garland (the spiral).
func _garland_lights() -> void:
	var styles: Array = _b.get("_styles")
	var style_of: PackedInt32Array = _b.get("_style_of")
	var n := 0
	for i in range(0, _count, 3):
		var st: Dictionary = styles[style_of[i]]
		if not st.get("lights", false):
			continue
		for side: float in [-1.0, 1.0]:
			_bulb(_at(i, side * (_half + 0.28), 0.62), 0.16, n)
			n += 1

# --- Presents ------------------------------------------------------------------------------

## Stacks of wrapped presents on both sides: a canyon the start straight runs through.
func _presents(s0: float, s1: float) -> void:
	var i := _slice(s0)
	var i1 := _slice(s1)
	var k := 0
	while i < i1:
		var size := _rand(3.0, 5.5)
		for side: float in [-1.0, 1.0]:
			# Far enough out that even a turned box keeps off the barrier (half its diagonal).
			var d := side * (_edge + 0.4 + size * 0.71 + _rand(0.0, 1.0))
			var base := _at(i, d, 0.0)
			base.y = _floor
			if not _b.call("_is_clear", base, size * 0.71 - 0.6):
				continue
			var yaw := atan2(_forward(i).x, _forward(i).z) + _rand(-0.25, 0.25)
			var y := base.y
			var s := size
			for layer in int(_rand(1.0, 3.99)):
				_present(Vector3(base.x, y, base.z), Vector3(s, s * _rand(0.7, 1.0), s), yaw, k)
				y += s * 0.85
				s *= 0.72
				yaw += _rand(-0.5, 0.5)
				k += 1
		i += int(round((size + 1.2) / _step))

func _present(bottom: Vector3, size: Vector3, yaw: float, k: int) -> void:
	var paper := PAPER[k % PAPER.size()]
	var ribbon := RIBBON[(k + 1) % RIBBON.size()]
	if ribbon == paper:
		ribbon = C_WHITE
	var c := bottom + Vector3(0, size.y * 0.5, 0)
	paper = Surf.of(paper, Surf.GIFT)
	ribbon = Surf.of(ribbon, Surf.SATIN)
	_box(c, size, paper, yaw)
	_box(c, Vector3(size.x * 0.18, size.y + 0.04, size.z + 0.04), ribbon, yaw)
	_box(c, Vector3(size.x + 0.04, size.y + 0.04, size.z * 0.18), ribbon, yaw)
	# A bow: two pairs of loops, a knot and two tails.
	var top := bottom + Vector3(0, size.y + 0.04, 0)
	var w := minf(size.x, 4.0)
	for e in 4:
		var turned := Basis(Vector3.UP, yaw + PI * 0.25 + e * PI * 0.5)
		var small := 1.0 if e % 2 == 0 else 0.8
		_parts.ball(top + turned * Vector3(w * 0.15 * small, w * 0.075, 0), Vector3(w * 0.16 * small, w * 0.075, w * 0.075), ribbon, turned * Basis(Vector3.BACK, 0.42))
	_parts.ball(top + Vector3(0, w * 0.06, 0), Vector3(w * 0.055, w * 0.06, w * 0.055), ribbon)

# --- The sofa ------------------------------------------------------------------------------

## The sofa's back and two fat cushions along the raised "block" part of the road.
func _sofa_back(side: float) -> void:
	var styles: Array = _b.get("_styles")
	var style_of: PackedInt32Array = _b.get("_style_of")
	var h: PackedFloat32Array = _b.get("_h")
	var seat := PackedInt32Array()
	for i in _count:
		var st: Dictionary = styles[style_of[i]]
		if st.get("block", false) and h[i] > 1.8:
			seat.append(i)
	if seat.is_empty():
		return
	var depth := 4.0
	var height := 7.0
	var gap := 1.9                    # room for the throw cushions between barrier and backrest
	var middle := side * (_edge + gap + depth * 0.5)
	var pads := maxi(1, roundi(seat.size() * _step / 9.0))
	for n in pads:
		var i := seat[int(float(n) / pads * (seat.size() - 1))]
		var i2 := seat[int(float(n + 1) / pads * (seat.size() - 1))]
		var a := _at(i, middle, 0.0)
		var b := _at(i2, middle, 0.0)
		var yaw := atan2(b.x - a.x, b.z - a.z)
		var length := Vector2(b.x - a.x, b.z - a.z).length()
		var y := minf(a.y, b.y)
		var turn := Basis(Vector3.UP, yaw)
		var c := Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5)
		_box(Vector3(c.x, (_floor + y - 0.3) * 0.5, c.z) - _right[i] * side * gap * 0.5, Vector3(depth + gap, y - 0.3 - _floor, length + 0.1), C_SOFA, yaw)
		_box(Vector3(c.x, (_floor + y + height) * 0.5, c.z) + _right[i] * side * 0.7, Vector3(depth - 1.4, y + height - _floor, length + 0.1), C_SOFA, yaw)
		_parts.add(BevelBox.arrays(Vector3(depth, height + 0.6, length - 0.1), 0.9, 4, 0.25), Transform3D(turn, Vector3(c.x, y + height * 0.5 + 0.1, c.z)), C_SOFA)
	# A knitted blanket hangs over the back, throw cushions lean on it.
	var cushions: Array = [[Color("d8323a"), Surf.WOOL], [Color("fbf4e6"), Surf.PLUSH], [Color("1f7a46"), Surf.LINEN], [Color("ffc233"), Surf.LINEN], [Color("d8323a"), Surf.LINEN], [Color("fbf4e6"), Surf.WOOL]]
	for k in cushions.size():
		var i := seat[int(seat.size() * (0.1 + 0.8 * k / (cushions.size() - 1.0)))]
		var tall := 4.6 if k % 2 == 0 else 3.8
		var fwd := _forward(i)
		var turn := Basis(fwd, side * -0.24) * Basis(Vector3.UP, atan2(fwd.x, fwd.z) + 0.12 * (k % 3 - 1))
		var size := Vector3(1.1, tall, tall)
		_parts.add(BevelBox.arrays(size, 0.42, 3, 0.5), Transform3D(turn, _at(i, side * (_edge + 0.95), tall * 0.5 - 0.3)), Surf.of(cushions[k][0], cushions[k][1]))
	for n in range(int(seat.size() * 0.42), int(seat.size() * 0.58)):
		var i := seat[n]
		var a := _at(i, middle, 0.0)
		var stripe: Color = [Color("c22830"), Color("fbf4e6"), Color("c22830"), Color("1f7a46")][n / 2 % 4]
		var yaw := atan2(_forward(i).x, _forward(i).z)
		_box(Vector3(a.x, a.y + height - 0.9, a.z), Vector3(depth + 0.75, 4.2, _step + 0.06), Surf.of(stripe, Surf.WOOL), yaw)

# --- Level crossing ------------------------------------------------------------------------

## A toy rail straight across the road at s, a present-box tunnel at each end, posts with lamps.
## The train and the barrier arms are made at runtime by LevelCrossing.
func _crossing(root: Node3D, s: float) -> void:
	var i := _slice(s)
	var centre := _at(i, 0.0, 0.0)
	var along := _right[i]  # the rail runs across the road
	var fwd := _forward(i)
	var rail_y := centre.y + 0.05
	var yaw := atan2(along.x, along.z)
	for side: float in [-1.0, 1.0]:
		_box(centre + along * 0.0 + fwd * side * 0.55 + Vector3(0, 0.05, 0), Vector3(0.18, 0.12, PORTAL * 2.0), C_RAIL, yaw)
	var sleepers := int(PORTAL * 2.0 / 1.2)
	for k in sleepers + 1:
		var u := -PORTAL + k * 1.2
		if absf(u) < _edge:
			continue  # on the road the rails lie in the asphalt
		_box(centre + along * u + Vector3(0, -0.02, 0), Vector3(1.9, 0.1, 0.5), C_SLEEPER, yaw)
	# Present-box tunnels: the train waits inside.
	for side: float in [-1.0, 1.0]:
		var c := centre + along * side * (PORTAL + 3.0)
		c.y = _floor
		_present(c, Vector3(6.5, 5.0, 6.5), yaw, 3 if side > 0.0 else 5)
		var mouth := c + along * -side * 3.27 + Vector3(0, 1.6, 0)
		_box(mouth, Vector3(2.6, 3.2, 0.1), C_BLACK, yaw + PI * 0.5)
	# Posts with red-white stripes and a lamp, one on each side before the rail.
	for side: float in [-1.0, 1.0]:
		var foot := centre + along * side * (_edge + 0.5) - fwd * side * 2.0
		foot.y = _floor
		for k in 6:
			_parts.cylinder(foot + Vector3(0, 0.25 + k * 0.5, 0), 0.16, 0.16, 0.5, C_RED if k % 2 == 0 else C_WHITE)
		_parts.ball(foot + Vector3(0, 3.2, 0), Vector3.ONE * 0.3, C_RED)
		_parts.cylinder(foot + Vector3(0, 3.0, 0) - along * side * 0.0 + fwd * 0.0, 0.5, 0.5, 0.08, C_BLACK, Basis(along.cross(Vector3.UP).normalized(), PI * 0.5))
	var crossing := LevelCrossing.new()
	crossing.name = "LevelCrossing"
	crossing.rail_origin = Vector3(centre.x, rail_y + 0.12, centre.z)
	crossing.rail_dir = along
	crossing.portal_a = -PORTAL
	crossing.portal_b = PORTAL
	crossing.road_point = centre
	crossing.road_forward = fwd
	crossing.post_spots = [centre + along * (_edge + 0.5) - fwd * 2.0, centre - along * (_edge + 0.5) + fwd * 2.0]
	crossing.arm_length = _edge + 0.3
	root.add_child(crossing)
	crossing.owner = root

# --- Candy-cane looping --------------------------------------------------------------------

## The looping's rail along the very path the karts ride (LoopRide.pose), in red and white
## stripes like a candy cane, with tubes along its edges and two candy-cane posts with hooks.
func _looping(loop: Dictionary) -> void:
	var i := _slice(float(loop["at"]))
	var ride := LoopRide.new()
	ride.start = Transform3D(Basis(-_right[i], Vector3.UP, _forward(i)), _pos[i] + Vector3.DOWN * LoopRide.ROAD_DROP)
	ride.radius = loop.get("radius", 4.5)
	ride.shift = loop.get("shift", 0.0)
	ride.side_offset = loop.get("side_offset", 2.1)
	ride.lead = loop.get("lead", 0.0)
	ride.lateral = ride.side_offset  # the rail starts on the right lane
	var share := ride.lead_share()
	var half := 1.9
	var guard := 0.9                 # guardrail height
	var n := 200
	var st := SurfaceTool.new()
	var prev := ride.pose(0.0)
	for k in range(1, n + 1):
		var xf := ride.pose(float(k) / n)
		var color := C_RED if (k / 4) % 2 == 0 else C_WHITE
		var a0 := prev.origin - prev.basis.x * half
		var b0 := prev.origin + prev.basis.x * half
		var a1 := xf.origin - xf.basis.x * half
		var b1 := xf.origin + xf.basis.x * half
		# Inside (where the kart rides) and outside, a little apart so both show.
		_quad_both(a0, b0, b1, a1, prev.basis.y, xf.basis.y, color)
		# Guardrails on both edges: a striped wall up from the rail with a round tube on top.
		for side: float in [-1.0, 1.0]:
			# No inner guardrail on the lead-in: karts slide across onto the rail there.
			if side > 0.0 and float(k) / n <= share + 0.02:
				continue
			var w0 := prev.origin + prev.basis.x * side * half
			var w1 := xf.origin + xf.basis.x * side * half
			var wall_color := C_WHITE if (k / 4) % 2 == 0 else C_RED
			_quad_both(w0, w0 + prev.basis.y * guard, w1 + xf.basis.y * guard, w1, prev.basis.x * -side, xf.basis.x * -side, wall_color)
			var p0 := w0 + prev.basis.y * guard
			var p1 := w1 + xf.basis.y * guard
			_parts.cylinder((p0 + p1) * 0.5, 0.2, 0.2, p0.distance_to(p1) + 0.05, C_WHITE if (k / 3) % 2 == 0 else C_RED, _along(p1 - p0), 10)
		prev = xf
	# What holds it up, on the far side (the cameras watch from the other): two candy-cane
	# towers beside the top of the loop, with beams across to the rail, and two big candy canes
	# with hooks, one before and one after the loop.
	var right := -ride.start.basis.x
	var fwd := ride.start.basis.z
	var far := -float(loop.get("view_side", 1.0))
	for u: float in [0.36, 0.5, 0.64]:
		var on_rail := ride.pose(share + u * (1.0 - share))
		# The beam meets the rail on its outside (the side away from the loop's middle).
		var joint := on_rail.origin - on_rail.basis.y * 0.2
		var lateral := right.dot(joint - ride.start.origin)
		var foot := Vector3(joint.x, _floor, joint.z) + right * (far * (_edge + 2.4) - lateral)
		_striped_pole(foot, joint.y - _floor + 0.6, 0.38)
		var top := Vector3(foot.x, joint.y, foot.z)
		_parts.cylinder((top + joint) * 0.5, 0.22, 0.22, top.distance_to(joint), C_WHITE, _along(joint - top), 10)
		_parts.ball(top + Vector3(0, 0.6, 0), Vector3.ONE * 0.5, C_GOLD)
	var height := ride.radius * 2.0 + 1.6
	var mid := ride.start.origin + fwd * (ride.shift * 0.5)
	for side: float in [-1.0, 1.0]:
		var foot := mid + fwd * side * (maxf(ride.shift * 0.5, ride.radius) + 3.5) + right * far * (_edge + 1.6)
		foot.y = _floor
		_striped_pole(foot, height, 0.45)
		var top := foot + Vector3(0, height, 0)
		var prev_p := top
		for k in range(1, 9):
			var a := PI * k / 8.0
			var p := top - fwd * side * (1.3 - cos(a) * 1.3) + Vector3(0, sin(a) * 1.3, 0)
			_parts.cylinder((prev_p + p) * 0.5, 0.45, 0.45, prev_p.distance_to(p) + 0.05, C_WHITE if k % 2 == 0 else C_RED, _along(p - prev_p), 12)
			_parts.ball(p, Vector3.ONE * 0.45, C_WHITE if k % 2 == 0 else C_RED)
			prev_p = p

## A red and white pole straight up from `foot`, stripes about 1.5 m apart.
func _striped_pole(foot: Vector3, height: float, radius: float) -> void:
	var segments := maxi(int(height / 1.5), 2)
	for k in segments:
		var y0 := height * k / segments
		_parts.cylinder(foot + Vector3(0, y0 + height / segments * 0.5, 0), radius, radius, height / segments + 0.02, C_RED if k % 2 == 0 else C_WHITE)

func _quad_both(a0: Vector3, b0: Vector3, b1: Vector3, a1: Vector3, n0: Vector3, n1: Vector3, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	for face: float in [1.0, -1.0]:
		var lift := 0.02 * face
		var v := [a0 + n0 * lift, b0 + n0 * lift, b1 + n1 * lift, a1 + n1 * lift]
		var normal := (n0 + n1).normalized() * face
		var tri := PackedVector3Array([v[0], v[1], v[2], v[0], v[2], v[3]])
		if (v[1] - v[0]).cross(v[2] - v[0]).dot(normal) > 0.0:
			tri = PackedVector3Array([v[0], v[2], v[1], v[0], v[3], v[2]])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var normals := PackedVector3Array()
		for k in 6:
			normals.append(normal)
		arrays[Mesh.ARRAY_VERTEX] = tri
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 3, 4, 5])
		_parts.add(arrays, Transform3D.IDENTITY, color)

# --- Floor things --------------------------------------------------------------------------

func _cookies(c: Vector3) -> void:
	if not _b.call("_is_clear", c, 7.0):
		push_error("Weihnachtsrunde: the cookie plate is on the road; move it.")
		return
	_parts.cylinder(c + Vector3(0, 0.2, 0), 6.0, 5.2, 0.4, Surf.of(C_WHITE, Surf.CERAMIC), Basis.IDENTITY, 40)
	_parts.cylinder(c + Vector3(0, 0.42, 0), 5.0, 5.0, 0.05, Surf.of(Color("dfe7f4"), Surf.CERAMIC), Basis.IDENTITY, 32)
	for k in 7:
		var a := TAU * k / 7.0
		var p := c + Vector3(cos(a) * 3.0, 0.7 + (k % 2) * 0.35, sin(a) * 3.0)
		_parts.cylinder(p, 1.3, 1.3, 0.35, Surf.of(Color("c98a4b") if k % 3 else Color("8a4a26"), Surf.SOIL), Basis(Vector3(sin(a), 0, -cos(a)), 0.15), 16)
		_parts.ball(p + Vector3(0, 0.2, 0), Vector3(0.25, 0.08, 0.25), BAUBLES[k % BAUBLES.size()])
	# A glass of milk beside the plate.
	_parts.cylinder(c + Vector3(7.5, 2.5, 1.5), 1.5, 1.3, 5.0, Color("fbfbff"), Basis.IDENTITY, 20)

func _cat(c: Vector3) -> void:
	if not _b.call("_is_clear", c, 7.0):
		push_error("Weihnachtsrunde: the cat lies on the road; move it.")
		return
	var k := 2.6
	_parts.ball(c + Vector3(0, 1.0, 0) * k, Vector3(2.2, 1.1, 1.5) * k, C_CAT)
	_parts.ball(c + Vector3(0.6, 1.3, 0.2) * k, Vector3(1.4, 0.8, 1.1) * k, C_CAT_LIGHT)
	var head := c + Vector3(-1.9, 1.15, 0.4) * k
	_parts.ball(head, Vector3(0.95, 0.85, 0.9) * k, C_CAT)
	_parts.ball(head + Vector3(-0.55, -0.2, 0.0) * k, Vector3(0.45, 0.35, 0.5) * k, C_CAT_LIGHT)
	for e: float in [-1.0, 1.0]:
		_parts.cylinder(head + Vector3(0.1, 0.8, e * 0.5) * k, 0.0, 0.32 * k, 0.6 * k, C_CAT, Basis(Vector3.FORWARD, 0.15))
		# Closed eyes: little dark lines.
		_parts.ball(head + Vector3(-0.78, 0.12, e * 0.32) * k, Vector3(0.04, 0.03, 0.16) * k, C_BLACK)
	_parts.ball(head + Vector3(-0.95, -0.1, 0) * k, Vector3.ONE * 0.08 * k, Color("ff8fb0"))
	# The tail curled round the front.
	var prev := c + Vector3(2.0, 0.5, 0.0) * k
	for t in range(1, 9):
		var a := PI * t / 8.0
		var p := c + Vector3(2.0 * cos(a), 0.45, 1.6 * sin(a) + 0.3) * k
		_parts.cylinder((prev + p) * 0.5, 0.3 * k, 0.3 * k, prev.distance_to(p), C_CAT if t < 7 else C_WHITE, _along(p - prev), 10)
		prev = p
