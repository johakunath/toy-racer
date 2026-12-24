extends "res://tools/build_garden.gd"
## Builds the "Sandkasten", the arena where everybody collects toy bricks (scripts/arena/), with the
## helpers of the garden's builder and the sandcastles of the beach track:
##
##   godot --headless --path . --script res://tools/build_sandbox.gd
##
## Writes scenes/worlds/sandkasten.tscn (+ _sand.res, _ground.res, _things.res). A round sandbox with a
## wooden frame: the sand rises at the rim like a bowl, has three hills to jump off, a castle to drive
## through, buckets and moulds to weave through, and the family's jar on its stand in the middle.
## Round it a lawn with trees, a sunshade, a bench with watching toys. Only the sandbox is drivable.
## Same markers and body groups as the garden.

const S_OUT := "res://scenes/worlds/sandkasten.tscn"
const S_LO := Vector2(-46, -46)
const S_HI := Vector2(46, 46)
const R := 42.0                  ## metres from the middle to the frame
const RIM := 35.0                ## the sand starts to rise here
const RIM_UP := 1.7
const SAND_Y := 0.35
const FRAME_TOP := 3.4
const SIDES := 24
const STEP := 0.7                ## metres between two points of the sand
## Hills: middle, radius, height.
const HILLS := [[Vector2(23, -13), 13.0, 3.1], [Vector2(-25, 9), 12.0, 2.7], [Vector2(20, 22), 9.0, 1.7]]
const CASTLE := Vector2(-4, -27)
const GATE := 4.4                ## half the width between the gate towers' middles
## Things to steer round: [kind, spot, size, colour].
const BUCKETS := [[Vector2(-14, 25), 2.3, Color("2f7fe8")], [Vector2(8, -19), 1.7, Color("ff4b3a")], [Vector2(-31, -10), 2.0, Color("3fb44a")], [Vector2(33, 6), 1.8, Color("ffc81e")]]
const CAKES := [[Vector2(-20, -9), 1.5, 1.7], [Vector2(-16.5, -12.5), 1.2, 1.4], [Vector2(13, 9), 1.4, 1.6], [Vector2(-22, 18), 1.1, 1.3]]
const DIGGER := Vector2(21.5, -22)
const LAWN_TREES := [Vector2(-58, -30), Vector2(-64, -6), Vector2(-60, 24), Vector2(-44, -52), Vector2(-14, -62), Vector2(16, -60), Vector2(46, -52),
	Vector2(62, -28), Vector2(66, 0), Vector2(58, 26), Vector2(-46, 52), Vector2(44, 54), Vector2(-78, -48), Vector2(-82, 6), Vector2(-74, 44),
	Vector2(-30, -80), Vector2(4, -84), Vector2(34, -78), Vector2(72, -56), Vector2(86, -18), Vector2(82, 40), Vector2(20, 74), Vector2(-24, 76), Vector2(60, 78), Vector2(-60, 76)]

var _beach := TrackBeach.new()
var _sandlife := SandLife.new()
var _noise := FastNoiseLite.new()

func _process(_delta: float) -> bool:
	_root = Node3D.new()
	_root.name = "OpenWorld"
	_root.set_meta("room_lo", S_LO)
	_root.set_meta("room_hi", S_HI)
	_root.set_meta("sand_radius", RIM + 2.0)
	_root.set_meta("sand_y", SAND_Y)
	TrackBuildCommon.add_atmosphere(_root, Atmosphere.Look.SUNNY_DAY, Vector3.ZERO, Vector3(S_HI.x - S_LO.x, 0, S_HI.y - S_LO.y))
	TrackBuildCommon.add_ground_collider(_root)
	_parts = ToyParts.new(0.6, 0.1)
	_parts.thrifty = true
	_ground_st = SurfaceTool.new()
	_ground_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_solids = _body("Solids")
	_drive = _body("SandBody")
	_drive.add_to_group(&"drive", true)
	_models = _node("Plants")
	_flowers = _node("Flowers")
	_sandlife.name = "SandLife"
	_noise.seed = 12
	_noise.frequency = 0.06
	_sand_heights()
	_flat_quad([Vector3(-160, 0, -170), Vector3(160, 0, -170), Vector3(160, 0, 170), Vector3(-160, 0, 170)], C_GRASS)
	for step: Callable in [_sand_mesh, _frame, _jar_stand, _sand_fort, _buckets, _digger_place, _lawn_things, _lawn_trees, _spectators]:
		step.call()
	_root.add_child(_sandlife)
	_sandlife.owner = _root
	_spots()
	_store_meshes()
	TrackBuildCommon.name_unnamed(_root)
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, S_OUT)
	if err == OK:
		err = TrackBuildCommon.stable_node_ids(S_OUT)
	print("sandbox written: %s  solids=%d  triangles=%dk  err=%d" % [S_OUT, _solids.get_child_count(), _parts.triangles / 1000, err])
	_root.free()
	quit(0 if err == OK else 1)
	return true

