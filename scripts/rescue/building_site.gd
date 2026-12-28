class_name BuildingSite extends Node3D
## The building site of the Einsatz evening "Große Baustelle", where three missions build one
## house: the digger digs the pit, the mixer pours the floor, the crane puts up the house. The
## three jobs share this one node; whatever one has done the next one finds. It lies in the middle
## of its missions' place, metres, front to +z.

enum Stage { EARTH, PIT, FLOOR, HOUSE }

const NODE := "BuildingSite"
const HALF := Vector2(5.6, 3.9)          ## the pit and the concrete floor
const DEEP := 0.5                        ## of the concrete
const FLOOR_Y := 0.58                    ## what stands on the floor
const HOUSE_Z := -0.95                   ## middle of the house: a terrace stays free in front
const COLUMNS := 24
const MODEL := "res://assets/models/rescue/%s.glb"
const PARTS := ["part-back", "part-left", "part-right", "part-front", "part-roofl", "part-roofr", "part-door", "part-chimney"]
const BOARD := Color("d9a45f")

var stage := Stage.EARTH
var fill := PackedFloat32Array()         ## how full each column of the floor is, 0 .. 1
var house: Node3D
var parts := {}                          ## name -> its node
var homes := {}                          ## name -> its place in the house
var mole: RescueActor                    ## the foreman, once he is awake
var worker: RescueActor                  ## has called, and watches

var _rim: Node3D
var _mould: Node3D
var _floor: MeshInstance3D
var _paint: ShaderMaterial
var _prints := PackedVector4Array()
var _loo_door: Node3D
var _time := 0.0

## The site of this world; the first job that asks builds it.
static func of(world: Node3D, at: Transform3D) -> BuildingSite:
	var site := world.get_node_or_null(NODE) as BuildingSite
	if site == null:
		site = BuildingSite.new()
		site.name = NODE
		site.transform = at
		world.add_child(site)
		site._build()
	return site

