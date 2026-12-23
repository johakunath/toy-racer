class_name LivingRoom extends RefCounted
## The empty living room (floor, walls, windows, drawings) for tracks that bring their own
## furniture (Weihnachtsrunde), and the building blocks other builders share: boxes, toys,
## curtains, the watching crowd, brick arches. One metre in the game is about 5 cm in the real
## room. OpenRoom (Entdecken) builds on it.

const ROOM_LO := Vector2(-98.0, -94.0)
const ROOM_HI := Vector2(88.0, 36.0)
const WALL_HEIGHT := 70.0
const TOY := "res://assets/models/toys/%s.glb"

static var C_WALL := Surf.of(Color("ebebe8"), Surf.PLASTER)      ## white, like our real walls (photos/room)
static var C_SKIRTING := Surf.of(Color("fbf7ee"), Surf.PAINTED)
static var C_WOOD_A := Surf.of(Color("8d4a28"), Surf.VENEER_X)    ## reddish-brown laminate, like ours (photos/room)
static var C_WOOD_B := Surf.of(Color("7f4224"), Surf.VENEER_X)
static var C_WOOD_C := Surf.of(Color("98532f"), Surf.VENEER_X)
static var C_SOFA := Surf.of(Color("505256"), Surf.LINEN)      ## our dark grey sofa
static var C_TABLE := Surf.of(Color("3b2416"), Surf.VENEER_X)     ## dark wood, like the real coffee table (darker than the floor)
const TOY_COLORS: Array[Color] = [Color("e8483f"), Color("3b8beb"), Color("f2b90f"), Color("3fbf5f"),
	Color("a55de0"), Color("f08a24")]

static var _root: Node3D
static var _wall := C_WALL
static var _stripe := C_WALL
static var _side_stripes := false
static var _materials := {}
static var _meshes := {}

## The room itself: floor, walls, windows, drawings. `floor_y` is the height of the floor;
## `wallpaper` = [wall, stripe] colours instead of the white ones, `drawings` = which of the three hang there.
static func build(root: Node3D, floor_y: float, wallpaper: Array = [], drawings: Array = [0, 1, 2]) -> void:
	_wall = Surf.of(wallpaper[0], Surf.PLASTER) if wallpaper else C_WALL
	_stripe = Surf.of(wallpaper[1] if wallpaper else Color("dcdcd6"), Surf.PLASTER)
	_side_stripes = not wallpaper.is_empty()
	_root = root
	_materials.clear()
	_meshes.clear()
	var room := _group(root, "Room", Vector3(0, floor_y, 0))
	_floor(room)
	_walls(room)
	_windows(room)
	_drawings(room, drawings)

# --- Building blocks -----------------------------------------------------------------------

static func _own(node: Node) -> void:
	node.owner = _root

