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
##       "house": z,          our house behind the terrace (z = its wall): windows, shutters, tiled roof
##       "fence": [x, z0, z1, z], boards along both sides (at -x and x) and along z behind the hedge
##       "patch": [Vector2, r], a round vegetable patch with a scarecrow
##       "beds": [[Vector2, Vector2, [models]], ...], oval flower beds: middle, half sizes, what grows
##       "things": [[model, Vector2, yaw, size], ...], single models (assets/models/garden)
##       "swing": [Vector2, yaw], "picnic": [Vector2, yaw]: his toys on them (GardenLife)
##   }
## All replacements by nicer Blender models are listed in docs/BACKLOG.md (local jobs).

const GNOMES: Array[String] = ["gnome_wave", "gnome_flower", "gnome_can"]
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
static var C_WOOD := Surf.of(Color("c98a4b"), Surf.WOOD_X)
static var C_WOOD_DARK := Surf.of(Color("9a6532"), Surf.WOOD_X)
static var C_HEDGE := Surf.of(Color("2a8a36"), Surf.LEAVES)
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
var _garden_plants: Node3D
var _garden_root: Node3D
var _garden_rng := RandomNumberGenerator.new()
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
	if g.has("terrace"):
		_terrace(g["terrace"])
	if g.has("hedge"):
		_hedge(g["hedge"])
	_garden_plants = Node3D.new()
	_garden_plants.name = "GardenPlants"
	root.add_child(_garden_plants)
	_garden_plants.owner = root
	_garden_root = root
	_garden_rng.seed = 24
	if g.has("house"):
		_garden_house(float(g["house"]))
	if g.has("fence"):
		_garden_fence(g["fence"])
	if g.has("patch"):
		_garden_patch(g["patch"][0], float(g["patch"][1]))
	for bed: Array in g.get("beds", []):
		_garden_bed(bed[0], bed[1], bed[2])
	for thing: Array in g.get("things", []):
		_garden_plant(thing[0], thing[1], float(thing[2]), float(thing[3]))
	if g.has("swing"):
		life.swing = Vector4(g["swing"][0].x, _ground, g["swing"][0].y, g["swing"][1])
	if g.has("picnic"):
		life.picnic = Vector4(g["picnic"][0].x, _ground, g["picnic"][0].y, g["picnic"][1])
		_garden_picnic(Vector3(g["picnic"][0].x, _ground, g["picnic"][0].y), float(g["picnic"][1]))
	root.add_child(life)
	life.owner = root
	for gnome: Array in g.get("gnomes", []):
		_gnome(root, life, float(gnome[0]), float(gnome[1]), float(gnome[2]))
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
	print("garden: %d gnomes, puddles=%d, sprinkler=%s" % [life.gnomes, life.puddles.size(), str(g.has("sprinkler"))])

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

## A garden gnome beside slice s, `out` metres beyond the barrier, looking at the road. The models come
## from tools/make_garden_toys.py; GardenLife turns their heads.
func _gnome(root: Node3D, life: GardenLife, s: float, side: float, out: float) -> void:
	var i := _slice(s)
	if not _b.call("_is_clear", _lawn(i, side * (_half + 0.6 + out)), 1.2):
		push_error("A garden gnome at s=%.0f stands on the road; move it." % s)
		return
	var number := life.gnomes
	var look := -_right[i] * side
	var node := (load("res://assets/models/garden/%s.glb" % GNOMES[number % GNOMES.size()]) as PackedScene).instantiate() as Node3D
	node.name = "Gnome%d" % number
	node.transform = Transform3D(Basis(Vector3.UP, atan2(look.x, look.z)), _lawn(i, side * (_half + 0.6 + out)))
	life.add_child(node)
	node.owner = root
	life.gnomes += 1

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

# --- House, fence, beds --------------------------------------------------------------------

func _garden_v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, _ground + y, p.y)

func _garden_plant(model: String, p: Vector2, yaw: float, size: float) -> void:
	if not _b.call("_is_clear", _garden_v3(p), 1.0 * size):
		push_error("Garden: %s at %s stands on the road; move it." % [model, p])
		return
	var node := (load("res://assets/models/garden/%s.glb" % model) as PackedScene).instantiate() as Node3D
	node.name = "%s%d" % [model.to_pascal_case(), _garden_plants.get_child_count()]
	node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), _garden_v3(p))
	_garden_plants.add_child(node)
	node.owner = _garden_root

