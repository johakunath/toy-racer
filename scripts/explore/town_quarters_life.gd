class_name TownQuartersLife extends ParkLife
## What moves in the quarters of Spielzeugstadt (the still things: tools/town_quarters.gd): the zoo's
## animals, a plane that takes off, flies round the town with a banner and lands again, paper boats and
## ducks on the river, the puppet show, the gumball machine, the stacking rings, a balloon on a rope.
## And the rubber things along the streets: lamps, post boxes, hydrants, bins, tubs, garden fences and
## tulips bend when a kart drives through them and spring back. Nothing here has a collider, and
## nothing is built in the headless checks.

enum Kind {LAMP, POST_BOX, HYDRANT, BIN, TUB, FENCE, TULIP_RED, TULIP_YELLOW, TULIP_PINK}

const HOUSE_MODELS := "res://assets/models/town/"
const GLASS := "9fd6ff"          ## the window panes in tools/build_town.gd

@export var stand_kinds := PackedByteArray()
@export var stand_places: Array[Transform3D] = []
@export var river := PackedVector3Array()
@export var monkeys: Array[Transform3D] = []     ## the bar they hang from, z = the way they swing
@export var ice_top := Vector3.ZERO
@export var ice_pool := Vector3.ZERO
@export var runway := Vector4()                  ## x, height, from z, to z
@export var radar := Vector3.ZERO
@export var parked := Transform3D()
@export var helipad := Vector3.ZERO
@export var windsock := Vector3.ZERO
@export var gumballs := Vector3.ZERO
@export var gum_front := Transform3D()
@export var stage := Transform3D()
@export var guests := PackedStringArray()
@export var seats := PackedVector3Array()
@export var rings := Vector3.ZERO
@export var balloon := Vector3.ZERO

const ZOO := "res://assets/models/zoo/%s.glb"
const CELL := 4.0                 ## metres, the grid the rubber things are looked up in
const REACH := 1.45               ## a kart this near bends them
const BOAT_SPEED := 1.5
const BOATS := 17
const CRUISE := 17.0              ## m/s, the plane
const HALT_Z := 33.0              ## where it waits on the runway
const HALT := 7.0                 ## seconds
const SLIDERS := 4
const SLIDE_ROUND := 11.0
const SHOW := 9.0                 ## seconds, one round of the puppet show
const RAINBOW: Array[Color] = [Color("9b4de0"), Color("1f7fe0"), Color("22bfc4"), Color("2fae4a"), Color("ffc21e"), Color("ff8a1e"), Color("e3241b")]

class Bend:
	var id := 0
	var angle := 0.0
	var speed := 0.0
	var held := false
	var way := Vector3.FORWARD

var _grid := {}                   ## cell -> ids of the rubber things in it
var _field: Array[MultiMesh] = [] ## thing -> its multimesh ...
var _slot := PackedInt32Array()   ## ... and its place in it
var _bends := {}                  ## thing -> Bend, while it moves
var _spot_before := {}                   ## kart -> where it was
var _boing: AudioStreamPlayer3D
var _splash: AudioStreamPlayer3D
var _jet: GPUParticles3D
var _jet_left := 0.0
var _hang: Array[Node3D] = []
var _hang_mood := PackedFloat32Array()
var _shower: GPUParticles3D
var _slippers: Array[Node3D] = []
var _was := PackedFloat32Array()
var _dive: GPUParticles3D
var _boats: Array[Node3D] = []
var _river_long := PackedFloat32Array()
var _way: Curve3D
var _halt_s := 0.0
var _plane: Node3D
var _plane_s := 0.0
var _plane_v := 0.0
var _plane_wait := HALT
var _plane_lift := 0.0
var _around := false
var _banner: Array[Node3D] = []
var _dish: Node3D
var _sock: Array[Node3D] = []
var _heli: Node3D
var _rotor: Node3D
var _heli_up := 0.0
var _crank: Node3D
var _gum: Node3D
var _gum_t := -1.0
var _gum_wait := 0.0
var _gum_count := 0
var _plop: AudioStreamPlayer3D
var _puppets: Array[Node3D] = []
var _snap: Node3D
var _audience: Array[Node3D] = []
var _hoops: Array[Node3D] = []
var _hoop_mood := 0.0
var _hot_air: Node3D
var _cord: Node3D

## (Builder.) A rubber thing: what it is and where.
func stand(kind: int, place: Transform3D) -> void:
	stand_kinds.append(kind)
	stand_places.append(place)

func _ready() -> void:
	add_to_group(&"bedtime")
	set_process(false)
	if Surf.unseen():
		return
	_put_up()
	_open_zoo()
	_launch_boats()
	_open_airfield()
	_fill_machine()
	_open_theatre()
	_stack_rings()
	_fill_balloon()
	_sell_balloons()
	set_process(true)

func _process(delta: float) -> void:
	_mind_animals(delta)
	delta = minf(delta, 0.1)
	_bend(delta)
	_swing(delta)
	_slide_down()
	_float_by()
	_fly(delta)
	_chew(delta)
	_play(delta)
	_hop_rings(delta)
	_bunch.basis = Basis(Vector3.BACK, 0.06 * sin(_time * 1.1)) * Basis(Vector3.RIGHT, 0.05 * sin(_time * 0.9))
	var up := 7.0 + 6.5 * sin(_time * 0.16)
	_hot_air.position = balloon + Vector3(0.7 * sin(_time * 0.3), up, 0.6 * cos(_time * 0.23))
	_hot_air.rotation = Vector3(0.05 * sin(_time * 0.7), _time * 0.08, 0.05 * cos(_time * 0.6))
	_stretch(_cord, balloon, _hot_air.position)