static func _group(parent: Node3D, node_name: String, pos := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = pos
	parent.add_child(node)
	_own(node)
	return node

static func _mat(color: Color, rough := 0.6, coat := 0.0, glow := 0.0) -> StandardMaterial3D:
	if glow <= 0.0 and Surf.kind_of(color) == Surf.PLASTIC and rough >= 0.65:
		color = Surf.of(color, Surf.LINEN if rough >= 0.9 else Surf.PAPER)
	var key := "%s/%.2f/%.2f/%.2f" % [color.to_html(), rough, coat, glow]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	if coat > 0.0:
		mat.clearcoat_enabled = true
		mat.clearcoat = coat
		mat.clearcoat_roughness = 0.3
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	mat.rim_enabled = true
	mat.rim = 0.2
	mat.rim_tint = 0.85
	_materials[key] = mat
	return mat

static func _place(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, yaw := 0.0, shadow := true) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = pos
	inst.rotation.y = yaw
	if not shadow:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	_own(inst)
	return inst

## A box standing on `bottom` (the centre of its underside).
static func _box(parent: Node3D, size: Vector3, bottom: Vector3, color: Color, yaw := 0.0, rough := 0.6, coat := 0.0) -> MeshInstance3D:
	var key := "box%s" % size
	if not _meshes.has(key):
		var box := BoxMesh.new()
		box.size = size
		_meshes[key] = box
	var mesh: Mesh = _meshes[key]
	color = Surf.of(color, Surf.along(Surf.kind_of(color), size))
	return _place(parent, mesh, bottom + Vector3(0, size.y * 0.5, 0), _mat(color, rough, coat), yaw)

## A cylinder (or cone) standing on `bottom`.
static func _cyl(parent: Node3D, r_top: float, r_bottom: float, height: float, bottom: Vector3, color: Color, sides := 24) -> MeshInstance3D:
	var key := "cyl%.2f/%.2f/%.2f/%d" % [r_top, r_bottom, height, sides]
	if not _meshes.has(key):
		var cyl := CylinderMesh.new()
		cyl.top_radius = r_top
		cyl.bottom_radius = r_bottom
		cyl.height = height
		cyl.radial_segments = sides
		cyl.rings = 1
		_meshes[key] = cyl
	var mesh: Mesh = _meshes[key]
	return _place(parent, mesh, bottom + Vector3(0, height * 0.5, 0), _mat(color, 0.5, 0.3))

static func _ball(parent: Node3D, radius: float, center: Vector3, color: Color, coat := 0.6) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	return _place(parent, mesh, center, _mat(color, 0.3, coat))

## One of his toys, scaled to `height` metres, standing on `bottom`, front toward `yaw`.
static func _toy(parent: Node3D, id: String, height: float, bottom: Vector3, yaw: float, kind: ToyMotion.Kind,
		amount: float, speed: float, phase := 0.0, radius := 0.0) -> ToyMotion:
	var motion := ToyMotion.new()
	motion.name = "Toy_%s" % id
	motion.kind = kind
	motion.amount = amount
	motion.speed = speed
	motion.phase = phase
	motion.radius = radius
	motion.toy_look = true
	var s := height / 0.7  # the prepared toy models are 0.7 m tall (vehicles a little less)
	motion.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), bottom)
	parent.add_child(motion)
	_own(motion)
	var model := (load(TOY % id) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	motion.add_child(model)
	_own(model)
	return motion

# --- Floor, walls, windows -----------------------------------------------------------------

static func _floor(room: Node3D) -> void:
	# Long planks running east-west, each row a little different, with dark joints between.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	var plank := 3.2
	var z := ROOM_LO.y
	var row := 0
	var woods: Array[Color] = [C_WOOD_A, C_WOOD_B, C_WOOD_C]
	while z < ROOM_HI.y:
		var x := ROOM_LO.x - rng.randf_range(0.0, 30.0)
		while x < ROOM_HI.x:
			var length := rng.randf_range(22.0, 40.0)
			var color := woods[(row + int(x * 0.1) + rng.randi_range(0, 2)) % 3]
			color = color.lightened(rng.randf_range(-0.04, 0.05))
			var x0 := maxf(x + 0.12, ROOM_LO.x)
			var x1 := minf(x + length - 0.12, ROOM_HI.x)
			var z1 := minf(z + plank - 0.12, ROOM_HI.y)
			if x1 > x0:
				for v: Vector3 in [Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, 0, z1), Vector3(x0, 0, z), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]:
					st.set_color(color)
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
			x += length
		z += plank
		row += 1
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.45
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.35
	var planks := _place(room, st.commit(), Vector3.ZERO, mat, 0.0, false)
	planks.name = "Floor"
	# The joints: a dark board just under the planks.
	var under := PlaneMesh.new()
	under.size = ROOM_HI - ROOM_LO + Vector2(4, 4)
	var joints := _place(room, under, Vector3((ROOM_LO.x + ROOM_HI.x) * 0.5, -0.01, (ROOM_LO.y + ROOM_HI.y) * 0.5), _mat(Surf.of(Color("1c0f08"), Surf.SOIL), 0.9), 0.0, false)
	joints.name = "Joints"