## Our house: its wall stands at `z` and looks at the lawn (+z).
func _garden_house(z: float) -> void:
	var tall := 30.0
	var half := 62.0
	var y := _ground
	var frame := Surf.of(C_WHITE, Surf.PAINTED)
	var glass := Color("9fd6ff")
	_box(_parts, Vector3(0, y + tall * 0.5, z - 2.0), Vector3(half * 2.0, tall, 4.0), Surf.of(Color("fbeecb"), Surf.PLASTER))
	_box(_parts, Vector3(0, y + tall + 0.4, z - 0.2), Vector3(half * 2.0 + 4.0, 1.4, 8.4), frame)
	_box(_parts, Vector3(0, y + 1.6, z + 0.2), Vector3(half * 2.0 + 0.4, 1.6, 0.6), Surf.of(Color("c4bba8"), Surf.COBBLE))
	var window := func(x: float, h0: float, w: float, h: float, bars: int) -> void:
		_box(_parts, Vector3(x, y + h0, z + 0.1), Vector3(w, h, 0.3), glass)
		_box(_parts, Vector3(x, y + h0 + h * 0.5 + 0.3, z + 0.3), Vector3(w + 1.8, 0.9, 0.7), frame)
		_box(_parts, Vector3(x, y + h0 - h * 0.5 - 0.3, z + 0.5), Vector3(w + 2.2, 0.8, 1.2), frame)
		for k in bars + 1:
			_box(_parts, Vector3(x - w * 0.5 + w * k / bars, y + h0, z + 0.3), Vector3(0.7, h, 0.6), frame)
	window.call(0.0, 11.0, 24.0, 19.0, 2)
	_box(_parts, Vector3(0, y + 11.0, z + 0.3), Vector3(24, 0.7, 0.6), frame)
	for x: float in [-47.0, -30.0, 30.0, 47.0]:
		window.call(x, 11.5, 9.0, 9.5, 2)
		_box(_parts, Vector3(x, y + 5.6, z + 1.4), Vector3(9.8, 1.5, 2.0), C_WOOD)
		for k in 9:
			_parts.ball(Vector3(x - 4.0 + k, y + 6.6 + 0.25 * (k % 2), z + 1.6 + 0.3 * (k % 2)), Vector3.ONE * 0.75, TULIP_COLORS[k % 5] if k % 3 else C_LEAF)
	for x: float in [-47.0, -30.0, -10.0, 10.0, 30.0, 47.0]:
		window.call(x, 24.5, 7.5, 7.0, 2)
		for s: float in [-1.0, 1.0]:
			_box(_parts, Vector3(x + s * 5.9, y + 24.5, z + 0.3), Vector3(3.0, 8.0, 0.5), Surf.of(Color("3f9fd0"), Surf.PAINTED))
			for k in 5:
				_box(_parts, Vector3(x + s * 5.9, y + 21.8 + k * 1.35, z + 0.6), Vector3(2.4, 0.35, 0.3), Surf.of(Color("2f87b8"), Surf.PAINTED))
	var roof := Color("d5452c")
	for k in 9:
		var u := k / 9.0
		_parts.box(Vector3(0, y + tall + 1.6 + u * 15.0, z + 3.0 - u * 17.0), Vector3(half * 2.0 + 6.0 - 0.6 * (k % 2), 0.9, 3.0),
			Surf.of(roof if k % 2 else roof.darkened(0.12), Surf.PAINTED), Basis(Vector3.RIGHT, 0.72))
	_parts.cylinder(Vector3(0, y + tall + 0.2, z + 4.2), 0.7, 0.7, half * 2.0 + 6.0, Surf.of(Color("c4c9d2"), Surf.METAL), Basis(Vector3.BACK, PI * 0.5), 12)
	_box(_parts, Vector3(-30, y + tall + 14, z - 10), Vector3(5, 13, 5), Surf.of(Color("b5533c"), Surf.COBBLE))
	# On the terrace: a table with a cloth and parasol, two benches.
	var at := Vector3(24, _ground + 1.2, z + 15)
	_parts.cylinder(at + Vector3(0, 3.0, 0), 4.2, 4.2, 0.35, Surf.of(C_WHITE, Surf.LINEN), Basis.IDENTITY, 32)
	_parts.cylinder(at + Vector3(0, 1.5, 0), 0.4, 0.9, 3.0, C_WOOD_DARK, Basis.IDENTITY, 16)
	_parts.cylinder(at + Vector3(0, 6.0, 0), 0.18, 0.18, 12.0, C_WOOD_DARK, Basis.IDENTITY, 12)
	_parts.tent_roof(at + Vector3(0, 10.6, 0), 7.2, 3.0, [Color("e8282a"), C_WHITE], 16, 0.7)
	for s: float in [-1.0, 1.0]:
		_box(_parts, at + Vector3(s * 6.6, 1.6, 0), Vector3(2.0, 0.4, 7.0), C_WOOD)
		for e: float in [-2.6, 2.6]:
			_box(_parts, at + Vector3(s * 6.6, 0.8, e), Vector3(1.6, 1.6, 0.4), C_WOOD_DARK)

