class_name TrackBath extends TrackRoom
## The bathroom of the track Piratenbad, called by tools/build_round_track.gd when a track's config has
## "bath": the bathtub whose rim carries the road, the stack of towels that leads up to it, the pirate
## ship the road runs over, sponges to land in, a washing machine with a road through its drum, a step
## stool, three rolls of toilet paper, and the furniture. Still things go into <id>_bath.res; water,
## swimmers, bubbles and the turning drum are a BathLife node. No collision anywhere: the karts stay
## between the track's own walls.

const A0 := Vector2(-114, -142)          ## the walls
const A1 := Vector2(127, 40)
const TALL := 80.0
const RIM_Y := 5.42                      ## top of the bathtub's rim (the road lies on it)
const RIM := Rect2(14.0, -122.0, 89.0, 71.0)   ## the middle of the rim
const RIM_R := 18.5                      ## radius of its corners
const WATER := 3.9
const WASHER := Vector3(-14.0, 6.4, -58.5)     ## middle of the drum above the floor
const DRUM_R := 8.2
const WASHER_HALF := Vector3(12.5, 0.0, 12.0)
const WASHER_TALL := 24.0

static var C_ENAMEL := Surf.of(Color("f6f9fa"), Surf.CERAMIC)
static var C_TUB := Surf.of(Color("1f8fa8"), Surf.CERAMIC)
static var C_CHROME := Surf.of(Color("d5dde6"), Surf.METAL)
static var C_BRASS := Surf.of(Color("e6b03a"), Surf.METAL)
static var C_LACK := Surf.of(Color("f7f8fa"), Surf.PAINTED)
static var C_HULL := Surf.of(Color("8a4f28"), Surf.WOOD_X)
static var C_HULL_B := Surf.of(Color("9a5b30"), Surf.WOOD_X)
static var C_HULL_RED := Surf.of(Color("c22a20"), Surf.PAINTED)
static var C_SHIP := Surf.of(Color("c08a4c"), Surf.WOOD_X)
static var C_SHIP_DARK := Surf.of(Color("5f3a1e"), Surf.WOOD_X)
static var C_SAIL := Surf.of(Color("fbf3df"), Surf.LINEN)
static var C_SAIL_RED := Surf.of(Color("d92c22"), Surf.LINEN)
static var C_IRON := Surf.of(Color("2c303a"), Surf.METAL)
static var C_FOAM := Surf.of(Color("ffffff"), Surf.PLASTER)
static var C_SPONGE := Surf.of(Color("ffc83a"), Surf.FOAM)
static var C_TOWEL_WHITE := Surf.of(Color("fbf4e6"), Surf.WOOL)
const TOWELS: Array[Color] = [Color("1f9ea8"), Color("ffb400"), Color("f6f0e4"), Color("e8476a"), Color("4a7fd8"), Color("f6f0e4"), Color("ff7a2a")]

var _bath: BathLife
var _edge_out := 4.3

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	var bath := TrackBath.new()
	bath._setup(builder)
	bath._build(root, cfg)

func _build(root: Node3D, cfg: Dictionary) -> void:
	var c: Dictionary = cfg["bath"]
	_root = root
	_length = _count * _step
	_rng.seed = 1712
	_parts = ToyParts.new(0.45, 0.4)
	_parts.thrifty = true
	_toys = Node3D.new()
	_toys.name = "BathToys"
	root.add_child(_toys)
	_toys.owner = root
	_leaves = Node3D.new()
	_leaves.name = "BathLeaves"
	root.add_child(_leaves)
	_leaves.owner = root
	_bath = BathLife.new()
	_bath.name = "BathLife"
	_tile_shell()
	_tub()
	_towel_stack(float(c["towels"][0]), float(c["towels"][1]))
	_ship(float(c["ship"][0]), float(c["ship"][1]))
	_sponges(float(c["sponges"]))
	_washer()
	_stool(float(c["stool"][0]), float(c["stool"][1]))
	for s: float in c["rolls"]:
		_paper_roll(s)
	_rim_things()
	_tub_island(Vector3(75, 0, -89))
	_tap()
	_middle()
	_west_loop()
	_toilet(Vector3(-101, 0, -34))
	_basin(Vector3(-2, 0, 32))
	_south_wall()
	_north_east()
	_start_side()
	_foam()
	var path := "res://scenes/tracks/%s_bath.res" % cfg["id"]
	print("bath: %d triangles" % _parts.triangles)
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "BathThings"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	root.add_child(_bath)
	_bath.owner = root

# --- Shapes --------------------------------------------------------------------------------

func _frame(i: int) -> Basis:
	var f := _forward(i)
	f.y = 0.0
	f = f.normalized()
	return Basis(_right[posmod(i, _count)], Vector3.UP, -f)

## A soft four-sided patch with a normal per corner.
func _soft(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, color: Color, both := false) -> void:
	_parts.patch([a, b, c, d] as Array[Vector3], [na, nb, nc, nd] as Array[Vector3], color, both)

## A point on a rounded rectangle (corner radius r), u = 0..1 once round, and the way out from it.
static func _round_rect(rect: Rect2, r: float, u: float) -> Array[Vector2]:
	var w := rect.size.x - 2.0 * r
	var h := rect.size.y - 2.0 * r
	var bend := PI * 0.5 * r
	var s := fposmod(u, 1.0) * (2.0 * (w + h) + 4.0 * bend)
	var corners: Array[Vector2] = [Vector2(rect.end.x - r, rect.end.y - r), Vector2(rect.position.x + r, rect.end.y - r), Vector2(rect.position.x + r, rect.position.y + r), Vector2(rect.end.x - r, rect.position.y + r)]
	var sides := [w, h, w, h]
	for k in 4:
		# A corner, then the straight side after it (south, west, north, east).
		if s < bend:
			var a := PI * 0.5 * k + s / r
			var n := Vector2(cos(a), sin(a))
			return [corners[k] + n * r, n]
		s -= bend
		if s < sides[k] or k == 3:
			var a := PI * 0.5 * (k + 1)
			var n := Vector2(cos(a), sin(a))
			return [corners[k] + n * r + n.rotated(PI * 0.5) * s, n]
		s -= sides[k]
	return []

## A ring, tube or wheel: `profile` = (radius, along the axis), turned about the frame's z axis.
func _turned(frame: Transform3D, profile: PackedVector2Array, color: Color, sides := 48, from := 0.0, to := TAU) -> void:
	for k in sides:
		var a := lerpf(from, to, float(k) / sides)
		var b := lerpf(from, to, float(k + 1) / sides)
		var da := Vector3(cos(a), sin(a), 0)
		var db := Vector3(cos(b), sin(b), 0)
		for j in profile.size() - 1:
			var p := profile[j]
			var q := profile[j + 1]
			var d := (q - p).normalized()
			var side := Vector2(d.y, -d.x)
			var na := frame.basis * (da * side.x + Vector3(0, 0, side.y))
			var nb := frame.basis * (db * side.x + Vector3(0, 0, side.y))
			_soft(frame * (da * p.x + Vector3(0, 0, p.y)), frame * (db * p.x + Vector3(0, 0, p.y)), frame * (db * q.x + Vector3(0, 0, q.y)), frame * (da * q.x + Vector3(0, 0, q.y)), na, nb, nb, na, color)

## A bent pipe through the points.
func _pipe(points: Array[Vector3], r: float, color: Color) -> void:
	for k in points.size() - 1:
		_pole(points[k], points[k + 1], r, color)
		if k > 0:
			_parts.ball(points[k], Vector3.ONE * r, color)

## A toy in a pirate's hat (a bandana for the crew).
func _pirate(id: String, at: Vector3, height: float, yaw: float, captain := false, kind := ToyMotion.Kind.ROCK) -> void:
	_toy(id, at, height, yaw, kind, 0.05 if kind == ToyMotion.Kind.ROCK else 0.4, 0.4 if kind == ToyMotion.Kind.ROCK else 1.2)
	_bath.hats.append(Vector4(_toys.get_child_count() - 1, height, 1.0 if captain else 0.0, 0.0))

# --- Room ----------------------------------------------------------------------------------

