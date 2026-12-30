class_name SiteBuild extends Node3D
## What the crane puts together, piece by piece: lamps along the road, the house, the tower, the
## bridge. It knows its pieces, where they lie waiting and where they belong, and shows the place of
## the next one as a glowing ghost.

const YARD_GAP := 3.4

class Piece:
	var id := ""
	var node: Node3D
	var home := Transform3D.IDENTITY     ## in the world
	var yard := Transform3D.IDENTITY     ## where it waits, smaller
	var level := 0                       ## lower ones first
	var small := 0.5
	var tall := 2.0
	var holder: Object                   ## the rig that carries it
	var placed := false

var kind := ""
var pieces: Array[Piece] = []
var stack := false                       ## the pieces are all alike: whichever comes goes on top
var body := StaticBody3D.new()           ## solid once it stands
var placed := 0

var _glow: StandardMaterial3D
var _ghosts := {}
var _time := 0.0

static func make(p_kind: String) -> SiteBuild:
	var b := SiteBuild.new()
	b.kind = p_kind
	b.name = "Build_" + p_kind
	return b

func _ready() -> void:
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.albedo_color = Color(1.0, 0.85, 0.2, 0.35)
	add_child(body)
	match kind:
		"lamps": _lamps()
		"house": _house()
		"tower": _tower()
		"bridge": _bridge()
		"playground": _playground()
	for piece in pieces:
		add_child(piece.node)
		piece.node.visible = false

func _add(id: String, node: Node3D, home: Transform3D, level: int, small: float, tall: float) -> Piece:
	var piece := Piece.new()
	piece.id = id
	piece.node = node
	piece.home = home
	piece.level = level
	piece.small = small
	piece.tall = tall
	pieces.append(piece)
	return piece

## The pieces lie in rows round `at`, `wide` of them side by side.
func _lay_out(at: Vector3, wide: int, gap: float, turn := 0.0) -> void:
	for k in pieces.size():
		@warning_ignore("integer_division")
		var row := k / wide
		pieces[k].yard = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * pieces[k].small), at + Vector3((k % wide - (wide - 1) * 0.5) * gap, 0.0, row * gap))

func _solid(size: Vector3, at: Transform3D) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = at
	shape.disabled = true
	body.add_child(shape)

# --- What there is -----------------------------------------------------------------------------------

func _lamps() -> void:
	var spots := [Vector3(4.9, 0, 36), Vector3(-6.0, 0, 26), Vector3(3.4, 0, 14), Vector3(-9, 0, 4.4), Vector3(-34, 0, -4.6), Vector3(-17, 0, -5.0), Vector3(17, 0, -5.0), Vector3(34, 0, -4.6)]
	for k in spots.size():
		var parts := ToyParts.new(0.35, 0.6)
		var pole := Color("2f7fe8") if k % 2 else Color("e8301f")
		parts.cylinder(Vector3(0, 0.2, 0), 0.34, 0.45, 0.4, Color("3a4152"), Basis.IDENTITY, 20)
		parts.cylinder(Vector3(0, 2.6, 0), 0.13, 0.16, 5.0, pole, Basis.IDENTITY, 16)
		parts.cylinder(Vector3(0, 5.1, 0.6), 0.1, 0.1, 1.5, pole, Basis(Vector3.RIGHT, PI * 0.5), 12)
		parts.cylinder(Vector3(0, 5.0, 1.35), 0.2, 0.62, 0.5, pole, Basis.IDENTITY, 20)
		var node := Node3D.new()
		node.add_child(parts.build())
		SurfaceLook.dress_things(node)
		var bulb := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.36
		ball.height = 0.72
		bulb.mesh = ball
		bulb.name = "Bulb"
		bulb.position = Vector3(0, 4.72, 1.35)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("fff0b8")
		mat.emission_enabled = true
		mat.emission = Color("ffcf60")
		mat.emission_energy_multiplier = 0.25
		bulb.material_override = mat
		node.add_child(bulb)
		var at: Vector3 = spots[k]
		var near := _road_near(at)
		_add("lamp", node, Transform3D(Basis(Vector3.UP, atan2(near.x - at.x, near.z - at.z)), at), 0, 0.75, 5.4)
		var pipe := CollisionShape3D.new()
		var tube := CylinderShape3D.new()
		tube.radius = 0.3
		tube.height = 4.0
		pipe.shape = tube
		pipe.position = at + Vector3.UP * 2.0
		pipe.disabled = true
		body.add_child(pipe)
	_lay_out(Vector3(12, 0, 24), 2, 4.0)