func _sound(file: String, size := 8.0, far := 45.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://assets/sfx/%s.wav" % file)
	player.bus = &"Effects"
	player.unit_size = size
	player.max_distance = far
	add_child(player)
	return player

## "Nacht" in the menu: the street lamps light the road, and somebody is at home in every house.
func evening_falls() -> void:
	for i in stand_places.size():
		if stand_kinds[i] != Kind.LAMP:
			continue
		var light := OmniLight3D.new()
		light.light_color = Color("ffd694")
		light.light_energy = 2.2
		light.omni_range = 13.0
		light.light_specular = 0.3
		light.distance_fade_enabled = true
		light.distance_fade_begin = 90.0
		light.distance_fade_length = 20.0
		light.position = stand_places[i] * Vector3(0, 5.2, 0)
		light.add_to_group(&"street_lamp")
		light.add_to_group(&"lantern_light")
		add_child(light)
	var warm := StandardMaterial3D.new()
	warm.albedo_color = Color("ffcf7a")
	warm.emission_enabled = true
	warm.emission = Color("ffb84a")
	warm.emission_energy_multiplier = 1.5
	for house: Node in get_parent().get_children():
		if house.scene_file_path.begins_with(HOUSE_MODELS):
			_light_windows(house, warm)
	var town := get_parent().get_node_or_null("TownMesh") as MeshInstance3D
	if town == null:
		return
	for k in town.mesh.get_surface_count():
		var mat := town.mesh.surface_get_material(k)
		var color := (mat as StandardMaterial3D).albedo_color if mat is StandardMaterial3D else (mat as ShaderMaterial).get_shader_parameter("tint") as Color if mat is ShaderMaterial else Color.BLACK
		if color.to_html(false) == GLASS:
			town.set_surface_override_material(k, warm)

## The panes of a house model are its one shiny surface (tools/blender/town_parts.py, KIND).
func _light_windows(house: Node, warm: Material) -> void:
	for node: Node in house.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		for k in part.mesh.get_surface_count():
			var mat := part.mesh.surface_get_material(k)
			if mat and mat.resource_name == "toy_shiny":
				part.set_surface_override_material(k, warm)

func _stretch(node: Node3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(x, y * a.distance_to(b), x.cross(y)), (a + b) * 0.5)

func _rope_node(r: float, color: Color) -> Node3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = ToyParts.material(color)
	add_child(node)
	return node

# --- Rubber things along the streets ----------------------------------------------------------------------

func _thing(kind: int) -> ToyParts:
	var parts := ToyParts.new(0.4, 0.5)
	parts.thrifty = true
	var up := Vector3.UP
	match kind:
		Kind.LAMP:
			var post := _paint(Color("1f5f8f"))
			parts.cylinder(up * 0.2, 0.24, 0.34, 0.4, post, Basis.IDENTITY, 10)
			parts.cylinder(up * 2.4, 0.09, 0.13, 4.4, post, Basis.IDENTITY, 8)
			parts.cylinder(up * 4.62, 0.3, 0.12, 0.2, post, Basis.IDENTITY, 10)
			parts.ball(up * 5.05, Vector3.ONE * 0.46, Surf.of(Color("ffe9a8"), Surf.GLOW))
			parts.cylinder(up * 5.55, 0.06, 0.34, 0.24, post, Basis.IDENTITY, 10)
			_bar(parts, Vector3(-0.75, 3.7, 0), Vector3(0.75, 3.7, 0), 0.045, post)
			for s: float in [-1.0, 1.0]:
				parts.cylinder(Vector3(s * 0.75, 3.2, 0), 0.34, 0.2, 0.34, Surf.of(Color("c98a4b"), Surf.WOOD_X), Basis.IDENTITY, 10)
				for k in 5:
					var a := TAU * k / 5.0
					parts.ball(Vector3(s * 0.75 + cos(a) * 0.24, 3.45, sin(a) * 0.24), Vector3.ONE * 0.16, Color("ff5fa8") if k % 2 else Color("ffc21e"), Basis.IDENTITY, 0)
		Kind.POST_BOX:
			var yellow := Color("ffc800")
			parts.cylinder(up * 0.35, 0.14, 0.2, 0.7, Color("3a3d48"), Basis.IDENTITY, 10)
			parts.box(up * 1.2, Vector3(0.95, 1.1, 0.7), yellow)
			parts.cylinder(up * 1.75, 0.35, 0.35, 0.95, yellow, Basis(Vector3.BACK, PI * 0.5), 18)
			parts.box(Vector3(0, 1.62, 0.36), Vector3(0.62, 0.09, 0.06), Color("22242e"))
			for s: float in [-1.0, 1.0]:
				parts.ball(Vector3(s * 0.2, 1.36, 0.36), Vector3(0.1, 0.13, 0.04), Color("22242e"), Basis.IDENTITY, 0)
			for k in 7:
				var a := lerpf(-1.0, 1.0, k / 6.0)
				parts.ball(Vector3(sin(a) * 0.24, 1.18 - cos(a) * 0.12, 0.36), Vector3.ONE * 0.035, Color("22242e"), Basis.IDENTITY, 0)
		Kind.HYDRANT:
			var red := Color("e3241b")
			parts.cylinder(up * 0.08, 0.36, 0.4, 0.16, red, Basis.IDENTITY, 14)
			parts.cylinder(up * 0.55, 0.26, 0.28, 0.9, red, Basis.IDENTITY, 14)
			parts.ball(up * 1.02, Vector3(0.32, 0.26, 0.32), red)
			parts.cylinder(up * 1.3, 0.08, 0.1, 0.14, Color("ffc21e"), Basis.IDENTITY, 8)
			for s: float in [-1.0, 1.0]:
				parts.cylinder(Vector3(s * 0.33, 0.66, 0), 0.14, 0.14, 0.2, Color("ffc21e"), Basis(Vector3.BACK, PI * 0.5), 12)
				parts.ball(Vector3(s * 0.12, 1.02, 0.27), Vector3(0.09, 0.12, 0.05), Color("ffffff"), Basis.IDENTITY, 0)
				parts.ball(Vector3(s * 0.11, 1.01, 0.32), Vector3(0.05, 0.07, 0.03), Color("22242e"), Basis.IDENTITY, 0)
		Kind.BIN:     # a frog with its mouth open
			var green := Color("49b848")
			parts.cylinder(up * 0.6, 0.48, 0.4, 1.2, green, Basis.IDENTITY, 18)
			parts.ball(up * 1.2, Vector3(0.52, 0.32, 0.52), green)
			parts.ball(Vector3(0, 0.98, 0.36), Vector3(0.36, 0.15, 0.16), Color("7a1420"))
			parts.cylinder(Vector3(0, 0.08, 0), 0.5, 0.52, 0.16, Color("2f7d2a"), Basis.IDENTITY, 18)
			for s: float in [-1.0, 1.0]:
				parts.ball(Vector3(s * 0.26, 1.5, 0.12), Vector3.ONE * 0.19, green)
				parts.ball(Vector3(s * 0.26, 1.53, 0.24), Vector3(0.13, 0.14, 0.09), Color("ffffff"), Basis.IDENTITY, 0)
				parts.ball(Vector3(s * 0.25, 1.53, 0.31), Vector3(0.06, 0.08, 0.04), Color("22242e"), Basis.IDENTITY, 0)
		Kind.TUB:
			parts.cylinder(up * 0.4, 0.8, 0.62, 0.8, Surf.of(Color("c98a4b"), Surf.WOOD_X), Basis.IDENTITY, 14)
			parts.cylinder(up * 0.62, 0.8, 0.77, 0.12, Color("3a3d48"), Basis.IDENTITY, 14)
			parts.ball(up * 0.85, Vector3(0.74, 0.3, 0.74), Color("3a9c3c"))
			for k in 9:
				var a := k * 2.4
				var r := 0.2 * sqrt(float(k))
				parts.ball(Vector3(cos(a) * r, 1.16 - r * 0.25, sin(a) * r), Vector3(0.17, 0.13, 0.17), [Color("ff5fa8"), Color("ffc21e"), Color("fffdf6")][k % 3], Basis.IDENTITY, 0)
		Kind.FENCE:
			var white := _paint(Color("fffdf6"))
			for y: float in [0.42, 0.92]:
				_bar(parts, Vector3(-0.98, y, -0.06), Vector3(0.98, y, -0.06), 0.06, white)
			for k in 4:
				var x := -0.75 + k * 0.5
				parts.cylinder(Vector3(x, 0.6, 0), 0.15, 0.15, 1.2, white, Basis.from_scale(Vector3(1, 1, 0.4)), 6)
				parts.cylinder(Vector3(x, 1.32, 0), 0.02, 0.15, 0.24, white, Basis.from_scale(Vector3(1, 1, 0.4)), 6)
		_:
			var cup: Color = {Kind.TULIP_RED: Color("e3241b"), Kind.TULIP_YELLOW: Color("ffc21e"), Kind.TULIP_PINK: Color("ff6fb0")}[kind]
			var leaf := Color("3fa845")
			parts.cylinder(up * 0.45, 0.045, 0.06, 0.9, leaf, Basis.IDENTITY, 6)
			for s: float in [-1.0, 1.0]:
				parts.ball(Vector3(s * 0.18, 0.35, 0), Vector3(0.07, 0.36, 0.13), leaf, Basis(Vector3.BACK, -s * 0.35))
			parts.ball(up * 1.06, Vector3(0.23, 0.27, 0.23), cup)
			for k in 5:
				var a := TAU * k / 5.0
				parts.ball(Vector3(cos(a) * 0.15, 1.24, sin(a) * 0.15), Vector3(0.1, 0.17, 0.1), cup, Basis.IDENTITY, 0)
	return parts

## All of one kind in one quarter of the town are one MultiMesh.
func _put_up() -> void:
	_field.resize(stand_places.size())
	_slot.resize(stand_places.size())
	var groups := {}
	for i in stand_places.size():
		var at := stand_places[i].origin
		var key := Vector3i(stand_kinds[i], int(at.x > 0.0), int(at.z > 0.0))
		if not groups.has(key):
			groups[key] = PackedInt32Array()
		var ids: PackedInt32Array = groups[key]
		ids.append(i)
		groups[key] = ids
		var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
		var here: PackedInt32Array = _grid.get(cell, PackedInt32Array())
		here.append(i)
		_grid[cell] = here
	var meshes := {}
	for key: Vector3i in groups:
		if not meshes.has(key.x):
			var made := _thing(key.x).build()
			for k in made.mesh.get_surface_count():
				made.mesh.surface_set_material(k, SurfaceLook.toy(made.mesh.surface_get_material(k) as StandardMaterial3D))
			meshes[key.x] = made.mesh
			made.free()
		var ids: PackedInt32Array = groups[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = meshes[key.x]
		multi.instance_count = ids.size()
		for k in ids.size():
			multi.set_instance_transform(k, stand_places[ids[k]])
			_field[ids[k]] = multi
			_slot[ids[k]] = k
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.add_to_group(SurfaceLook.KEEP_GROUP)
		add_child(node)
	_boing = _sound("boing", 6.0, 40.0)
	_boing.volume_db = -5.0
	_splash = _sound("splash", 7.0, 45.0)
	_splash.volume_db = -4.0
	_jet = _spray(Vector3.ZERO, Vector3.UP, 9.5, 260, 1.7, 7.0, 0.32)
	_jet.emitting = false

func _bend(delta: float) -> void:
	for id: int in _bends:
		(_bends[id] as Bend).held = false
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var ball := kart.get("sphere") as Node3D
		var at := (ball if ball else kart).global_position
		var way: Vector3 = at - (_spot_before.get(kart, at) as Vector3)
		_spot_before[kart] = at
		way.y = 0.0
		if at.y > 2.4:
			continue
		var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for id: int in _grid.get(cell + Vector2i(dx, dz), PackedInt32Array()):
					_touch(id, at, way, delta)
	var done: Array[int] = []
	for id: int in _bends:
		var b := _bends[id] as Bend
		if b.held:
			b.speed = (1.42 - b.angle) * 16.0
			b.angle = lerpf(b.angle, 1.42, 1.0 - exp(-16.0 * delta))
		else:
			b.speed += (-70.0 * b.angle - 3.4 * b.speed) * delta
			b.angle += b.speed * delta
			if absf(b.angle) < 0.01 and absf(b.speed) < 0.15:
				b.angle = 0.0
				done.append(id)
		var rest := stand_places[id]
		_field[id].set_instance_transform(_slot[id], Transform3D(Basis(Vector3.UP.cross(b.way).normalized(), clampf(b.angle, -0.9, 1.45)) * rest.basis, rest.origin))
	for id in done:
		_bends.erase(id)
	if _jet_left > 0.0:
		_jet_left -= delta
		_jet.emitting = _jet_left > 0.0

func _touch(id: int, at: Vector3, way: Vector3, delta: float) -> void:
	var place := stand_places[id]
	var to := place.affine_inverse() * at
	var reach := REACH
	if stand_kinds[id] == Kind.FENCE:
		to.x = maxf(absf(to.x) - 0.95, 0.0)
		reach = 1.2
	if Vector2(to.x, to.z).length() > reach:
		return
	var b := _bends.get(id) as Bend
	if b == null:
		b = Bend.new()
		b.id = id
		_bends[id] = b
		b.way = way.normalized() if way.length() > 0.2 * delta else (place.origin - at) * Vector3(1, 0, 1)
		if b.way.length() < 0.01:
			b.way = Vector3.FORWARD
		b.way = b.way.normalized()
		if way.length() > 1.5 * delta:
			_boing.global_position = place.origin + Vector3.UP
			_boing.pitch_scale = {Kind.LAMP: 0.7, Kind.POST_BOX: 0.9, Kind.HYDRANT: 1.0, Kind.BIN: 0.8, Kind.TUB: 0.85, Kind.FENCE: 1.25}.get(int(stand_kinds[id]), 1.5) * randf_range(0.94, 1.06)
			_boing.play()
			if stand_kinds[id] == Kind.HYDRANT:
				_jet.global_position = place.origin + Vector3.UP * 0.3
				_jet_left = 4.0
				_splash.global_position = place.origin
				_splash.play()
	b.held = true

# --- Zoo ----------------------------------------------------------------------------------------------------

func _make(kind: String, at: Transform3D, phase: float) -> Animal:
	var a := Animal.new()
	a.kind = kind
	a.phase = phase
	a.root = _zoo_toy(kind)
	a.root.transform = at
	a.home = at.origin
	a.head = a.root.find_child("head", true, false) as Node3D
	if a.head:
		a.rest = a.head.transform
	return a

func _zoo_toy(kind: String) -> Node3D:
	var node := (load(ZOO % kind) as PackedScene).instantiate() as Node3D
	add_child(node)
	ToyLook.apply(node, ToyLook.Kind.DRIVER)
	return node

func _open_zoo() -> void:
	for k in places.size():
		_animals.append(_make(names[k], places[k], k * 1.37))
	for voice: Array in [["elephant", "trumpet"], ["zebra", "neigh"], ["penguin", "quack"]]:
		_voices[voice[0]] = _sound(voice[1], 9.0)
		_wait[voice[0]] = 1.0
	# The big elephant showers whoever comes near.
	_shower = _spray(Vector3.ZERO, Vector3(0, 0.25, 1), 7.5, 240, 1.3, 9.0, 0.3)
	_shower.reparent(_animals[0].root.find_child("trunk", true, false), false)
	_shower.position = Vector3(0, -1.55, 1.35)
	_shower.emitting = false
	for k in monkeys.size():
		var holder := _holder(monkeys[k], null)
		var monkey := _zoo_toy("monkey")
		monkey.reparent(holder, false)
		monkey.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3(0, -2.42, 0))
		_hang.append(holder)
		_hang_mood.append(0.0)
	for k in SLIDERS:
		var node := _zoo_toy("penguin")
		node.scale = Vector3.ONE * 0.8
		_slippers.append(node)
		_was.append(0.0)
	_dive = _spray(ice_pool, Vector3.UP, 4.0, 160, 0.9, 30.0, 0.3)
	_dive.one_shot = true
	_dive.explosiveness = 0.9
	_dive.emitting = false

func _live(a: Animal, delta: float) -> void:
	super(a, delta)
	var t := _time + a.phase
	match a.kind:
		"elephant":
			var trunk := a.root.find_child("trunk", true, false) as Node3D
			trunk.rotation.x = -1.05 * smoothstep(0.3, 1.0, a.excited) + 0.12 * sin(t * 1.1)
			trunk.rotation.z = 0.12 * sin(t * 0.8)
			if a == _animals[0]:
				_shower.emitting = a.excited > 0.9 and fmod(t, 3.4) < 2.2
			else:
				a.root.position.y = a.home.y + 0.3 * absf(sin(t * 5.0)) * a.excited
		"zebra":
			a.root.position.y = a.home.y + 0.25 * maxf(sin(t * 5.5), 0.0) * a.excited
		"penguin":
			for s: float in [-1.0, 1.0]:
				var arm := a.root.find_child("arm_l" if s > 0.0 else "arm_r", true, false) as Node3D
				arm.rotation.z = s * (0.15 + 1.1 * a.excited * (0.5 + 0.5 * sin(t * 13.0)))
			a.root.rotation.z = 0.08 * sin(t * (3.0 + 6.0 * a.excited))
		"crocodile":
			var jaw := a.root.find_child("jaw", true, false) as Node3D
			jaw.rotation.x = 0.1 + 0.5 * a.excited * absf(sin(t * 5.0)) + 0.25 * maxf(sin(t * 0.7), 0.0)
			a.root.position.y = a.home.y + 0.06 * sin(t * 1.4)
		"flamingo":
			a.root.rotation.z = 0.05 * sin(t * 1.2)
			a.root.position.y = a.home.y + 0.18 * absf(sin(t * 4.0)) * a.excited

func _swing(delta: float) -> void:
	for k in _hang.size():
		var near := _nearest(monkeys[k].origin, 16.0) != null
		_hang_mood[k] = move_toward(_hang_mood[k], 1.0 if near else 0.0, delta)
		_hang[k].basis = monkeys[k].basis * Basis(Vector3.RIGHT, (0.3 + 0.55 * _hang_mood[k]) * sin(_time * 2.6 + k * 1.1)) * Basis(Vector3.UP, 0.25 * sin(_time * 0.9 + k))

## Down the ice (0 = on top, 1 = in the pool).
func slide_at(u: float) -> Vector3:
	var p := ice_top.lerp(ice_pool, u)
	p.y = lerpf(ice_pool.y, ice_top.y, pow(1.0 - u, 1.6)) + 0.12
	return p

## Up the iceberg in hops, a flap on top, down on the belly, a swim, out again.
func _slide_down() -> void:
	var flat := (ice_pool - ice_top) * Vector3(1, 0, 1)
	var out := flat.normalized()
	var side := out.cross(Vector3.UP)
	for k in _slippers.size():
		var t := fmod(_time + k * SLIDE_ROUND / SLIDERS, SLIDE_ROUND)
		var node := _slippers[k]
		var at := Vector3.ZERO
		var face := -out
		var lie := 0.0
		if t < 5.0:
			var u := t / 5.0
			var foot := ice_pool + side * 1.9 - out * 0.4
			at = foot.lerp(ice_top + side * 0.25, u)
			at.y = lerpf(0.05, ice_top.y, smoothstep(0.25, 1.0, u)) + 0.35 * absf(sin(t * 7.0))
			face = (-out - side * 0.35).normalized()
		elif t < 6.2:
			at = ice_top + Vector3(0, 0.12 + 0.2 * absf(sin(t * 9.0)), 0)
			face = (-out).slerp(out, smoothstep(5.0, 5.7, t)) if absf(out.dot(-out) + 1.0) > 0.01 else Basis(Vector3.UP, PI * smoothstep(5.0, 5.7, t)) * -out
		elif t < 7.4:
			var u := (t - 6.2) / 1.2
			at = slide_at(u * u) + Vector3(0, 0.15, 0)
			face = out
			lie = smoothstep(0.0, 0.15, u) * 1.25
		else:
			var u := (t - 7.4) / (SLIDE_ROUND - 7.4)
			at = ice_pool + out * 0.6 * sin(u * PI) + side * 1.9 * smoothstep(0.3, 1.0, u) - out * 0.4 * u
			at.y = lerpf(-0.45, 0.05, smoothstep(0.8, 1.0, u)) + 0.06 * sin(t * 5.0)
			face = Basis(Vector3.UP, u * 5.0) * out
		if t >= 7.4 and _was[k] < 7.4:
			_dive.restart()
		_was[k] = t
		node.transform = Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)) * Basis(Vector3.RIGHT, lie) * Basis.from_scale(Vector3.ONE * 0.8), at)
		for s: float in [-1.0, 1.0]:
			(node.find_child("arm_l" if s > 0.0 else "arm_r", true, false) as Node3D).rotation.z = s * (0.3 + 1.0 * absf(sin(_time * 9.0 + k)) * float(t < 6.2) + 1.2 * float(t >= 6.2 and t < 7.4))