func _tile_shell() -> void:
	var walls := _node("Walls")
	var c := (A0 + A1) * 0.5
	var w := A1 - A0
	var wall_mat := ShaderMaterial.new()
	wall_mat.shader = load("res://assets/shaders/tiles.gdshader")
	var sides: Array[Array] = [[Vector2(c.x, A0.y), w.x, 0.0], [Vector2(c.x, A1.y), w.x, PI], [Vector2(A0.x, c.y), w.y, PI * 0.5], [Vector2(A1.x, c.y), w.y, -PI * 0.5]]
	for side: Array in sides:
		var foot: Vector2 = side[0]
		var turn := Basis(Vector3.UP, side[2])
		var long: float = side[1]
		var wall := _slab(walls, "Wall", _spot(foot.x, foot.y, TALL * 0.5) + turn * Vector3(0, 0, -1.0), Vector3(long + 4.0, TALL, 2.0), C_LACK)
		wall.basis = turn
		wall.material_override = wall_mat
		for trim: Array in [[0.7, 1.4, 0.5], [TALL - 1.0, 2.0, 1.2]]:
			var bar := _slab(walls, "Wall", _spot(foot.x, foot.y, trim[0]) + turn * Vector3(0, 0, trim[2] * 0.5), Vector3(long, trim[1], trim[2]), C_LACK)
			bar.basis = turn
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = wall_mat.shader
	floor_mat.set_shader_parameter("floor_mode", 1.0)
	floor_mat.set_shader_parameter("size", 4.0)
	var plane := PlaneMesh.new()
	plane.size = w + Vector2(4, 4)
	var node := MeshInstance3D.new()
	node.name = "TileFloor"
	node.mesh = plane
	node.material_override = floor_mat
	node.position = _spot(c.x, c.y, 0.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	node.owner = _root
	_porthole_window(Vector3(56, 0, A0.y + 0.2), 0.0)
	_porthole_window(Vector3(-62, 0, A0.y + 0.2), 0.0)
	_porthole_window(Vector3(A0.x + 0.2, 0, -84), PI * 0.5)

## A round window like a ship's porthole.
func _porthole_window(foot: Vector3, yaw: float) -> void:
	var at := Transform3D(Basis(Vector3.UP, yaw), Vector3(foot.x, _ground + 40.0, foot.z))
	var disc := CylinderMesh.new()
	disc.top_radius = 15.0
	disc.bottom_radius = 15.0
	disc.height = 0.3
	disc.radial_segments = 64
	var pane := MeshInstance3D.new()
	pane.name = "Pane"
	pane.mesh = disc
	pane.material_override = LivingRoom._mat(Color("a8deff"), 0.2, 0.0, 1.6)
	pane.transform = at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(pane, true)
	pane.owner = _root
	_turned(at, PackedVector2Array([Vector2(18.2, 0.0), Vector2(18.0, 0.8), Vector2(17.2, 1.7), Vector2(15.6, 2.0), Vector2(14.8, 1.5), Vector2(14.6, 0.2)]), C_BRASS, 64)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		_parts.ball(at * Vector3(cos(a) * 16.5, sin(a) * 16.5, 1.8), Vector3.ONE * 0.55, C_CHROME)
	for bar: Array in [[Vector3(-14.8, 0, 0.6), Vector3(14.8, 0, 0.6)], [Vector3(0, -14.8, 0.6), Vector3(0, 14.8, 0.6)]]:
		_pole(at * (bar[0] as Vector3), at * (bar[1] as Vector3), 0.5, C_BRASS)

# --- Bathtub -------------------------------------------------------------------------------

## Half the rim's width: broad where the road runs (north and east), narrow elsewhere.
static func _rim_half(n: Vector2) -> float:
	return lerpf(2.8, 5.5, smoothstep(0.15, 0.6, maxf(n.x, -n.y)))

func _tub() -> void:
	var sides := 176
	# [metres outward from the wide half, height, colour]: from the water over the rim down to the floor.
	var inner: Array[Vector2] = [Vector2(1.5, WATER - 0.6), Vector2(1.1, RIM_Y - 1.2), Vector2(0.55, RIM_Y - 0.35), Vector2(0.75, RIM_Y - 0.06), Vector2(1.3, RIM_Y)]
	var outer: Array[Vector2] = [Vector2(-0.7, RIM_Y), Vector2(-0.2, RIM_Y - 0.1), Vector2(0.0, RIM_Y - 0.45), Vector2(-0.12, RIM_Y - 0.85), Vector2(-0.6, RIM_Y - 1.15), Vector2(-0.9, 3.2), Vector2(-1.5, 1.7), Vector2(-2.3, 0.7), Vector2(-2.5, 0.0)]
	for k in sides:
		var a := _round_rect(RIM, RIM_R, float(k) / sides)
		var b := _round_rect(RIM, RIM_R, float(k + 1) / sides)
		var rows_a: Array[Vector3] = []
		var rows_b: Array[Vector3] = []
		for pair: Array in [[a, rows_a], [b, rows_b]]:
			var at: Vector2 = pair[0][0]
			var n: Vector2 = pair[0][1]
			var half := _rim_half(n)
			for p in inner:
				var q := at - n * (half - p.x)
				(pair[1] as Array[Vector3]).append(_spot(q.x, q.y, p.y))
			for p in outer:
				var q := at + n * (half + p.x)
				(pair[1] as Array[Vector3]).append(_spot(q.x, q.y, p.y))
		for j in rows_a.size() - 1:
			var color := C_ENAMEL if j < inner.size() + 3 else (C_BRASS if j == inner.size() + 3 else C_TUB)
			var na := _row_normal(rows_a, j, a[1])
			var nb := _row_normal(rows_b, j, b[1])
			var na2 := _row_normal(rows_a, j + 1, a[1])
			var nb2 := _row_normal(rows_b, j + 1, b[1])
			_soft(rows_a[j], rows_b[j], rows_b[j + 1], rows_a[j + 1], na, nb, nb2, na2, color)
	# Lion's feet of brass.
	for u: float in [0.07, 0.3, 0.44, 0.57, 0.7, 0.93]:
		var f := _round_rect(RIM, RIM_R, u)
		var half := _rim_half(f[1])
		var n := Vector3(f[1].x, 0, f[1].y)
		var foot := _spot(f[0].x, f[0].y) + n * (half - 1.5)
		if not _b.call("_is_clear", foot, 1.8):
			continue
		_parts.ball(foot + Vector3(0, 0.7, 0) + n * 0.6, Vector3(1.3, 0.75, 1.3), C_BRASS)
		_parts.ball(foot + Vector3(0, 1.9, 0), Vector3(1.0, 1.5, 1.0), C_BRASS)
		for t: float in [-0.6, 0.0, 0.6]:
			_parts.ball(foot + n * 1.7 + n.cross(Vector3.UP) * t + Vector3(0, 0.35, 0), Vector3.ONE * 0.4, C_BRASS)
	_bath.water = Vector4(WATER + _ground, 0, 0, 0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/toon_water.gdshader")
	mat.set_shader_parameter("shallow_color", Color("4fd3e0"))
	mat.set_shader_parameter("deep_color", Color("0f7fb8"))
	mat.set_shader_parameter("bed_color", Color("e6f4f6"))
	mat.set_shader_parameter("foam_width", 0.13)
	mat.set_shader_parameter("ripple_scale", 0.75)
	var node := MeshInstance3D.new()
	node.name = "TubWater"
	node.mesh = water_mesh()
	node.material_override = mat
	node.position = _spot(RIM.get_center().x, RIM.get_center().y, WATER)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	node.owner = _root

func _row_normal(rows: Array[Vector3], j: int, out: Vector2) -> Vector3:
	var d := rows[mini(j + 1, rows.size() - 1)] - rows[maxi(j - 1, 0)]
	var n := Vector3(out.x, 0, out.y)
	var along := Vector2(d.dot(n), d.y).normalized()
	return n * -along.y + Vector3.UP * along.x

## The water's surface: rings that shrink from the enamel inwards; UV.x says how far from the edge.
static func water_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[float] = [0.0, 1.0, 2.5, 5.0, 9.0, 13.0, 20.0, 30.0, 60.0]
	var sides := 144
	var mid := RIM.get_center()
	for d in rings:
		for k in sides:
			var p := _round_rect(RIM, RIM_R, float(k) / sides)
			var reach := _rim_half(p[1]) - 1.2 + d
			var at: Vector2 = p[0] - p[1] * minf(reach, RIM_R)
			if reach > RIM_R:
				at = at.lerp(mid, clampf((reach - RIM_R) / 20.0, 0.0, 1.0))
			st.set_uv(Vector2(clampf(d / 11.0, 0.0, 1.0), 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(at.x - mid.x, 0, at.y - mid.y))
	for r in rings.size() - 1:
		for k in sides:
			var a := r * sides + k
			var b := r * sides + (k + 1) % sides
			for id: int in [a, b, a + sides, b, b + sides, a + sides]:
				st.add_index(id)
	return st.commit()

# --- Up the towels -------------------------------------------------------------------------

## Folded towels, one on the other, as high as the road above lets them be; the striped one on top is
## the road itself and hangs over both sides.
func _towel_stack(s0: float, s1: float) -> void:
	var from := _slice(s0)
	var to := _slice(s1)
	var thick := 1.12
	for layer in 5:
		var color := Surf.of(TOWELS[layer], Surf.WOOL)
		var pale := Surf.of(TOWELS[layer].lightened(0.25), Surf.WOOL)
		var y0 := layer * thick
		var first := -1
		for i in range(from, to):
			if _at(i, 0, 0).y - _ground > y0 + thick + 0.35:
				first = i
				break
		if first < 0:
			continue
		var half := 4.75 + 0.28 * ((layer * 7) % 3 - 1)
		var step := 2
		var i := first
		while i < to:
			var j := mini(i + step, to)
			for side: float in [-1.0, 1.0]:
				# A fold: round outside, a crease in its middle.
				for part in 2:
					var c0 := y0 + part * thick * 0.5
					for q in 4:
						var a0 := -PI * 0.5 + PI * q / 4.0
						var a1 := -PI * 0.5 + PI * (q + 1) / 4.0
						var p := func(k: int, a: float) -> Vector3:
							var at := _at(k, 0, 0)
							return Vector3(at.x, _ground + c0 + thick * 0.25 * (1.0 + sin(a)), at.z) + _right[k] * side * (half + cos(a) * 0.32)
						var m := func(k: int, a: float) -> Vector3:
							return (_right[k] * side * cos(a) + Vector3.UP * sin(a)).normalized()
						_soft(p.call(i, a0), p.call(j, a0), p.call(j, a1), p.call(i, a1), m.call(i, a0), m.call(j, a0), m.call(j, a1), m.call(i, a1), pale if part == 0 else color)
			i = j
		# The round front end, and the step you see on top of it.
		var frame := _frame(first)
		var at := _at(first, 0, 0)
		at.y = _ground + y0 + thick * 0.5
		_parts.cylinder(at, thick * 0.5, thick * 0.5, half * 2.0 + 0.2, color, frame * Basis(Vector3.BACK, PI * 0.5), 14)
		var deep := 0
		while deep < 10 and first + deep + 2 <= to:
			var a := first + deep
			_soft(_flat_at(a, -half, y0 + thick), _flat_at(a, half, y0 + thick), _flat_at(a + 2, half, y0 + thick), _flat_at(a + 2, -half, y0 + thick), Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, color)
			deep += 2
	# The back of the stack, against the tub.
	var back := _at(to, 0, 0)
	for layer in 5:
		_parts.box(Vector3(back.x, _ground + (layer + 0.5) * thick, back.z), Vector3(9.4, thick * 0.96, 1.6), Surf.of(TOWELS[layer], Surf.WOOL), _frame(to))
	# The top towel hangs down at the sides, with fringes.
	var red := Surf.of(Color("e8452e"), Surf.WOOL)
	for i in range(from + 10, to, 2):
		for side: float in [-1.0, 1.0]:
			var high_a := _at(i, 0, 0).y - _ground
			var high_b := _at(i + 2, 0, 0).y - _ground
			var hang_a := minf(high_a - 0.12, 1.5)
			var hang_b := minf(high_b - 0.12, 1.5)
			if hang_a < 0.1 or hang_b < 0.1:
				continue
			var wave_a := 0.09 * sin(i * 0.9)
			var wave_b := 0.09 * sin((i + 2) * 0.9)
			var n := _right[posmod(i, _count)] * side
			var color := red if (i / 8) % 2 == 0 else C_TOWEL_WHITE
			_soft(_at(i, side * 4.18, -0.08), _at(i + 2, side * 4.18, -0.08), _at(i + 2, side * (5.2 + wave_b), -hang_b), _at(i, side * (5.2 + wave_a), -hang_a),
				(n + Vector3.UP).normalized(), (n + Vector3.UP).normalized(), n, n, color, true)
			if hang_a > 1.2:
				for q in 3:
					var foot := _at(i, side * (5.2 + wave_a), -hang_a) + _forward(i) * q * 0.5
					_rope(foot, foot + Vector3(0, -0.4, 0), 0.05, C_TOWEL_WHITE)

func _flat_at(i: int, d: float, y: float) -> Vector3:
	var p := _at(i, d, 0)
	return Vector3(p.x, _ground + y, p.z)

# --- The pirate ship -----------------------------------------------------------------------

func _ship(s0: float, s1: float) -> void:
	var a := _slice(s0)
	var b := _slice(s1)
	var stern := _at(a, 0, 0)
	var bow := _at(b, 0, 0)
	var deck := _at((a + b) / 2, 0, 0).y - 0.02
	var mid := (stern + bow) * 0.5
	mid.y = 0.0
	var long := Vector2(stern.x - bow.x, stern.z - bow.z).length()
	# The ship's own frame: x to starboard, z from bow to stern (the karts drive toward -z).
	var ship := Transform3D(_frame((a + b) / 2), mid)
	var half := long * 0.5
	var width := func(u: float) -> float:   # u = 0 at the stern, 1 at the bow
		return 6.0 + 1.6 * sin(PI * clampf(u * 1.05, 0.0, 1.0)) - 1.5 * smoothstep(0.75, 1.0, u)
	var water := WATER + _ground
	var rows := 7
	var n_z := 30
	var point := func(iz: int, j: int, side: float) -> Vector3:
		var u := float(iz) / n_z
		var t := float(j) / rows
		var w: float = width.call(u) * (0.7 + 0.36 * sin(t * PI * 0.62))
		var lift := 0.7 * pow(absf(u - 0.45) / 0.55, 2.0)
		return ship * Vector3(side * w, lerpf(water - 0.7, deck + 1.15 + lift, t), half - u * long)
	for side: float in [-1.0, 1.0]:
		for iz in n_z:
			for j in rows:
				var color := C_HULL if j % 2 == 0 else C_HULL_B
				if j == rows - 2:
					color = C_HULL_RED
				elif j == rows - 1:
					color = C_BRASS if iz % 6 == 3 else C_HULL
				var p: Array[Vector3] = [point.call(iz, j, side), point.call(iz + 1, j, side), point.call(iz + 1, j + 1, side), point.call(iz, j + 1, side)]
				var n := (p[1] - p[0]).cross(p[3] - p[0]).normalized()
				if n.dot(ship.basis.x * side) < 0.0:
					n = -n
				_soft(p[0], p[1], p[2], p[3], n, n, n, n, color)
				_soft(p[0] - n * 0.2, p[1] - n * 0.2, p[2] - n * 0.2, p[3] - n * 0.2, -n, -n, -n, -n, C_SHIP)
			# The rail, and the deck beside the road.
			var r0: Vector3 = point.call(iz, rows, side)
			var r1: Vector3 = point.call(iz + 1, rows, side)
			_pole(r0 + Vector3(0, 0.1, 0), r1 + Vector3(0, 0.1, 0), 0.26, C_SHIP_DARK)
			var z0 := half - float(iz) / n_z * long
			var z1 := half - float(iz + 1) / n_z * long
			var in0 := ship * Vector3(side * 4.0, deck - 0.1, z0)
			var in1 := ship * Vector3(side * 4.0, deck - 0.1, z1)
			var out0 := Vector3(r0.x, in0.y, r0.z)
			var out1 := Vector3(r1.x, in1.y, r1.z)
			_soft(in0, in1, out1, out0, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, C_SHIP if iz % 2 == 0 else Surf.of(Color("ad7a40"), Surf.WOOD_X))
		# Gun ports: a red flap, a black barrel. BathLife lets them puff bubbles.
		for z: float in [-10.0, -3.0, 4.0, 11.0]:
			var u := (half - z) / long
			var w: float = float(width.call(u)) * 0.99
			var at := ship * Vector3(side * w, deck - 0.75, z)
			var out := ship.basis.x * side
			_parts.box(at, Vector3(0.5, 1.5, 1.7), C_BRASS, ship.basis)
			_parts.box(at + out * 0.05, Vector3(0.5, 1.2, 1.4), C_IRON, ship.basis)
			_parts.box(at + out * 0.75 + Vector3(0, 1.05, 0), Vector3(1.3, 0.16, 1.6), C_HULL_RED, ship.basis * Basis(Vector3.BACK, side * 0.35))
			_parts.cylinder(at + out * 1.0, 0.36, 0.48, 1.9, C_IRON, _along(out), 18)
			_parts.cylinder(at + out * 1.95, 0.5, 0.5, 0.26, C_BRASS, _along(out), 18)
			_bath.cannons.append(at + out * 2.2)
	# Stern and bow walls under the road.
	for end: float in [1.0, -1.0]:
		var u := 0.0 if end > 0.0 else 1.0
		var w: float = float(width.call(u)) * 0.93
		for j in 4:
			var y0 := lerpf(water - 0.7, deck - 0.5, j / 4.0)
			var y1 := lerpf(water - 0.7, deck - 0.5, (j + 1) / 4.0)
			var bulge := 0.35 * j
			_parts.box(ship * Vector3(0, (y0 + y1) * 0.5, end * (half - 0.35 + (bulge * 0.5 if end < 0.0 else 0.0))), Vector3(w * 2.0 * (0.78 + 0.07 * j), (y1 - y0) * 1.02, 0.7), C_HULL if j % 2 == 0 else C_HULL_B, ship.basis)
	# Planks from the rim to the stern stand on posts in the water.
	for s: float in [266.0, 273.0, 280.0, 287.0]:
		var i := _slice(s)
		for side: float in [-1.0, 1.0]:
			var top := _at(i, side * 3.9, -0.3)
			_pole(Vector3(top.x, water - 1.0, top.z), top + Vector3(0, 1.3, 0), 0.34, C_SHIP_DARK)
			_parts.cylinder(top + Vector3(0, 0.6, 0), 0.44, 0.44, 0.5, C_ROPE_TAN, Basis.IDENTITY, 12)
		_pole(_at(i, -4.2, -0.75), _at(i, 4.2, -0.75), 0.24, C_SHIP_DARK)
	# Masts: a pair on each side of the road, with the yard and the sail between them.
	for mast: Array in [[9.0, 26.0, true], [-7.0, 22.0, false]]:
		var z: float = mast[0]
		var high: float = mast[1]
		var tops: Array[Vector3] = []
		for side: float in [-1.0, 1.0]:
			var foot := ship * Vector3(side * 5.6, deck - 0.3, z)
			_parts.cylinder(foot + Vector3(0, high * 0.5, 0), 0.26, 0.5, high, C_SHIP_DARK, Basis.IDENTITY, 14)
			_parts.cylinder(foot + Vector3(0, 0.6, 0), 0.75, 0.85, 1.0, C_BRASS, Basis.IDENTITY, 16)
			for ring in 4:
				_parts.cylinder(foot + Vector3(0, 3.0 + ring * 4.0, 0), 0.52, 0.52, 0.24, C_ROPE_TAN, Basis.IDENTITY, 14)
			tops.append(foot + Vector3(0, high, 0))
			# Shrouds: a rope ladder down to the rail.
			var feet: Array[Vector3] = []
			for q: float in [-2.6, 0.0, 2.6]:
				var u := (half - (z + q)) / long
				feet.append(ship * Vector3(side * (float(width.call(u)) + 0.25), deck + 1.2, z + q))
			var hook := foot + Vector3(0, high * 0.8, 0)
			for f in feet:
				_rope(f, hook, 0.07, C_ROPE_TAN)
			for h in range(1, 12):
				var t := h / 13.0
				_rope(feet[0].lerp(hook, t), feet[1].lerp(hook, t), 0.05, C_ROPE_TAN)
				_rope(feet[1].lerp(hook, t), feet[2].lerp(hook, t), 0.05, C_ROPE_TAN)
		var top := (tops[0] + tops[1]) * 0.5
		var low := 9.6
		for y: float in [low, high - 2.0]:
			_pole(Vector3(tops[0].x, 0, tops[0].z).lerp(Vector3(tops[1].x, 0, tops[1].z), -0.16) + Vector3(0, deck + y, 0), Vector3(tops[0].x, 0, tops[0].z).lerp(Vector3(tops[1].x, 0, tops[1].z), 1.16) + Vector3(0, deck + y, 0), 0.32, C_SHIP_DARK)
		_sail(Transform3D(ship.basis, Vector3(top.x, 0, top.z)), 13.6, deck + low + 0.2, deck + high - 2.2, mast[2])
		_bath.flags.append(tops[0] + Vector3(0, 0.3, 0))
		_bath.flags.append(tops[1] + Vector3(0, 0.3, 0))
		if mast[2]:   # the crow's nest
			var nest := tops[1] + Vector3(0, -1.4, 0)
			_parts.cylinder(nest, 1.7, 1.25, 1.5, C_HULL, Basis.IDENTITY, 20)
			_parts.cylinder(nest + Vector3(0, 0.78, 0), 1.85, 1.85, 0.22, C_BRASS, Basis.IDENTITY, 20)
			_pirate("katze", nest + Vector3(0, 0.6, 0), 2.6, 0.0)
	# The stern: a cabin on each side with lit windows; the captain steers on the right one.
	for side: float in [-1.0, 1.0]:
		var at := ship * Vector3(side * 6.4, deck - 0.2, half - 3.0)
		_parts.box(at + Vector3(0, 1.9, 0), Vector3(3.4, 3.9, 6.2), C_HULL_B, ship.basis)
		_parts.box(at + Vector3(0, 3.95, 0), Vector3(4.0, 0.36, 6.8), C_SHIP, ship.basis)
		_parts.box(at + Vector3(0, 0.2, 0), Vector3(3.7, 0.4, 6.5), C_BRASS, ship.basis)
		for z: float in [-1.6, 1.6]:
			for face: float in [-1.0, 1.0]:
				var glass := at + ship.basis * Vector3(face * 1.72, 2.2, z)
				_parts.box(glass, Vector3(0.12, 1.7, 1.4), C_BRASS, ship.basis)
				_parts.box(glass + ship.basis.x * face * 0.05, Vector3(0.1, 1.3, 1.0), Surf.of(Color("ffdf7a"), Surf.GLOW), ship.basis)
		for corner: Vector2 in [Vector2(-1.8, -3.2), Vector2(1.8, -3.2), Vector2(-1.8, 3.2), Vector2(1.8, 3.2)]:
			var foot := at + ship.basis * Vector3(corner.x, 4.1, corner.y)
			_pole(foot, foot + Vector3(0, 1.3, 0), 0.13, C_BRASS)
		for bar: Array in [[Vector2(-1.8, -3.2), Vector2(-1.8, 3.2)], [Vector2(1.8, -3.2), Vector2(1.8, 3.2)], [Vector2(-1.8, 3.2), Vector2(1.8, 3.2)]]:
			_pole(at + ship.basis * Vector3(bar[0].x, 5.3, bar[0].y), at + ship.basis * Vector3(bar[1].x, 5.3, bar[1].y), 0.12, C_BRASS)
		# Lanterns.
		var lamp := at + ship.basis * Vector3(0, 6.6, 3.2)
		_pole(at + ship.basis * Vector3(0, 4.0, 3.2), lamp, 0.14, C_IRON)
		_parts.cylinder(lamp + Vector3(0, 0.75, 0), 0.5, 0.6, 1.2, Surf.of(Color("ffd668"), Surf.GLOW), Basis.IDENTITY, 12)
		_parts.cylinder(lamp + Vector3(0, 1.55, 0), 0.05, 0.75, 0.5, C_IRON, Basis.IDENTITY, 12)
		_light(lamp + Vector3(0, 1.2, 0), Color(1.0, 0.75, 0.4), 1.6, 14.0)
	var wheel := ship * Vector3(6.4, deck + 5.4, half - 4.9)
	_pole(wheel + Vector3(0, -1.5, 0), wheel, 0.18, C_SHIP_DARK)
	_turned(Transform3D(ship.basis, wheel), PackedVector2Array([Vector2(0.85, -0.1), Vector2(1.05, -0.1), Vector2(1.05, 0.1), Vector2(0.85, 0.1), Vector2(0.85, -0.1)]), C_HULL, 24)
	for k in 8:
		var a_k := TAU * k / 8.0
		_pole(wheel, wheel + ship.basis * Vector3(cos(a_k), sin(a_k), 0) * 1.45, 0.07, C_SHIP)
	_pirate("maehnenloewe", ship * Vector3(6.4, deck + 4.0, half - 3.2), 3.4, ship.basis.get_euler().y + PI, true)
	_pirate("elch", ship * Vector3(-6.4, deck + 4.0, half - 3.4), 3.2, ship.basis.get_euler().y + PI * 0.8, false, ToyMotion.Kind.HOP)
	_pirate("robbe", ship * Vector3(-5.7, deck - 0.1, -11.5), 2.2, ship.basis.get_euler().y + 0.4)
	# Cargo along the rails.
	for spot: Array in [[Vector3(5.9, 0, 2.0), 0], [Vector3(6.3, 0, 3.6), 0], [Vector3(-6.0, 0, 1.6), 1], [Vector3(-6.2, 0, -2.0), 0], [Vector3(5.7, 0, -3.0), 1], [Vector3(5.4, 0, -13.0), 0]]:
		var at := ship * ((spot[0] as Vector3) + Vector3(0, deck - 0.1, 0))
		if spot[1] == 0:
			_barrel(at, 0.75)
		else:
			_chest(at, 0.9, ship.basis.get_euler().y + PI * 0.5 * signf(spot[0].x), false)
	# Two lights mark the end of the plank.
	for side: float in [-1.0, 1.0]:
		var at := ship * Vector3(side * 5.0, deck + 2.0, -half + 0.6)
		_pole(at - Vector3(0, 2.2, 0), at, 0.24, C_BRASS)
		_parts.ball(at + Vector3(0, 0.5, 0), Vector3.ONE * 0.7, Surf.of(Color("ffb01e"), Surf.GLOW))
	_bath.captain_ship = Vector4(ship.origin.x, deck, ship.origin.z, half)

## A sail that bulges ahead; the big one shows a grinning pirate.
func _sail(at: Transform3D, wide: float, low: float, high: float, face: bool) -> void:
	var nx := 12
	var ny := 8
	var p := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx * 2.0 - 1.0
		var v := float(j) / ny
		var pinch := 1.0 - 0.1 * sin(PI * v)
		var belly := (1.0 - u * u) * sin(PI * v) * 2.2
		return at * Vector3(u * wide * 0.5 * pinch, lerpf(low, high, v) + (0.7 * (1.0 - u * u) if j == 0 else 0.0), -belly)
	for i in nx:
		for j in ny:
			var du: Vector3 = p.call(i + 1, j) - p.call(i, j)
			var dv: Vector3 = p.call(i, j + 1) - p.call(i, j)
			var n := du.cross(dv).normalized()
			var color := C_SAIL if face or (i / 2) % 2 == 0 else C_SAIL_RED
			_soft(p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1), n, n, n, n, color, true)
	for i in nx:   # hems
		_rope(p.call(i, 0), p.call(i + 1, 0), 0.09, C_ROPE_TAN)
	if not face:
		return
	# The friendly skull: seen by the karts that come up the plank (+z).
	var c := at * Vector3(0, lerpf(low, high, 0.52), -1.55)
	var f := at.basis
	var white := Surf.of(Color("fffaf0"), Surf.PLASTER)
	var black := Surf.of(Color("23242c"), Surf.PLASTER)
	for bone: float in [-1.0, 1.0]:
		var d := f * Vector3(3.9, bone * 2.3, 0)
		_rope(c - d + f.z * 0.15, c + d + f.z * 0.15, 0.42, black)
		for e: float in [-1.0, 1.0]:
			for t: float in [-0.5, 0.5]:
				_parts.ball(c + d * e + f * Vector3(t * bone * -0.9, t * 0.9, 0.15), Vector3(0.62, 0.62, 0.35), black, f)
	_parts.ball(c + f * Vector3(0, 0.5, 0.35), Vector3(2.75, 2.45, 0.7), black, f)
	_parts.ball(c + f * Vector3(0, 0.5, 0.6), Vector3(2.45, 2.15, 0.7), white, f)
	_parts.box(c + f * Vector3(0, -1.55, 0.55), Vector3(2.5, 1.4, 0.7), white, f)
	_parts.ball(c + f * Vector3(0.95, 0.45, 1.15), Vector3(0.62, 0.72, 0.25), black, f)
	_parts.ball(c + f * Vector3(1.12, 0.7, 1.36), Vector3(0.2, 0.22, 0.1), white, f)
	_parts.ball(c + f * Vector3(-0.95, 0.45, 1.15), Vector3(0.8, 0.8, 0.25), Surf.of(Color("d92c22"), Surf.PLASTER), f)
	_rope(c + f * Vector3(-2.6, 0.1, 1.0), c + f * Vector3(2.2, 1.75, 0.95), 0.13, Surf.of(Color("d92c22"), Surf.PLASTER))
	_parts.ball(c + f * Vector3(0, -0.35, 1.3), Vector3(0.26, 0.3, 0.14), black, f)
	for k in 7:   # the grin
		var a := lerpf(-0.95, 0.95, k / 6.0)
		_parts.ball(c + f * Vector3(sin(a) * 1.35, -0.55 - cos(a) * 0.75, 0.98), Vector3(0.2, 0.16, 0.14), black, f)

func _barrel(at: Vector3, r: float) -> void:
	_parts.cylinder(at + Vector3(0, r * 0.65, 0), r, r * 0.82, r * 1.3, C_HULL_B, Basis.IDENTITY, 18)
	_parts.cylinder(at + Vector3(0, r * 1.95, 0), r * 0.82, r, r * 1.3, C_HULL_B, Basis.IDENTITY, 18)
	for y: float in [0.4, 1.3, 2.2]:
		_parts.cylinder(at + Vector3(0, r * y, 0), r * 1.03, r * 1.03, r * 0.2, C_IRON, Basis.IDENTITY, 18)
	_parts.cylinder(at + Vector3(0, r * 2.6, 0), r * 0.7, r * 0.7, 0.06, C_SHIP, Basis.IDENTITY, 18)

## A treasure chest; open, it is full of gold.
func _chest(at: Vector3, k: float, yaw: float, open: bool) -> void:
	var f := Basis(Vector3.UP, yaw)
	_parts.box(at + Vector3(0, 0.75 * k, 0), Vector3(3.0, 1.5, 2.0) * k, C_HULL, f)
	for x: float in [-1.35, 0.0, 1.35]:
		_parts.box(at + f * Vector3(x, 0.75, 0) * k, Vector3(0.28, 1.56, 2.08) * k, C_BRASS, f)
	var hinge := Transform3D(f, at + f * Vector3(0, 1.5, -1.0) * k)
	var tilt := hinge * Transform3D(Basis(Vector3.RIGHT, -1.15 if open else 0.0), Vector3.ZERO)
	for q in 6:   # the lid, a half barrel
		var a0 := PI * q / 6.0
		var a1 := PI * (q + 1) / 6.0
		var mid := (a0 + a1) * 0.5
		var c := tilt * (Vector3(0, sin(mid) * 0.92, 1.0 - cos(mid) * 0.95) * k)
		_parts.box(c, Vector3(3.0, 0.22, 0.56) * k, C_HULL_B, tilt.basis * Basis(Vector3.RIGHT, mid - PI * 0.5))
		for x: float in [-1.35, 0.0, 1.35]:
			_parts.box(tilt * (Vector3(x, sin(mid) * 0.96, 1.0 - cos(mid) * 0.99) * k), Vector3(0.28, 0.24, 0.58) * k, C_BRASS, tilt.basis * Basis(Vector3.RIGHT, mid - PI * 0.5))
	if not open:
		_parts.box(at + f * Vector3(0, 1.35, 1.05) * k, Vector3(0.6, 0.7, 0.2) * k, C_BRASS, f)
		return
	var gold := Surf.of(Color("ffc52a"), Surf.METAL)
	for q in 26:
		var p := Vector3(_rng.randf_range(-1.25, 1.25), 0, _rng.randf_range(-0.8, 0.8))
		var y := 1.5 + 0.5 * (1.0 - absf(p.x) / 1.4) + _rng.randf() * 0.15
		_parts.cylinder(at + f * Vector3(p.x, y, p.z) * k, 0.34 * k, 0.34 * k, 0.09 * k, gold, f * Basis(Vector3(_rng.randf() - 0.5, 0, _rng.randf() - 0.5).normalized(), _rng.randf() * 1.0), 14)
	for q in 5:
		_parts.ball(at + f * Vector3(_rng.randf_range(-1.0, 1.0), 2.05, _rng.randf_range(-0.6, 0.6)) * k, Vector3.ONE * 0.24 * k, Surf.of([Color("e8203c"), Color("2f8bff"), Color("28c76f"), Color("b45aff"), Color("ffffff")][q], Surf.BAUBLE))

# --- Sponges, washing machine, stool, rolls ------------------------------------------------

## A heap of sponges on both sides of the landing.
func _sponges(s0: float) -> void:
	var tones: Array[Color] = [Color("ffc83a"), Color("ff8fb0"), Color("7fd6a8"), Color("ff9a4a"), Color("8fc4ff")]
	for side: float in [-1.0, 1.0]:
		for k in 13:
			var s := s0 - 6.0 + k * 2.2
			var i := _slice(s)
			var road := _at(i, 0, 0).y - _ground
			var out := 5.7 + _rng.randf() * 1.6
			var size := Vector3(_rng.randf_range(3.2, 4.4), _rng.randf_range(1.5, 1.9), _rng.randf_range(2.4, 3.2))
			var levels := maxi(1, int((road + 0.8) / 1.6))
			for level in levels:
				var at := _at(i, side * (out + 0.4 * (levels - level) * (0.5 + _rng.randf() * 0.5)), 0)
				if not _b.call("_is_clear", at, 1.2):
					at = _at(i, side * 6.8, 0)
				at.y = _ground + (level + 0.5) * 1.55
				_sponge(at, size, tones[(k + level * 2) % 5], _frame(i) * Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6)) * Basis(Vector3.BACK, _rng.randf_range(-0.12, 0.12)))