static func _walls(room: Node3D) -> void:
	var walls := _group(room, "Walls")
	var cx := (ROOM_LO.x + ROOM_HI.x) * 0.5
	var cz := (ROOM_LO.y + ROOM_HI.y) * 0.5
	var w := ROOM_HI.x - ROOM_LO.x
	var d := ROOM_HI.y - ROOM_LO.y
	var t := 2.0
	var sides := [
		[Vector3(w + 2 * t, WALL_HEIGHT, t), Vector3(cx, 0, ROOM_LO.y - t * 0.5)],
		[Vector3(w + 2 * t, WALL_HEIGHT, t), Vector3(cx, 0, ROOM_HI.y + t * 0.5)],
		[Vector3(t, WALL_HEIGHT, d), Vector3(ROOM_LO.x - t * 0.5, 0, cz)],
		[Vector3(t, WALL_HEIGHT, d), Vector3(ROOM_HI.x + t * 0.5, 0, cz)],
	]
	for side: Array in sides:
		var wall := _box(walls, side[0], side[1], _wall, 0.0, 0.9)
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# White skirting board along the bottom.
		var size: Vector3 = side[0]
		var skirting := _box(walls, Vector3(size.x + 0.8 if size.x > size.z else 0.8 + t, 3.2, size.z + 0.8 if size.z > size.x else 0.8 + t),
			side[1], C_SKIRTING, 0.0, 0.4, 0.3)
		skirting.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Wide stripes of wallpaper on the long walls, to show speed.
	for k in 13:
		var x := ROOM_LO.x + 7.0 + k * 14.0
		for z: float in [ROOM_LO.y + 0.05, ROOM_HI.y - 0.05]:
			var stripe := _box(walls, Vector3(5.0, WALL_HEIGHT - 6.0, 0.2), Vector3(x, 3.2, z), _stripe, 0.0, 0.9)
			stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _side_stripes:
		for k in 9:
			for x: float in [ROOM_LO.x + 0.05, ROOM_HI.x - 0.05]:
				var stripe := _box(walls, Vector3(0.2, WALL_HEIGHT - 6.0, 5.0), Vector3(x, 3.2, ROOM_LO.y + 9.0 + k * 14.0), _stripe, 0.0, 0.9)
				stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Two big windows on the north wall: bright sky in the panes, white frames, dark teal curtains.
static func _windows(room: Node3D) -> void:
	var group := _group(room, "Windows")
	var z := ROOM_LO.y + 0.3
	for cx: float in [-36.0, 30.0]:
		var pane := _box(group, Vector3(34.0, 38.0, 0.3), Vector3(cx, 18.0, z), Color("9ad8ff"), 0.0, 0.2)
		pane.name = "Pane"
		pane.material_override = _mat(Color("a8deff"), 0.2, 0.0, 1.6)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for bar: Array in [[Vector3(36.0, 1.6, 0.8), Vector3(cx, 16.6, z + 0.3)], [Vector3(36.0, 1.6, 0.8), Vector3(cx, 55.6, z + 0.3)],
				[Vector3(36.0, 1.2, 0.8), Vector3(cx, 36.4, z + 0.3)], [Vector3(1.6, 38.0, 0.8), Vector3(cx - 17.2, 18.0, z + 0.3)],
				[Vector3(1.6, 38.0, 0.8), Vector3(cx + 17.2, 18.0, z + 0.3)], [Vector3(1.2, 38.0, 0.8), Vector3(cx, 18.0, z + 0.3)]]:
			_box(group, bar[0], bar[1], C_SKIRTING, 0.0, 0.4, 0.4).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Window sill and curtains.
		_box(group, Vector3(40.0, 1.2, 3.0), Vector3(cx, 15.4, z + 1.4), C_SKIRTING, 0.0, 0.4, 0.4)
		for side: float in [-1.0, 1.0]:
			_curtain(group, 8.0, 58.0, Vector3(cx + side * 22.0, 0.0, z + 2.0), Surf.of(Color("1f5254"), Surf.LINEN))
		# The rail the curtains hang from.
		var rail := _cyl(group, 0.45, 0.45, 56.0, Vector3.ZERO, Surf.of(Color("b9a06a"), Surf.METAL), 12)
		rail.rotation.z = PI * 0.5
		rail.position = Vector3(cx, 58.6, z + 2.0)