# --- River ---------------------------------------------------------------------------------------------------

func _paper_boat(color: Color) -> ToyParts:
	var parts := ToyParts.new(0.9, 0.0)
	var white := Surf.of(Color("fffdf6"), Surf.PAPER)
	var tint := Surf.of(color, Surf.PAPER)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(s, 0.5, 0).normalized()
		var nn: Array[Vector3] = [n, n, n, n]
		parts.patch([Vector3(0.05 * s, 0, -0.9), Vector3(0.05 * s, 0, 0.9), Vector3(s * 0.55, 0.62, 0.0), Vector3(s * 0.55, 0.62, 0.0)] as Array[Vector3], nn, white, true)
		parts.patch([Vector3(0.05 * s, 0, 0.9), Vector3(0, 0.8, 1.65), Vector3(s * 0.55, 0.62, 0.0), Vector3(s * 0.55, 0.62, 0.0)] as Array[Vector3], nn, white, true)
		parts.patch([Vector3(0.05 * s, 0, -0.9), Vector3(0, 0.8, -1.65), Vector3(s * 0.55, 0.62, 0.0), Vector3(s * 0.55, 0.62, 0.0)] as Array[Vector3], nn, white, true)
		parts.patch([Vector3(s * 0.3, 0.35, -0.75), Vector3(s * 0.3, 0.35, 0.75), Vector3(0, 1.42, 0), Vector3(0, 1.42, 0)] as Array[Vector3], nn, tint, true)
	return parts