func _sponge(at: Vector3, size: Vector3, color: Color, turn: Basis) -> void:
	var tone := Surf.of(color, Surf.FOAM)
	_parts.add(BevelBox.arrays(size, 0.35, 2, 0.12), Transform3D(turn, at), tone)
	var dark := Surf.of(color.darkened(0.32), Surf.FOAM)
	for q in 9:   # holes
		var face := q % 3
		var p := Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.36, 0.36), _rng.randf_range(-0.4, 0.4)) * size
		var e := 1.0 if _rng.randf() < 0.5 else -1.0
		p[[1, 0, 2][face]] = size[[1, 0, 2][face]] * 0.5 * (1.0 if face == 0 else e)
		var r := _rng.randf_range(0.14, 0.3)
		var flat := Vector3(r, r, r)
		flat[[1, 0, 2][face]] = 0.07
		_parts.ball(at + turn * p, flat, dark, turn, 0)

## The washing machine; its road runs in at the front and out at the back.
func _washer() -> void:
	var c := _spot(WASHER.x, WASHER.z, WASHER.y)
	var h := WASHER_HALF
	var top := _ground + WASHER_TALL
	for end: float in [1.0, -1.0]:
		var z := c.z + h.z * end
		# The face round the hole.
		var sides := 72
		var hole := DRUM_R + 0.35
		var n := Vector3(0, 0, end)
		for k in sides:
			var pts: Array[Vector3] = []
			for e in 2:
				var a := TAU * (k + e) / sides
				var d := Vector3(cos(a), sin(a), 0)
				pts.append(c + d * hole + Vector3(0, 0, h.z * end))
				var reach := INF
				if absf(d.x) > 0.001:
					reach = minf(reach, h.x / absf(d.x))
				if d.y > 0.001:
					reach = minf(reach, (top - 0.4 - c.y) / d.y)
				elif d.y < -0.001:
					reach = minf(reach, (c.y - _ground) / -d.y)
				pts.append(c + d * maxf(reach, hole) + Vector3(0, 0, h.z * end))
			if pts[0].y < _ground - 0.05 and pts[2].y < _ground - 0.05:
				continue
			_soft(pts[0], pts[2], pts[3], pts[1], n, n, n, n, C_LACK)
		_turned(Transform3D(Basis.IDENTITY, Vector3(c.x, c.y, z)), PackedVector2Array([Vector2(DRUM_R, -0.4 * end), Vector2(DRUM_R + 0.1, 0.7 * end), Vector2(DRUM_R + 0.7, 1.1 * end), Vector2(DRUM_R + 1.5, 0.8 * end), Vector2(DRUM_R + 1.7, 0.0)]) if end < 0.0
			else PackedVector2Array([Vector2(DRUM_R + 1.7, 0.0), Vector2(DRUM_R + 1.5, 0.8 * end), Vector2(DRUM_R + 0.7, 1.1 * end), Vector2(DRUM_R + 0.1, 0.7 * end), Vector2(DRUM_R, -0.4 * end)]), C_CHROME, 64)
	for side: float in [-1.0, 1.0]:
		_parts.box(Vector3(c.x + side * (h.x - 0.2), _ground + WASHER_TALL * 0.5, c.z), Vector3(0.4, WASHER_TALL, h.z * 2.0), C_LACK)
	_parts.box(Vector3(c.x, top - 0.1, c.z), Vector3(h.x * 2.0 + 0.3, 0.8, h.z * 2.0 + 0.4), Surf.of(Color("dfe6ee"), Surf.PAINTED))
	# The panel: drawer, programme wheel, display, buttons.
	var face := c.z + h.z
	_parts.box(Vector3(c.x, _ground + 20.7, face + 0.12), Vector3(h.x * 2.0 - 0.8, 4.4, 0.5), Surf.of(Color("2b86c8"), Surf.PAINTED))
	_parts.box(Vector3(c.x - 8.2, _ground + 20.7, face + 0.45), Vector3(6.2, 3.2, 0.4), C_LACK)
	_parts.box(Vector3(c.x - 8.2, _ground + 19.8, face + 0.75), Vector3(3.4, 0.5, 0.3), C_CHROME)
	_parts.cylinder(Vector3(c.x + 0.2, _ground + 20.7, face + 0.7), 1.5, 1.7, 0.9, C_CHROME, Basis(Vector3.RIGHT, PI * 0.5), 32)
	_parts.box(Vector3(c.x + 0.2, _ground + 21.6, face + 1.2), Vector3(0.28, 1.2, 0.16), Surf.of(Color("e8203c"), Surf.PAINTED))
	for k in 12:
		var a := TAU * k / 12.0
		_parts.ball(Vector3(c.x + 0.2 + cos(a) * 2.05, _ground + 20.7 + sin(a) * 2.05, face + 0.4), Vector3.ONE * 0.13, C_LACK)
	_parts.box(Vector3(c.x + 6.0, _ground + 21.1, face + 0.4), Vector3(5.0, 2.0, 0.3), Surf.of(Color("10222e"), Surf.PLASTIC))
	_letter("PIRAT", Vector3(c.x + 6.0, _ground + 21.1, face + 0.58), 1.5, Surf.of(Color("5dffc8"), Surf.GLOW), Basis.IDENTITY)
	for k in 5:
		_parts.ball(Vector3(c.x + 4.0 + k * 1.0, _ground + 19.4, face + 0.45), Vector3(0.32, 0.32, 0.2), Surf.of([Color("ff4a5a"), Color("ffc21e"), Color("4dff9a"), Color("4ab8ff"), Color("ffffff")][k], Surf.GLOW))
	# The round glass door stands open.
	var door := Transform3D(Basis(Vector3.UP, 1.9), Vector3(c.x - DRUM_R - 1.2, c.y, face + 0.9)) * Transform3D(Basis.IDENTITY, Vector3(DRUM_R + 1.2, 0, 0))
	_turned(door, PackedVector2Array([Vector2(6.3, -0.7), Vector2(8.2, -0.7), Vector2(8.5, 0.0), Vector2(8.2, 0.7), Vector2(6.3, 0.7), Vector2(6.3, -0.7)]), C_CHROME, 56)
	_bath.door = door
	_bath.drum = Transform3D(Basis.IDENTITY, c)
	# On top: washing powder and a basket.
	_parts.box(Vector3(c.x - 6, top + 3.7, c.z + 5), Vector3(5.6, 7.0, 3.0), Surf.of(Color("ff7a1e"), Surf.PAPER), Basis(Vector3.UP, 0.2))
	_parts.box(Vector3(c.x - 6, top + 4.6, c.z + 5), Vector3(5.7, 2.6, 3.1), Surf.of(Color("fff6e0"), Surf.PAPER), Basis(Vector3.UP, 0.2))
	_letter("BLUBB", Vector3(c.x - 6, top + 4.6, c.z + 5) + Basis(Vector3.UP, 0.2) * Vector3(0, 0, 1.6), 1.7, Surf.of(Color("1f5fc8"), Surf.PAPER), Basis(Vector3.UP, 0.2))
	_basket(Vector3(c.x + 5.0, top + 0.3, c.z + 3.0), 4.0, 4.4)
	_light(c + Vector3(0, 4.5, 0), Color(0.75, 0.92, 1.0), 3.0, 17.0)