func _build() -> void:
	get_tree().call_group(&"turf", &"clear", Vector2(global_position.x, global_position.z), 10.5)
	var earth := Surf.of(Color("8d6237"), Surf.SOIL)
	var dark := Surf.of(Color("5e4023"), Surf.SOIL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var ground := ToyParts.new(0.95)
	for k in 26:         # trodden earth, no straight edge
		var a := TAU * k / 26.0
		ground.cylinder(Vector3(cos(a) * 6.6, 0.0, sin(a) * 4.9), rng.randf_range(2.8, 3.6), rng.randf_range(3.6, 4.2), 0.07 + 0.004 * (k % 5), earth, Basis.IDENTITY, 18)
	ground.box(Vector3(0, 0.03, 0), Vector3(HALF.x * 2.0 + 2.0, 0.07, HALF.y * 2.0 + 2.0), earth)
	ground.box(Vector3(0, 0.055, 0), Vector3(HALF.x * 2.0, 0.07, HALF.y * 2.0), dark)
	# A heap of sand with a shovel.
	var sand := Surf.of(Color("f0cf8e"), Surf.SAND)
	for k in 9:
		var a := TAU * k / 9.0
		ground.ball(Vector3(-9.6 + cos(a) * 1.0, 0.2, -3.6 + sin(a) * 0.9), Vector3(1.15, 0.9, 1.0), sand, Basis.IDENTITY, 2)
	ground.ball(Vector3(-9.6, 0.6, -3.6), Vector3(1.3, 1.35, 1.2), sand, Basis.IDENTITY, 2)
	ground.cylinder(Vector3(-9.1, 2.0, -3.4), 0.07, 0.07, 1.9, Color("c98f52"), Basis(Vector3(0, 0, 1), -0.3), 10)
	_put(ground, self)
	# What the digger has thrown up all round.
	_rim = Node3D.new()
	add_child(_rim)
	var heap := ToyParts.new(0.95)
	for k in 46:
		var u := k / 46.0
		var a := TAU * u
		var c := Vector2(cos(a), sin(a))
		var edge := c / maxf(absf(c.x) / (HALF.x + 0.9), absf(c.y) / (HALF.y + 0.8))
		var r := rng.randf_range(0.75, 1.15)
		heap.ball(Vector3(edge.x + rng.randf_range(-0.15, 0.15), 0.12, edge.y + rng.randf_range(-0.15, 0.15)), Vector3(r, r * rng.randf_range(0.72, 1.0), r * 0.85), earth if k % 3 else dark, Basis(Vector3.UP, a * 5.0), 2)
	_put(heap, _rim)
	# Boards round the floor.
	_mould = Node3D.new()
	add_child(_mould)
	var wood := ToyParts.new(0.6)
	var board := Surf.of(BOARD, Surf.WOOD_X)
	for s: float in [-1.0, 1.0]:
		wood.box(Vector3(0, 0.4, s * (HALF.y + 0.11)), Vector3(HALF.x * 2.0 + 0.44, 0.8, 0.2), board)
		wood.box(Vector3(s * (HALF.x + 0.11), 0.4, 0), Vector3(0.2, 0.8, HALF.y * 2.0), Surf.of(BOARD, Surf.WOOD_Z))
		for k in 5:
			wood.box(Vector3(lerpf(-HALF.x + 0.5, HALF.x - 0.5, k / 4.0), 0.42, s * (HALF.y + 0.3)), Vector3(0.22, 1.0, 0.2), Surf.of(BOARD.darkened(0.12), Surf.WOOD_Y))
	_put(wood, _mould)
	_build_floor()
	house = _model("house", Vector3(0, FLOOR_Y, HOUSE_Z))
	for node: Node in house.find_children("*", "MeshInstance3D", true, false):
		parts[str(node.name)] = node
		homes[str(node.name)] = (node as Node3D).position
	# All round: fences, the sign, the cabin, bags of cement.
	for spec: Array in [[-7.6, -6.6, 0.12], [-4.6, -7.1, 0.02], [4.4, -7.2, -0.05], [10.6, -3.0, -1.2], [-11.6, -0.6, 1.4], [11.6, 0.4, -1.45]]:
		_model("fence", Vector3(spec[0], 0, spec[1])).rotation.y = spec[2]
	_model("sitesign", Vector3(-11.4, 0, 2.6)).rotation.y = 0.55
	var loo := _model("loo", Vector3(9.0, 0, -5.8))
	loo.rotation.y = -0.4
	_loo_door = loo.find_child("loodoor", true, false) as Node3D
	_model("bags", Vector3(9.9, 0, -1.2)).rotation.y = 0.3
	mole = RescueActor.new()
	mole.setup("mole", 2.7)
	add_child(mole)
	mole.position = Vector3(-8.6, 0, 2.4)
	mole.rotation.y = 0.5
	worker = RescueActor.new()
	worker.setup("bauarbeiterin", 2.9)
	add_child(worker)
	worker.position = Vector3(-9.1, 0, -0.7)
	worker.rotation.y = 0.75
	# Nobody drives through here.
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(17.0, 6.0, 12.0)
	shape.shape = box
	shape.position = Vector3(0, 3.0, -1.2)
	body.add_child(shape)
	add_child(body)
	become(Stage.EARTH)

func _model(id: String, at: Vector3) -> Node3D:
	var node := (load(MODEL % id) as PackedScene).instantiate() as Node3D
	node.position = at
	add_child(node)
	ToyLook.apply(node, ToyLook.Kind.KART)
	return node

func _put(from: ToyParts, into: Node3D) -> void:
	into.add_child(from.build())
	SurfaceLook.dress_things(into)

func _build_floor() -> void:
	_floor = MeshInstance3D.new()
	var plate := PlaneMesh.new()
	plate.size = HALF * 2.0
	plate.subdivide_width = 70
	plate.subdivide_depth = 48
	_floor.mesh = plate
	_floor.position.y = 0.08
	_floor.custom_aabb = AABB(Vector3(-HALF.x, 0, -HALF.y), Vector3(HALF.x * 2.0, 2.0, HALF.y * 2.0))
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://assets/shaders/concrete.gdshader")
	_paint.set_shader_parameter("noise_tex", load("res://assets/surfaces/noise.webp"))
	_paint.set_shader_parameter("half_size", HALF)
	_paint.set_shader_parameter("deep", DEEP)
	_floor.material_override = _paint
	add_child(_floor)
	fill.resize(COLUMNS)
	for k in 8:
		_prints.append(Vector4.ZERO)

## Shows the site as it is when `next` begins.
func become(next: Stage) -> void:
	stage = next
	_rim.visible = next <= Stage.PIT
	_mould.visible = next == Stage.PIT or next == Stage.FLOOR
	_floor.visible = next >= Stage.PIT
	house.visible = next >= Stage.FLOOR
	for id: String in parts:
		(parts[id] as Node3D).visible = next == Stage.HOUSE
	fill.fill(1.0 if next >= Stage.FLOOR else 0.0)
	_paint.set_shader_parameter("wet", 1.0 if next == Stage.PIT else 0.25)
	if next >= Stage.FLOOR and _prints[0].w <= 0.0:
		for k in MixerJob.GUESTS.size():
			set_print(k, 1.0)
	pour(0, Vector2.ZERO, 0.0)
	pour(1, Vector2.ZERO, 0.0)
	update_floor()
	(mole.find_child("helmet", true, false) as Node3D).visible = next > Stage.EARTH

## The two who work here dance, or stop.
func cheer(on: bool) -> void:
	for toy: RescueActor in [mole, worker]:
		if on:
			toy.dancing = true
		else:
			toy.stop_dancing()

func update_floor() -> void:
	_paint.set_shader_parameter("fill", fill)

func dry(wet: float) -> void:
	_paint.set_shader_parameter("wet", wet)

## The heap under player i's stream of concrete.
func pour(i: int, at: Vector2, high: float) -> void:
	_paint.set_shader_parameter("pour_a" if i == 0 else "pour_b", Vector4(at.x, at.y, high, 0))

## Guest k of the MixerJob has jumped in: his print, `deep` 0 .. 1.
func set_print(k: int, deep: float) -> void:
	var spec: Array = MixerJob.GUESTS[k]
	_prints[k] = Vector4(spec[2].x, spec[2].y, spec[3], deep)
	_paint.set_shader_parameter("prints", _prints)

## Height of the concrete at x.
func level(x: float) -> float:
	return 0.08 + DEEP * fill[clampi(int((x / HALF.x * 0.5 + 0.5) * COLUMNS), 0, COLUMNS - 1)]

func _process(delta: float) -> void:
	_time += delta
	# Somebody is in there: now and then the door opens a crack.
	if _loo_door:
		_loo_door.rotation.y = -0.5 * maxf(0.0, sin(_time * 0.7)) * (0.5 + 0.5 * sin(_time * 6.0)) if fposmod(_time, 9.0) < 4.4 else 0.0