func _launch_boats() -> void:
	_river_long.append(0.0)
	for k in river.size() - 1:
		_river_long.append(_river_long[k] + river[k].distance_to(river[k + 1]))
	for k in BOATS:
		if k % 5 == 3:
			var duck := (load("res://assets/models/bath/duck.glb") as PackedScene).instantiate() as Node3D
			var holder := _holder(Transform3D.IDENTITY, null)
			holder.add_child(duck)
			ToyLook.apply(duck, ToyLook.Kind.DRIVER)
			duck.scale = Vector3.ONE * 0.42
			_boats.append(holder)
		else:
			_boats.append(_holder(Transform3D.IDENTITY, _paper_boat(COLORS[k % 6])))

func _float_by() -> void:
	var long := _river_long[_river_long.size() - 1]
	for k in _boats.size():
		var s := fposmod(_time * BOAT_SPEED + long * k / _boats.size(), long)
		var i := clampi(_river_long.bsearch(s) - 1, 0, river.size() - 2)
		var u := (s - _river_long[i]) / maxf(_river_long[i + 1] - _river_long[i], 0.01)
		var way := (river[mini(i + 2, river.size() - 1)] - river[i]).normalized()
		var at := river[i].lerp(river[i + 1], u) + Vector3(-way.z, 0, way.x) * (1.6 * sin(_time * 0.2 + k * 2.1))
		at.y = 0.02 + 0.05 * sin(_time * 1.9 + k)
		_boats[k].transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + 0.35 * sin(_time * 0.5 + k * 1.7)) * Basis(Vector3.BACK, 0.09 * sin(_time * 1.6 + k)), at)