## A laundry basket with clothes hanging out.
func _basket(at: Vector3, r: float, tall: float) -> void:
	for k in 6:
		var y := tall * (k + 0.5) / 6.0
		_parts.cylinder(at + Vector3(0, y, 0), r * (0.88 + 0.03 * k), r * (0.86 + 0.03 * k), tall / 6.4, Surf.of(Color("d9a55c") if k % 2 == 0 else Color("c78f48"), Surf.WOOD_X), Basis.IDENTITY, 28)
	_parts.cylinder(at + Vector3(0, tall, 0), r * 1.1, r * 1.1, tall * 0.1, Surf.of(Color("b87c3a"), Surf.WOOD_X), Basis.IDENTITY, 28)
	for k in 9:
		var a := TAU * k / 9.0
		_parts.ball(at + Vector3(cos(a) * r * 0.55, tall * 1.06 + (k % 3) * 0.22 * r * 0.4, sin(a) * r * 0.55), Vector3(r * 0.5, r * 0.26, r * 0.4), Surf.of(TOWELS[k % 7], Surf.WOOL), Basis(Vector3.UP, a))
	_parts.ball(at + Vector3(0, tall * 1.18, 0), Vector3(r * 0.6, r * 0.34, r * 0.6), Surf.of(Color("e8476a"), Surf.WOOL))