static func _road_near(at: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var most := INF
	for line in SitePlan.ROADS:
		for k in line.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), line[k], line[k + 1])
			var d := q.distance_to(Vector2(at.x, at.z))
			if d < most:
				most = d
				best = Vector3(q.x, 0, q.y)
	return best

const HOUSE_SIZE := 1.5

func _house() -> void:
	var model := (load("res://assets/models/rescue/house.glb") as PackedScene).instantiate() as Node3D
	ToyLook.apply(model, ToyLook.Kind.KART)
	var turn := Basis(Vector3.UP, PI)
	var base := Transform3D(turn.scaled(Vector3.ONE * HOUSE_SIZE), SitePlan.HOUSE + Vector3.UP * SitePlan.GROUND)
	var levels := {"part-back": 0, "part-left": 0, "part-right": 0, "part-front": 0, "part-roofl": 1, "part-roofr": 1, "part-door": 2, "part-chimney": 2}
	for id: String in levels:
		var part := model.find_child(id, true, false) as Node3D
		var place := base * _chain(part, model)
		part.get_parent().remove_child(part)
		part.owner = null
		var holder := Node3D.new()
		part.transform = Transform3D.IDENTITY
		holder.add_child(part)
		_add(id, holder, place, levels[id], 0.75, 3.4)
	# The eyes go with the front wall; the lids open when the house is finished.
	for piece in pieces:
		if piece.id == "part-front":
			for id: String in ["pupils", "lids"]:
				var eyes := model.find_child(id, true, false) as Node3D
				if eyes:
					var there := base * _chain(eyes, model)
					eyes.get_parent().remove_child(eyes)
					eyes.owner = null
					piece.node.add_child(eyes)
					eyes.transform = piece.home.affine_inverse() * there
	model.free()
	_lay_out(Vector3(-13.2, 0, 9.0), 2, 4.6)
	_solid(Vector3(13.2, 8, 9.4), Transform3D(Basis.IDENTITY, SitePlan.HOUSE + Vector3.UP * 4.0))