func _garden_fence(f: Array) -> void:
	var x: float = f[0]
	var lines := [[Vector2(-x, f[1]), Vector2(-x, f[2])], [Vector2(x, f[1]), Vector2(x, f[2])], [Vector2(-x, f[3]), Vector2(x, f[3])]]
	var wood := [Color("c98d52"), Color("bd8046"), Color("d49a60")]
	for line: Array in lines:
		var a: Vector2 = line[0]
		var b: Vector2 = line[1]
		var d := b - a
		var yaw := atan2(d.x, d.y)
		var n := int(round(d.length() / 2.7))
		for k in n:
			var h := 7.5 + 0.35 * sin(k * 2.4)
			var color := Surf.of(wood[(k * 7 + k / 5) % 3], Surf.WOOD_Y)
			var p := a.lerp(b, (k + 0.5) / n)
			_box(_parts, _garden_v3(p, h * 0.5), Vector3(0.5, h, d.length() / n - 0.14), color, yaw)
			_parts.cylinder(_garden_v3(p, h), 1.24, 1.24, 0.5, color, Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5), 12)
	# Sunflowers in a row look over the lawn.
	for s: float in [-1.0, 1.0]:
		for k in 7:
			_garden_plant("sunflower", Vector2(s * (x - 3.0 - _garden_rng.randf() * 1.5), -34.0 + k * 11.0), -s * PI * 0.5 + _garden_rng.randf_range(-0.25, 0.25), _garden_rng.randf_range(0.85, 1.12))

func _garden_stones(c: Vector2, r: Vector2) -> void:
	var n := int((r.x + r.y) * 2.1)
	for k in n:
		var a := TAU * k / n
		_parts.ball(_garden_v3(c + Vector2(cos(a), sin(a)) * r, 0.05), Vector3(0.8, 0.26, 0.6), Surf.of(Color("c4bba8") if k % 2 else Color("e6e2d8"), Surf.ROCK), Basis(Vector3.UP, -a), 0)

## Vegetables in rings, a scarecrow in the middle.
func _garden_patch(c: Vector2, r: float) -> void:
	_parts.cylinder(_garden_v3(c, 0.04), r, r, 0.1, C_SOIL, Basis.IDENTITY, 48)
	_garden_stones(c, Vector2(r, r) + Vector2(0.3, 0.3))
	var rings := [["cabbage", 0.34, 6], ["carrot_plant", 0.56, 12], ["tomato_plant", 0.76, 13], ["pumpkin", 0.93, 9]]
	for ring: Array in rings:
		for k in int(ring[2]):
			var a: float = TAU * k / int(ring[2]) + float(ring[1])
			var p := c + Vector2.from_angle(a) * r * float(ring[1])
			_parts.ball(_garden_v3(p, 0.02), Vector3(1.5, 0.35, 1.5), C_SOIL_DARK)
			_garden_plant(ring[0], p, _garden_rng.randf() * TAU, _garden_rng.randf_range(0.8, 1.05) * (0.7 if ring[0] != "pumpkin" else 0.85))
	var at := _garden_v3(c)
	var shirt := Surf.of(Color("3b7dd8"), Surf.LINEN)
	var straw := Surf.of(Color("e6bb4c"), Surf.LINEN)
	_tube(_parts, at, at + Vector3(0, 7.4, 0), 0.24, C_WOOD_DARK)
	_tube(_parts, at + Vector3(-2.6, 5.2, 0), at + Vector3(2.6, 5.2, 0), 0.2, C_WOOD_DARK)
	_parts.ball(at + Vector3(0, 4.3, 0), Vector3(1.15, 1.5, 0.95), shirt)
	for s: float in [-1.0, 1.0]:
		_parts.cylinder(at + Vector3(s * 1.35, 5.15, 0), 0.42, 0.62, 1.9, shirt, Basis(Vector3.BACK, PI * 0.5 * s), 12)
		_parts.ball(at + Vector3(s * 0.38, 7.05, 0.88), Vector3.ONE * 0.15, Color("20242e"))
	_parts.ball(at + Vector3(0, 6.9, 0), Vector3(1.0, 1.05, 1.0), Surf.of(Color("f3d9a4"), Surf.LINEN))
	_parts.cylinder(at + Vector3(0, 7.5, 0), 1.9, 1.9, 0.14, straw, Basis.IDENTITY, 24)
	_parts.cylinder(at + Vector3(0, 8.15, 0), 0.55, 1.0, 1.3, straw, Basis.IDENTITY, 20)
	_parts.cylinder(at + Vector3(0, 7.7, 0), 1.03, 1.05, 0.3, Color("e8282a"), Basis.IDENTITY, 20)
	_parts.cylinder(at + Vector3(0, 6.8, 1.3), 0.02, 0.16, 0.8, Color("ff8a1f"), Basis(Vector3.RIGHT, PI * 0.5), 10)