## The step stool the road climbs over: four splayed legs and a heart cut into its side.
func _stool(s0: float, s1: float) -> void:
	var a := _slice(s0)
	var b := _slice(s1)
	var i := (a + b) / 2
	var frame := _frame(i)
	var mid := _at(i, 0, 0)
	var long := _at(a, 0, 0).distance_to(_at(b, 0, 0))
	var high := mid.y - _ground - 0.42
	var teal := Surf.of(Color("2fb0a0"), Surf.PAINTED)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var top := mid + frame * Vector3(x * 4.4, -0.45, z * (long * 0.5 - 1.5))
			var foot := top + frame * Vector3(x * 0.9, -high, z * 0.7)
			foot.y = _ground
			_parts.cylinder((top + foot) * 0.5, 0.62, 0.5, top.distance_to(foot), teal, _along(top - foot), 16)
			_parts.cylinder(foot + Vector3(0, 0.15, 0), 0.62, 0.62, 0.3, Surf.of(Color("f3f4f8"), Surf.RUBBER), Basis.IDENTITY, 16)
		_parts.box(mid + frame * Vector3(x * 4.55, -0.75, 0), Vector3(0.5, 1.2, long - 1.0), teal, frame)
		for e: float in [-1.0, 1.0]:
			_parts.ball(mid + frame * Vector3(x * 4.84, -0.62, e * 0.32), Vector3(0.08, 0.36, 0.42), Surf.of(Color("ff6f91"), Surf.PAINTED), frame)
		_parts.ball(mid + frame * Vector3(x * 4.84, -0.9, 0), Vector3(0.07, 0.42, 0.42), Surf.of(Color("ff6f91"), Surf.PAINTED), frame)

## A giant roll of toilet paper lying on its side round the road.
func _paper_roll(s: float) -> void:
	var i := _slice(s)
	var at := _at(i, 0, 0)
	var frame := Transform3D(_frame(i), Vector3(at.x, _ground + 3.5, at.z))
	var r_in := 6.5
	var r_out := 9.3
	var half := 4.1
	var paper := Surf.of(Color("fbfaf6"), Surf.LINEN)
	var card := Surf.of(Color("c99a62"), Surf.PAPER)
	_turned(frame, PackedVector2Array([Vector2(r_in, half), Vector2(r_in, -half)]), card, 48)
	_turned(frame, PackedVector2Array([Vector2(r_in, -half), Vector2(r_out - 0.25, -half), Vector2(r_out, -half + 0.3), Vector2(r_out, half - 0.3), Vector2(r_out - 0.25, half), Vector2(r_in, half)]), paper, 64)
	for end: float in [-1.0, 1.0]:   # the layers, a spiral of thin lines
		for ring in 5:
			var r := lerpf(r_in + 0.3, r_out - 0.4, ring / 4.0)
			for k in 48:
				var a0 := TAU * k / 48.0
				var a1 := TAU * (k + 1) / 48.0
				var y := frame.origin.y + sin(a0) * r
				if y > _ground:
					_rope(frame * Vector3(cos(a0) * r, sin(a0) * r, end * half), frame * Vector3(cos(a1) * r, sin(a1) * r, end * half), 0.035, Surf.of(Color("cfd8e2"), Surf.PAPER))
	# Printed dots round it.
	for k in 20:
		for row in 3:
			var a := TAU * (k + 0.5 * (row % 2)) / 20.0
			var p := frame * Vector3(cos(a) * r_out, sin(a) * r_out, (row - 1) * 2.5)
			if p.y > _ground + 0.4:
				_parts.ball(p, Vector3(0.09, 0.42, 0.42), Surf.of(Color("ff9fb4") if (k + row) % 2 == 0 else Color("8fc4f0"), Surf.LINEN), frame.basis * Basis(Vector3.BACK, a))

# --- Round the tub -------------------------------------------------------------------------

func _bottle(at: Vector3, r: float, tall: float, color: Color, cap: Color, text: String, yaw: float) -> void:
	var body := Surf.of(color, Surf.PLASTIC)
	_parts.cylinder(at + Vector3(0, tall * 0.42, 0), r, r, tall * 0.8, body, Basis.IDENTITY, 28)
	_parts.ball(at + Vector3(0, tall * 0.82, 0), Vector3(r, r * 0.42, r), body)
	_parts.cylinder(at + Vector3(0, tall * 1.0, 0), r * 0.42, r * 0.42, tall * 0.2, Surf.of(cap, Surf.PLASTIC), Basis.IDENTITY, 20)
	_parts.cylinder(at + Vector3(0, tall * 0.42, 0), r * 1.02, r * 1.02, tall * 0.4, Surf.of(Color("fff8ea"), Surf.PAPER), Basis.IDENTITY, 28)
	var f := Basis(Vector3.UP, yaw)
	for k in text.length():
		var a := (k - (text.length() - 1) * 0.5) * 0.62 * 1.35 / r
		var turn := f * Basis(Vector3.UP, a)
		_letter(text[k], at + turn * Vector3(0, tall * 0.42, r * 1.05), 1.25, Surf.of(color.darkened(0.25), Surf.PAPER), turn, 0.06)

func _rim_things() -> void:
	var z := RIM.end.y
	var y := RIM_Y
	_bottle(_spot(55, z, y), 1.9, 8.0, Color("22b38a"), Color("ffd23a"), "MINZE", 0.0)
	_bottle(_spot(60.2, z - 0.2, y), 1.6, 6.4, Color("ff7ab0"), Color("ffffff"), "ROSE", 0.25)
	_bottle(_spot(82, z, y), 2.0, 9.0, Color("3f86f0"), Color("ff7a1e"), "MEER", -0.2)
	# A bar of soap in its shell.
	var dish := _spot(70, z, y)
	_parts.ball(dish + Vector3(0, 0.5, 0), Vector3(3.6, 0.7, 2.3), Surf.of(Color("ffd9a0"), Surf.CERAMIC))
	_parts.add(BevelBox.arrays(Vector3(4.6, 1.5, 2.8), 0.6, 3, 0.15), Transform3D(Basis(Vector3.UP, 0.2), dish + Vector3(0, 1.6, 0)), Surf.of(Color("ff9fc0"), Surf.CERAMIC))
	_letter("SEIFE", dish + Vector3(0, 2.4, 0), 1.0, Surf.of(Color("ffd0e0"), Surf.CERAMIC), Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, -PI * 0.5))
	for k in 12:
		_parts.ball(dish + Vector3(_rng.randf_range(-3.0, 3.0), 1.2 + _rng.randf() * 1.0, _rng.randf_range(-1.8, 1.8)), Vector3.ONE * _rng.randf_range(0.3, 0.75), C_FOAM)
	# On the west rim: a duck family's captain keeps watch (BathLife), a brush and a wash cloth.
	var cloth := _spot(14, -98, y)
	for k in 5:
		_parts.box(cloth + Vector3(0, 0.12 + k * 0.05, k * 0.4 - 0.8), Vector3(6.0 - k * 0.2, 0.22, 4.0 - k * 0.5), Surf.of(Color("ffb400") if k % 2 == 0 else Color("fff1d0"), Surf.WOOL), Basis(Vector3.UP, 0.1))
	_bath.watch.append(Vector4(cloth.x, cloth.y + 0.4, cloth.z, 0.6))
	_bath.watch.append(Vector4(RIM.position.x + 34, _ground + y, z, PI * 0.2))
	# The brush leans against the south side.
	var head := _spot(63, z + 5.0, 8.4)
	_pole(_spot(49, z + 9.0, 0.6), head, 0.55, Surf.of(Color("e0a55a"), Surf.WOOD_X))
	_parts.ball(head + Vector3(1.6, 1.0, -0.2), Vector3(2.7, 0.9, 1.5), Surf.of(Color("e0a55a"), Surf.WOOD_X), Basis(Vector3.BACK, 0.5))