# --- Sand ------------------------------------------------------------------------------------

func _sand_at(p: Vector2) -> float:
	var h := SAND_Y + RIM_UP * smoothstep(RIM, R, p.length())
	for hill: Array in HILLS:
		var d := p.distance_to(hill[0]) / float(hill[1])
		if d < 1.0:
			h += float(hill[2]) * 0.5 * (1.0 + cos(PI * d))
	# Little waves, none round the jar and where the karts stand at the end.
	return h + 0.09 * _noise.get_noise_2d(p.x, p.y) * smoothstep(5.0, 24.0, p.length())

## Where sand was dug and patted: dark and damp, 0..1.
func _damp(p: Vector2) -> float:
	var out := 1.0 - smoothstep(4.0, 9.0, Vector2(maxf(absf(p.x - CASTLE.x) - 9.0, 0.0), p.y - CASTLE.y + 0.5).length())
	for spec: Array in CAKES:
		out = maxf(out, 1.0 - smoothstep(1.5, 4.0, p.distance_to(spec[0])))
	out = maxf(out, 1.0 - smoothstep(3.0, 8.5, p.distance_to(DIGGER)))
	out = maxf(out, 0.8 * (1.0 - smoothstep(0.6, 1.5, absf(p.length() - 7.0))))   # a groove round the jar
	# Lines drawn with a rake in two places.
	for rake: Array in [[Vector2(-2, 34), 5.5, 0.4], [Vector2(-34, 6), 5.0, 1.3], [Vector2(33, -4), 5.0, -0.6]]:
		var q := (p - (rake[0] as Vector2)).rotated(rake[2])
		if q.length() < rake[1]:
			out = maxf(out, 0.7 * (1.0 - smoothstep(rake[1] - 1.5, rake[1], q.length())) * smoothstep(0.1, 0.8, sin(q.y * 3.0)))
	return out

## The beach track's helpers look the ground up in a grid of their own.
func _sand_heights() -> void:
	var n := int(2.0 * 60.0 / TrackBeach.CELL) + 1
	var heights := PackedFloat32Array()
	for z in n:
		for x in n:
			var p := Vector2(-60, -60) + Vector2(x, z) * TrackBeach.CELL
			heights.append(_sand_at(p) if p.length() < R else 0.0)
	_beach.set("_lo", Vector2(-60, -60))
	_beach.set("_nx", n)
	_beach.set("_nz", n)
	_beach.set("_height", heights)
	_beach.set("_parts", _parts)
	_beach.set("_beach", _sandlife)
	_beach.set("_ground", 0.0)
	var toys := _node("Toys")
	_beach.set("_toys", toys)

