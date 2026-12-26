class_name Trophy extends RefCounted
## A trophy for the podium, the menu and the album: a goblet with two handles in the metal of the
## place, and the cup's own figure on its lid (teddy, flower, present, dino, star).
## About 1.1 m high, standing on the origin, looking along +z.

const WOOD := Color("5a3a26")
const PLATE := Color("fff3cf")
const RIM_Y := 0.7                ## the figure stands here
const DINO := "res://assets/models/dinos/baby_green.glb"

static func build(cup: String, metal: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Trophy"
	var goblet := ToyParts.new(0.2, 0.9)
	goblet.cylinder(Vector3(0, 0.05, 0), 0.19, 0.21, 0.1, WOOD, Basis.IDENTITY, 28)
	goblet.box(Vector3(0, 0.055, 0.195), Vector3(0.17, 0.055, 0.02), PLATE)
	var profile := PackedVector2Array([Vector2(0.155, 0.1), Vector2(0.15, 0.12), Vector2(0.115, 0.14), Vector2(0.07, 0.165), Vector2(0.048, 0.195), Vector2(0.044, 0.22), Vector2(0.068, 0.235), Vector2(0.076, 0.25),
		Vector2(0.068, 0.265), Vector2(0.05, 0.28), Vector2(0.09, 0.3), Vector2(0.14, 0.335), Vector2(0.18, 0.375), Vector2(0.21, 0.42), Vector2(0.232, 0.47), Vector2(0.247, 0.53), Vector2(0.256, 0.59), Vector2(0.262, 0.64), Vector2(0.285, 0.66), Vector2(0.285, 0.685), Vector2(0.262, 0.7), Vector2(0.0, 0.7)])
	goblet.turned(Vector3.ZERO, profile, [metal] as Array[Color], 1)
	# A ribbon in the colour of the cup round the belly.
	var ribbon := PackedVector2Array([Vector2(0.247, 0.515), Vector2(0.256, 0.52), Vector2(0.266, 0.595), Vector2(0.257, 0.6)])
	goblet.turned(Vector3.ZERO, ribbon, [Color(Cups.of(cup)["color"])] as Array[Color], 1)
	for side: float in [-1.0, 1.0]:
		var last := Vector3.ZERO
		for k in 15:
			var a := lerpf(-2.0, 1.4, k / 14.0)
			var at := Vector3(side * (0.235 + 0.135 * cos(a)), 0.5 + 0.125 * sin(a), 0)
			goblet.ball(at, Vector3.ONE * 0.032, metal)
			if k > 0:
				var along := at - last
				var up := along.normalized()
				var out := Vector3.BACK
				goblet.cylinder((at + last) * 0.5, 0.032, 0.032, along.length(), metal, Basis(up.cross(out), up, out), 14)
			last = at
	root.add_child(_shiny(goblet, metal))
	match cup:
		"teddy":
			root.add_child(_teddy())
		"blume":
			root.add_child(_flower())
		"geschenk":
			root.add_child(_present())
		"dino":
			root.add_child(_dino())
		"stern":
			root.add_child(_star())
	return root

## The metal parts get a metal of their own (ToyParts' materials are shared by all toys).
static func _shiny(parts: ToyParts, metal: Color) -> MeshInstance3D:
	var node := parts.build()
	for k in node.mesh.get_surface_count():
		var mat := node.mesh.surface_get_material(k) as StandardMaterial3D
		if mat.albedo_color == metal:
			var own := mat.duplicate() as StandardMaterial3D
			own.metallic = 0.2
			own.roughness = 0.2
			own.emission_enabled = true
			own.emission = metal * 0.16
			node.set_surface_override_material(k, own)
	return node

static func _teddy() -> Node3D:
	const FUR := Color("b9783f")
	const LIGHT := Color("e9c08a")
	const DARK := Color("2b1c14")
	var p := ToyParts.new(0.75)
	p.ball(Vector3(0, RIM_Y + 0.12, 0), Vector3(0.125, 0.135, 0.11), FUR)
	p.ball(Vector3(0, RIM_Y + 0.115, 0.045), Vector3(0.08, 0.09, 0.075), LIGHT)
	p.ball(Vector3(0, RIM_Y + 0.31, 0.01), Vector3(0.125, 0.11, 0.11), FUR)
	p.ball(Vector3(0, RIM_Y + 0.285, 0.095), Vector3(0.052, 0.04, 0.04), LIGHT)
	p.ball(Vector3(0, RIM_Y + 0.3, 0.133), Vector3(0.018, 0.013, 0.012), DARK)
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.095, RIM_Y + 0.4, 0), Vector3(0.045, 0.045, 0.03), FUR)
		p.ball(Vector3(side * 0.095, RIM_Y + 0.4, 0.02), Vector3(0.027, 0.027, 0.018), LIGHT)
		p.ball(Vector3(side * 0.046, RIM_Y + 0.33, 0.107), Vector3.ONE * 0.014, DARK)
		p.ball(Vector3(side * 0.085, RIM_Y + 0.045, 0.1), Vector3(0.05, 0.05, 0.075), FUR)
		p.ball(Vector3(side * 0.085, RIM_Y + 0.05, 0.165), Vector3(0.032, 0.032, 0.014), LIGHT)
		p.ball(Vector3(side * 0.135, RIM_Y + 0.16, 0.05), Vector3(0.036, 0.075, 0.04), FUR, Basis(Vector3.BACK, side * 0.6))
	return p.build()

