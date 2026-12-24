class_name AlpineLife extends FarmLife
## What lives and moves on the mountain of the Bergab-Abenteuer (the still things come from
## tools/track_alpine.gd): snowy and green firs, flowers, brook, waterfall and lake, the lift's
## cabins and the open platforms that carry karts back up, plush toys on sledges, cows and sheep,
## an ibex, paragliders, chimney smoke, falling snow and a dinosaur frozen in the ice.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var rail := PackedVector3Array()       ## the ride up, one point every metre
@export var pylons := PackedVector3Array()     ## the ride's height at each pylon
@export var wheels: Array[Transform3D] = []    ## the big wheels in the two stations
@export var fall_top := Vector3.ZERO
@export var fall_foot := Vector3.ZERO
@export var icicles := PackedVector4Array()    ## x, tip of the roof, z, length
@export var crystals := PackedVector4Array()   ## x, foot, z, height
@export var cave_lights := PackedVector3Array()
@export var frozen := Transform3D()            ## the block of ice with the dinosaur
@export var goat := Transform3D()
@export var sledge_ways: Array[PackedVector3Array] = []
@export var chimneys := PackedVector3Array()
@export var spout := Vector3.ZERO
@export var bell := Vector3.ZERO
@export var boat := Vector3.ZERO
@export var snowy_trees := PackedVector4Array()  ## x, ground, z, height
@export var trees := PackedVector4Array()
@export var flowers := PackedVector4Array()      ## x, ground, z, colour (-1..1)

const TOY := "res://assets/models/toys/%s.glb"
const ROPE_Y := 5.6              ## as in the builder: the ropes hang this far above the ride
const ROPE_OFF := 3.4
const CABIN_EVERY := 58.0        ## metres between two cabins
const CABIN_SPEED := 5.0
const CHUNK := 26.0
const RIDERS := ["baer", "hase", "katze", "elch", "loewe", "robbe", "dino", "jumbo"]
const CABIN_COLORS := [Color("e3241b"), Color("ffc81e"), Color("1d6fe0"), Color("2fb84a"), Color("ff7412"), Color("8e44d8")]
const FLOWER_COLORS := [Color("ffffff"), Color("ffd21e"), Color("3f62f0"), Color("ff5aa0"), Color("e3241b")]

var _cabins: Array[Node3D] = []
var _carriers := {}              ## kart -> its platform while it rides up
var _spare: Array[Node3D] = []
var _wheel_nodes: Array[Node3D] = []
var _sledges: Array[Node3D] = []
var _gliders: Array[Node3D] = []
var _goat: Node3D
var _goat_head: Node3D
var _bell_node: Node3D
var _boat: Node3D

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_dress()
	_grow()
	_hang_ropes()
	_make_ice()
	_make_sledges()
	_make_goat()
	_make_gliders()
	_make_boat()
	_make_bell()
	_make_smoke_and_snow()
	_wake_animals()
	set_process(true)

func _process(delta: float) -> void:
	_mind_animals(delta)
	_run_cabins()
	_carry_karts()
	_slide()
	for k in _wheel_nodes.size():
		_wheel_nodes[k].rotation.y = _time * CABIN_SPEED / ROPE_OFF * 0.5
	for k in _gliders.size():
		_glide(_gliders[k], k)
	_goat_head.rotation = Vector3(0.12 * sin(_time * 0.9) + 0.3 * smoothstep(0.3, 0.8, sin(_time * 0.4)), 0.7 * sin(_time * 0.35), 0)
	_bell_node.rotation.z = 0.5 * sin(_time * 2.4)
	_boat.position = boat + Vector3(0.6 * sin(_time * 0.21), 0.05 * sin(_time * 1.3), 0.5 * cos(_time * 0.17))
	_boat.rotation = Vector3(0.03 * sin(_time * 1.1), 0.5 + 0.25 * sin(_time * 0.13), 0.05 * sin(_time * 1.5))

# --- Ground, water, ice ---------------------------------------------------------------------

func _paint_node(title: String, mat: ShaderMaterial, textures: Array[String]) -> void:
	var node := get_parent().get_node_or_null(title) as MeshInstance3D
	mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	for tex in textures:
		mat.set_shader_parameter(tex, SurfaceLook.texture(tex))
	if node:
		node.material_override = mat