# --- Airfield --------------------------------------------------------------------------------------------------

func _open_airfield() -> void:
	var x := runway.x
	_way = Curve3D.new()
	var points := [Vector3(x, 0, 24), Vector3(x, 0, 44), Vector3(x, 1.2, 58), Vector3(x - 1, 9, 80), Vector3(104, 17, 104), Vector3(50, 23, 104), Vector3(-30, 24, 92), Vector3(-92, 23, 62),
		Vector3(-112, 23, 0), Vector3(-92, 24, -66), Vector3(-30, 25, -92), Vector3(40, 27, -98), Vector3(98, 27, -84), Vector3(124, 19, -46), Vector3(x + 1.5, 8.5, -10), Vector3(x, 1.6, 14)]
	for k in points.size() + 1:
		var p: Vector3 = points[k % points.size()]
		var d: Vector3 = (points[(k + 1) % points.size()] - points[(k + points.size() - 1) % points.size()]) / 6.0
		_way.add_point(p, -d, d)
	_halt_s = _way.get_closest_offset(Vector3(x, 0, HALT_Z))
	_plane_s = _halt_s
	_plane = _buddy("jumbo", 3.6)
	var hum := _sound("rotor", 9.0, 70.0)
	hum.volume_db = -12.0
	hum.pitch_scale = 1.5
	hum.reparent(_plane, false)
	hum.finished.connect(hum.play)
	hum.play()
	for k in 7:
		var parts := ToyParts.new(0.8, 0.0)
		var cloth := Surf.of(RAINBOW[k], Surf.LINEN)
		parts.box(Vector3(0, 0, 0), Vector3(0.06, 1.5, 1.72), cloth)
		parts.ball(Vector3(0.04, 0, 0), Vector3(0.05, 0.42, 0.42), Color("fffdf6"))
		parts.ball(Vector3(-0.04, 0, 0), Vector3(0.05, 0.42, 0.42), Color("fffdf6"))
		_banner.append(_holder(Transform3D.IDENTITY, parts))
	var guest := _buddy("duploflieger", 3.0)
	guest.transform = parked
	var parts := ToyParts.new(0.4, 0.4)
	parts.cylinder(Vector3(0, 0.4, 0), 0.1, 0.14, 0.8, Color("c9ccd6"))
	parts.turned(Vector3(0, 1.3, 0.3), PackedVector2Array([Vector2(0.02, -0.1), Vector2(0.9, 0.12), Vector2(1.25, 0.45)]), [Color("ff8a1e"), Color("fff6e8")] as Array[Color], 8, true)
	parts.ball(Vector3(0, 1.9, 0.3), Vector3.ONE * 0.14, Color("e3241b"))
	_dish = _holder(Transform3D(Basis.IDENTITY, radar), parts)
	for k in 5:
		var piece := ToyParts.new(0.8, 0.0)
		piece.turned(Vector3.ZERO, PackedVector2Array([Vector2(0.5 - k * 0.07, 0.0), Vector2(0.43 - k * 0.07, 0.62)]), [Surf.of(Color("ff5a1e") if k % 2 == 0 else Color("fffdf6"), Surf.LINEN)] as Array[Color], 1, true)
		_sock.append(_holder(Transform3D.IDENTITY, piece))
	_heli = _holder(Transform3D(Basis(Vector3.UP, 2.4), helipad), null)
	var heli := (load("res://assets/models/karts/heli.glb") as PackedScene).instantiate() as Node3D
	_heli.add_child(heli)
	ToyLook.apply(heli, ToyLook.Kind.KART)
	heli.scale = Vector3.ONE * 2.1
	_rotor = heli.find_child("rotor", true, false) as Node3D