static func _chain(node: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf

const STOREY := 2.9
const STOREYS := 7
const TOWER_COLORS: Array[Color] = [Color("e8301f"), Color("ff8a1e"), Color("ffc21e"), Color("2fb54f"), Color("14a5c8"), Color("2f6fe8"), Color("8e44d8")]

## Seven storeys in the colours of the rainbow and a roof with a flag.
func _tower() -> void:
	stack = true
	for k in STOREYS + 1:
		var node := Node3D.new()
		var parts := ToyParts.new(0.35, 0.5)
		if k < STOREYS:
			var color := TOWER_COLORS[k]
			parts.box(Vector3(0, STOREY * 0.5, 0), Vector3(8.4, STOREY - 0.12, 8.4), color)
			parts.box(Vector3(0, STOREY - 0.08, 0), Vector3(9.0, 0.3, 9.0), Color("fff6e4"))
			for side in 4:
				var turn := Basis(Vector3.UP, side * PI * 0.5)
				for w in 3:
					if k == 0 and side == 2 and w == 1:
						parts.box(turn * Vector3(0, 1.2, 4.22), turn * Vector3(1.9, 2.3, 0.16), Color("7a4524"), Basis.IDENTITY)
						parts.ball(turn * Vector3(0.6, 1.2, 4.36), Vector3.ONE * 0.13, Color("ffc21e"))
						continue
					var at := turn * Vector3((w - 1) * 2.6, 1.42, 4.2)
					parts.box(at, _across(turn, Vector3(1.8, 1.6, 0.16)), Color("fff6e4"))
					parts.box(at + turn * Vector3(0, 0, 0.06), _across(turn, Vector3(1.45, 1.26, 0.16)), Color("3f9fe0") if (w + k + side) % 3 else Color("ffe08a"))
		else:
			parts.cylinder(Vector3(0, 1.9, 0), 0.05, 6.1, 3.8, Color("e8301f"), Basis(Vector3.UP, PI * 0.25), 4)
			parts.cylinder(Vector3(0, 4.6, 0), 0.09, 0.09, 2.6, Color("fff6e4"))
			parts.box(Vector3(0.85, 5.4, 0), Vector3(1.6, 0.95, 0.08), Color("ffc21e"))
		node.add_child(parts.build())
		SurfaceLook.dress_things(node)
		_add("storey", node, Transform3D(Basis.IDENTITY, SitePlan.TOWER + Vector3.UP * (SitePlan.GROUND + STOREY * k)), k, 0.36, STOREY if k < STOREYS else 3.5)
	_lay_out(Vector3(13.4, 0, 9.0), 2, 4.4)
	_solid(Vector3(8.6, 22, 8.6), Transform3D(Basis.IDENTITY, SitePlan.TOWER + Vector3.UP * 11.0))

static func _across(turn: Basis, size: Vector3) -> Vector3:
	return (turn * size).abs()

func _bridge() -> void:
	var wood := Surf.of(Color("c9803f"), Surf.WOOD_X)
	var x := SitePlan.BRIDGE_X
	var top := SitePlan.BRIDGE_HIGH
	for k in 4:
		var node := Node3D.new()
		var parts := ToyParts.new(0.6)
		for side: float in [-1.0, 1.0]:
			parts.cylinder(Vector3(side * 2.2, 1.7, 0), 0.36, 0.42, 3.8, Color("e8301f"), Basis.IDENTITY, 20)
			parts.cylinder(Vector3(side * 2.2, 0.6, 0), 0.55, 0.6, 0.8, Color("fff6e4"), Basis.IDENTITY, 20)
		parts.box(Vector3(0, 3.45, 0), Vector3(5.4, 0.35, 0.7), wood)
		node.add_child(parts.build())
		SurfaceLook.dress_things(node)
		_add("pillar", node, Transform3D(Basis.IDENTITY, Vector3(x, top - 3.95, SitePlan.LAKE.z + (k - 1.5) * 5.4)), 0, 0.6, 3.6)
		_solid(Vector3(5.0, 3.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(x, top - 2.2, SitePlan.LAKE.z + (k - 1.5) * 5.4)))
	for k in 5:
		var node := Node3D.new()
		var parts := ToyParts.new(0.6)
		for q in 5:
			parts.box(Vector3(0, -0.16, (q - 2) * 0.97), Vector3(5.4, 0.3, 0.92), Surf.of(Color("e0a05a") if q % 2 else Color("d38f48"), Surf.WOOD_X))
		for side: float in [-1.0, 1.0]:
			parts.box(Vector3(side * 2.6, 0.95, 0), Vector3(0.16, 0.2, 4.85), Color("e8301f"))
			for q in 3:
				parts.box(Vector3(side * 2.6, 0.45, (q - 1) * 1.9), Vector3(0.18, 0.95, 0.18), Color("fff6e4"))
		node.add_child(parts.build())
		SurfaceLook.dress_things(node)
		_add("deck", node, Transform3D(Basis.IDENTITY, Vector3(x, top + 0.02, SitePlan.LAKE.z + (k - 2) * 4.85)), 1, 0.5, 1.2)
		for side: float in [-1.0, 1.0]:
			_solid(Vector3(0.3, 1.6, 4.9), Transform3D(Basis.IDENTITY, Vector3(x + side * 2.72, top + 0.8, SitePlan.LAKE.z + (k - 2) * 4.85)))
	_lay_out(Vector3(39.5, 0, -17.0), 2, 4.4, PI * 0.5)

## Swing, climbing tower with a slide, paddling pool, rocking horses, a tree for shade.
func _playground() -> void:
	for spec: Array in [["rescue/climbtower", Vector3(43, 0, 28), -PI * 0.5, 0.52, 0.62, 6.8], ["rescue/swing", Vector3(30, 0, 37.5), PI, 0.55, 0.7, 4.8], ["rescue/pool", Vector3(34, 0, 25), 0.0, 0.62, 0.8, 1.6],
			["kids/rocking_horse", Vector3(28.5, 0, 26), 2.4, -2.4, 0.8, 2.4], ["rescue/bigtree", Vector3(42, 0, 20), PI, 0.72, 0.5, 8.0], ["kids/rocking_horse", Vector3(33.5, 0, 33.5), 3.6, -2.4, 0.8, 2.4]]:
		var node := Node3D.new()
		var model := (load("res://assets/models/%s.glb" % spec[0]) as PackedScene).instantiate() as Node3D
		var size: float = spec[3]
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var part := _chain(mi, model) * mi.get_aabb()
			box = part if first else box.merge(part)
			first = false
		if size < 0.0:
			size = -size / box.size.y
			model.position.y = -box.position.y * size
		model.scale = Vector3.ONE * size
		for id: String in ["lids", "blossom"]:
			var extra := model.find_child(id, true, false) as Node3D
			if extra:
				extra.visible = id == "blossom"
		ToyLook.apply(model, ToyLook.Kind.KART)
		node.add_child(model)
		_add(spec[0], node, Transform3D(Basis(Vector3.UP, spec[2]), spec[1]), 0, spec[4], spec[5])
		if not (spec[0] as String).begins_with("kids"):
			var wide := box.size * size
			if spec[0] == "rescue/bigtree":
				wide = Vector3(1.6, 5, 1.6)
			_solid(Vector3(wide.x, maxf(wide.y, 2.0), wide.z), Transform3D(Basis(Vector3.UP, spec[2]), (spec[1] as Vector3) + Basis(Vector3.UP, spec[2]) * Vector3((box.get_center().x if spec[0] != "rescue/bigtree" else 0.0) * size, 1.0, 0)))
	_lay_out(Vector3(13.0, 0, 27.0), 2, 4.8)

# --- While they build --------------------------------------------------------------------------------

## The pieces not there yet lie in the yard.
func open(already: int, earth: Earth) -> void:
	for k in pieces.size():
		var piece := pieces[k]
		piece.node.visible = true
		if k < already:
			sit(piece)
		else:
			piece.yard.origin.y = earth.height_at(piece.yard.origin)
			piece.node.transform = piece.yard

## The next piece for somebody at `from`: the lowest level first, the near ones first.
func next_piece(from: Vector3) -> Piece:
	var best: Piece = null
	var most := INF
	for piece in pieces:
		if piece.placed or piece.holder:
			continue
		var d := piece.level * 1000.0 + piece.yard.origin.distance_to(from)
		if d < most:
			most = d
			best = piece
	return best

## Where a carried piece goes: its own place, or for a stack the lowest free one.
func home_of(piece: Piece) -> Transform3D:
	if stack:
		return Transform3D(Basis.IDENTITY, SitePlan.TOWER + Vector3.UP * (SitePlan.GROUND + STOREY * placed))
	return piece.home

func sit(piece: Piece) -> void:
	piece.node.transform = home_of(piece)
	piece.placed = true
	piece.holder = null
	placed += 1

func all_there() -> bool:
	return placed >= pieces.size()

## Everything stands, at once (a loaded evening).
func complete() -> void:
	for piece in pieces:
		piece.node.visible = true
		if not piece.placed:
			sit(piece)
	harden()

func harden() -> void:
	for shape in body.get_children():
		(shape as CollisionShape3D).disabled = false
	if kind == "bridge" and not has_node("Deck"):
		var deck := StaticBody3D.new()
		deck.name = "Deck"
		deck.add_to_group(OpenMap.DRIVE)
		deck.add_to_group(OpenMap.DECK)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(5.4, 0.4, 24.6)
		shape.shape = box
		deck.position = Vector3(SitePlan.BRIDGE_X, SitePlan.BRIDGE_HIGH - 0.18, SitePlan.LAKE.z)
		deck.add_child(shape)
		add_child(deck)
	if all_there():
		for lids in find_children("lids", "", true, false):
			(lids as Node3D).hide()
	for node in find_children("Bulb", "MeshInstance3D", true, false):
		((node as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 2.2

func ghost(piece: Piece, on: bool) -> void:
	if Surf.unseen():
		return
	var there: Node3D = _ghosts.get(piece)
	if not on:
		if there:
			there.queue_free()
			_ghosts.erase(piece)
		return
	if there == null:
		there = piece.node.duplicate(0) as Node3D
		add_child(there)
		for node in there.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			mi.material_override = _glow
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ghosts[piece] = there
	there.transform = home_of(piece)

## Before they start: the whole thing as a glowing picture.
func dream(on: bool) -> void:
	for piece in pieces:
		if not piece.placed:
			ghost(piece, on)
			if on and _ghosts.has(piece):
				(_ghosts[piece] as Node3D).transform = piece.home
				(_ghosts[piece] as Node3D).visible = true

func _process(delta: float) -> void:
	_time += delta
	if _glow:
		_glow.albedo_color.a = 0.3 + 0.18 * sin(_time * 5.0)
