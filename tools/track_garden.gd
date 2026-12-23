class_name TrackGarden extends RefCounted
## The garden things of Gartenrunde, called by tools/build_round_track.gd for a track entry with
## "garden": {...}. Everything is built from toy shapes (ToyParts) into one mesh file
## (scenes/tracks/<id>_garden.res); a GardenLife node (scripts/track/garden_life.gd) adds what
## moves: the sprinkler's water and the splash when a kart drives through the puddle.
## Nothing here has collision: the invisible walls keep every kart on the
## road, so no garden thing can stop, block or reset anyone.
##
##   "garden": {
##       "can": s,            the watering can beside the jump whose lip is at s (spout over the ramp)
##       "hose": s,           the garden hose lying across the road (on the small bump at s)
##       "molehill": s,       molehills beside the road and a mole peeking out (bump at s)
##       "tulips": [s0, s1],  tulips arching over the road like a tunnel
##       "puddle": [s, sideways], a puddle on the road (karts splash through)
##       "sprinkler": Vector2(x, z), a lawn sprinkler; its water sweeps over the road
##       "bench": side,       the bench's backrest along the flat top of the deck (side -1 left, 1 right)
##       "gnomes": [[s, side, out], ...], garden gnomes watching (side -1 left, 1 right; out = metres from the road edge)
##       "terrace": [z, x0, x1], the wooden terrace along the top of the map (z = its front edge)
##       "hedge": [z, x0, x1],   a hedge along the bottom
##   }
## All replacements by nicer Blender models are listed in docs/BACKLOG.md (local jobs).

const GNOME_SCALE := 2.6
const TULIP_TOP := 8.2        ## apex of the tulip arches over the road (chase camera: at most ~3.4 m over the kart)
const TULIP_FOOT := 6.0       ## stems stand this far from the centre line
const TULIP_EVERY := 4        ## one arch every this many slices (3 m)
const TULIP_COLORS: Array[Color] = [Color("e8282a"), Color("ffc81e"), Color("ff6fa8"), Color("ff7a12"), Color("b04de0")]

const C_STEM := Color("2f9e3c")
const C_LEAF := Color("45b83e")
static var C_CAN := Surf.of(Color("2f7fe8"), Surf.PAINTED)
static var C_CAN_DARK := Surf.of(Color("1f5fc0"), Surf.PAINTED)
const C_HOSE := Color("2fc04a")
const C_REEL := Color("ffc81e")
static var C_SOIL := Surf.of(Color("7a4a26"), Surf.SOIL)
static var C_SOIL_DARK := Surf.of(Color("5e3518"), Surf.SOIL)
static var C_MOLE := Surf.of(Color("3b3640"), Surf.PLUSH)
const C_PINK := Color("ff8fb0")
const C_WHITE := Color("f4f6fb")
static var C_SKIN := Surf.of(Color("ffc9a0"), Surf.CERAMIC)
static var C_HAT := Surf.of(Color("e3241b"), Surf.CERAMIC)
static var C_COAT := Surf.of(Color("2f7fe8"), Surf.CERAMIC)
static var C_COAT_2 := Surf.of(Color("3fb44a"), Surf.CERAMIC)
static var C_BOOT := Surf.of(Color("6b3a1c"), Surf.CERAMIC)
static var C_WOOD := Surf.of(Color("c98a4b"), Surf.WOOD_X)
static var C_WOOD_DARK := Surf.of(Color("9a6532"), Surf.WOOD_X)
static var C_HEDGE := Surf.of(Color("2a8a36"), Surf.LEAVES)
static var C_HEDGE_LIGHT := Surf.of(Color("3fae46"), Surf.LEAVES)
const C_WATER := Color("59b7f0")
static var C_POT := Surf.of(Color("d0602e"), Surf.PAINTED)

var _b: Object
var _pos := PackedVector3Array()
var _right := PackedVector3Array()
var _bank := PackedFloat32Array()
var _count := 0
var _step := 0.75
var _road_y := -0.15
var _ground := -0.18
var _half := 3.6
var _parts: ToyParts
var _water: ToyParts
var _leaves: Node3D   ## holds the leaf balls: they become real leaves when the track loads (SurfaceLook)

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	if not cfg.has("garden"):
		return
	var garden := TrackGarden.new()
	garden._setup(builder)
	garden._build(root, cfg)