## A curtain in soft folds hanging down to `bottom`; it hangs across x, or across z with `yaw`.
static func _curtain(parent: Node3D, width: float, height: float, bottom: Vector3, color: Color, yaw := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := int(width * 7.0)
	var down := 8
	var point := func(i: int, j: int) -> Vector3:
		var u := float(i) / across
		var y := height * j / down
		# Wide folds at the hem, gathered at the top.
		var deep := 0.75 - 0.35 * float(j) / down
		var wave := sin(u * width * 2.6 + sin(u * 9.0) * 0.7 + 0.15 * sin(y * 0.09))
		return Vector3((u - 0.5) * width * (1.0 - 0.06 * float(j) / down), y, wave * deep + 0.25 * sin(u * 5.0 + 1.0))
	for side: float in [1.0, -1.0]:
		for i in across:
			for j in down:
				var corners: Array[Vector2i] = [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]
				if side > 0.0:
					corners.reverse()
				for c in corners:
					var du: Vector3 = point.call(c.x + 1, c.y) - point.call(c.x - 1, c.y)
					var dv: Vector3 = point.call(c.x, c.y + 1) - point.call(c.x, c.y - 1)
					var n := du.cross(dv).normalized() * side
					st.set_normal(n)
					st.add_vertex((point.call(c.x, c.y) as Vector3) + n * 0.06)
	st.index()
	var node := _place(parent, st.commit(), bottom, _mat(color, 0.95), yaw)
	node.name = "Curtain"
	return node

## His drawings on the west wall (ahead when driving into the play corner).
static func _drawings(room: Node3D, which: Array) -> void:
	var group := _group(room, "Drawings")
	var x := ROOM_LO.x + 0.3
	var spots := [-64.0, -32.0, 0.0]
	for k: int in which:
		var z: float = spots[k]
		var frame := Vector3(x, 22.0, z)
		_box(group, Vector3(0.6, 20.0, 26.0), frame, Surf.of(TOY_COLORS[(k + 2) % 6], Surf.PAINTED), 0.0, 0.5, 0.4)
		_box(group, Vector3(0.8, 17.0, 23.0), frame + Vector3(0, 1.5, 0), Surf.of(Color("fffdf5"), Surf.PAPER), 0.0, 0.8)
		var face := x + 0.85
		match k:
			0:  # the sun and a green hill
				var sun := _cyl(group, 4.0, 4.0, 0.2, Vector3(face, 31.0, z - 5.0), Color("ffc81e"))
				sun.rotation.z = PI * 0.5
				sun.position = Vector3(face, 33.0, z - 5.0)
				var hill := _cyl(group, 9.0, 9.0, 0.2, Vector3(face, 24.0, z + 3.0), Color("3fbf5f"))
				hill.rotation.z = PI * 0.5
				hill.position = Vector3(face - 0.05, 25.0, z + 3.0)
			1:  # a red house with a blue door
				_box(group, Vector3(0.2, 8.0, 10.0), Vector3(face, 25.0, z), Color("e8483f"), 0.0, 0.8)
				_box(group, Vector3(0.25, 4.0, 2.6), Vector3(face, 25.0, z + 2.0), Color("3b8beb"), 0.0, 0.8)
				var roof := PrismMesh.new()
				roof.size = Vector3(13.0, 5.0, 0.2)
				var r := _place(group, roof, Vector3(face, 35.5, z), _mat(Color("8e44d8"), 0.9), PI * 0.5)
				r.name = "Roof"
			2:  # a smiling face: Koba
				var head := _cyl(group, 6.0, 6.0, 0.2, Vector3.ZERO, Color("f2b90f"))
				head.rotation.z = PI * 0.5
				head.position = Vector3(face, 31.0, z)
				for e: float in [-2.2, 2.2]:
					var eye := _cyl(group, 0.9, 0.9, 0.2, Vector3.ZERO, Color("2a2b33"))
					eye.rotation.z = PI * 0.5
					eye.position = Vector3(face + 0.1, 32.5, z + e)
				var mouth := _box(group, Vector3(0.25, 0.9, 5.0), Vector3(face + 0.1, 28.2, z), Color("e8483f"), 0.0, 0.8)
				mouth.name = "Mouth"

# --- Furniture -----------------------------------------------------------------------------

## A stand of cheering toy figures on a big green book. Faces -z of `yaw` (toward the road).
static func crowd(parent: Node3D, bottom: Vector3, yaw: float) -> Node3D:
	var group := _group(parent, "Crowd", bottom)
	group.rotation.y = yaw
	_box(group, Vector3(28.0, 1.2, 5.0), Vector3.ZERO, Color("3fbf5f"), 0.0, 0.6, 0.3)
	_box(group, Vector3(27.4, 1.0, 4.6), Vector3(0, 1.2, 0), Surf.of(Color("fffdf5"), Surf.PAPER), 0.0, 0.8)
	_box(group, Vector3(28.0, 0.4, 5.0), Vector3(0, 2.2, 0), Color("3fbf5f"), 0.0, 0.6, 0.3)
	# Our own toys only (owner, 6 Dec 2026: the big-headed Kenney figures are gone).
	var figures := ["baer", "hase", "elch", "loewenjunges", "katze", "dino", "robbe", "maehnenloewe"]
	for k in figures.size():
		var fan := _toy(group, figures[k], 2.8, Vector3(-12.2 + k * 3.5, 2.6, 0.0), PI + (k - 3.5) * 0.06,
				ToyMotion.Kind.HOP, 0.5, 1.3 + 0.17 * (k % 3), k * 0.37)
		fan.name = "Fan%d" % k
	return group

## Background life for the outdoor tracks: fans by the start line and a toy plane overhead.
static func outdoor_life(root: Node3D, crowd_bottom: Vector3, crowd_yaw: float, sky_center: Vector3, sky_radius: float) -> void:
	_root = root
	_materials.clear()
	_meshes.clear()
	var life := _group(root, "Life")
	crowd(life, crowd_bottom, crowd_yaw)
	_toy(life, "duploflieger", 4.5, sky_center + Vector3(0, 26.0, 0), 0.0, ToyMotion.Kind.ORBIT, 0.3, 10.0, 0.0, sky_radius)

# --- Pieces placed on the road by the track builder ----------------------------------------

## A giant brick: studs on top, in a toy colour.
static func _brick(parent: Node3D, size: Vector3, bottom: Vector3, color: Color, yaw: float) -> void:
	_box(parent, size, bottom, color, yaw, 0.3, 0.6)
	var studs_x := int(round(size.x / 1.6))
	var studs_z := int(round(size.z / 1.6))
	var basis := Basis(Vector3.UP, yaw)
	for i in studs_x:
		for j in studs_z:
			var local := Vector3((i + 0.5) * size.x / studs_x - size.x * 0.5, size.y, (j + 0.5) * size.z / studs_z - size.z * 0.5)
			_cyl(parent, 0.5, 0.5, 0.45, bottom + basis * local, color, 16)

## An arch of giant bricks over the road where the play corner starts.
static func brick_arch(root: Node3D, center: Vector3, right: Vector3, half_span: float) -> void:
	_root = root
	_meshes.clear()
	var group := _group(root, "BrickArch", center)
	var yaw := atan2(right.x, right.z)
	var basis := Basis(Vector3.UP, yaw)
	var colors: Array[Color] = [Color("e8483f"), Color("f2b90f"), Color("3b8beb"), Color("3fbf5f")]
	for side: float in [-1.0, 1.0]:
		for level in 4:
			var pos := basis * Vector3(0, level * 2.4, side * (half_span + 1.2))
			_brick(group, Vector3(3.2, 2.4, 2.4), pos, colors[(level + (1 if side > 0 else 0)) % 4], yaw)
	_brick(group, Vector3(3.2, 2.4, half_span * 2.0 + 4.8), Vector3(0, 9.6, 0), Color("a55de0"), yaw)

## A tower of giant bricks on the side lane's island.
static func brick_tower(root: Node3D, bottom: Vector3, along: Vector3, layers: int, seed_value: int) -> void:
	_root = root
	var tower := _group(root, "BrickTower%d" % seed_value, bottom)
	var yaw := atan2(along.x, along.z)
	for level in layers:
		var twist := 0.0 if level % 2 == 0 else 0.12
		_brick(tower, Vector3(2.4, 2.4, 4.8), Vector3(0, level * 2.4, 0), TOY_COLORS[(level + seed_value * 2) % 6], yaw + twist)