## A sponge island with a palm and the treasure.
func _tub_island(at: Vector3) -> void:
	var top := WATER + 1.2
	_sponge(_spot(at.x, at.z, WATER - 0.2), Vector3(15, 2.8, 12), Color("ffc83a"), Basis(Vector3.UP, 0.3))
	_sponge(_spot(at.x + 3.0, at.z - 1.5, WATER + 1.7), Vector3(7, 1.6, 6), Color("ff9a4a"), Basis(Vector3.UP, -0.3))
	for k in 16:
		var a := TAU * k / 16.0
		_parts.ball(_spot(at.x + cos(a) * 8.4, at.z + sin(a) * 7.2, WATER + 0.1), Vector3.ONE * _rng.randf_range(0.6, 1.2), C_FOAM)
	_chest(_spot(at.x - 3.4, at.z + 1.6, top), 1.35, -0.5, true)
	_bath.palms.append(Vector4(at.x + 3.4, _ground + WATER + 2.4, at.z - 1.6, 11.0))
	_bath.palms.append(Vector4(at.x + 5.2, _ground + WATER + 2.4, at.z - 0.2, 8.0))
	_pirate("dino", _spot(at.x + 0.6, at.z + 3.2, top), 3.4, 0.3, false, ToyMotion.Kind.HOP)
	# X marks the spot.
	for e: float in [-1.0, 1.0]:
		_parts.box(_spot(at.x - 3.4, at.z + 5.4, top + 0.05), Vector3(2.4, 0.12, 0.45), Surf.of(Color("d92c22"), Surf.PAINTED), Basis(Vector3.UP, e * PI * 0.25))

## The great brass tap on the west rim; BathLife pours the water.
func _tap() -> void:
	var x := RIM.position.x
	var z := -76.0
	var foot := _spot(x, z, RIM_Y)
	_parts.cylinder(foot + Vector3(0, 0.4, 0), 2.0, 2.4, 0.8, C_BRASS, Basis.IDENTITY, 28)
	var way: Array[Vector3] = [foot]
	for k in 9:
		var a := PI * k / 8.0
		way.append(foot + Vector3(3.4 - cos(a) * 3.4, 6.5 + sin(a) * 3.4, 0))
	way.append(foot + Vector3(6.8, 5.6, 0))
	_pipe(way, 1.05, C_BRASS)
	_parts.cylinder(foot + Vector3(6.8, 5.3, 0), 1.3, 1.3, 0.8, C_BRASS, Basis.IDENTITY, 24)
	_bath.tap = foot + Vector3(6.8, 4.9, 0)
	for e: float in [-1.0, 1.0]:
		var at := foot + Vector3(0, 0, e * 4.6)
		_parts.cylinder(at + Vector3(0, 0.9, 0), 0.8, 1.0, 1.8, C_BRASS, Basis.IDENTITY, 20)
		for q in 4:
			var a := PI * 0.5 * q + 0.4
			_pole(at + Vector3(0, 2.2, 0), at + Vector3(cos(a) * 1.9, 2.2, sin(a) * 1.9), 0.34, C_BRASS)
			_parts.ball(at + Vector3(cos(a) * 1.9, 2.2, sin(a) * 1.9), Vector3.ONE * 0.48, C_BRASS)
		_parts.ball(at + Vector3(0, 2.5, 0), Vector3(0.7, 0.4, 0.7), Surf.of(Color("e8203c") if e > 0.0 else Color("2f7be8"), Surf.CERAMIC))

func _foam() -> void:
	# Heaps of foam where the water meets the enamel, and round the ship.
	var sides := 60
	for k in sides:
		var u := (k + _rng.randf() * 0.5) / sides
		if sin(u * TAU * 5.0 + 1.0) < 0.1:
			continue
		var p := _round_rect(RIM, RIM_R, u)
		var reach := _rim_half(p[1]) + 0.3
		for q in _rng.randi_range(2, 5):
			var at: Vector2 = p[0] - p[1] * (reach + _rng.randf() * 3.4) + p[1].rotated(PI * 0.5) * _rng.randf_range(-1.6, 1.6)
			if Rect2(24, -100, 19, 48).has_point(at):
				continue
			_parts.ball(_spot(at.x, at.y, WATER + _rng.randf() * 0.5), Vector3.ONE * _rng.randf_range(0.5, 1.4), C_FOAM)
	for heap: Vector3 in [Vector3(52, 4.5, -112), Vector3(80, 4.5, -58), Vector3(55, 4.0, -62), Vector3(20, 3.2, -62)]:
		for k in 26:
			var a := _rng.randf() * TAU
			var r := sqrt(_rng.randf()) * heap.y
			_parts.ball(_spot(heap.x + cos(a) * r, heap.z + sin(a) * r, WATER + (1.0 - r / heap.y) * 1.8), Vector3.ONE * _rng.randf_range(0.6, 1.5), C_FOAM)

# --- Furniture -----------------------------------------------------------------------------

## Between the start and the tub: the laundry basket, a treasure map, boots, a boat.
func _middle() -> void:
	_basket(_spot(76, -27), 6.4, 8.6)
	_toy("schnecke", _spot(76, -27, 9.6), 3.4, 0.4)
	# A treasure map on the tiles.
	var c := Vector2(54, -20)
	var f := Basis(Vector3.UP, 0.25)
	var parch := PackedVector2Array()
	for k in 36:
		var a := TAU * k / 36.0
		var q := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.35) * 8.0, signf(sin(a)) * pow(absf(sin(a)), 0.35) * 5.4) * (1.0 + 0.025 * sin(k * 5.0))
		parch.append(c + q.rotated(-0.25))
	_flat_poly(parch, 0.05, Surf.of(Color("ecd29a"), Surf.PAPER))
	var ink := func(p: Vector2, r: Vector3, color: Color, turn := 0.0) -> void:
		_parts.ball(_spot(c.x, c.y, 0.07) + f * Vector3(p.x, 0, p.y), r, Surf.of(color, Surf.PAPER), f * Basis(Vector3.UP, turn))
	ink.call(Vector2(-4.2, 1.8), Vector3(2.4, 0.04, 1.6), Color("7fb86a"))
	ink.call(Vector2(3.6, -1.6), Vector3(3.0, 0.04, 2.2), Color("7fb86a"))
	ink.call(Vector2(-4.4, -3.0), Vector3(1.6, 0.04, 0.8), Color("7ac4d8"))
	for k in 9:
		var u := k / 8.0
		ink.call(Vector2(-4.2, 1.6).lerp(Vector2(3.0, -1.2), u) + Vector2(0, sin(u * PI) * 2.0), Vector3(0.3, 0.05, 0.12), Color("8a4f28"), -0.6 + u)
	for e: float in [-1.0, 1.0]:
		_parts.box(_spot(c.x, c.y, 0.1) + f * Vector3(3.9, 0, -1.6), Vector3(1.9, 0.06, 0.36), Surf.of(Color("d92c22"), Surf.PAINTED), f * Basis(Vector3.UP, e * PI * 0.25))
	for e: float in [-1.0, 1.0]:   # rolled ends
		_parts.cylinder(_spot(c.x, c.y, 0.45) + f * Vector3(e * 8.0, 0, 0), 0.5, 0.5, 9.6, Surf.of(Color("e2c488"), Surf.PAPER), f * Basis(Vector3.RIGHT, PI * 0.5), 14)
	_pirate("hase", _spot(54, -30), 3.6, 0.1, true, ToyMotion.Kind.HOP)
	_boots(_spot(89, -38), -0.5)
	_bath.boats.append(Vector4(64, _ground, -39, 0.8))
	# Beside the jump: buoys on a rope.
	for k in 5:
		_parts.ball(_spot(48 + k * 2.4, -43.5, 0.9), Vector3.ONE * 0.95, Surf.of(Color("e3241b") if k % 2 == 0 else Color("ffffff"), Surf.PLASTIC))
	# A plunger, for fun.
	var p := _spot(94, -20)
	_parts.ball(p + Vector3(0, 1.1, 0), Vector3(2.5, 1.5, 2.5), Surf.of(Color("d8402c"), Surf.RUBBER))
	_parts.cylinder(p + Vector3(0, 0.3, 0), 2.6, 2.8, 0.6, Surf.of(Color("d8402c"), Surf.RUBBER), Basis.IDENTITY, 28)
	_pole(p + Vector3(0, 2.2, 0), p + Vector3(0.5, 12.0, 0.4), 0.42, Surf.of(Color("e0a55a"), Surf.WOOD_Y))

## A pair of yellow rubber boots.
func _boots(at: Vector3, yaw: float) -> void:
	var f := Basis(Vector3.UP, yaw)
	var yellow := Surf.of(Color("ffc21e"), Surf.PLASTIC)
	for e: float in [-1.0, 1.0]:
		var o := at + f * Vector3(e * 2.0, 0, e * 0.5)
		_parts.cylinder(o + Vector3(0, 4.2, 0), 1.75, 1.45, 5.4, yellow, Basis.IDENTITY, 24)
		_parts.cylinder(o + Vector3(0, 6.9, 0), 1.85, 1.85, 0.5, Surf.of(Color("ffffff"), Surf.PLASTIC), Basis.IDENTITY, 24)
		_parts.cylinder(o + Vector3(0, 7.05, 0), 1.5, 1.5, 0.3, Surf.of(Color("3a3f4a"), Surf.LINEN), Basis.IDENTITY, 24)
		_parts.ball(o + f * Vector3(0, 1.3, 1.6), Vector3(1.65, 1.35, 2.7), yellow, f)
		_parts.box(o + f * Vector3(0, 0.25, 1.3), Vector3(3.2, 0.5, 5.6), Surf.of(Color("e85a1e"), Surf.RUBBER), f)

## Beside the start straight: foam letters, stacking cups, a wind-up fish on a small rug.
func _start_side() -> void:
	var tones: Array[Color] = [Color("e8402c"), Color("ffb400"), Color("2f9ae8"), Color("3fbf5f"), Color("ff7ab0"), Color("8e5ae0"), Color("ff7a2a")]
	for k in 7:
		var turn := Basis(Vector3.UP, 0.12 * sin(k * 2.1)) * Basis(Vector3.BACK, 0.09 * sin(k * 3.7))
		_letter("PIRATEN"[k], _spot(20.0 + k * 5.0, -14.5, 2.3), 6.2, Surf.of(tones[k], Surf.FOAM), turn, 1.3)
	for tower: Array in [[_spot(-28, 14), 4], [_spot(88, 14), 5]]:
		var y := 0.0
		for k in int(tower[1]):
			var r := 3.0 - k * 0.48
			var at: Vector3 = tower[0] + Vector3(0, y, 0)
			_parts.cylinder(at + Vector3(0, 1.1, 0), r * 0.86, r, 2.2, Surf.of(tones[(k * 2 + 1) % 7], Surf.PLASTIC), Basis.IDENTITY, 28)
			_parts.cylinder(at + Vector3(0, 0.25, 0), r * 1.08, r * 1.08, 0.4, Surf.of(tones[(k * 2 + 1) % 7].lightened(0.25), Surf.PLASTIC), Basis.IDENTITY, 28)
			y += 2.2
	var rug := Vector2(-22, -22)
	for ring in 4:
		_parts.cylinder(_spot(rug.x, rug.y, 0.1 + ring * 0.05), 6.4 - ring * 1.6, 6.5 - ring * 1.6, 0.16, Surf.of(Color("ffb400") if ring % 2 == 0 else Color("fff6e0"), Surf.WOOL), Basis.IDENTITY, 44)
	var fish := _spot(rug.x, rug.y, 2.6)
	var f := Basis(Vector3.UP, 0.8)
	var orange := Surf.of(Color("ff7a2a"), Surf.PLASTIC)
	var white := Surf.of(Color("fffaf0"), Surf.PLASTIC)
	_parts.ball(fish, Vector3(1.7, 2.1, 3.0), orange, f)
	for z: float in [-0.9, 1.1]:
		_parts.ball(fish + f * Vector3(0, 0, z), Vector3(1.66, 2.08, 0.34) * (1.0 if z > 0.0 else 1.01), white, f)
	for e: float in [-1.0, 1.0]:
		_parts.ball(fish + f * Vector3(0, e * 1.0, -3.5), Vector3(0.3, 1.5, 0.9), orange, f * Basis(Vector3.RIGHT, e * 0.6))
		_parts.ball(fish + f * Vector3(e * 1.9, -0.3, 0.2), Vector3(0.9, 0.2, 0.7), Surf.of(Color("ffb400"), Surf.PLASTIC), f * Basis(Vector3.BACK, e * -0.5))
		_parts.ball(fish + f * Vector3(e * 1.15, 0.75, 2.05), Vector3.ONE * 0.55, white, f)
		_parts.ball(fish + f * Vector3(e * 1.35, 0.8, 2.42), Vector3.ONE * 0.28, Surf.of(Color("22242c"), Surf.PLASTIC), f)
	_parts.ball(fish + f * Vector3(0, 2.0, -0.2), Vector3(0.25, 0.9, 1.2), Surf.of(Color("ffb400"), Surf.PLASTIC), f)