func _runway_free() -> bool:
	for kart in _karts:
		if is_instance_valid(kart):
			var ball := kart.get("sphere") as Node3D
			var p := (ball if ball else kart).global_position
			if absf(p.x - runway.x) < 7.0 and p.z > runway.z - 6.0 and p.z < runway.w + 10.0:
				return false
	return true

func _fly(delta: float) -> void:
	var long := _way.get_baked_length()
	var before := fposmod(_halt_s - _plane_s, long)       # metres to where it stops
	var landing := before < 62.0 and before > 0.0
	if before < 66.0 and before > 61.0:
		_around = not _runway_free()                       # somebody plays there: once more round
	_plane_lift = move_toward(_plane_lift, 9.0 if _around and (landing or before > long - 40.0) else 0.0, delta * 6.0)
	if _plane_wait > 0.0:
		_plane_wait -= delta
		_plane_v = 0.0
		if _plane_wait <= 0.0 and not _runway_free():
			_plane_wait = 1.0
	else:
		var want := CRUISE
		if landing and not _around:
			want = clampf(sqrt(before * 2.0 * 3.2), 0.8, CRUISE)
			if before < 0.3:
				_plane_wait = HALT
				_plane_s = _halt_s + 0.01      # past the line: from here the next round begins
		_plane_v = move_toward(_plane_v, want, delta * (9.0 if want < _plane_v else 5.0))
		_plane_s = fposmod(_plane_s + _plane_v * delta, long)
	var pose := _flight(_plane_s)
	_plane.transform = pose
	for k in _banner.size():
		var behind := _flight(_plane_s - 6.5 - k * 1.75)
		behind.origin += behind.basis.x * 0.35 * sin(_time * 7.0 - k * 0.9)
		_banner[k].transform = Transform3D(behind.basis * Basis(Vector3.UP, 0.22 * cos(_time * 7.0 - k * 0.9)), behind.origin + Vector3(0, 1.4, 0))
		_banner[k].visible = behind.origin.y > 2.5
	_dish.rotation.y = _time * 1.4
	var back := Vector3(-0.35, 0, 0.94)
	for k in _sock.size():
		var a := 0.25 * sin(_time * 1.8 - k * 0.7) + 0.12 * k
		var dir := (back * cos(a) + Vector3(0, -sin(a) - 0.1, 0) + Vector3(0.2 * sin(_time * 1.1 - k * 0.5), 0, 0)).normalized()
		var x := dir.cross(Vector3.UP).normalized()
		_sock[k].transform = Transform3D(Basis(x, dir, x.cross(dir)), windsock if k == 0 else _sock[k - 1].transform * Vector3(0, 0.6, 0))
	var near := _nearest(helipad, 15.0) != null
	_heli_up = move_toward(_heli_up, 1.0 if near else 0.0, delta * 0.45)
	_rotor.rotation.y = fposmod(_rotor.rotation.y + delta * (3.0 + 20.0 * smoothstep(0.0, 0.3, _heli_up)), TAU)
	var up := smoothstep(0.3, 1.0, _heli_up)
	_heli.position = helipad + Vector3(0.4 * sin(_time) * up, up * (4.6 + 0.4 * sin(_time * 1.7)), 0)
	_heli.rotation = Vector3(0.05 * sin(_time * 1.3) * up, 2.4 + up * 0.8 * sin(_time * 0.5), 0.06 * sin(_time) * up)

func _flight(s: float) -> Transform3D:
	var long := _way.get_baked_length()
	var at := _way.sample_baked(fposmod(s, long), true)
	var ahead := _way.sample_baked(fposmod(s + 2.5, long), true) - at
	var later := _way.sample_baked(fposmod(s + 12.0, long), true) - _way.sample_baked(fposmod(s + 9.5, long), true)
	var turn := wrapf(atan2(later.x, later.z) - atan2(ahead.x, ahead.z), -PI, PI)
	at.y = maxf(at.y, 0.0) + _plane_lift
	var high := smoothstep(1.0, 8.0, at.y)
	var basis := Basis(Vector3.UP, atan2(ahead.x, ahead.z)) * Basis(Vector3.RIGHT, -atan2(ahead.y, Vector2(ahead.x, ahead.z).length()) * 0.8) * Basis(Vector3.BACK, clampf(-turn * 2.2, -0.6, 0.6) * high)
	return Transform3D(basis, at + Vector3(0, 0.04 + 0.35 * high * sin(_time * 0.9), 0))

# --- Gumball machine ----------------------------------------------------------------------------------------------

func _fill_machine() -> void:
	var glass := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 3.3
	ball.height = 6.6
	ball.radial_segments = 40
	ball.rings = 20
	glass.mesh = ball
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(0.85, 0.95, 1.0, 0.16)
	clear.roughness = 0.05
	clear.rim_enabled = true
	clear.rim = 1.0
	clear.rim_tint = 0.2
	glass.material_override = clear
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = gumballs + Vector3(0, 7.5, 0)
	glass.add_to_group(SurfaceLook.KEEP_GROUP)
	add_child(glass)
	var wheel := ToyParts.new(0.3, 0.8)
	wheel.cylinder(Vector3.ZERO, 0.55, 0.55, 0.2, Color("fff6e8"), Basis(Vector3.RIGHT, PI * 0.5), 24)
	wheel.box(Vector3(0, 0, 0.18), Vector3(1.5, 0.26, 0.22), Color("ffc21e"))
	wheel.ball(Vector3(0.75, 0, 0.3), Vector3.ONE * 0.24, Color("1f7fe0"))
	_crank = _holder(gum_front * Transform3D(Basis.IDENTITY, Vector3(1.55, 2.0, 1.75)), wheel)
	_gum = _holder(Transform3D.IDENTITY, null)
	_gum.hide()
	_plop = _sound("plop", 8.0)