func _sand_mesh() -> void:
	var rings := roundi(R / STEP)
	var spokes := 144
	var verts := PackedVector3Array([Vector3(0, _sand_at(Vector2.ZERO), 0)])
	for r in range(1, rings + 1):
		for k in spokes:
			var p := Vector2.from_angle(TAU * k / spokes) * (r * STEP)
			verts.append(Vector3(p.x, _sand_at(p), p.y))
	var ids := PackedInt32Array()
	for k in spokes:
		ids.append_array([0, 1 + k, 1 + (k + 1) % spokes])
	for r in rings - 1:
		for k in spokes:
			var a := 1 + r * spokes + k
			var b := 1 + r * spokes + (k + 1) % spokes
			ids.append_array([a, a + spokes, b, b, a + spokes, b + spokes])
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for v in verts:
		var p := Vector2(v.x, v.z)
		var dx := _sand_at(p + Vector2(0.4, 0)) - _sand_at(p - Vector2(0.4, 0))
		var dz := _sand_at(p + Vector2(0, 0.4)) - _sand_at(p - Vector2(0, 0.4))
		normals.append(Vector3(-dx, 0.8, -dz).normalized())
		colors.append(Color(_damp(p), 0, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color("e6c07c")
	plain.roughness = 0.95
	mesh.surface_set_material(0, plain)
	ResourceSaver.save(mesh, "res://scenes/worlds/sandkasten_sand.res", ResourceSaver.FLAG_COMPRESS)
	var node := MeshInstance3D.new()
	node.name = "Sand"
	node.mesh = load("res://scenes/worlds/sandkasten_sand.res")
	_root.add_child(node)
	node.owner = _root
	_faces_shape(_drive, mesh.get_faces())
	# No grass under the sand (TownLook leaves everything out that is not green).
	for k in 48:
		var a := Vector2.from_angle(TAU * k / 48.0) * (R + 1.6)
		var b := Vector2.from_angle(TAU * (k + 1) / 48.0) * (R + 1.6)
		_flat_quad([Vector3.ZERO + Vector3(0, 0.03, 0), _v3(a, 0.03), _v3(b, 0.03), Vector3(0, 0.03, 0)], C_PATH)

# --- The frame and what stands in the sand ---------------------------------------------------------

## Thick logs one on the other, a seat board on top, a post at every corner.
func _frame() -> void:
	for k in SIDES:
		var a := TAU * k / SIDES
		var mid := Vector2.from_angle(a + PI / SIDES) * (R + 0.7)
		var length := 2.0 * (R + 0.7) * tan(PI / SIDES)
		var yaw := -(a + PI / SIDES) + PI * 0.5
		var colors: Array[Color] = [Color("e0533c"), Color("ffc21e"), Color("3f9be0"), Color("55b85a")]
		for row in 3:
			_parts.box(_v3(mid, 0.55 + row * 1.0), Vector3(length, 0.94, 1.0), Surf.of(C_FENCE[(k + row) % 3], Surf.WOOD_X), Basis(Vector3.UP, yaw))
		_parts.box(_v3(mid * 1.012, FRAME_TOP - 0.16), Vector3(length + 0.3, 0.34, 2.7), Surf.of(colors[k % 4], Surf.PAINTED), Basis(Vector3.UP, yaw))
		var corner := Vector2.from_angle(a) * (R + 1.0)
		_parts.cylinder(_v3(corner, 1.95), 0.75, 0.8, 3.9, _wood(C_LOG), Basis.IDENTITY, 18)
		_parts.ball(_v3(corner, 3.95), Vector3(0.78, 0.4, 0.78), Surf.of(C_WHITE, Surf.PAINTED))
		# High and unseen above the wood: a jump off a hill never leaves the sandbox.
		_box_shape(_solids, _v3(mid, 8.0), Vector3(length + 0.6, 16.0, 1.6), yaw)

## The stand of the family's jar (BrickJar puts the glass on it).
func _jar_stand() -> void:
	_parts.cylinder(Vector3(0, 0.75, 0), 4.6, 5.0, 1.0, Surf.of(Color("c98d52"), Surf.WOOD_X), Basis.IDENTITY, 48)
	_parts.cylinder(Vector3(0, 1.36, 0), 4.1, 4.1, 0.28, Surf.of(Color("e0533c"), Surf.PAINTED), Basis.IDENTITY, 48)
	for k in 12:
		var a := TAU * k / 12.0
		_parts.ball(Vector3(cos(a) * 4.75, 0.95, sin(a) * 4.75), Vector3.ONE * 0.3, [C_YELLOW, C_BLUE, C_GREEN, C_WHITE][k % 4])
	_round(Vector2.ZERO, 5.0, 12.0)

## A castle of buckets with a gate to drive through.
func _sand_fort() -> void:
	var y := SAND_Y
	for s: float in [-1.0, 1.0]:
		var gate := CASTLE + Vector2(s * GATE, 0)
		_beach.call("_big_tower", gate, 1.9, 6.4, C_RED if s < 0.0 else C_BLUE, y - 0.4)
		_round(gate, 2.15, 9.0)
		var far := CASTLE + Vector2(s * 12.6, 2.4)
		_beach.call("_big_tower", far, 2.4, 5.0, C_YELLOW if s < 0.0 else C_GREEN, y - 0.4)
		_round(far, 2.7, 8.0)
		# The wall between them, with battlements.
		var a := gate + Vector2(s * 1.4, 0.2)
		var b := far - Vector2(s * 1.9, 0.3)
		var mid := (a + b) * 0.5
		var length := a.distance_to(b) + 0.8
		var yaw := -atan2(b.y - a.y, b.x - a.x)
		var turn := Basis(Vector3.UP, yaw)
		_parts.box(_v3(mid, y + 1.5), Vector3(length, 3.4, 1.5), TrackBeach.C_WALL, turn)
		_parts.box(_v3(mid, y + 3.25), Vector3(length, 0.3, 1.8), TrackBeach.C_WALL_LIGHT, turn)
		for k in 4:
			_parts.box(_v3(mid, y + 3.75) + turn * Vector3((k - 1.5) * length / 4.0, 0, 0), Vector3(0.9, 0.8, 1.3), TrackBeach.C_WALL_LIGHT, turn)
		_box_shape(_solids, _v3(mid, y + 3.0), Vector3(length, 7.0, 1.9), yaw)
		_beach.call("_sand_tower", _v3(CASTLE + Vector2(s * 8.4, -5.4), y - 0.1), 1.3, 2.6, C_ORANGE_FLAG)
		_round(CASTLE + Vector2(s * 8.4, -5.4), 1.6, 5.0)
	# The arch over the gate.
	for k in 9:
		var u := (k + 0.5) / 9.0
		var at := Vector3(CASTLE.x + lerpf(-GATE + 1.5, GATE - 1.5, u), y + 5.0 + 0.9 * sin(u * PI), CASTLE.y)
		_parts.box(at, Vector3(0.75, 1.3, 1.7), TrackBeach.C_WALL_LIGHT if k % 2 else TrackBeach.C_WALL, Basis(Vector3.BACK, 0.75 * cos(u * PI)))

const C_ORANGE_FLAG := Color("ff8a24")

func _buckets() -> void:
	for spec: Array in BUCKETS:
		var at: Vector2 = spec[0]
		_beach.call("_bucket", _v3(at, _sand_at(at) - 0.1), spec[1], spec[2], 0.0)
		_round(at, float(spec[1]) + 0.2, 8.0, _sand_at(at) - 0.5)
	for spec: Array in CAKES:
		var at: Vector2 = spec[0]
		_beach.call("_sand_tower", _v3(at, _sand_at(at) - 0.05), spec[1], spec[2], [C_RED, C_BLUE, C_GREEN, C_YELLOW][int(absf(at.x)) % 4])
		_round(at, float(spec[1]) + 0.25, 6.0, _sand_at(at) - 0.5)
	# Moulds and a spade lie in the rim, where only the eye goes.
	for spec: Array in [["_star_mould", 0.7, 1.5, C_RED], ["_star_mould", 3.6, 1.4, C_BLUE], ["_star_mould", 5.3, 1.3, C_YELLOW]]:
		var p := Vector2.from_angle(spec[1]) * (R - 1.6)
		_beach.call(spec[0], _v3(p, _sand_at(p) + 0.3), spec[2], spec[3])
	var q := Vector2.from_angle(2.55) * (R - 2.0)
	_beach.call("_spade", _v3(q, _sand_at(q)), C_GREEN)
	_round(q, 1.2, 6.0, 1.0)

func _digger_place() -> void:
	_sandlife.digger = Transform3D(Basis(Vector3.UP, -2.5), _v3(DIGGER, _sand_at(DIGGER)))
	_round(DIGGER, 3.4, 8.0)
	# The heap it digs in.
	var dir := _sandlife.digger.basis.z
	var heap := DIGGER + Vector2(dir.x, dir.z) * 7.0
	if heap.length() > R - 3.0:
		heap = DIGGER.normalized() * (R - 3.0)
	_parts.ball(_v3(heap, _sand_at(heap)), Vector3(2.6, 1.5, 2.4), Surf.of(Color("edc577"), Surf.SAND))
	_round(heap, 2.3, 5.0)

# --- Round the sandbox -------------------------------------------------------------------------------

func _lawn_things() -> void:
	_beach.call("_umbrella", Vector2(-54, 4))
	_beach.call("_umbrella", Vector2(52, -14))
	_beach.call("_bench", [Vector2(4, -51), 0.0])
	_beach.call("_ball", Vector2(48, 20), 2.0)
	# A watering can and a pile of toy bricks beside the frame.
	var can := Vector3(-34, 0, -40)
	var turn := Basis(Vector3.UP, 0.7)
	_parts.cylinder(can + Vector3(0, 2.0, 0), 1.9, 2.1, 4.0, Surf.of(C_GREEN, Surf.PAINTED), Basis.IDENTITY, 32)
	_rod(can + turn * Vector3(1.6, 1.2, 0), can + turn * Vector3(4.6, 4.6, 0), 0.32, Surf.of(C_GREEN, Surf.PAINTED), 14)
	_parts.cylinder(can + turn * Vector3(4.8, 4.8, 0), 0.95, 0.45, 0.6, C_YELLOW, turn * Basis(Vector3.BACK, -0.75), 20)
	for k in 8:
		var a := PI * k / 8.0
		var b := PI * (k + 1) / 8.0
		_rod(can + turn * Vector3(-1.9 - sin(a) * 1.3, 2.0 + cos(a) * 1.7, 0), can + turn * Vector3(-1.9 - sin(b) * 1.3, 2.0 + cos(b) * 1.7, 0), 0.2, C_YELLOW, 8)
	var colors: Array[Color] = [C_RED, C_BLUE, C_YELLOW, C_GREEN]
	for k in 7:
		var at := Vector3([46, 49.4, 47.7, 52, 45, 48.6, 50.5][k], [0.9, 0.9, 2.7, 0.9, 0.9, 4.5, 2.7][k], [36, 36, 36, 34, 32, 36.2, 35.5][k])
		var spin := Basis(Vector3.UP, [0.1, -0.05, 0.3, 0.9, 0.5, -0.2, 0.7][k])
		_parts.box(at, Vector3(3.2, 1.7, 1.7), colors[k % 4], spin)
		for s: float in [-0.8, 0.8]:
			_parts.cylinder(at + spin * Vector3(s, 1.02, 0), 0.5, 0.5, 0.36, colors[k % 4], spin, 18)
	# Flowers in patches.
	for spec: Array in [["sunflower", Vector2(-50, -36), 5], ["daisy", Vector2(52, 4), 7], ["tulip_red", Vector2(-50, 34), 6], ["tulip_yellow", Vector2(-30, 50), 6], ["daisy", Vector2(26, 52), 7], ["toadstool", Vector2(-60, 14), 3]]:
		for k in int(spec[2]):
			_place(_flowers, spec[0], _v3((spec[1] as Vector2) + Vector2(_rand(-4, 4), _rand(-3, 3)), 0), _rand(0, TAU), _rand(0.8, 1.15))

func _lawn_trees() -> void:
	for k in LAWN_TREES.size():
		var p: Vector2 = LAWN_TREES[k]
		var h := _rand(11.0, 16.0)
		_parts.cylinder(_v3(p, 2.7), 0.6, 0.65, 5.4, C_WOOD_DARK)
		_parts.ball(_v3(p, h * 0.62), Vector3(3.6, h * 0.38, 3.6), C_HEDGE if k % 3 else C_GREEN)
	# A hedge all round at the end of the lawn.
	for k in 90:
		var p := Vector2.from_angle(TAU * k / 90.0) * 100.0
		_parts.ball(_v3(p, 2.4), Vector3(4.2, _rand(2.6, 3.6), 4.2), C_HEDGE if k % 2 else C_GREEN)

## His toys sit on the frame and watch.
func _spectators() -> void:
	var toys := ["hase", "loewe", "dino", "schnecke", "elch", "junge", "katze", "robbe", "loewenjunges", "duplojunge", "baer", "maehnenloewe"]
	for k in toys.size():
		var a := TAU * (k + 0.35) / toys.size()
		var p := Vector2.from_angle(a) * (R + 1.2)
		_beach.call("_toy", toys[k], _v3(p, FRAME_TOP), 2.7, atan2(-p.x, -p.y), ToyMotion.Kind.HOP if k % 2 else ToyMotion.Kind.ROCK, 0.25 if k % 2 else 0.07, 0.7 if k % 2 else 0.45)

# --- Markers, files --------------------------------------------------------------------------------

func _spots() -> void:
	var spots := _node("Spots")
	for spec: Array in [["Start0", Vector2(-3, 27), PI], ["Start1", Vector2(3, 27), PI], ["Helper0", Vector2(-13, -16), 0.0], ["Helper1", Vector2(12, -26), 0.0],
			["Park0", Vector2(-6.2, 18.5), 2.2], ["Park1", Vector2(6.2, 18.5), -2.2], ["Park2", Vector2(-10.0, 15), 1.9], ["Park3", Vector2(10.0, 15), -1.9]]:
		_marker(spots, spec[0], _v3(spec[1], _sand_at(spec[1]) + 0.05), spec[2])

func _store_meshes() -> void:
	_ground_st.index()
	_ground_st.set_material(_vertex_mat())
	ResourceSaver.save(_ground_st.commit(), "res://scenes/worlds/sandkasten_ground.res")
	ResourceSaver.save(_parts.build().mesh, "res://scenes/worlds/sandkasten_things.res", ResourceSaver.FLAG_COMPRESS)
	for spec: Array in [["GroundMesh", "res://scenes/worlds/sandkasten_ground.res"], ["TownMesh", "res://scenes/worlds/sandkasten_things.res"]]:
		var node := MeshInstance3D.new()
		node.name = spec[0]
		node.mesh = load(spec[1])
		_root.add_child(node)
		node.owner = _root