## Inside the western loop: the fluffy mat, slippers, toothbrushes, the potty, a submarine, scales.
func _west_loop() -> void:
	var mat := Vector2(-48, -80)
	_parts.cylinder(_spot(mat.x, mat.y, 0.2), 14.0, 14.4, 0.5, Surf.of(Color("ff8fa8"), Surf.WOOL), Basis.IDENTITY, 56)
	_parts.cylinder(_spot(mat.x, mat.y, 0.42), 11.4, 11.4, 0.3, Surf.of(Color("fff0f3"), Surf.WOOL), Basis.IDENTITY, 56)
	_parts.cylinder(_spot(mat.x, mat.y, 0.54), 9.2, 9.2, 0.3, Surf.of(Color("ff8fa8"), Surf.WOOL), Basis.IDENTITY, 56)
	for k in 26:   # pompoms round the edge
		var a := TAU * k / 26.0
		_parts.ball(_spot(mat.x + cos(a) * 14.9, mat.y + sin(a) * 14.9, 0.6), Vector3.ONE * 0.75, Surf.of(Color("ffffff") if k % 2 == 0 else Color("ffc21e"), Surf.WOOL))
	# Slippers with bunny ears.
	for e: float in [-1.0, 1.0]:
		var f := Basis(Vector3.UP, 0.5 + e * 0.18)
		var o := _spot(mat.x - 3.0, mat.y - 2.0, 0.7) + f * Vector3(e * 2.4, 0, 0)
		var fur := Surf.of(Color("7fc8f0"), Surf.PLUSH)
		_parts.ball(o + Vector3(0, 0.35, 0), Vector3(1.9, 0.5, 4.0), Surf.of(Color("4a90d0"), Surf.PLUSH), f)
		_parts.ball(o + f * Vector3(0, 1.0, 1.7), Vector3(1.95, 1.35, 2.3), fur, f)
		for ear: float in [-1.0, 1.0]:
			_parts.ball(o + f * Vector3(ear * 0.8, 2.6, 0.7), Vector3(0.4, 1.3, 0.3), fur, f * Basis(Vector3.BACK, ear * -0.25))
			_parts.ball(o + f * Vector3(ear * 0.62, 1.65, 3.3), Vector3.ONE * 0.24, Surf.of(Color("22242c"), Surf.PLASTIC))
		_parts.ball(o + f * Vector3(0, 1.2, 3.95), Vector3(0.36, 0.28, 0.25), Surf.of(Color("ff7a9a"), Surf.PLUSH))
	# The tooth mug with two giant brushes and paste.
	var mug := _spot(-57, -90)
	_parts.cylinder(mug + Vector3(0, 3.6, 0), 3.5, 3.1, 7.2, Surf.of(Color("ff7a3c"), Surf.CERAMIC), Basis.IDENTITY, 36)
	_parts.cylinder(mug + Vector3(0, 7.2, 0), 3.6, 3.6, 0.4, C_ENAMEL, Basis.IDENTITY, 36)
	_parts.cylinder(mug + Vector3(0, 7.42, 0), 3.2, 3.2, 0.1, Surf.of(Color("8a3a1c"), Surf.CERAMIC), Basis.IDENTITY, 36)
	for k in 6:
		_parts.ball(mug + Vector3(cos(k * 1.05) * 3.35, 3.6, sin(k * 1.05) * 3.35), Vector3(0.5, 0.9, 0.5), Surf.of(Color("ffd23a"), Surf.CERAMIC))
	_toothbrush(mug + Vector3(-1.2, 2.0, 0.6), Vector3(-0.28, 1, 0.1), Color("2f9ae8"))
	_toothbrush(mug + Vector3(1.4, 2.0, -0.4), Vector3(0.3, 1, -0.12), Color("3fbf5f"))
	# The potty, with somebody on it.
	var pot := _spot(-35, -60)
	_parts.cylinder(pot + Vector3(0, 1.7, 0), 3.4, 2.7, 3.4, Surf.of(Color("8e5ae0"), Surf.PLASTIC), Basis.IDENTITY, 36)
	_parts.cylinder(pot + Vector3(0, 3.4, 0), 4.0, 3.8, 0.7, Surf.of(Color("a878f0"), Surf.PLASTIC), Basis.IDENTITY, 36)
	_parts.ball(pot + Vector3(-3.6, 4.4, 0), Vector3(0.9, 2.0, 3.0), Surf.of(Color("a878f0"), Surf.PLASTIC))
	_toy("loewenjunges", pot + Vector3(0, 3.3, 0), 4.2, PI * 0.4)
	# The scales.
	var f := Basis(Vector3.UP, -0.3)
	var scale := _spot(-42, -36)
	_parts.add(BevelBox.arrays(Vector3(12, 1.4, 11), 0.7, 3, 0.0), Transform3D(f, scale + Vector3(0, 0.8, 0)), Surf.of(Color("4a7fd8"), Surf.PAINTED))
	_parts.add(BevelBox.arrays(Vector3(10.6, 0.3, 7.0), 0.12, 2, 0.0), Transform3D(f, scale + f * Vector3(0, 1.55, 1.4)), Surf.of(Color("2c3f70"), Surf.RUBBER))
	_parts.cylinder(scale + f * Vector3(0, 1.6, -3.4), 1.7, 1.7, 0.3, C_LACK, Basis.IDENTITY, 32)
	_parts.box(scale + f * Vector3(0.4, 1.82, -3.7), Vector3(0.16, 0.1, 1.5), Surf.of(Color("e8203c"), Surf.PAINTED), f * Basis(Vector3.UP, -0.6))
	_toy("jumbo", scale + Vector3(0, 1.7, 0) + f * Vector3(0, 0, 1.4), 4.4, 0.4)
	_submarine(_spot(-44, -51), 1.5)
	# Along the way out: soap bars as big as cars, dodging is up to the camera only.
	for spot: Array in [[Vector3(-30, 0, -14), Color("ff9fc0"), 0.4], [Vector3(-46, 0, -13), Color("a8e6c8"), -0.3]]:
		var at: Vector3 = spot[0]
		_parts.add(BevelBox.arrays(Vector3(6.4, 2.2, 4.0), 0.9, 3, 0.2), Transform3D(Basis(Vector3.UP, spot[2]), _spot(at.x, at.z, 1.1)), Surf.of(spot[1], Surf.CERAMIC))
		for k in 9:
			_parts.ball(_spot(at.x, at.z) + Vector3(_rng.randf_range(-3.6, 3.6), _rng.randf_range(0.3, 2.4), _rng.randf_range(-2.4, 2.4)), Vector3.ONE * _rng.randf_range(0.35, 0.8), C_FOAM)

func _toothbrush(foot: Vector3, dir: Vector3, color: Color) -> void:
	dir = dir.normalized()
	var turn := _along(dir)
	_parts.cylinder(foot + dir * 7.5, 0.5, 0.75, 15.0, Surf.of(color, Surf.PLASTIC), turn, 16)
	_parts.box(foot + dir * 16.8, Vector3(1.5, 4.4, 0.7), Surf.of(color, Surf.PLASTIC), turn)
	for x in 3:
		for y in 6:
			_parts.box(foot + dir * (15.2 + y * 0.64) + turn * Vector3((x - 1) * 0.46, 0, 1.0), Vector3(0.36, 0.5, 1.3), Surf.of(Color("ffffff") if (x + y) % 2 == 0 else color.lightened(0.4), Surf.PLUSH), turn)

## A yellow toy submarine on its keel.
func _submarine(at: Vector3, k: float) -> void:
	var f := Basis(Vector3.UP, 0.6)
	var yellow := Surf.of(Color("ffc21e"), Surf.PLASTIC)
	var red := Surf.of(Color("e8402c"), Surf.PLASTIC)
	_parts.ball(at + Vector3(0, 2.3, 0) * k, Vector3(2.0, 1.9, 4.2) * k, yellow, f)
	_parts.box(at + Vector3(0, 0.35, 0) * k, Vector3(1.2, 0.7, 4.0) * k, red, f)
	_parts.cylinder(at + f * Vector3(0, 4.4, 0.3) * k, 0.95 * k, 1.15 * k, 1.6 * k, red, f, 22)
	_pole(at + f * Vector3(0, 5.0, 0.3) * k, at + f * Vector3(0, 6.6, 0.3) * k, 0.2 * k, red)
	_pole(at + f * Vector3(0, 6.6, 0.3) * k, at + f * Vector3(0, 6.6, 1.0) * k, 0.24 * k, red)
	for e: float in [-1.0, 1.0]:
		for z: float in [-1.7, 0.0, 1.7]:
			var p := at + f * Vector3(e * 1.92 * sqrt(1.0 - z * z / 17.6), 2.6, z) * k
			_parts.ball(p, Vector3(0.24, 0.72, 0.72) * k, red, f)
			_parts.ball(p + f.x * e * 0.12 * k, Vector3(0.2, 0.5, 0.5) * k, Surf.of(Color("8fe0ff"), Surf.GLOW), f)
		_parts.box(at + f * Vector3(e * 1.4, 2.3, -3.6) * k, Vector3(1.6, 0.2, 1.1) * k, red, f)
	for q in 3:
		_parts.box(at + f * Vector3(0, 2.3, -4.4) * k, Vector3(0.5, 2.6, 0.2) * k, C_BRASS, f * Basis(Vector3.BACK, TAU * q / 3.0))

## The toilet on the west wall (looking east), its brush and a tower of spare rolls.
func _toilet(at: Vector3) -> void:
	var o := _spot(at.x, at.z)
	_parts.ball(o + Vector3(7.0, 3.0, 0), Vector3(5.2, 4.6, 4.4), C_ENAMEL)
	_parts.cylinder(o + Vector3(6.0, 1.0, 0), 4.2, 4.8, 2.2, C_ENAMEL, Basis.IDENTITY, 40)
	_parts.cylinder(o + Vector3(7.4, 8.0, 0), 6.6, 4.8, 5.4, C_ENAMEL, Basis.IDENTITY, 48)
	_parts.cylinder(o + Vector3(7.4, 10.9, 0), 7.0, 6.9, 0.7, Surf.of(Color("2b86c8"), Surf.PAINTED), Basis.IDENTITY, 48)
	_parts.cylinder(o + Vector3(7.4, 11.3, 0), 4.9, 4.9, 0.1, Surf.of(Color("7fd0ea"), Surf.CERAMIC), Basis.IDENTITY, 40)
	_parts.box(o + Vector3(-4.0, 14.0, 0), Vector3(6.4, 12.0, 15.0), C_ENAMEL)
	_parts.box(o + Vector3(-4.0, 20.4, 0), Vector3(7.2, 1.0, 16.0), C_ENAMEL)
	_parts.cylinder(o + Vector3(-4.0, 21.2, 0), 1.3, 1.3, 0.8, C_CHROME, Basis.IDENTITY, 24)
	# The lid stands open, with a smile.
	var lid := Basis(Vector3.BACK, 0.16)
	_parts.cylinder(o + lid * Vector3(1.4, 18.6, 0), 6.8, 6.8, 0.7, Surf.of(Color("2b86c8"), Surf.PAINTED), lid * Basis(Vector3.BACK, PI * 0.5), 48)
	for e: float in [-1.0, 1.0]:
		_parts.ball(o + lid * Vector3(1.95, 20.3, e * 2.2), Vector3(0.3, 1.0, 0.8), C_LACK, lid)
		_parts.ball(o + lid * Vector3(2.2, 20.2, e * 2.1), Vector3(0.2, 0.55, 0.45), Surf.of(Color("1c2330"), Surf.PAINTED), lid)
	for k in 9:
		var a := lerpf(-1.1, 1.1, k / 8.0)
		_parts.ball(o + lid * Vector3(1.95, 17.8 - cos(a) * 2.0, sin(a) * 3.0), Vector3(0.25, 0.35, 0.42), C_LACK, lid)
	_pirate("baer", o + Vector3(1.0, 14.5, -20.4), 5.0, PI * 0.5, true)
	# Brush.
	var b := o + Vector3(2, 0, 14)
	_parts.cylinder(b + Vector3(0, 2.4, 0), 2.0, 2.3, 4.8, C_ENAMEL, Basis.IDENTITY, 28)
	_pole(b + Vector3(0, 4, 0), b + Vector3(0, 14, 0), 0.4, C_CHROME)
	_parts.ball(b + Vector3(0, 14.4, 0), Vector3.ONE * 0.8, Surf.of(Color("2b86c8"), Surf.PLASTIC))
	# Spare rolls.
	for level in 3:
		for k in 3 - level:
			var p := o + Vector3(1.0, 2.6 + level * 4.7, -15.0 - k * 5.4 - level * 2.7)
			var turn := Transform3D(Basis(Vector3.UP, PI * 0.5), p)
			_turned(turn, PackedVector2Array([Vector2(1.0, 2.5), Vector2(1.0, -2.5), Vector2(2.6, -2.5), Vector2(2.6, 2.5), Vector2(1.0, 2.5)]), Surf.of(Color("fbfaf6"), Surf.LINEN), 32)

