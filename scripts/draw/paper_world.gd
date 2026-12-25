class_name PaperWorld extends RefCounted
## The things of the paper world: the giant sheet, the painted pictures that stand on it, and the
## pens, rubbers and rulers that lie about as big as houses. Used on the sheet while the family
## paints (DrawRace) and on the finished track (DrawnTrack). Names no autoload.

const WAX: Array[Color] = [Color("e8402f"), Color("2f7fe8"), Color("ffc21e"), Color("2fa84a"), Color("ff7a1e"),
	Color("8e44d8"), Color("ff5aa0"), Color("12a5b8")]
const PAPER_COLOR := Color("fbf7ea")
const C_WOOD := Color("eac08a")
const C_LEAD := Color("33343f")

static var _card: ArrayMesh
static var _materials := {}

## The sheet, as far as the eye can see. `scribbles` 0: empty.
static func add_sheet(root: Node3D, y: float, scribbles: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000.0, 3000.0)
	var sheet := MeshInstance3D.new()
	sheet.name = "Paper"
	sheet.mesh = plane
	sheet.position.y = y
	if DisplayServer.get_name() != "headless":
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/paper.gdshader")
		mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
		mat.set_shader_parameter("scribbles", scribbles)
		sheet.material_override = mat
	root.add_child(sheet)
	return sheet

## Two cards stuck through each other, 1 m high and wide, standing on the ground.
static func card_mesh() -> ArrayMesh:
	if _card:
		return _card
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turned in 2:
		var side := Vector3.RIGHT if turned == 0 else Vector3.BACK
		var normal := Vector3.BACK if turned == 0 else Vector3.LEFT
		for corner: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 1), Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(-0.5, 1), Vector2(0.5, 1)]:
			st.set_color(Color(turned, 0, 0))
			st.set_normal(normal)
			st.set_uv(Vector2(corner.x + 0.5, 1.0 - corner.y))
			st.add_vertex(side * corner.x + Vector3.UP * corner.y)
	_card = st.commit()
	return _card

## One material per picture, shared, so the wind of the karts is set once (PaperLife).
static func card_material(kind: String) -> ShaderMaterial:
	if not _materials.has(kind):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/pop_up.gdshader")
		mat.set_shader_parameter("picture", load(Drawing.PICTURE % kind))
		_materials[kind] = mat
	return _materials[kind]

static func all_card_materials() -> Array:
	return _materials.values()

## Stands pictures up: [[kind, Transform3D], ...], one node per kind.
static func add_cards(root: Node3D, cards: Array) -> void:
	var by_kind := {}
	for card: Array in cards:
		by_kind.get_or_add(card[0], []).append(card[1])
	for kind: String in by_kind:
		var places: Array = by_kind[kind]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = card_mesh()
		multi.instance_count = places.size()
		for k in places.size():
			multi.set_instance_transform(k, places[k])
		var node := MultiMeshInstance3D.new()
		node.name = "Cards_" + kind
		node.multimesh = multi
		if DisplayServer.get_name() != "headless":
			node.material_override = card_material(kind)
		root.add_child(node)

static func card_at(kind: String, at: Vector3, turn: float, size := 1.0) -> Array:
	var tall: float = Drawing.TALL[kind] * size
	return [kind, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * tall), at)]

# --- Things from the pencil case -------------------------------------------------------------

## How much room (radius in metres) each thing needs.
const ROOM := {"crayon": 7.0, "pencil": 9.5, "rubber": 6.0, "sharpener": 5.0, "ruler": 13.0, "mug": 6.5, "glue": 4.0, "clip": 3.5, "boat": 4.0}