static func _material(path: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/%s.gdshader" % path)
	return mat

func _dress() -> void:
	var land := _material("alpine")
	land.set_shader_parameter("lawn_stripes", 0.0)
	_paint_node("Land", land, ["grass_detail", "grass_normal", "rock_detail", "rock_normal", "soil_detail", "soil_normal"])
	var lake := _material("toon_water")
	lake.set_shader_parameter("shallow_color", Color(0.13, 0.62, 0.66))
	lake.set_shader_parameter("deep_color", Color(0.005, 0.14, 0.34))
	lake.set_shader_parameter("bed_color", Color(0.62, 0.6, 0.5))
	lake.set_shader_parameter("foam_width", 0.05)
	lake.set_shader_parameter("ripple_scale", 0.6)
	_paint_node("Lake", lake, [])
	_paint_node("Brook", _material("brook"), [])
	var glacier := _ice(0.18)
	glacier.set_shader_parameter("snow", 1.0)
	_paint_node("Glacier", glacier, ["soil_normal"])
	_paint_node("IceCave", _ice(0.55), ["soil_normal"])
	for title: String in ["Lake", "Brook"]:
		var node := get_parent().get_node_or_null(title) as MeshInstance3D
		if node:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ice(light: float) -> ShaderMaterial:
	var mat := _material("ice")
	mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	mat.set_shader_parameter("soil_normal", SurfaceLook.texture("soil_normal"))
	mat.set_shader_parameter("inner_light", light)
	return mat

## Many copies of one mesh in squares; `w` of each place scales it (or, `tint`, picks its colour).
func _sow(list: PackedVector4Array, mesh: Mesh, mat: Material, title: String, seen := 0.0, tint := false, shadow := false, turn := true) -> void:
	var chunks := {}
	for p in list:
		var key := Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))
		if not chunks.has(key):
			chunks[key] = []
		(chunks[key] as Array).append(p)
	for key: Vector2i in chunks:
		var here: Array = chunks[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = tint
		multi.mesh = mesh
		multi.instance_count = here.size()
		for k in here.size():
			var p: Vector4 = here[k]
			var size := p.w
			if tint:
				size = 0.75 + 0.5 * fposmod(p.x * 3.7 + p.z * 5.1, 1.0)
				multi.set_instance_color(k, (FLOWER_COLORS[clampi(int((p.w * 1.6 + 0.5) * FLOWER_COLORS.size()), 0, FLOWER_COLORS.size() - 1)] as Color).srgb_to_linear())
			multi.set_instance_transform(k, Transform3D(Basis(Vector3.UP, p.x * 2.3 + p.z * 1.1 if turn else 0.0).scaled(Vector3.ONE * size), Vector3(p.x, p.y, p.z)))
		var node := MultiMeshInstance3D.new()
		node.name = "%s_%d_%d" % [title, key.x, key.y]
		node.multimesh = multi
		node.material_override = mat
		if not shadow:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if seen > 0.0:
			node.visibility_range_end = seen + CHUNK * 0.7
		add_child(node)

func _grow() -> void:
	for wood: Array in [[snowy_trees, "snowy"], [trees, "alpine"]]:
		var spots: Array[Transform3D] = []
		for t: Vector4 in wood[0]:
			spots.append(Transform3D(Basis(Vector3.UP, t.x * 1.7 + t.z).scaled(Vector3(1.15, 1.0, 1.15) * t.w), Vector3(t.x, t.y, t.z)))
		var holder := Node3D.new()
		holder.name = "Trees_" + str(wood[1])
		add_child(holder)
		var mix: Array = [Foliage.Kind.SPRUCE, Foliage.Kind.FIR, Foliage.Kind.SPRUCE]
		if wood[1] == "alpine":
			mix = [Foliage.Kind.SPRUCE, Foliage.Kind.FIR, Foliage.Kind.SPRUCE, Foliage.Kind.FIR, Foliage.Kind.SPRUCE, Foliage.Kind.BIRCH]
		Foliage.plant(holder, spots, mix, wood[1])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sow(flowers, _flower(), mat, "Flowers", 60.0, true)

## A flower 0.5 m tall: a green stalk would be tinted too, so only petals (the turf hides the stalk).
static func _flower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for head: Array in [[Vector3(0, 0.46, 0), 0.17], [Vector3(0.24, 0.36, 0.12), 0.13], [Vector3(-0.14, 0.33, 0.24), 0.12]]:
		var at: Vector3 = head[0]
		var r: float = head[1]
		for k in 5:
			var a := TAU * k / 5.0
			var out := Vector3(cos(a), 0.28, sin(a))
			var side := Vector3(-sin(a), 0, cos(a))
			for v: Array in [[at, 0.6], [at + out * r * 0.7 + side * r * 0.42, 1.0], [at + out * r * 1.15, 1.0], [at, 0.6], [at + out * r * 1.15, 1.0], [at + out * r * 0.7 - side * r * 0.42, 1.0]]:
				st.set_normal((Vector3.UP + out * 0.4).normalized())
				st.set_color(Color(1, 1, 1) * float(v[1]))
				st.add_vertex(v[0])
		for k in 6:   # the yellow middle turns darker with the tint, that is fine
			var a := TAU * k / 6.0
			var b := TAU * (k + 1) / 6.0
			for p: Vector3 in [Vector3(0, 0.05, 0), Vector3(cos(a), 0, sin(a)) * 0.3, Vector3(cos(b), 0, sin(b)) * 0.3]:
				st.set_normal(Vector3.UP)
				st.set_color(Color(1.0, 0.75, 0.2))
				st.add_vertex(at + p * r + Vector3(0, 0.02, 0))
	return st.commit()

func _make_ice() -> void:
	var glass := _ice(0.7)
	var cone := CylinderMesh.new()   # hangs from the roof: its thick end up
	cone.top_radius = 0.17
	cone.bottom_radius = 0.0
	cone.height = 1.0
	cone.radial_segments = 7
	var hang := PackedVector4Array()
	for p in icicles:
		hang.append(Vector4(p.x, p.y - p.w * 0.5, p.z, p.w))
	_sow(hang, cone, glass, "Icicles", 90.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shard: Array in [[Vector3.ZERO, Vector3(0.05, 1.0, 0.0), 0.17], [Vector3(0.16, 0, 0.05), Vector3(0.5, 0.62, 0.12), 0.12], [Vector3(-0.14, 0, 0.1), Vector3(-0.42, 0.7, 0.26), 0.13], [Vector3(0, 0, -0.16), Vector3(-0.08, 0.5, -0.42), 0.11]]:
		_shard(st, shard[0], shard[1], shard[2])
	st.generate_normals()
	_sow(crystals, st.commit(), glass, "Crystals", 90.0)
	for k in cave_lights.size():
		var light := OmniLight3D.new()
		light.light_color = Color(0.35, 0.78, 1.0) if k % 2 == 0 else Color(0.6, 0.55, 1.0)
		light.light_energy = 2.2
		light.omni_range = 15.0
		light.position = cave_lights[k]
		add_child(light)
	# The block with the frozen dinosaur: clear ice, cap of snow, and he winks (his body sways a little).
	var holder := Node3D.new()
	holder.transform = frozen
	add_child(holder)
	var dino := (load("res://assets/models/dinos/baby_green.glb") as PackedScene).instantiate() as Node3D
	dino.scale = Vector3.ONE * 2.3
	dino.position = Vector3(0, 0.5, 0)
	holder.add_child(dino)
	ToyLook.apply(dino, ToyLook.Kind.DRIVER)
	var block := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(4.6, 5.2, 4.2)
	block.mesh = box
	block.position = Vector3(0, 2.4, 0)
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(0.55, 0.86, 1.0, 0.36)
	clear.roughness = 0.08
	clear.metallic_specular = 0.8
	clear.rim_enabled = true
	clear.rim = 1.0
	clear.emission_enabled = true
	clear.emission = Color(0.1, 0.45, 0.7)
	clear.emission_energy_multiplier = 0.35
	block.material_override = clear
	holder.add_child(block)
	var parts := ToyParts.new(0.6)
	var snow := Surf.of(Color("eef4ff"), Surf.PLASTER)
	parts.box(Vector3(0, 5.05, 0), Vector3(4.9, 0.5, 4.5), snow)
	for k in 9:
		parts.ball(Vector3(-2.2 + (k % 3) * 2.2, 5.15, -2.0 + (k / 3) * 2.0), Vector3(1.0, 0.35, 0.9), snow)
	for k in 10:
		var a := TAU * k / 10.0
		parts.ball(Vector3(cos(a) * 2.7, 0.1, sin(a) * 2.5), Vector3(0.9, 0.5, 0.8), snow)
	holder.add_child(parts.build())

static func _shard(st: SurfaceTool, foot: Vector3, tip: Vector3, r: float) -> void:
	var up := (tip - foot).normalized()
	var x := up.cross(Vector3.FORWARD).normalized()
	var z := x.cross(up)
	for k in 6:
		var a := TAU * k / 6.0
		var b := TAU * (k + 1) / 6.0
		var pa := foot + (x * cos(a) + z * sin(a)) * r
		var pb := foot + (x * cos(b) + z * sin(b)) * r
		var qa := pa.lerp(tip, 0.72) + (pa - foot) * 0.6
		var qb := pb.lerp(tip, 0.72) + (pb - foot) * 0.6
		for v: Vector3 in [pa, pb, qa, pb, qb, qa, qa, qb, tip]:
			st.set_smooth_group(-1)
			st.add_vertex(v)

# --- The lift -------------------------------------------------------------------------------

func _rail_at(d: float) -> Transform3D:
	var f := clampf(d, 0.0, rail.size() - 1.001)
	var i := int(f)
	var p := rail[i].lerp(rail[i + 1], f - i)
	var ahead := rail[mini(i + 3, rail.size() - 1)] - rail[maxi(i - 2, 0)]
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
	return Transform3D(Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead), p)

func _hang_ropes() -> void:
	var parts := ToyParts.new(0.4, 0.2)
	parts.thrifty = true
	var steel := Surf.of(Color("3a3f4a"), Surf.METAL)
	for off: float in [-ROPE_OFF, 0.0, ROPE_OFF]:
		var before := Vector3.INF
		for d in range(0, rail.size(), 6):
			var at := _rail_at(d) * Vector3(off, ROPE_Y, 0)
			if before != Vector3.INF:
				_bar(parts, before, at, 0.05, steel)
			before = at
	var ropes := parts.build(false)
	ropes.name = "Ropes"
	add_child(ropes)
	for at in wheels:
		var wheel := ToyParts.new(0.4, 0.4)
		wheel.cylinder(Vector3.ZERO, ROPE_OFF, ROPE_OFF, 0.28, _paint(Color("ffc81e")), Basis.IDENTITY, 32)
		wheel.cylinder(Vector3.ZERO, ROPE_OFF * 0.8, ROPE_OFF * 0.8, 0.34, _paint(Color("1d6fe0")), Basis.IDENTITY, 32)
		for k in 6:
			wheel.box(Vector3.ZERO, Vector3(ROPE_OFF * 1.7, 0.42, 0.3), Color("f4f5f9"), Basis(Vector3.UP, k * PI / 6.0))
		_wheel_nodes.append(_holder(at, null))
		var turning := Node3D.new()
		_wheel_nodes[-1].add_child(turning)
		turning.add_child(wheel.build())
		_wheel_nodes[-1] = turning
	var many := int(rail.size() / CABIN_EVERY)
	for k in many * 2:
		_cabins.append(_cabin(CABIN_COLORS[k % CABIN_COLORS.size()], RIDERS[k % RIDERS.size()] if k % 3 != 2 else ""))

## A round little gondola hanging from the rope at its origin, sometimes with a toy looking out.
func _cabin(color: Color, rider: String) -> Node3D:
	var parts := ToyParts.new(0.3, 0.6)
	var white := Color("f4f5f9")
	_bar(parts, Vector3(0, 0.1, 0), Vector3(0, -1.0, 0), 0.08, Surf.of(Color("aeb6c4"), Surf.METAL))
	parts.box(Vector3(0, 0.05, 0), Vector3(0.2, 0.24, 0.8), Color("3a3f4a"))
	parts.box(Vector3(0, -1.05, 0), Vector3(2.0, 0.22, 2.0), white)
	parts.ball(Vector3(0, -1.05, 0), Vector3(1.1, 0.34, 1.1), color)
	for x: float in [-0.93, 0.93]:
		for z: float in [-0.93, 0.93]:
			_bar(parts, Vector3(x, -1.05, z), Vector3(x, -2.5, z), 0.09, white)
	parts.box(Vector3(0, -2.85, 0), Vector3(2.12, 0.95, 2.12), color)
	parts.box(Vector3(0, -2.42, 0), Vector3(2.2, 0.14, 2.2), white)
	parts.ball(Vector3(0, -3.3, 0), Vector3(0.95, 0.24, 0.95), color)
	for f in 4:
		parts.ball(Basis(Vector3.UP, f * PI * 0.5) * Vector3(0, -2.88, 1.06), Vector3(0.3, 0.3, 0.05), Color("ffc81e") if color != Color("ffc81e") else Color("e3241b"))
	var node := Node3D.new()
	node.add_child(parts.build())
	add_child(node)
	if rider != "":
		_toy(node, rider, Vector3(0, -2.45, 0), 1.25, 0.6)
	return node

func _toy(parent: Node3D, id: String, at: Vector3, height: float, yaw := 0.0) -> Node3D:
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height / 0.7), at)
	parent.add_child(holder)
	holder.add_child((load(TOY % id) as PackedScene).instantiate())
	ToyLook.apply(holder, ToyLook.Kind.DRIVER)
	return holder