## The washbasin on the south wall, with a mirror and lamps.
func _basin(at: Vector3) -> void:
	var o := _spot(at.x, at.z)
	var wood := Surf.of(Color("3aa0b0"), Surf.PAINTED)
	_parts.box(o + Vector3(0, 9.0, 0), Vector3(44, 14.0, 12), wood)
	_parts.box(o + Vector3(0, 1.2, 0.6), Vector3(42, 2.4, 10), Surf.of(Color("1f6f80"), Surf.PAINTED))
	_parts.box(o + Vector3(0, 16.7, -0.4), Vector3(46, 1.6, 13.4), Surf.of(Color("f0e2c4"), Surf.WOOD_X))
	for k in 4:
		var x := -16.5 + k * 11.0
		_parts.box(o + Vector3(x, 9.0, -6.05), Vector3(9.6, 11.6, 0.5), Surf.of(Color("4fb6c6"), Surf.PAINTED))
		_parts.ball(o + Vector3(x + (3.6 if k % 2 == 0 else -3.6), 11.0, -6.6), Vector3.ONE * 0.6, C_BRASS)
		# A cut-out anchor on every door.
		_pole(o + Vector3(x, 6.6, -6.4), o + Vector3(x, 11.4, -6.4), 0.24, C_LACK)
		_pole(o + Vector3(x - 1.3, 10.2, -6.4), o + Vector3(x + 1.3, 10.2, -6.4), 0.2, C_LACK)
		for q in 7:
			var a := lerpf(-1.25, 1.25, q / 6.0)
			_parts.ball(o + Vector3(x + sin(a) * 2.0, 8.4 - cos(a) * 1.9, -6.35), Vector3(0.36, 0.3, 0.16), C_LACK)
	for x: float in [-11.0, 11.0]:
		_turned(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), o + Vector3(x, 17.4, -0.4)), PackedVector2Array([Vector2(5.0, 0.0), Vector2(6.2, 2.4), Vector2(6.0, 3.0), Vector2(5.4, 3.0), Vector2(4.0, 0.6), Vector2(0.1, 0.3)]), C_ENAMEL, 40)
		_pipe([o + Vector3(x, 17.4, 4.6), o + Vector3(x, 23.6, 4.6), o + Vector3(x, 25.0, 3.6), o + Vector3(x, 25.0, 1.6), o + Vector3(x, 23.8, 0.8)] as Array[Vector3], 0.6, C_CHROME)
	# The mirror: a ship's wheel.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.82, 0.92, 0.96)
	glass.metallic = 1.0
	glass.roughness = 0.06
	var disc := CylinderMesh.new()
	disc.top_radius = 13.0
	disc.bottom_radius = 13.0
	disc.height = 0.3
	disc.radial_segments = 64
	var mirror := MeshInstance3D.new()
	mirror.name = "Mirror"
	mirror.mesh = disc
	mirror.material_override = glass
	mirror.add_to_group(&"keep_material", true)
	mirror.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), o + Vector3(0, 41, 7.4))
	_root.add_child(mirror)
	mirror.owner = _root
	_turned(Transform3D(Basis(Vector3.UP, PI), o + Vector3(0, 41, 7.4)), PackedVector2Array([Vector2(15.4, 0.0), Vector2(15.0, 1.1), Vector2(13.6, 1.4), Vector2(12.8, 1.0), Vector2(12.6, 0.0)]), Surf.of(Color("a86a34"), Surf.WOOD_X), 56)
	for k in 10:
		var a := TAU * k / 10.0
		var d := Vector3(cos(a), sin(a), 0)
		_pole(o + Vector3(0, 41, 6.9) + d * 15.0, o + Vector3(0, 41, 6.9) + d * 19.0, 0.6, Surf.of(Color("a86a34"), Surf.WOOD_X))
		_parts.ball(o + Vector3(0, 41, 6.9) + d * 19.3, Vector3.ONE * 0.95, C_BRASS)
	_light(o + Vector3(0, 40, -8), Color(1.0, 0.88, 0.7), 2.2, 42.0)
	_bottle(o + Vector3(-1.6, 17.5, 1.0), 1.4, 5.6, Color("ff9a3c"), Color("ffffff"), "", 0.0)
	_bottle(o + Vector3(1.8, 17.5, 0.4), 1.2, 4.6, Color("8e5ae0"), Color("ffd23a"), "", 0.0)
	_flower_pot(o + Vector3(20, 17.4, 1.0), 1.8, 6.0, Color("ffb400"))
	_toy("junge", o + Vector3(-19.5, 17.5, -1.0), 5.2, PI)

## The rest of the south side: fans, a towel rail, a hamper, a door.
func _south_wall() -> void:
	LivingRoom._root = _root
	LivingRoom._materials.clear()
	LivingRoom._meshes.clear()
	var life := _node("Life")
	LivingRoom.crowd(life, _spot(-38, 9.4), 0.0)
	# The towel radiator.
	var o := _spot(62, A1.y - 1.6)
	for x: float in [-9.0, 9.0]:
		_pole(o + Vector3(x, 3, 0), o + Vector3(x, 43, 0), 0.8, C_CHROME)
	for k in 13:
		_pole(o + Vector3(-9, 5.0 + k * 3.0, 0), o + Vector3(9, 5.0 + k * 3.0, 0), 0.5, C_CHROME)
	for towel: Array in [[-3.6, 32.0, 9.0, 15.0, 0], [3.4, 20.0, 9.0, 13.0, 3], [-3.0, 11.0, 10.0, 8.0, 1]]:
		var c := Surf.of(TOWELS[towel[4]], Surf.WOOL)
		_parts.add(BevelBox.arrays(Vector3(towel[2], towel[3], 1.6), 0.6, 2, 0.1), Transform3D(Basis.IDENTITY, o + Vector3(towel[0], float(towel[1]) - float(towel[3]) * 0.4, -0.6)), c)
		for s: float in [0.72, 0.8]:
			_parts.box(o + Vector3(towel[0], float(towel[1]) - float(towel[3]) * s, -1.45), Vector3(float(towel[2]) + 0.05, 0.5, 0.1), C_TOWEL_WHITE)
	# The hamper and a big plant.
	_basket(_spot(92, 28), 7.0, 15.0)
	_big_plant(_spot(112, 20))
	_big_plant(_spot(-104, 28))
	# The door in the south-west, with a porthole.
	var d := _spot(-74, A1.y - 0.3)
	_parts.box(d + Vector3(0, 28, 0), Vector3(30, 56, 0.8), C_TRIM)
	_parts.box(d + Vector3(0, 27, -0.5), Vector3(25, 53, 0.6), Surf.of(Color("2b86c8"), Surf.PAINTED))
	for y: float in [12.0, 24.0]:
		_parts.box(d + Vector3(0, y, -0.8), Vector3(19, 9, 0.3), Surf.of(Color("3f9ad8"), Surf.PAINTED))
	_turned(Transform3D(Basis(Vector3.UP, PI), d + Vector3(0, 40, -0.8)), PackedVector2Array([Vector2(7.4, 0.0), Vector2(7.2, 0.6), Vector2(5.8, 0.8), Vector2(5.6, 0.1), Vector2(0.1, 0.1)]), C_BRASS, 40)
	_parts.cylinder(d + Vector3(0, 40, -1.0), 5.5, 5.5, 0.1, Surf.of(Color("bfeaff"), Surf.GLOW), Basis(Vector3.RIGHT, PI * 0.5), 40)
	_parts.ball(d + Vector3(10.2, 26, -2.0), Vector3.ONE * 1.3, C_BRASS)

## The corner behind the tub: shower curtain, shower head, a shelf of rolled towels.
func _north_east() -> void:
	LivingRoom._root = _root
	var g := _node("Curtains")
	for spot: Array in [[Vector3(120, 5, -116), 26.0, PI * 0.5, Color("ff7a4a")], [Vector3(100, 5, -138), 30.0, 0.0, Color("ffd23a")]]:
		var at: Vector3 = spot[0]
		LivingRoom._curtain(g, spot[1], 50.0, _spot(at.x, at.z, at.y), Surf.of(spot[3], Surf.LINEN), spot[2])
	_pipe([_spot(120, -90, 55.6), _spot(120, -134, 55.6), _spot(116, -138, 55.6), _spot(70, -138, 55.6)] as Array[Vector3], 0.5, C_CHROME)
	for k in 9:
		_turned(Transform3D(Basis(Vector3.UP, PI * 0.5), _spot(86 + k * 3.4, -138, 55.4)), PackedVector2Array([Vector2(0.8, -0.1), Vector2(1.0, -0.1), Vector2(1.0, 0.1), Vector2(0.8, 0.1), Vector2(0.8, -0.1)]), C_BRASS, 12)
	# The shower head rains on the north rim.
	var rain := Vector3(80, 0, -121)
	_pipe([_spot(rain.x, A0.y, 34), _spot(rain.x, A0.y + 12, 38), _spot(rain.x, rain.z, 36)] as Array[Vector3], 0.8, C_CHROME)
	_parts.cylinder(_spot(rain.x, rain.z, 34.4), 1.0, 5.6, 2.6, C_CHROME, Basis.IDENTITY, 40)
	_parts.cylinder(_spot(rain.x, rain.z, 33.0), 5.7, 5.5, 0.5, Surf.of(Color("3a4250"), Surf.RUBBER), Basis.IDENTITY, 40)
	_bath.rain = _spot(rain.x, rain.z, 32.6)
	# Shelves with rolled towels between the windows and the corner.
	for level in 3:
		var y := 26.0 + level * 13.0
		var o := _spot(6, A0.y + 4.0, y)
		_parts.box(o, Vector3(44, 1.2, 8), Surf.of(Color("e6b878"), Surf.WOOD_X))
		for k in 6:
			if (k + level) % 4 == 3:
				_flower_pot(o + Vector3(-17.5 + k * 7.0, 0.6, 0), 1.9, 5.5, PILLOWS[(k + level) % 6])
				continue
			var p := o + Vector3(-17.5 + k * 7.0, 3.5, 0.4)
			var c := Surf.of(TOWELS[(k * 2 + level) % 7], Surf.WOOL)
			_parts.cylinder(p, 2.9, 2.9, 6.6, c, Basis(Vector3.RIGHT, PI * 0.5), 26)
			for ring in 3:
				_turned(Transform3D(Basis.IDENTITY, p + Vector3(0, 0, 3.32)), PackedVector2Array([Vector2(1.1 + ring * 0.8, 0.0), Vector2(0.95 + ring * 0.8, 0.08), Vector2(0.7 + ring * 0.8, 0.0)]), Surf.of(TOWELS[(k * 2 + level) % 7].darkened(0.25), Surf.WOOL), 20)