static func thing(kind: String, rng: RandomNumberGenerator) -> MeshInstance3D:
	var parts := ToyParts.new(0.5, 0.35)
	parts.thrifty = true
	var color: Color = WAX[rng.randi() % WAX.size()]
	match kind:
		"crayon":
			_crayon(parts, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(6.0, 0.8, 0)), color, 12.0, 0.8)
		"pencil":
			_pencil(parts, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(9.0, 0.62, 0)), color, 18.0, 0.7)
		"rubber":
			parts.box(Vector3(-2.2, 1.35, 0), Vector3(4.4, 2.7, 5.0), Surf.of(Color("ff8fb0"), Surf.RUBBER))
			parts.box(Vector3(2.0, 1.4, 0), Vector3(5.0, 2.8, 5.2), Surf.of(Color("2f7fe8"), Surf.PAPER))
			parts.box(Vector3(2.0, 1.4, 0), Vector3(1.2, 2.86, 5.26), Surf.of(Color("fbf7ea"), Surf.PAPER))
		"sharpener":
			parts.box(Vector3(0, 1.5, 0), Vector3(5.6, 3.0, 3.6), Surf.of(color, Surf.PLASTIC))
			parts.cylinder(Vector3(-2.85, 1.5, 0), 0.95, 0.95, 0.1, Surf.of(C_LEAD, Surf.PLASTIC), Basis(Vector3.BACK, PI * 0.5), 20)
			parts.box(Vector3(0.2, 3.02, 0.3), Vector3(4.2, 0.12, 2.2), Surf.of(Color("c9ced8"), Surf.METAL), Basis(Vector3.BACK, 0.06))
			parts.cylinder(Vector3(0.2, 3.12, 0.3), 0.32, 0.32, 0.18, Surf.of(Color("8d94a4"), Surf.METAL), Basis.IDENTITY, 16)
			# Shavings, curled up beside it.
			for k in 5:
				var a := k * 1.3
				parts.cylinder(Vector3(-4.2 - k * 0.5, 0.5, sin(a) * 1.8), 0.1, 0.75, 0.55, Surf.of(C_WOOD, Surf.PAPER), Basis(Vector3(cos(a), 0, sin(a)), 1.1), 10)
		"ruler":
			parts.box(Vector3(0, 0.16, 0), Vector3(25.0, 0.32, 3.2), Surf.of(Color("f2b53a"), Surf.PAINTED))
			for k in 51:
				var long := 1.3 if k % 10 == 0 else (0.95 if k % 5 == 0 else 0.6)
				parts.box(Vector3(-12.0 + k * 0.48, 0.33, 1.55 - long * 0.5), Vector3(0.07, 0.03, long), Surf.of(C_LEAD, Surf.PAPER))
		"mug":
			parts.cylinder(Vector3(0, 4.4, 0), 4.0, 3.7, 8.8, Surf.of(color, Surf.CERAMIC), Basis.IDENTITY, 36)
			parts.cylinder(Vector3(0, 8.76, 0), 3.7, 3.7, 0.12, Surf.of(C_LEAD, Surf.PLASTIC), Basis.IDENTITY, 36)
			parts.cylinder(Vector3(0, 4.6, 0), 4.0, 3.94, 1.6, Surf.of(Color("fbf7ea"), Surf.CERAMIC), Basis.from_scale(Vector3(1.012, 1, 1.012)), 36)
			for k in 9:
				var a := TAU * k / 9.0 + 0.3
				var lean := Basis(Vector3(sin(a), 0, -cos(a)), -0.17 - 0.05 * (k % 3))
				var foot := Vector3(cos(a), 0, sin(a)) * 1.6 + Vector3(0, 5.0, 0)
				if k % 3 == 1:
					_crayon(parts, Transform3D(lean, foot), WAX[(k * 3) % WAX.size()], 11.0, 0.62)
				else:
					_pencil(parts, Transform3D(lean, foot), WAX[(k * 3 + 1) % WAX.size()], 13.0 + k % 4, 0.5)
		"glue":
			parts.cylinder(Vector3(0, 3.0, 0), 1.5, 1.5, 6.0, Surf.of(Color("ffc21e"), Surf.PLASTIC), Basis.IDENTITY, 28)
			parts.cylinder(Vector3(0, 7.0, 0), 1.62, 1.62, 2.4, Surf.of(Color("e8402f"), Surf.PLASTIC), Basis.IDENTITY, 28)
			parts.cylinder(Vector3(0, 3.0, 0), 1.53, 1.53, 2.6, Surf.of(Color("fbf7ea"), Surf.PAPER), Basis.IDENTITY, 28)
			parts.cylinder(Vector3(0, 0.4, 0), 1.66, 1.66, 0.8, Surf.of(Color("e8402f"), Surf.PLASTIC), Basis.IDENTITY, 28)
		"clip":
			_wire(parts, [Vector3(-2.6, 0.2, -0.7), Vector3(2.4, 0.2, -0.7), Vector3(3.1, 0.2, 0), Vector3(2.4, 0.2, 0.75), Vector3(-2.2, 0.2, 0.75),
				Vector3(-3.1, 0.2, 0.1), Vector3(-2.5, 0.2, -0.35), Vector3(1.7, 0.2, -0.35), Vector3(2.1, 0.2, 0.05), Vector3(1.7, 0.2, 0.4), Vector3(-1.4, 0.2, 0.4)], 0.17, Surf.of(color, Surf.METAL))
		"boat":
			_boat(parts, color)
	var node := parts.build()
	node.name = kind.capitalize()
	return node

## A wax crayon standing on `at`'s origin, `long` metres along its y axis.
static func _crayon(parts: ToyParts, at: Transform3D, color: Color, long: float, r: float) -> void:
	var c := func(y: float, top: float, bottom: float, high: float, tone: Color) -> void:
		parts.cylinder(at * Vector3(0, y, 0), top, bottom, high, tone, at.basis, 22)
	c.call(long * 0.42, r, r, long * 0.84, Surf.of(color, Surf.PLASTIC))
	c.call(long * 0.42, r * 1.05, r * 1.05, long * 0.64, Surf.of(color.lightened(0.18), Surf.PAPER))
	for y: float in [0.16, 0.68]:
		c.call(long * y, r * 1.06, r * 1.06, long * 0.025, Surf.of(C_LEAD, Surf.PAPER))
	c.call(long * 0.87, r * 0.62, r * 0.98, long * 0.06, Surf.of(color, Surf.PLASTIC))
	c.call(long * 0.95, r * 0.34, r * 0.58, long * 0.1, Surf.of(color, Surf.PLASTIC))