func _run_cabins() -> void:
	var half := _cabins.size() / 2
	var long := float(rail.size() - 1)
	for k in _cabins.size():
		var up := k < half
		var d := fposmod(_time * CABIN_SPEED + long * (k % half) / half + (0.0 if up else 27.0), long)
		var at := _rail_at(d if up else long - d)
		var swing := 0.05 * sin(_time * 1.3 + k * 1.9)
		_cabins[k].transform = Transform3D(at.basis * Basis(Vector3.BACK, swing), at * Vector3(-ROPE_OFF if up else ROPE_OFF, ROPE_Y, 0))

## An open platform with flags hangs under every kart that rides up.
func _carrier() -> Node3D:
	if not _spare.is_empty():
		var used: Node3D = _spare.pop_back()
		used.show()
		return used
	var parts := ToyParts.new(0.35, 0.5)
	var red := _paint(Color("e3241b"))
	var white := Color("f4f5f9")
	parts.box(Vector3(0, -0.32, 0), Vector3(2.7, 0.24, 3.4), Surf.of(Color("c98a4a"), Surf.WOOD_X))
	parts.box(Vector3(0, -0.5, 0), Vector3(2.9, 0.18, 3.6), red)
	for x: float in [-1.4, 1.4]:
		parts.box(Vector3(x, -0.12, 0), Vector3(0.14, 0.24, 3.6), red)
		for z: float in [-1.7, 1.7]:
			_bar(parts, Vector3(x, -0.4, z), Vector3(0, ROPE_Y - 1.1, z * 0.25), 0.07, white)
		parts.ball(Vector3(x, 0.06, 1.7), Vector3.ONE * 0.16, Color("ffc81e"))
		parts.ball(Vector3(x, 0.06, -1.7), Vector3.ONE * 0.16, Color("ffc81e"))
	_bar(parts, Vector3(0, ROPE_Y - 1.2, 0), Vector3(0, ROPE_Y + 0.1, 0), 0.12, Surf.of(Color("aeb6c4"), Surf.METAL))
	parts.box(Vector3(0, ROPE_Y + 0.05, 0), Vector3(0.24, 0.3, 1.2), Color("3a3f4a"))
	parts.ball(Vector3(0, ROPE_Y - 1.2, 0), Vector3.ONE * 0.3, Color("ffc81e"))
	return _holder(Transform3D.IDENTITY, parts)