func _setup(builder: Object) -> void:
	_b = builder
	_pos = builder.get("_pos")
	_right = builder.get("_right")
	_bank = builder.get("_bank")
	_count = builder.get("_count")
	var consts := (builder.get_script() as Script).get_script_constant_map()
	_step = consts["STEP"]
	_road_y = consts["ROAD_Y"]
	_ground = _road_y - 0.03
	_half = consts["HALF_WIDTH"]

func _build(root: Node3D, cfg: Dictionary) -> void:
	var g: Dictionary = cfg["garden"]
	var id: String = cfg["id"]
	_parts = ToyParts.new(0.55, 0.25)
	_water = ToyParts.new(0.05, 1.0)
	_leaves = Node3D.new()
	_leaves.name = "GardenLeaves"
	root.add_child(_leaves)
	_leaves.owner = root
	var life := GardenLife.new()
	life.name = "GardenLife"
	if g.has("can"):
		_watering_can(float(g["can"]))
	if g.has("hose"):
		_hose(float(g["hose"]))
	if g.has("molehill"):
		_molehill(float(g["molehill"]))
	if g.has("tulips"):
		_tulips(float(g["tulips"][0]), float(g["tulips"][1]))
	if g.has("puddle"):
		var spot := _puddle(root, float(g["puddle"][0]), float(g["puddle"][1]))
		life.puddles.append(spot)
	if g.has("sprinkler"):
		var at: Vector2 = g["sprinkler"]
		life.sprinkler = Vector3(at.x, _ground, at.y)
		life.sprinkler_reach = _sprinkler_reach(life.sprinkler)
		_sprinkler_base(life.sprinkler)
	if g.has("bench"):
		_backrest(float(g["bench"]))
	for gnome: Array in g.get("gnomes", []):
		var foot := _lawn(_slice(float(gnome[0])), float(gnome[1]) * (_half + 0.6 + float(gnome[2])))
		if not _b.call("_is_clear", foot, 1.2):
			push_error("A garden gnome at s=%.0f stands on the road; move it." % float(gnome[0]))
			continue
		life.gnome_heads.append(_gnome(float(gnome[0]), float(gnome[1]), float(gnome[2]), life.gnome_heads.size()))
	if g.has("terrace"):
		_terrace(g["terrace"])
	if g.has("hedge"):
		_hedge(g["hedge"])
	root.add_child(life)
	life.owner = root
	var mesh := _parts.build().mesh as ArrayMesh
	var water := _water.build().mesh as ArrayMesh
	for k in water.get_surface_count():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, water.surface_get_arrays(k))
		mesh.surface_set_material(mesh.get_surface_count() - 1, water.surface_get_material(k))
	var path := "res://scenes/tracks/%s_garden.res" % id
	ResourceSaver.save(mesh, path)
	var body := MeshInstance3D.new()
	body.name = "GardenThings"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	print("garden: %d gnomes, puddles=%d, sprinkler=%s" % [life.gnome_heads.size(), life.puddles.size(), str(g.has("sprinkler"))])

# --- Helpers -------------------------------------------------------------------------------

func _slice(s: float) -> int:
	return posmod(int(round(s / _step)), _count)

## A point d metres right of slice i's centre line, h metres above its road surface.
func _at(i: int, d: float, h: float) -> Vector3:
	var k := posmod(i, _count)
	return _pos[k] + _right[k] * d + Vector3(0, _road_y + h - d * _bank[k], 0)

## The same point down on the lawn.
func _lawn(i: int, d: float) -> Vector3:
	var p := _at(i, d, 0.0)
	return Vector3(p.x, _ground, p.z)

func _forward(i: int) -> Vector3:
	var d := _pos[posmod(i + 1, _count)] - _pos[posmod(i - 1, _count)]
	d.y = 0.0
	return d.normalized()

## A basis whose y axis points along `dir`.
static func _along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)