static func _flower() -> Node3D:
	var p := ToyParts.new(0.4, 0.4)
	var middle := Vector3(0, RIM_Y + 0.29, 0)
	p.cylinder(Vector3(0, RIM_Y + 0.1, 0), 0.018, 0.022, 0.2, Color("3f9b3a"), Basis.IDENTITY, 12)
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.075, RIM_Y + 0.06, 0.01), Vector3(0.075, 0.018, 0.038), Color("4fb548"), Basis(Vector3.BACK, side * 0.5))
	for k in 8:
		var turn := Basis(Vector3.BACK, TAU * k / 8.0)
		p.ball(middle + turn * Vector3(0, 0.118, 0), Vector3(0.05, 0.075, 0.024), Color("ff6f9f") if k % 2 == 0 else Color("ffd0de"), turn)
	p.ball(middle + Vector3(0, 0, 0.012), Vector3(0.066, 0.066, 0.036), Color("ffc928"))
	for side: float in [-1.0, 1.0]:
		p.ball(middle + Vector3(side * 0.024, 0.014, 0.045), Vector3.ONE * 0.0095, Color("2b1c14"))
	return p.build()

static func _present() -> Node3D:
	const PAPER := Color("ff5f8f")
	const RIBBON := Color("ffe04a")
	var p := ToyParts.new(0.35, 0.5)
	var turn := Basis(Vector3.UP, 0.5)
	p.box(Vector3(0, RIM_Y + 0.11, 0), Vector3(0.25, 0.21, 0.25), PAPER, turn)
	p.box(Vector3(0, RIM_Y + 0.215, 0), Vector3(0.275, 0.05, 0.275), PAPER, turn)
	p.box(Vector3(0, RIM_Y + 0.122, 0), Vector3(0.05, 0.236, 0.281), RIBBON, turn)
	p.box(Vector3(0, RIM_Y + 0.122, 0), Vector3(0.281, 0.236, 0.05), RIBBON, turn)
	for side: float in [-1.0, 1.0]:
		p.ball(turn * Vector3(side * 0.062, 0, 0) + Vector3(0, RIM_Y + 0.285, 0), Vector3(0.066, 0.038, 0.03), RIBBON, turn * Basis(Vector3.BACK, side * 0.45))
		p.ball(turn * Vector3(side * 0.05, 0, 0.05) + Vector3(0, RIM_Y + 0.255, 0), Vector3(0.05, 0.012, 0.02), RIBBON, turn * Basis(Vector3.BACK, side * -0.3))
	p.ball(Vector3(0, RIM_Y + 0.27, 0), Vector3.ONE * 0.029, RIBBON)
	return p.build()

static func _dino() -> Node3D:
	var node := (load(DINO) as PackedScene).instantiate() as Node3D
	var box := AABB()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mesh.transform * mesh.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	var fit := 0.38 / maxf(box.size.y, 0.01)
	node.scale = Vector3.ONE * fit
	node.position = Vector3(0, RIM_Y, 0) - Vector3(box.get_center().x, box.position.y, box.get_center().z) * fit
	return node

## A thick five-pointed star with a ridge along every ray and a friendly face.
static func _star() -> Node3D:
	const GOLD := Color("ffd23a")
	var p := ToyParts.new(0.3, 0.7)
	var middle := Vector3(0, RIM_Y + 0.2, 0)
	var turn := Basis.IDENTITY
	for front: float in [1.0, -1.0]:
		for k in 10:
			var corner := func(i: int) -> Vector3:
				var a := TAU * i / 10.0
				var r := 0.21 if i % 2 == 0 else 0.105
				return Vector3(sin(a) * r, cos(a) * r, 0)
			var a: Vector3 = corner.call(k)
			var b: Vector3 = corner.call(k + 1)
			var top := Vector3(0, 0, front * 0.075)
			var normal := (a - top).cross(b - top).normalized()
			if normal.z * front < 0.0:
				normal = -normal
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([top, a, b])
			arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([normal, normal, normal])
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2] if front > 0.0 else [0, 2, 1])
			p.add(arrays, Transform3D(turn, middle), GOLD)
	for side: float in [-1.0, 1.0]:
		p.ball(middle + Vector3(side * 0.036, 0.012, 0.064), Vector3(0.012, 0.018, 0.012), Color("2b1c14"))
		p.ball(middle + Vector3(side * 0.066, -0.02, 0.05), Vector3(0.015, 0.01, 0.008), Color("ff9a7a"))
	p.cylinder(Vector3(0, RIM_Y + 0.03, 0), 0.03, 0.05, 0.06, GOLD, Basis.IDENTITY, 16)
	return p.build()