func _carry_karts() -> void:
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var ride := kart.get("ride") as TubeRide
		if ride and ride.tube.get("lift", false):
			if not _carriers.has(kart):
				_carriers[kart] = _carrier()
			var at := ride.pose(clampf(ride.time, 0.0, 1.0))
			(_carriers[kart] as Node3D).transform = Transform3D(_rail_at(ride.time * (rail.size() - 1)).basis, at.origin)
		elif _carriers.has(kart):
			var empty: Node3D = _carriers[kart]
			empty.hide()
			_spare.append(empty)
			_carriers.erase(kart)

# --- Sledges, ibex, paragliders, boat, bell ---------------------------------------------------

func _make_sledges() -> void:
	for k in sledge_ways.size():
		var parts := ToyParts.new(0.4, 0.3)
		var wood := Surf.of(Color("d8a060"), Surf.WOOD_X)
		var red := _paint([Color("e3241b"), Color("1d6fe0"), Color("2fb84a")][k % 3])
		for x: float in [-0.45, 0.45]:
			_bar(parts, Vector3(x, 0.08, -0.9), Vector3(x, 0.08, 0.8), 0.06, red)
			_bar(parts, Vector3(x, 0.08, 0.8), Vector3(x, 0.42, 1.12), 0.06, red)
			for z: float in [-0.6, 0.4]:
				_bar(parts, Vector3(x, 0.1, z), Vector3(x, 0.4, z), 0.05, wood)
		for s in 4:
			parts.box(Vector3(-0.42 + s * 0.28, 0.44, -0.1), Vector3(0.22, 0.07, 1.7), Surf.of(Color("d8a060"), Surf.WOOD_Z))
		var sledge := _holder(Transform3D.IDENTITY, parts)
		sledge.scale = Vector3.ONE * 1.5
		_toy(sledge, RIDERS[(k * 2 + 1) % RIDERS.size()], Vector3(0, 0.46, -0.45), 1.35)
		_toy(sledge, RIDERS[(k * 2 + 4) % RIDERS.size()], Vector3(0, 0.46, 0.3), 1.0)
		_sledges.append(sledge)