## Somebody comes: the crank turns, a ball drops out, bounces over the plaza and is gone with a pop.
func _chew(delta: float) -> void:
	_gum_wait -= delta
	if _gum_t < 0.0:
		if _gum_wait <= 0.0 and _nearest(gumballs, 17.0):
			_gum_t = 0.0
			_gum_count += 1
			for old in _gum.get_children():
				old.queue_free()
			var parts := ToyParts.new(0.15, 0.9)
			parts.ball(Vector3.ZERO, Vector3.ONE * 0.62, COLORS[_gum_count % 6], Basis.IDENTITY, 2)
			parts.ball(Vector3(0, 0, 0.45), Vector3(0.3, 0.3, 0.22), Color("fffdf6"))
			_gum.add_child(parts.build())
		return
	var last := _gum_t
	_gum_t += delta
	_crank.basis = gum_front.basis * Basis(Vector3.BACK, -TAU * smoothstep(0.0, 1.1, _gum_t))
	var t := _gum_t - 1.1
	_gum.visible = t > 0.0 and t < 3.4
	if t > 0.0 and last <= 1.1:
		_plop.global_position = gumballs + Vector3.UP
		_plop.play()
	if _gum.visible:
		var hop := fmod(t, 0.68) / 0.68
		_gum.position = gum_front * Vector3(1.4 * sin(t * 1.1), 0.62 + (2.4 - t * 0.55) * 4.0 * hop * (1.0 - hop), 3.0 + t * 1.9)
		_gum.basis = gum_front.basis * Basis(Vector3.RIGHT, t * 4.0)
		_gum.scale = Vector3.ONE * (1.0 + 0.6 * smoothstep(3.1, 3.4, t))
	if _gum_t > 4.6:
		_gum_t = -1.0
		_gum_wait = 4.0
		_plop.play()

# --- Puppet theatre -------------------------------------------------------------------------------------------------

func _puppet(kind: int) -> ToyParts:
	var parts := ToyParts.new(0.6, 0.2)
	var skin := Color("ffd2a6")
	var cloth := Surf.of([Color("e3241b"), Color("3fa845"), Color("9b4de0")][kind], Surf.LINEN)
	parts.cylinder(Vector3(0, 0.55, 0), 0.34, 0.62, 1.5, cloth, Basis.IDENTITY, 18)
	for s: float in [-1.0, 1.0]:
		_bar(parts, Vector3(s * 0.3, 1.05, 0), Vector3(s * 0.85, 1.2, 0.25), 0.16, cloth)
		parts.ball(Vector3(s * 0.92, 1.24, 0.28), Vector3.ONE * 0.18, skin if kind != 1 else Color("4aa33c"))
	if kind == 1:
		parts.ball(Vector3(0, 1.65, 0.1), Vector3(0.45, 0.4, 0.5), Color("4aa33c"))
		parts.box(Vector3(0, 1.62, 0.75), Vector3(0.6, 0.22, 1.0), Color("4aa33c"))
		for k in 4:
			for s: float in [-1.0, 1.0]:
				parts.cylinder(Vector3(s * 0.22, 1.46, 0.45 + k * 0.2), 0.06, 0.005, 0.14, Color("fffdf6"), Basis.IDENTITY, 6)
	else:
		parts.ball(Vector3(0, 1.75, 0), Vector3(0.46, 0.5, 0.44), skin)
		parts.ball(Vector3(0, 1.7, 0.45), Vector3.ONE * (0.14 if kind == 0 else 0.07), Color("ff6a5a"))
		for k in 7:
			var a := lerpf(-1.0, 1.0, k / 6.0)
			parts.ball(Vector3(sin(a) * 0.24, 1.6 - cos(a) * 0.12, 0.4), Vector3.ONE * 0.045, Color("c2203a"), Basis.IDENTITY, 0)
		if kind == 0:     # Kasper's long hat
			for k in 6:
				var u := k / 5.0
				parts.ball(Vector3(0.75 * u * u, 2.15 + 0.75 * u - 0.55 * u * u, -0.05), Vector3.ONE * (0.4 - 0.28 * u), Surf.of(Color("e3241b") if k % 2 == 0 else Color("ffc21e"), Surf.LINEN))
			parts.ball(Vector3(0.85, 2.25, -0.05), Vector3.ONE * 0.13, Color("ffc21e"))
		else:             # the princess
			parts.ball(Vector3(0, 1.85, -0.12), Vector3(0.52, 0.52, 0.42), Color("ffb02e"))
			parts.turned(Vector3(0, 2.2, 0), PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.38, 0.34)]), [Color("ffc21e")] as Array[Color], 1, true)
	for s: float in [-1.0, 1.0]:
		var y := 1.85 if kind != 1 else 1.98
		parts.ball(Vector3(s * 0.18, y, 0.38), Vector3(0.11, 0.13, 0.07), Color("ffffff"))
		parts.ball(Vector3(s * 0.17, y, 0.45), Vector3(0.055, 0.07, 0.03), Color("22242e"))
	return parts

func _open_theatre() -> void:
	for k in 3:
		_puppets.append(_holder(stage, _puppet(k)))
	var jaw := ToyParts.new(0.6, 0.2)
	jaw.box(Vector3(0, -0.06, 0.45), Vector3(0.52, 0.14, 0.95), Color("4aa33c"))
	jaw.ball(Vector3(0, 0.02, 0.5), Vector3(0.18, 0.05, 0.36), Color("ff7f8f"))
	_snap = _holder(Transform3D(Basis.IDENTITY, Vector3(0, 1.42, 0.3)), jaw)
	_snap.reparent(_puppets[1], false)
	for k in guests.size():
		_audience.append(_buddy(guests[k], 1.9))
	_voices["guests"] = _sound("giggle", 8.0)
	_wait["guests"] = 0.0