## A tube from a to b (radius r) as one cylinder, with a ball on the joint so chains look round.
func _tube(parts: ToyParts, a: Vector3, b: Vector3, r: float, color: Color) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	parts.cylinder((a + b) * 0.5, r, r, d.length(), color, _along(d), 10)
	parts.ball(b, Vector3.ONE * r, color)

func _box(parts: ToyParts, center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	parts.box(center, size, color, Basis(Vector3.UP, yaw))

func _leaf_ball(at: Vector3, radii: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var ball := MeshInstance3D.new()
	ball.name = "Leaves%d" % _leaves.get_child_count()
	ball.mesh = mesh
	ball.position = at
	ball.scale = radii
	ball.material_override = ToyParts.material(C_HEDGE, 0.8)
	_leaves.add_child(ball)
	ball.owner = _leaves.owner

# --- Things --------------------------------------------------------------------------------

## The garden bench's backrest: two long boards on posts along the deck's flat top, on one side.
func _backrest(side: float) -> void:
	var deck: PackedByteArray = _b.get("_deck")
	var h: PackedFloat32Array = _b.get("_h")
	var top := 0.0
	for i in _count:
		if deck[i]:
			top = maxf(top, h[i])
	var flat := func(i: int) -> bool: return deck[posmod(i, _count)] == 1 and h[posmod(i, _count)] > top - 0.05
	var d := side * (_half + 0.85)
	for i in _count:
		if not (flat.call(i) and flat.call(i + 1)):
			continue
		var a := _at(i, d, 0.0)
		var b := _at(i + 1, d, 0.0)
		var yaw := atan2(b.x - a.x, b.z - a.z)
		var length := Vector2(b.x - a.x, b.z - a.z).length() + 0.04
		for board: float in [1.25, 2.15]:
			_box(_parts, (a + b) * 0.5 + Vector3(0, board, 0), Vector3(0.22, 0.6, length), C_WOOD if board < 2.0 else C_WOOD.darkened(0.06), yaw)
		if i % 8 == 0:
			_box(_parts, a + Vector3(0, 1.2, 0) + _right[i] * side * 0.12, Vector3(0.28, 2.6, 0.32), C_WOOD_DARK, yaw)

## A big blue watering can beside the jump: its spout reaches over the ramp toward the lip.
func _watering_can(lip_s: float) -> void:
	var lip := _slice(lip_s)
	var start := lip - int(round(10.0 / _step))
	var side := -1.0
	var body := _lawn(start, side * 10.5)
	var fwd := _forward(start)
	var r := 2.6
	var h := 4.2
	_parts.cylinder(body + Vector3(0, h * 0.5, 0), r, r * 1.08, h, C_CAN, Basis.IDENTITY, 20)
	_parts.cylinder(body + Vector3(0, h + 0.12, 0), r * 0.55, r * 0.95, 0.25, C_CAN_DARK, Basis.IDENTITY, 20)
	_parts.ball(body + Vector3(0, 0.15, 0), Vector3(r * 1.1, 0.2, r * 1.1), C_CAN_DARK)
	# Handle: an arch over the top, from front to back.
	var prev := Vector3.ZERO
	for k in 9:
		var a := PI * k / 8.0
		var p := body + Vector3(0, h + 0.2, 0) + fwd * cos(a) * (r * 0.75) + Vector3(0, sin(a) * 1.5, 0)
		if k > 0:
			_tube(_parts, prev, p, 0.18, C_CAN_DARK)
		prev = p
	# Spout: from the body's low front side up to the road's edge, with the rose at its end, high
	# above the ramp: the chase camera flies up to ~5 m over the road at the lip, so the spout
	# ends 7.5 m up (at 4 m the camera went right through it).
	var tip := _at(lip - 2, -_half - 0.5, 7.5)
	var root_pt := body + Vector3(0, h * 0.35, 0) + (tip - body).normalized() * r * 0.9
	root_pt.y = body.y + h * 0.35
	var mid := (root_pt + tip) * 0.5 + Vector3(0, 0.6, 0)
	_tube(_parts, root_pt, mid, 0.42, C_CAN)
	_tube(_parts, mid, tip, 0.36, C_CAN)
	var dir := (tip - mid).normalized()
	_parts.cylinder(tip + dir * 0.35, 0.85, 0.4, 0.7, C_CAN_DARK, _along(dir), 16)
	_parts.ball(tip + dir * 0.72, Vector3(0.86, 0.12, 0.86), Color("ffc81e"), _along(dir))
	# A few drops falling from the rose onto the ramp (still, like a picture).
	for k in 5:
		_water.ball(tip + dir * 0.8 + Vector3(sin(k * 2.3) * 0.5, -0.6 - k * 0.7, cos(k * 1.7) * 0.5), Vector3(0.12, 0.2, 0.12), C_WATER)

## A green hose lying over the road across the small bump at s, curling on the lawn both sides,
## with a yellow reel at one end.
func _hose(s: float) -> void:
	var i := _slice(s)
	var prev := Vector3.ZERO
	var n := 26
	for k in n + 1:
		var d := lerpf(-15.0, 15.0, float(k) / n)
		var wob := sin(d * 0.55) * 0.9
		var on_road := absf(d) < _half + 0.7
		var p := (_at(i, d, 0.12) if on_road else _lawn(i, d) + Vector3(0, 0.25, 0)) + _forward(i) * wob
		if k > 0:
			_tube(_parts, prev, p, 0.25, C_HOSE)
		prev = p
	var reel := _lawn(i, 17.5) + Vector3(0, 1.4, 0)
	var axis := _forward(i)
	_parts.cylinder(reel, 1.4, 1.4, 0.25, C_REEL, _along(axis), 20)
	_parts.cylinder(reel + axis * 1.0, 1.4, 1.4, 0.25, C_REEL, _along(axis), 20)
	_parts.cylinder(reel + axis * 0.5, 0.9, 0.9, 1.0, C_HOSE, _along(axis), 20)
	_parts.cylinder(_lawn(i, 17.5) + Vector3(0, 0.7, 0) + axis * 0.5, 0.15, 0.15, 1.4, C_REEL)

## Brown molehills beside the bump at s and a mole peeking out of the big one.
func _molehill(s: float) -> void:
	var i := _slice(s)
	for side: float in [-1.0, 1.0]:
		var c := _lawn(i, side * (_half + 3.2))
		_parts.ball(c, Vector3(2.4, 1.3, 2.2), C_SOIL)
		_parts.ball(c + Vector3(0.6, 0.6, -0.4), Vector3(0.8, 0.5, 0.7), C_SOIL_DARK)
	var far := _lawn(i + 9, 9.5)
	_parts.ball(far, Vector3(1.6, 0.9, 1.5), C_SOIL)
	# The mole on the left hill, looking at the road.
	var hill := _lawn(i, -(_half + 3.2))
	var look := _right[i]
	var head := hill + Vector3(0, 1.45, 0) + look * 0.5
	_parts.ball(head, Vector3(0.75, 0.7, 0.75), C_MOLE)
	_parts.ball(head + look * 0.65 + Vector3(0, -0.05, 0), Vector3(0.22, 0.2, 0.22), C_PINK)
	var side := look.cross(Vector3.UP).normalized()
	for e: float in [-1.0, 1.0]:
		_parts.ball(head + look * 0.55 + side * e * 0.3 + Vector3(0, 0.25, 0), Vector3.ONE * 0.08, Color("1c1d24"))
		_parts.ball(hill + Vector3(0, 0.95, 0) + look * 0.9 + side * e * 0.55, Vector3(0.32, 0.12, 0.25), C_PINK)

## Tulips arching over the road from both sides: a tunnel of stems and big flower cups.
func _tulips(s0: float, s1: float) -> void:
	var i0 := _slice(s0)
	var n := int(round((s1 - s0) / _step))
	var arch := 0
	for k in range(0, n + 1, TULIP_EVERY):
		var i := i0 + k
		for side: float in [-1.0, 1.0]:
			var color := TULIP_COLORS[(arch + (1 if side > 0.0 else 0) * 2) % TULIP_COLORS.size()]
			var foot := _lawn(i, side * TULIP_FOOT)
			var top := _at(i, side * 1.0, 0.0)
			top.y = foot.y + TULIP_TOP
			var ctrl := Vector3(foot.x, foot.y + TULIP_TOP * 0.9, foot.z)
			var prev := foot
			for t in range(1, 9):
				var u := t / 8.0
				var p := foot.lerp(ctrl, u).lerp(ctrl.lerp(top, u), u)
				_tube(_parts, prev, p, 0.16, C_STEM)
				prev = p
			# The flower: a cup of petals hanging from the top, opening toward the road below.
			var cup := top + Vector3(0, -0.6, 0)
			_parts.ball(cup, Vector3(0.95, 1.15, 0.95), color)
			for p in 3:
				var a := TAU * p / 3.0 + arch
				_parts.ball(cup + Vector3(cos(a) * 0.55, -0.35, sin(a) * 0.55), Vector3(0.45, 0.8, 0.45), color.lightened(0.12))
			# Two long leaves at the foot.
			var fwd := _forward(i)
			for e: float in [-1.0, 1.0]:
				_parts.ball(foot + Vector3(0, 1.2, 0) + fwd * e * 0.6, Vector3(0.35, 1.6, 0.18), C_LEAF, Basis(_right[i], e * 0.35))
		arch += 1

## A puddle on the road: flat shiny water with a few lighter ripples. Returns its spot for
## GardenLife (x, y of the road surface, z, radius).
func _puddle(root: Node3D, s: float, sideways: float) -> Vector4:
	var i := _slice(s)
	var c := _at(i, sideways, 0.0)
	var yaw := atan2(_forward(i).x, _forward(i).z)
	var basis := Basis(Vector3.UP, yaw)
	# Toon water (the ponds' shader) in a wobbly oval, with a foam ring at its edge.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 40
	var rings := 4
	for k in segments:
		var a0 := TAU * k / segments
		var a1 := TAU * (k + 1) / segments
		var edge := func(a: float) -> Vector3:
			var wob := 1.0 + 0.12 * sin(3.0 * a + 1.3) + 0.07 * sin(5.0 * a)
			return basis * Vector3(cos(a) * 3.0 * wob, 0.0, sin(a) * 4.3 * wob)
		var e0: Vector3 = edge.call(a0)
		var e1: Vector3 = edge.call(a1)
		for r in rings:
			var f0 := float(r) / rings
			var f1 := float(r + 1) / rings
			var pts := [e0 * f0, e1 * f0, e1 * f1, e0 * f1]
			var uvs := [1.0 - f0, 1.0 - f0, 1.0 - f1, 1.0 - f1]
			for idx: int in [0, 2, 1, 0, 3, 2]:
				st.set_uv(Vector2(uvs[idx], 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[idx])
	var water := MeshInstance3D.new()
	water.name = "Puddle"
	water.mesh = st.commit()
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/toon_water.gdshader")
	material.set_shader_parameter("ripple_scale", 1.6)
	material.set_shader_parameter("foam_width", 0.16)
	water.material_override = material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = c + Vector3(0, 0.025, 0)
	root.add_child(water)
	water.owner = root
	return Vector4(c.x, c.y, c.z, 4.0)

## How far the sprinkler's water flies: to just past the far side of the nearest road.
func _sprinkler_reach(at: Vector3) -> float:
	var best := INF
	for p in _pos:
		best = minf(best, Vector2(p.x - at.x, p.z - at.z).length())
	return best + _half + 1.5

func _sprinkler_base(at: Vector3) -> void:
	_parts.ball(at, Vector3(1.4, 0.35, 1.4), C_HOSE)
	_parts.cylinder(at + Vector3(0, 0.6, 0), 0.25, 0.35, 0.9, C_REEL)
	# A hose from the sprinkler off across the lawn.
	var prev := at + Vector3(0, 0.2, 0)
	for k in 1:
		var p := at + Vector3(4.0, 0.2, 3.0)
		_tube(_parts, prev, p, 0.22, C_HOSE)
		prev = p

## A garden gnome beside slice s, `out` metres beyond the barrier, looking at the road.
## Returns the head point (GardenLife turns the heads toward passing karts).
func _gnome(s: float, side: float, out: float, number: int) -> Vector3:
	var i := _slice(s)
	var foot := _lawn(i, side * (_half + 0.6 + out))
	var look := -_right[i] * side
	var k := GNOME_SCALE
	var coat := C_COAT if number % 2 == 0 else C_COAT_2
	var across := look.cross(Vector3.UP).normalized()
	for e: float in [-1.0, 1.0]:
		_parts.ball(foot + across * e * 0.22 * k + look * 0.1 * k + Vector3(0, 0.08 * k, 0), Vector3(0.16, 0.1, 0.24) * k, C_BOOT)
	_parts.cylinder(foot + Vector3(0, 0.5 * k, 0), 0.3 * k, 0.42 * k, 0.85 * k, coat)
	_parts.ball(foot + Vector3(0, 0.55 * k, 0) + look * 0.12 * k, Vector3(0.36, 0.3, 0.3) * k, coat)
	_parts.cylinder(foot + Vector3(0, 0.62 * k, 0), 0.4 * k, 0.4 * k, 0.08 * k, C_BOOT)  # belt
	for e: float in [-1.0, 1.0]:
		_parts.ball(foot + across * e * 0.38 * k + Vector3(0, 0.7 * k, 0) + look * 0.1 * k, Vector3(0.12, 0.25, 0.12) * k, coat)
		_parts.ball(foot + across * e * 0.38 * k + Vector3(0, 0.5 * k, 0) + look * 0.15 * k, Vector3.ONE * 0.1 * k, C_SKIN)
	var head := foot + Vector3(0, 1.1 * k, 0)
	_parts.ball(head, Vector3.ONE * 0.28 * k, C_SKIN)
	_parts.ball(head + look * 0.27 * k, Vector3.ONE * 0.08 * k, Color("ff9b8a"))
	_parts.cylinder(head + Vector3(0, -0.28 * k, 0) + look * 0.17 * k, 0.24 * k, 0.04 * k, 0.45 * k, C_WHITE, Basis(across, PI))
	_parts.cylinder(head + Vector3(0, 0.42 * k, 0), 0.0, 0.31 * k, 0.75 * k, C_HAT)
	for e: float in [-1.0, 1.0]:
		_parts.ball(head + look * 0.24 * k + across * e * 0.1 * k + Vector3(0, 0.06 * k, 0), Vector3.ONE * 0.04 * k, Color("1c1d24"))
	return head

## The wooden terrace along the map's top edge, with flower pots on it.
func _terrace(t: Array) -> void:
	var z: float = t[0]
	var x0: float = t[1]
	var x1: float = t[2]
	var depth := 26.0
	var planks := int((x1 - x0) / 3.0)
	for p in planks:
		var x := x0 + (p + 0.5) * (x1 - x0) / planks
		_box(_parts, Vector3(x, _ground + 0.6, z - depth * 0.5), Vector3((x1 - x0) / planks - 0.12, 1.2, depth), C_WOOD if p % 2 == 0 else C_WOOD.darkened(0.08))
	_box(_parts, Vector3((x0 + x1) * 0.5, _ground + 0.3, z + 0.3), Vector3(x1 - x0, 0.6, 0.6), C_WOOD_DARK)
	for k in 5:
		var x := lerpf(x0 + 12.0, x1 - 12.0, k / 4.0)
		var pot := Vector3(x, _ground + 1.2, z - 4.0)
		_parts.cylinder(pot + Vector3(0, 1.3, 0), 1.6, 1.15, 2.6, C_POT, Basis.IDENTITY, 16)
		_leaf_ball(pot + Vector3(0, 3.4, 0), Vector3(2.0, 1.6, 2.0))
		_parts.ball(pot + Vector3(0.6, 4.4, 0.3), Vector3(0.7, 0.7, 0.7), TULIP_COLORS[k % TULIP_COLORS.size()])

## A round-topped hedge along the bottom edge.
func _hedge(t: Array) -> void:
	var z: float = t[0]
	var x0: float = t[1]
	var x1: float = t[2]
	var n := int((x1 - x0) / 3.2)
	for k in n + 1:
		var x := lerpf(x0, x1, float(k) / n)
		_leaf_ball(Vector3(x, _ground + 2.5 + 0.25 * sin(k * 1.9), z + 2.0), Vector3(3.0, 2.9, 2.6))