## A six-sided pencil with a rubber at its foot.
static func _pencil(parts: ToyParts, at: Transform3D, color: Color, long: float, r: float) -> void:
	var c := func(y: float, top: float, bottom: float, high: float, tone: Color, sides: int) -> void:
		parts.cylinder(at * Vector3(0, y, 0), top, bottom, high, tone, at.basis, sides)
	c.call(r * 0.7, r * 0.88, r * 0.88, r * 1.4, Surf.of(Color("ff8fb0"), Surf.RUBBER), 18)
	c.call(r * 2.0, r * 0.98, r * 0.98, r * 1.3, Surf.of(Color("d8b04a"), Surf.METAL), 18)
	var body := long - r * 2.6 - r * 3.4
	c.call(r * 2.6 + body * 0.5, r, r, body, Surf.of(color, Surf.PAINTED), 6)
	c.call(long - r * 2.2, r * 0.32, r * 0.98, r * 2.4, Surf.of(C_WOOD, Surf.PAPER), 18)
	c.call(long - r * 0.5, 0.03, r * 0.32, r * 1.0, Surf.of(color, Surf.PLASTIC), 14)

static func _wire(parts: ToyParts, points: Array, r: float, color: Color) -> void:
	for k in points.size() - 1:
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		parts.cylinder((a + b) * 0.5, r, r, a.distance_to(b), color, Basis(Quaternion(Vector3.UP, (b - a).normalized())), 10)
		parts.ball(b, Vector3.ONE * r, color)

## A folded paper boat.
static func _boat(parts: ToyParts, color: Color) -> void:
	var paper := Surf.of(color.lightened(0.25), Surf.PAPER)
	var inside := Surf.of(PAPER_COLOR, Surf.PAPER)
	for side: float in [-1.0, 1.0]:
		var low := [Vector3(-2.2, 0.1, 0), Vector3(2.2, 0.1, 0), Vector3(4.0, 2.2, 0), Vector3(-4.0, 2.2, 0)]
		var out: Array[Vector3] = [low[0], low[1], low[2], low[3]]
		out[2] += Vector3(-0.4, 0, side * 0.05)
		out[3] += Vector3(0.4, 0, side * 0.05)
		var mid: Array[Vector3] = [Vector3(-2.0, 0.1, side * 0.1), Vector3(2.0, 0.1, side * 0.1), Vector3(1.6, 1.9, side * 1.35), Vector3(-1.6, 1.9, side * 1.35)]
		var n := Vector3(0, 0.5, side).normalized()
		parts.patch(mid, [n, n, n, n], paper, true)
		for end: float in [-1.0, 1.0]:
			var bow: Array[Vector3] = [Vector3(end * 2.0, 0.1, side * 0.1), Vector3(end * 1.6, 1.9, side * 1.35), Vector3(end * 4.0, 2.4, 0), Vector3(end * 2.4, 0.15, 0)]
			var m := Vector3(end * 0.5, 0.3, side).normalized()
			parts.patch(bow, [m, m, m, m], paper, true)
		var sail: Array[Vector3] = [Vector3(-1.5, 1.2, side * 0.5), Vector3(1.5, 1.2, side * 0.5), Vector3(0.05, 4.4, 0), Vector3(-0.05, 4.4, 0)]
		parts.patch(sail, [n, n, n, n], inside, true)

## A folded paper plane, nose towards -z.
static func plane_mesh(color: Color) -> MeshInstance3D:
	var parts := ToyParts.new(0.8)
	var paper := Surf.of(PAPER_COLOR, Surf.PAPER)
	var stripe := Surf.of(color, Surf.PAPER)
	for side: float in [-1.0, 1.0]:
		var up := Vector3(side * -0.15, 1, 0).normalized()
		var wing: Array[Vector3] = [Vector3(side * 0.06, 0.5, 2.0), Vector3(side * 1.7, 0.75, 2.0), Vector3(side * 0.12, 0.5, -2.2), Vector3(side * 0.05, 0.5, -2.4)]
		parts.patch(wing, [up, up, up, up], paper, true)
		var tip: Array[Vector3] = [Vector3(side * 1.72, 0.78, 2.0), Vector3(side * 1.3, 0.71, 2.0), Vector3(side * 0.6, 0.6, -0.4), Vector3(side * 0.85, 0.64, -0.4)]
		parts.patch(tip, [up, up, up, up], stripe, true)
		var out := Vector3(side, 0, 0)
		var keel: Array[Vector3] = [Vector3(side * 0.06, 0.5, 2.0), Vector3(0, -0.35, 1.8), Vector3(0, 0.3, -2.4), Vector3(side * 0.03, 0.5, -2.4)]
		parts.patch(keel, [out, out, out, out], stripe if side > 0.0 else paper, true)
	return parts.build()