## Kasper looks for the crocodile, which always comes up behind him; the toys on the benches know better.
func _play(_delta: float) -> void:
	var t := fmod(_time, SHOW)
	var kart := _nearest(stage.origin + Vector3(0, 0, 8), 17.0)
	var up := func(from: float, to: float) -> float: return smoothstep(from, from + 0.35, t) * (1.0 - smoothstep(to, to + 0.35, t))
	var x := 1.9 * sin(TAU * t / SHOW)
	var kasper: float = up.call(0.2, 8.3)
	var croc: float = maxf(up.call(1.6, 3.2), up.call(4.9, 7.2))
	var lady: float = up.call(5.6, 8.0)
	_puppets[0].transform = stage * Transform3D(Basis(Vector3.UP, 0.8 * sin(t * 2.2)) * Basis(Vector3.BACK, 0.12 * sin(t * 7.0)), Vector3(x, -2.6 + 2.6 * kasper + 0.12 * absf(sin(t * 7.0)), 0.1))
	_puppets[1].transform = stage * Transform3D(Basis(Vector3.UP, signf(x) * 0.9), Vector3(-signf(x) * 1.5 + x * 0.2, -2.6 + 2.5 * croc, -0.7))
	_snap.rotation.x = 0.1 + 0.55 * absf(sin(t * 6.0))
	_puppets[2].transform = stage * Transform3D(Basis(Vector3.UP, 0.4 * sin(t * 1.6)), Vector3(2.7, -2.6 + 2.6 * lady + 0.1 * absf(sin(t * 5.0)), -0.2))
	for k in _audience.size():
		var hop := (0.35 * croc + (0.5 if kart else 0.0)) * absf(sin(_time * 7.0 + k * 0.9))
		_audience[k].transform = Transform3D(Basis(Vector3.UP, PI + 0.12 * sin(_time + k)) * Basis(Vector3.BACK, 0.07 * sin(_time * 2.0 + k)), seats[k] + Vector3(0, hop, 0))
	if kart and croc > 0.9 and float(_wait["guests"]) <= 0.0:
		_wait["guests"] = 7.0
		(_voices["guests"] as AudioStreamPlayer3D).global_position = stage.origin
		(_voices["guests"] as AudioStreamPlayer3D).play()

# --- Stacking rings, balloon ----------------------------------------------------------------------------------------

func _stack_rings() -> void:
	for k in RAINBOW.size():
		var hoop := TorusMesh.new()
		var r := 3.5 - k * 0.32
		hoop.outer_radius = r
		hoop.inner_radius = r - 1.75
		hoop.rings = 36
		hoop.ring_segments = 16
		var node := MeshInstance3D.new()
		node.mesh = hoop
		node.material_override = ToyParts.material(RAINBOW[RAINBOW.size() - 1 - k], 0.35, 0.6)
		node.scale.y = 0.88
		add_child(node)
		_hoops.append(node)
	var top := ToyParts.new(0.35, 0.6)
	top.ball(Vector3(0, 0.95, 0), Vector3.ONE * 1.25, Color("ffd23e"))
	for s: float in [-1.0, 1.0]:
		top.ball(Vector3(1.05, 1.2, s * 0.42), Vector3(0.12, 0.28, 0.2), Color("22242e"))
	for k in 9:
		var a := lerpf(-1.0, 1.0, k / 8.0)
		top.ball(Vector3(1.13, 0.95 - cos(a) * 0.42 + 0.05, sin(a) * 0.6), Vector3.ONE * 0.09, Color("c2203a"), Basis.IDENTITY, 0)
	_hoops.append(_holder(Transform3D.IDENTITY, top))

## The rings hop one after the other when somebody drives by.
func _hop_rings(delta: float) -> void:
	var near := _nearest(rings, 18.0) != null
	if near and _hoop_mood <= 0.0:
		_boing.global_position = rings + Vector3.UP * 3.0
		_boing.pitch_scale = 0.6
		_boing.play()
	_hoop_mood = move_toward(_hoop_mood, 1.0 if near else 0.0, delta * 1.2)
	for k in _hoops.size():
		var hop := 1.3 * _hoop_mood * pow(maxf(sin(_time * 5.0 - k * 0.55), 0.0), 2.0) * (0.4 + 0.12 * k)
		_hoops[k].position = rings + Vector3(0, 0.77 + k * 1.5 + hop, 0)
		if k < RAINBOW.size():
			_hoops[k].rotation = Vector3(0.05 * sin(_time * 2.0 + k) * _hoop_mood, 0, 0.05 * cos(_time * 2.0 + k) * _hoop_mood)
		else:
			_hoops[k].position.y -= 0.7

func _fill_balloon() -> void:
	var parts := ToyParts.new(0.5, 0.2)
	parts.thrifty = true
	var line := PackedVector2Array()
	for j in 15:
		var u := j / 14.0
		line.append(Vector2(3.1 * sin(PI * pow(u, 1.25) * 0.985 + 0.02) + 0.55 * (1.0 - u), 3.2 + u * 7.2))
	var cloth: Array[Color] = []
	for color: Color in [Color("e3241b"), Color("ffc21e"), Color("1f7fe0"), Color("fff6e8"), Color("2fae4a"), Color("ff5fa8")]:
		cloth.append(Surf.of(color, Surf.SATIN))
	parts.turned(Vector3.ZERO, line, cloth, 12, true)
	var wood := Surf.of(Color("c98a4b"), Surf.WOOD_X)
	parts.turned(Vector3.ZERO, PackedVector2Array([Vector2(0.85, 0.0), Vector2(1.05, 1.1), Vector2(0.95, 1.1), Vector2(0.75, 0.1)]), [wood, wood.darkened(0.12)] as Array[Color], 16, true)
	parts.cylinder(Vector3(0, 0.08, 0), 0.85, 0.85, 0.12, wood, Basis.IDENTITY, 20)
	for k in 6:
		var a := TAU * k / 6.0
		_bar(parts, Vector3(cos(a) * 1.0, 1.1, sin(a) * 1.0), Vector3(cos(a) * 0.62, 3.25, sin(a) * 0.62), 0.035, Color("fbfbf6"))
	_hot_air = _holder(Transform3D.IDENTITY, parts)
	for g: Array in [["loewenjunges", Vector3(-0.35, 0.4, 0.2), 0.4], ["schnecke", Vector3(0.4, 0.4, -0.2), 2.4]]:
		var rider := _buddy(g[0], 1.6)
		rider.reparent(_hot_air, false)
		rider.position = g[1]
		rider.rotation.y = g[2]
	_cord = _rope_node(0.05, Color("c98a4b"))