## Down with a swoosh, a rest, and slowly up again backwards on a rope.
func _slide() -> void:
	for k in _sledges.size():
		var way := sledge_ways[k]
		var t := fposmod(_time + k * 5.0, 17.0)
		var u := 0.0
		if t < 4.0:
			u = pow(t / 4.0, 1.7)
		elif t < 6.0:
			u = 1.0
		elif t < 15.5:
			u = 1.0 - smoothstep(6.0, 15.5, t)
		var f := u * (way.size() - 1)
		var i := mini(int(f), way.size() - 2)
		var ahead := (way[mini(i + 2, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
		var side := Vector3.UP.cross(ahead).normalized()
		_sledges[k].transform = Transform3D(Basis(side, ahead.cross(side), ahead).scaled(Vector3.ONE * 1.5), way[i].lerp(way[i + 1], f - i) + Vector3(0, 0.12, 0))

func _make_goat() -> void:
	var parts := ToyParts.new(0.75)
	var fur := Surf.of(Color("a8794a"), Surf.PLUSH)
	var pale := Surf.of(Color("e8d8bc"), Surf.PLUSH)
	parts.ball(Vector3(0, 1.25, 0), Vector3(0.52, 0.55, 0.95), fur)
	parts.ball(Vector3(0, 1.1, 0.1), Vector3(0.44, 0.45, 0.8), pale)
	for x: float in [-0.28, 0.28]:
		for z: float in [-0.6, 0.6]:
			parts.cylinder(Vector3(x, 0.45, z), 0.14, 0.11, 0.9, fur)
			parts.cylinder(Vector3(x, 0.06, z), 0.13, 0.14, 0.14, Color("3a2c22"))
	parts.ball(Vector3(0, 1.62, -0.92), Vector3(0.1, 0.2, 0.1), pale)
	parts.cylinder(Vector3(0, 1.7, 0.85), 0.24, 0.34, 0.9, fur, Basis(Vector3.RIGHT, 0.45))
	_goat = _holder(goat.scaled_local(Vector3.ONE * 1.25), parts)
	var head := ToyParts.new(0.75)
	head.ball(Vector3(0, 0.1, 0.12), Vector3(0.3, 0.32, 0.36), fur)
	head.ball(Vector3(0, 0.0, 0.42), Vector3(0.2, 0.19, 0.24), pale)
	head.ball(Vector3(0, 0.05, 0.64), Vector3(0.08, 0.06, 0.05), Color("2a2028"))
	head.cylinder(Vector3(0, -0.28, 0.38), 0.09, 0.02, 0.34, pale)
	for s: float in [-1.0, 1.0]:
		head.ball(Vector3(s * 0.16, 0.2, 0.38), Vector3(0.07, 0.09, 0.05), Color("1c1c22"))
		head.ball(Vector3(s * 0.36, 0.16, 0.0), Vector3(0.2, 0.08, 0.05), fur, Basis(Vector3.BACK, s * 0.4))
		var before := Vector3(s * 0.12, 0.36, 0.05)
		for k in 9:   # big ridged horns, curved back
			var a := 0.22 * (k + 1)
			var at := Vector3(s * (0.12 + 0.035 * k), 0.36 + 0.95 * sin(a) * 0.8, 0.05 - 0.75 * (1.0 - cos(a)))
			_bar(head, before, at, 0.115 - 0.009 * k, Surf.of(Color("6b5136") if k % 2 == 0 else Color("8a6b48"), Surf.BARK))
			before = at
	_goat_head = Node3D.new()
	_goat_head.position = Vector3(0, 2.1, 1.05)
	_goat.add_child(_goat_head)
	_goat_head.add_child(head.build())

func _make_gliders() -> void:
	for k in 2:
		var parts := ToyParts.new(0.5, 0.2)
		var a := [Color("ff7412"), Color("8e44d8")][k] as Color
		var b := [Color("ffd21e"), Color("5fd0ff")][k] as Color
		for c in 11:
			var u := (c - 5) / 5.0
			var at := Vector3(u * 4.4, 5.6 - 1.9 * u * u, 0)
			parts.ball(at, Vector3(0.52, 0.2, 1.25 - 0.45 * u * u), a if c % 2 == 0 else b, Basis(Vector3.BACK, -0.75 * u))
			if c % 2 == 0:
				_bar(parts, at + Vector3(0, -0.1, 0.3), Vector3(0.3 * signf(u), 1.15, 0), 0.02, Color("f4f5f9"))
		parts.box(Vector3(0, 0.35, -0.15), Vector3(0.9, 0.3, 0.8), Color("2a2c3a"))
		var glider := _holder(Transform3D.IDENTITY, parts)
		_toy(glider, ["loewenjunges", "schnecke"][k], Vector3(0, 0.45, 0), 1.3)
		_gliders.append(glider)

func _glide(glider: Node3D, k: int) -> void:
	var middle: Vector3 = [Vector3(30, 46, 105), Vector3(-10, 62, 20)][k]
	var r: float = [44.0, 58.0][k]
	var way := 1.0 if k == 0 else -1.0
	var a := _time * 6.0 / r * way + k * 2.0
	var at := middle + Vector3(cos(a) * r, 5.0 * sin(_time * 0.21 + k), sin(a) * r * 0.7)
	var ahead := Vector3(-sin(a), 0, cos(a) * 0.7).normalized() * way
	glider.transform = Transform3D(Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead) * Basis(Vector3.BACK, 0.22 * way + 0.05 * sin(_time * 0.9)), at)

func _make_boat() -> void:
	var parts := ToyParts.new(0.45, 0.3)
	var red := _paint(Color("e3241b"))
	var wood := Surf.of(Color("d8a060"), Surf.WOOD_X)
	parts.ball(Vector3(0, 0.05, 0), Vector3(1.15, 0.55, 2.5), red)
	parts.box(Vector3(0, 0.42, 0), Vector3(1.75, 0.16, 3.6), wood)
	parts.box(Vector3(0, 0.62, -0.4), Vector3(1.9, 0.12, 0.6), wood)
	for s: float in [-1.0, 1.0]:
		parts.box(Vector3(s * 0.95, 0.6, 0), Vector3(0.14, 0.3, 3.2), Color("f4f5f9"))
		_bar(parts, Vector3(s * 0.8, 0.8, 0.2), Vector3(s * 2.6, 0.0, 0.7), 0.06, wood)
		parts.ball(Vector3(s * 2.7, -0.05, 0.72), Vector3(0.4, 0.05, 0.2), wood)
	_boat = _holder(Transform3D(Basis.IDENTITY, boat), parts)
	_toy(_boat, "robbe", Vector3(0, 0.66, -0.4), 1.5)
	_toy(_boat, "katze", Vector3(0, 0.5, 0.95), 1.2, PI)
	# Water running into the cows' trough.
	var stream := ToyParts.new(0.1, 0.5)
	stream.cylinder(spout - Vector3(0, 0.28, 0), 0.05, 0.08, 0.6, Color("bfeaff"))
	add_child(stream.build(false))

func _make_bell() -> void:
	var parts := ToyParts.new(0.3, 0.4)
	var gold := Surf.of(Color("ffbf1f"), Surf.METAL)
	parts.cylinder(Vector3(0, -0.8, 0), 0.4, 0.75, 1.0, gold, Basis.IDENTITY, 20)
	parts.ball(Vector3(0, -0.3, 0), Vector3(0.42, 0.3, 0.42), gold)
	_bell_node = _holder(Transform3D(Basis.IDENTITY, bell), parts)

# --- Smoke, spray, snow -----------------------------------------------------------------------

static func _curve(points: Array) -> CurveTexture:
	var curve := Curve.new()
	curve.max_value = 4.0
	for p: Vector2 in points:
		curve.add_point(p)
	var tex := CurveTexture.new()
	tex.curve = curve
	return tex

func _puffs(at: Vector3, amount: int, life: float, rise: Vector3, size: float, wide: float, color: Color) -> GPUParticles3D:
	var way := ParticleProcessMaterial.new()
	way.direction = rise.normalized()
	way.spread = 14.0
	way.initial_velocity_min = rise.length() * 0.8
	way.initial_velocity_max = rise.length() * 1.2
	way.gravity = Vector3(0.12, 0.05, 0.08)
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.scale_min = size * 0.8
	way.scale_max = size * 1.25
	way.scale_curve = _curve([Vector2(0.0, 0.5), Vector2(1.0, 2.6)])
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = wide
	way.anim_offset_max = 1.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), color, Color(color, color.a * 0.5), Color(color, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	way.color_ramp = ramp
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = load("res://assets/fx/puffs.png")
	look.particles_anim_h_frames = 2
	look.particles_anim_v_frames = 2
	look.particles_anim_loop = false
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.material = look
	var node := GPUParticles3D.new()
	node.process_material = way
	node.draw_pass_1 = quad
	node.amount = amount
	node.lifetime = life
	node.preprocess = life
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_aabb = AABB(Vector3(-9, -4, -9), Vector3(18, 26, 18))
	node.visibility_range_end = 170.0
	add_child(node)
	return node

func _make_smoke_and_snow() -> void:
	for at in chimneys:
		_puffs(at, 12, 6.0, Vector3(0.3, 1.3, 0.15), 0.8, 0.2, Color(0.93, 0.93, 0.96, 0.75))
	_puffs(fall_foot + Vector3(0, 0.8, 0), 22, 2.6, Vector3(0, 1.4, 0.5), 1.7, 1.8, Color(0.94, 0.98, 1.0, 0.6)).name = "Spray"
	# Snow falls gently high up on the mountain only.
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(150, 13, 58)
	way.direction = Vector3(0.4, -1.0, 0.2)
	way.spread = 12.0
	way.initial_velocity_min = 1.0
	way.initial_velocity_max = 1.9
	way.gravity = Vector3.ZERO
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.6
	way.turbulence_noise_scale = 6.0
	way.scale_min = 0.5
	way.scale_max = 1.1
	var flake := StandardMaterial3D.new()
	flake.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake.albedo_color = Color(1, 1, 1, 0.9)
	flake.albedo_texture = _dot()
	flake.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.16
	quad.material = flake
	var snow := GPUParticles3D.new()
	snow.name = "Snowfall"
	snow.process_material = way
	snow.draw_pass_1 = quad
	snow.amount = 3200
	snow.lifetime = 9.0
	snow.preprocess = 9.0
	snow.position = Vector3(0, 100, -112)
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.visibility_aabb = AABB(Vector3(-160, -36, -70), Vector3(320, 56, 140))
	add_child(snow)

static func _dot() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	return tex