func _garden_bed(c: Vector2, r: Vector2, kinds: Array) -> void:
	if not _b.call("_is_clear", _garden_v3(c), maxf(r.x, r.y) + 0.8):
		push_error("Garden: the flower bed at %s touches the road; move it." % c)
		return
	_parts.cylinder(_garden_v3(c, 0.03), 1.0, 1.0, 0.1, C_SOIL, Basis.from_scale(Vector3(r.x, 1, r.y)), 40)
	_garden_stones(c, r + Vector2(0.3, 0.3))
	var many := int(r.x * r.y * 0.5)
	for k in many:
		var p := c + Vector2.from_angle(k * 2.39996) * r * sqrt((k + 0.5) / many) * 0.86
		_garden_plant(kinds[k % kinds.size()], p, _garden_rng.randf() * TAU, _garden_rng.randf_range(0.55, 0.85))

## A checked blanket with cake, juice and apples (the toys come in GardenLife).
func _garden_picnic(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for i in 6:
		for j in 5:
			_parts.box(at + turn * Vector3((i - 2.5) * 1.9, 0.09, (j - 2.0) * 1.9), Vector3(1.9, 0.1, 1.9), Surf.of(Color("e8282a") if (i + j) % 2 else C_WHITE, Surf.LINEN), turn)
	var basket := at + turn * Vector3(3.2, 0.1, -2.4)
	_parts.cylinder(basket + Vector3(0, 0.8, 0), 1.3, 1.0, 1.5, Surf.of(Color("c98d52"), Surf.WOOL), Basis.IDENTITY, 24)
	for k in 5:
		_parts.ball(basket + Vector3(cos(k * 1.26) * 0.6, 1.6, sin(k * 1.26) * 0.6), Vector3.ONE * 0.5, Color("e8282a") if k % 2 else Color("8fce4f"))
	var cake := at + turn * Vector3(-0.4, 0.14, 0.2)
	_parts.cylinder(cake + Vector3(0, 0.12, 0), 1.7, 1.7, 0.12, C_WHITE, Basis.IDENTITY, 32)
	_parts.cylinder(cake + Vector3(0, 0.6, 0), 1.35, 1.35, 0.9, Color("ffd9a0"), Basis.IDENTITY, 32)
	_parts.cylinder(cake + Vector3(0, 1.12, 0), 1.38, 1.38, 0.2, C_PINK, Basis.IDENTITY, 32)
	for k in 8:
		_parts.ball(cake + Vector3(cos(k * PI / 4) * 1.0, 1.35, sin(k * PI / 4) * 1.0), Vector3.ONE * 0.22, Color("e8282a"), Basis.IDENTITY, 0)
	for k in 3:
		var cup := at + turn * Vector3(-3.6 + k * 1.1, 0.14, -2.6 + 0.4 * (k % 2))
		_parts.cylinder(cup + Vector3(0, 0.5, 0), 0.4, 0.32, 1.0, TULIP_COLORS[k], Basis.IDENTITY, 20)
