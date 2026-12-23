class_name BeachLife extends Node3D
## What the beach of Sandburg-Strand gets when it loads (the still things come from
## tools/track_beach.gd): the sea and the real sand, palms, dune grass, flags on the castle, a crab
## that waves its claws, gulls, sailing boats, a giant rubber duck and the lighthouse's lamp.
## Only to look at: nothing here has a collider, and nothing is built in the headless checks.

@export var island := Vector3.ZERO           ## x, z, radius of the lighthouse's island
@export var lamp := Vector3.INF
@export var crab := Transform3D()
@export var flags := PackedVector4Array()    ## top of the cloth at the mast, and its phase
@export var flag_colors := PackedColorArray()
@export var tufts := PackedVector4Array()    ## x, ground, z, size
@export var palms := PackedVector4Array()    ## x, ground, z, height

const FAR := 1150.0
const CHUNK := 24.0
const BOATS: Array[Color] = [Color("ff5a3c"), Color("ffc21e"), Color("1fa3d8"), Color("fbf7ec"), Color("35b56a")]

var _time := 0.0
var _boats: Array[Node3D] = []
var _boat_rest: Array[Vector3] = []
var _gulls: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _claws: Array[Node3D] = []
var _duck: Node3D
var _duck_rest := Vector3.ZERO
var _crab: Node3D

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_dress_sand()
	_make_sea()
	_plant_palms()
	_plant_tufts()
	_hoist_flags()
	_make_crab()
	_make_gulls()
	_make_boats()
	_make_duck()
	_make_lamp()
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	for k in _boats.size():
		var t := _time * 0.6 + k * 1.7
		_boats[k].position = _boat_rest[k] + Vector3(18.0 * sin(_time * 0.035 + k), 0.18 * sin(t * 1.6), 0)
		_boats[k].rotation = Vector3(0.05 * sin(t * 1.3), 0.25 * sin(t * 0.3), 0.09 * sin(t))
	for k in _gulls.size():
		var r := 16.0 + 7.0 * k
		var way := 1.0 if k % 2 == 0 else -1.0
		var a := _time * 7.5 / r * way + k * 2.1
		var mid := Vector3(20.0 + 26.0 * k, 11.0 + 2.2 * k + 1.5 * sin(_time * 0.4 + k), 6.0 - 9.0 * k)
		_gulls[k].position = mid + Vector3(cos(a), 0, sin(a)) * r
		_gulls[k].basis = Basis.looking_at(Vector3(-sin(a), 0.05 * sin(_time + k), cos(a)) * way, Vector3.UP, true) * Basis(Vector3.BACK, -0.32 * way)
		# A few beats, then a long glide.
		var beat := maxf(0.0, sin(_time * 0.55 + k * 1.3))
		var flap := 0.18 + 0.55 * beat * sin(_time * 9.0 + k)
		_wings[k * 2].rotation.z = flap
		_wings[k * 2 + 1].rotation.z = -flap
	for k in _claws.size():
		var side := 1.0 if k == 0 else -1.0
		_claws[k].rotation = Vector3(0, side * 0.15 * sin(_time * 1.1), side * (0.35 + 0.35 * sin(_time * 3.2 + k * 1.2)))
	if _crab:
		_crab.position = crab.origin + crab.basis.x * 0.9 * sin(_time * 0.7) + Vector3(0, 0.07 * absf(sin(_time * 7.0)), 0)
	if _duck:
		_duck.position = _duck_rest + Vector3(0, 0.2 * sin(_time * 1.15), 0)
		_duck.rotation = Vector3(0.07 * sin(_time * 1.0), 0.5 * sin(_time * 0.23) - 0.6, 0.09 * sin(_time * 1.3))

# --- Sand and sea --------------------------------------------------------------------------

func _dress_sand() -> void:
	var sand := get_parent().get_node_or_null("Sand") as MeshInstance3D
	if sand:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/beach.gdshader")
		mat.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
		mat.set_shader_parameter("asphalt_detail", SurfaceLook.texture("asphalt_detail"))
		mat.set_shader_parameter("asphalt_normal", SurfaceLook.texture("asphalt_normal"))
		sand.material_override = mat
	var moat := get_parent().get_node_or_null("Moat") as MeshInstance3D
	if moat:
		var water := ShaderMaterial.new()
		water.shader = preload("res://assets/shaders/toon_water.gdshader")
		moat.material_override = water
		moat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## One sheet from the waves on the sand to the edge of the sky, finer where the karts drive by.
func _make_sea() -> void:
	var rows := PackedFloat32Array()
	var d := -7.0
	while d < FAR:
		rows.append(d)
		d += 0.8 + maxf(d - 6.0, 0.0) * 0.06
	var cols := PackedFloat32Array()
	var x := 0.0
	var right := PackedFloat32Array()
	while x < FAR:
		right.append(x)
		x += 1.8 + maxf(x - 110.0, 0.0) * 0.07
	for k in range(right.size() - 1, 0, -1):
		cols.append(-right[k])
	cols.append_array(right)
	var verts := PackedVector3Array()
	var ids := PackedInt32Array()
	var n := cols.size()
	for r in rows.size():
		for c in n:
			var wx := 40.0 + cols[c]
			verts.append(Vector3(wx, Shore.SEA_Y, Shore.z_at(wx) + rows[r]))
	for r in rows.size() - 1:
		for c in n - 1:
			var i := r * n + c
			ids.append_array([i, i + 1, i + n, i + 1, i + n + 1, i + n])
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/sea.gdshader")
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = mesh
	sea.material_override = mat
	sea.extra_cull_margin = 2.0
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

# --- Plants --------------------------------------------------------------------------------

func _plant_palms() -> void:
	var meshes: Array[ArrayMesh] = [_palm(3), _palm(8), _palm(14)]
	for v in meshes.size():
		var places: Array[Transform3D] = []
		for k in palms.size():
			if k % meshes.size() != v:
				continue
			var p := palms[k]
			places.append(Transform3D(Basis(Vector3.UP, k * 2.4).scaled(Vector3.ONE * p.w), Vector3(p.x, p.y, p.z)))
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = meshes[v]
		multi.instance_count = places.size()
		for k in places.size():
			multi.set_instance_transform(k, places[k])
		var node := MultiMeshInstance3D.new()
		node.name = "Palms%d" % v
		node.multimesh = multi
		add_child(node)

## A palm 1 m tall: a bent, ringed trunk and drooping feather leaves.
static func _palm(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bend := rng.randf_range(0.1, 0.24)
	var at := func(u: float) -> Vector3: return Vector3(bend * u * u, 0.86 * u, 0.0)
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 22
	var sides := 10
	for k in rings + 1:
		var u := float(k) / rings
		for flare in 2:   # every ring of the bark stands out a little at its top
			var r := (lerpf(0.03, 0.017, sqrt(u)) + 0.014 * pow(1.0 - u, 8.0)) * (1.0 if flare == 0 else 1.17)
			for s in sides + 1:
				var a := TAU * s / sides
				trunk.set_color((Color("8d6b49") if flare == 0 else Color("c4a070")).srgb_to_linear())
				trunk.set_uv(Vector2(0, u * 0.35))
				trunk.set_normal(Vector3(cos(a), 0.0, sin(a)))
				trunk.add_vertex(at.call(u) + Vector3(cos(a) * r, 0.0, sin(a) * r))
	for k in rings * 2 + 1:
		for s in sides:
			var i := k * (sides + 1) + s
			for id: int in [i, i + 1, i + sides + 1, i + 1, i + sides + 2, i + sides + 1]:
				trunk.add_index(id)
	var top: Vector3 = at.call(1.0)
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fronds := 13
	for f in fronds:
		var a := TAU * f / fronds * 2.0 + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var upper := f >= fronds / 2
		var long := rng.randf_range(0.4, 0.5) * (0.88 if upper else 1.0)
		var lift := rng.randf_range(0.75, 1.05) if upper else rng.randf_range(0.2, 0.5)
		var rib := func(u: float) -> Vector3:
			return top + out * long * sin(u * 1.25) / 1.0 + Vector3(0, long * (lift * u - (0.62 + lift * 0.62) * u * u * 1.25), 0)
		var tone := rng.randf_range(0.85, 1.1)
		var steps := 17
		for k in steps:
			var u := (k + 0.6) / steps
			var u1 := minf(u + 0.05, 1.0)
			var p0: Vector3 = rib.call(u - 0.02)
			var p1: Vector3 = rib.call(u1)
			var along := (p1 - p0).normalized()
			var up := along.cross(side).normalized()
			if up.y < 0.0:
				up = -up
			var reach := long * 0.4 * pow(sin(clampf(u * 0.88 + 0.12, 0.0, 1.0) * PI), 0.65)
			for e: float in [-1.0, 1.0]:
				var tip := p0 + side * e * reach * 0.86 + along * reach * 0.62 - up * reach * 0.34
				var wide := along * long * 0.036
				var mid := p0.lerp(tip, 0.45) + up * reach * 0.06
				var n := (up + side * e * 0.35).normalized()
				var dark := Color(0.09 * tone, 0.36 * tone, 0.13 * tone)
				var light := Color(0.5 * tone, 0.76 * tone, 0.22 * tone)
				for v: Array in [[p0 - wide, dark, 0.0], [p0 + wide, dark, 0.0], [mid + wide * 1.1, dark.lerp(light, 0.5), 0.5],
						[p0 - wide, dark, 0.0], [mid + wide * 1.1, dark.lerp(light, 0.5), 0.5], [mid - wide * 1.1, dark.lerp(light, 0.5), 0.5],
						[mid - wide * 1.1, dark.lerp(light, 0.5), 0.5], [mid + wide * 1.1, dark.lerp(light, 0.5), 0.5], [tip, light, 1.0]]:
					leaf.set_color(v[1])
					leaf.set_uv(Vector2(f * 0.37, u * u + 0.12 * float(v[2])))
					leaf.set_normal(n)
					leaf.add_vertex(v[0])
			for s: float in [-1.0, 1.0]:   # the rib
				var w := side * 0.007 * (1.2 - u)
				for v: Vector3 in ([p0 - w, p0 + w, p1 + w] if s < 0.0 else [p0 - w, p1 + w, p1 - w]):
					leaf.set_color(Color(0.62, 0.72, 0.3))
					leaf.set_uv(Vector2(f * 0.37, u * u))
					leaf.set_normal(up)
					leaf.add_vertex(v + up * 0.003)
	leaf.index()
	var mesh := trunk.commit()
	leaf.commit(mesh)
	var nuts := SurfaceTool.new()
	var nut := SphereMesh.new()
	nut.radius = 0.032
	nut.height = 0.068
	nut.radial_segments = 12
	nut.rings = 8
	for k in 4:
		var a := k * 1.7
		nuts.append_from(nut, 0, Transform3D(Basis.IDENTITY, top + Vector3(cos(a) * 0.035, -0.045 - 0.012 * (k % 2), sin(a) * 0.035)))
	nuts.commit(mesh)
	var bark := StandardMaterial3D.new()
	bark.vertex_color_use_as_albedo = true
	bark.roughness = 0.9
	mesh.surface_set_material(0, bark)
	var green := ShaderMaterial.new()
	green.shader = preload("res://assets/shaders/palm.gdshader")
	mesh.surface_set_material(1, green)
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color("6b4122")
	shell.roughness = 0.7
	mesh.surface_set_material(2, shell)
	return mesh

func _plant_tufts() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for j in 13:
		var a := TAU * j / 13.0 * 2.0 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var r0 := rng.randf_range(0.02, 0.16)
		GrassField._blade(st, out * r0, out * (r0 + rng.randf_range(0.12, 0.5)), rng.randf_range(0.55, 1.15), rng.randf_range(0.035, 0.055), Color("6f8a3a"), Color("dcd88a"))
	st.generate_normals()
	st.index()
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/grass.gdshader")
	mat.set_shader_parameter("wind_strength", 0.5)
	mat.set_shader_parameter("fade_start", 55.0)
	mat.set_shader_parameter("fade_end", 75.0)
	var chunks := {}
	for tuft in tufts:
		var key := Vector2i(floori(tuft.x / CHUNK), floori(tuft.z / CHUNK))
		if not chunks.has(key):
			chunks[key] = []
		(chunks[key] as Array).append(tuft)
	for key: Vector2i in chunks:
		var list: Array = chunks[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_custom_data = true
		multi.mesh = mesh
		multi.instance_count = list.size()
		for k in list.size():
			var tuft: Vector4 = list[k]
			var turn := Basis(Vector3.UP, tuft.x * 3.1 + tuft.z).scaled(Vector3.ONE * tuft.w)
			multi.set_instance_transform(k, Transform3D(turn, Vector3(tuft.x, tuft.y, tuft.z)))
			multi.set_instance_custom_data(k, Color(1, 1, 1, fposmod(tuft.x * 0.37 + tuft.z * 0.71, 1.0)))
		var node := MultiMeshInstance3D.new()
		node.name = "DuneGrass_%d_%d" % [key.x, key.y]
		node.multimesh = multi
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 0.8
		node.visibility_range_end = 75.0 + CHUNK * 0.75
		add_child(node)

# --- Flags ---------------------------------------------------------------------------------

func _hoist_flags() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := 14
	for k in parts + 1:
		var u := float(k) / parts
		for e: float in [1.0, -1.0]:   # a long pennant that ends in a point
			st.set_uv(Vector2(u, 0.5 - e * 0.5))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(u * 2.7, e * 0.75 * (1.0 - u * 0.96), 0))
	for k in parts:
		var i := k * 2
		for id: int in [i, i + 1, i + 2, i + 1, i + 3, i + 2]:
			st.add_index(id)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = st.commit()
	multi.instance_count = flags.size()
	for k in flags.size():
		var f := flags[k]
		multi.set_instance_transform(k, Transform3D(Basis(Vector3.UP, -0.4), Vector3(f.x, f.y, f.z)))
		multi.set_instance_color(k, flag_colors[k])
		multi.set_instance_custom_data(k, Color(f.w, 0, 0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/flag.gdshader")
	var node := MultiMeshInstance3D.new()
	node.name = "Flags"
	node.multimesh = multi
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 1.0
	add_child(node)

# --- Animals and toys ----------------------------------------------------------------------

func _add(parent: Node3D, parts: ToyParts) -> void:
	var mesh := parts.build()
	parent.add_child(mesh)
	SurfaceLook.dress_things(parent)

static func _tilted(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))

## As big as a kart, red and friendly; it walks sideways and waves.
func _make_crab() -> void:
	_crab = Node3D.new()
	_crab.transform = crab
	add_child(_crab)
	var red := Surf.of(Color("ff4a2e"), Surf.CERAMIC)
	var dark := Surf.of(Color("d8301c"), Surf.CERAMIC)
	var cream := Color("fff1dc")
	var body := ToyParts.new(0.35, 0.6)
	body.ball(Vector3(0, 1.25, 0), Vector3(1.75, 0.95, 1.25), red, Basis.IDENTITY, 3)
	body.ball(Vector3(0, 0.95, 0.12), Vector3(1.5, 0.7, 1.15), Surf.of(Color("ffb48a"), Surf.CERAMIC), Basis.IDENTITY, 3)
	for k in 5:
		body.ball(Vector3(-0.9 + k * 0.45, 2.05 - absf(k - 2.0) * 0.09, -0.25), Vector3(0.15, 0.09, 0.15), dark)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var hip := Vector3(side * 1.35, 1.0, -0.65 + k * 0.6)
			var knee := hip + Vector3(side * 0.95, 0.42, (k - 1) * 0.45)
			var foot := knee + Vector3(side * 0.6, -1.4, (k - 1) * 0.35)
			for leg: Array in [[hip, knee, 0.17], [knee, foot, 0.13]]:
				var a: Vector3 = leg[0]
				var b: Vector3 = leg[1]
				body.cylinder((a + b) * 0.5, leg[2], float(leg[2]) * 1.2, a.distance_to(b), dark, _tilted(b - a), 12)
			body.ball(knee, Vector3.ONE * 0.22, red)
		body.cylinder(Vector3(side * 0.5, 2.3, 0.75), 0.1, 0.12, 0.8, red, Basis.IDENTITY, 12)
		body.ball(Vector3(side * 0.5, 2.85, 0.78), Vector3.ONE * 0.36, cream, Basis.IDENTITY, 2)
		body.ball(Vector3(side * 0.47, 2.88, 1.06), Vector3(0.18, 0.21, 0.12), Color("1c1d24"))
		body.ball(Vector3(side * 0.42, 2.97, 1.16), Vector3.ONE * 0.05, Color("ffffff"))
		body.ball(Vector3(side * 0.95, 1.35, 1.02), Vector3(0.24, 0.16, 0.1), Surf.of(Color("ff8f7a"), Surf.CERAMIC))
	for k in 7:   # a smile
		var a := lerpf(-0.8, 0.8, k / 6.0)
		body.ball(Vector3(sin(a) * 0.55, 1.28 - cos(a) * 0.26, 1.24 - absf(sin(a)) * 0.08), Vector3.ONE * 0.06, Color("5a1610"))
	_add(_crab, body)
	for side: float in [1.0, -1.0]:
		var claw := Node3D.new()
		claw.position = Vector3(side * 1.5, 1.45, 0.55)
		_crab.add_child(claw)
		var parts := ToyParts.new(0.35, 0.6)
		var elbow := Vector3(side * 0.75, 0.45, 0.35)
		parts.cylinder(elbow * 0.5, 0.18, 0.2, elbow.length(), dark, _tilted(elbow), 12)
		parts.ball(elbow, Vector3.ONE * 0.27, red)
		parts.ball(elbow + Vector3(side * 0.2, 0.75, 0.1), Vector3(0.55, 0.72, 0.42), red, Basis.IDENTITY, 2)
		parts.ball(elbow + Vector3(side * -0.12, 1.5, 0.1), Vector3(0.2, 0.55, 0.26), red, Basis(Vector3.BACK, side * 0.35), 2)
		parts.ball(elbow + Vector3(side * 0.55, 1.45, 0.1), Vector3(0.24, 0.6, 0.28), red, Basis(Vector3.BACK, -side * 0.3), 2)
		_add(claw, parts)
		_claws.append(claw)

func _make_gulls() -> void:
	for k in 5:
		var gull := Node3D.new()
		add_child(gull)
		var white := Surf.of(Color("fbfbf8"), Surf.PLUSH)
		var grey := Surf.of(Color("a9b6c4"), Surf.PLUSH)
		var body := ToyParts.new(0.8)
		body.ball(Vector3.ZERO, Vector3(0.24, 0.24, 0.62), white, Basis.IDENTITY, 2)
		body.ball(Vector3(0, 0.14, 0.58), Vector3(0.2, 0.2, 0.24), white, Basis.IDENTITY, 2)
		body.ball(Vector3(0, 0.1, 0.86), Vector3(0.06, 0.06, 0.2), Color("ff9a1e"))
		body.ball(Vector3(0, 0.02, -0.72), Vector3(0.2, 0.04, 0.3), white)
		for e: float in [-1.0, 1.0]:
			body.ball(Vector3(e * 0.15, 0.2, 0.68), Vector3.ONE * 0.045, Color("1c1d24"))
		_add(gull, body)
		for e: float in [1.0, -1.0]:
			var wing := Node3D.new()
			wing.position = Vector3(e * 0.14, 0.08, 0.08)
			gull.add_child(wing)
			var parts := ToyParts.new(0.8)
			parts.ball(Vector3(e * 0.6, 0.03, 0), Vector3(0.68, 0.055, 0.27), grey, Basis(Vector3.BACK, e * 0.12), 2)
			parts.ball(Vector3(e * 1.4, 0.03, -0.14), Vector3(0.62, 0.04, 0.17), grey, Basis(Vector3.UP, e * 0.28) * Basis(Vector3.BACK, -e * 0.1), 2)
			parts.ball(Vector3(e * 1.88, -0.02, -0.28), Vector3(0.24, 0.035, 0.1), Color("23262e"), Basis(Vector3.UP, e * 0.35))
			_add(wing, parts)
			_wings.append(wing)
		_gulls.append(gull)

func _make_boats() -> void:
	var spots: Array[Vector3] = [Vector3(8, 0, 52), Vector3(62, 0, 88), Vector3(-46, 0, 84), Vector3(138, 0, 118), Vector3(-10, 0, 150), Vector3(90, 0, 190)]
	for k in spots.size():
		var boat := Node3D.new()
		var size := 1.0 + 0.35 * (k % 3)
		boat.scale = Vector3.ONE * size
		add_child(boat)
		var color := BOATS[k % BOATS.size()]
		var parts := ToyParts.new(0.4, 0.5)
		parts.ball(Vector3(0, 0.3, 0), Vector3(3.6, 1.0, 1.15), Surf.of(color, Surf.PAINTED), Basis.IDENTITY, 3)
		parts.ball(Vector3(0, 0.62, 0), Vector3(3.5, 0.72, 1.08), Surf.of(Color("fbf7ec"), Surf.PAINTED), Basis.IDENTITY, 3)
		parts.cylinder(Vector3(0.2, 4.6, 0), 0.07, 0.1, 7.4, Surf.of(Color("c08040"), Surf.WOOD_X), Basis.IDENTITY, 12)
		parts.cylinder(Vector3(-1.4, 1.75, 0), 0.06, 0.06, 3.2, Surf.of(Color("c08040"), Surf.WOOD_X), Basis(Vector3.BACK, PI * 0.5), 10)
		_add(boat, parts)
		var cloth := SurfaceTool.new()
		cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sail: Array in [[Vector3(0.05, 1.9, 0), Vector3(0.05, 8.1, 0), Vector3(-3.0, 1.9, 0), color if k % 2 == 0 else Color("fbf7ec")],
				[Vector3(0.45, 1.6, 0), Vector3(0.35, 7.4, 0), Vector3(3.2, 1.3, 0), Color("fbf7ec") if k % 2 == 0 else color]]:
			var a: Vector3 = sail[0]
			var b: Vector3 = sail[1]
			var c: Vector3 = sail[2]
			var fine := 7
			var at := func(i: int, j: int) -> Vector3:
				var u := float(i) / fine
				var v := float(j) / fine
				return a * (1.0 - u - v) + b * u + c * v + Vector3(0, 0, 3.2 * v * (1.0 - u - v) + 0.9 * u * v)
			var stripe: Color = sail[3]
			for i in fine:
				for j in fine - i:
					cloth.set_color(stripe if i % 3 != 1 or k % 3 == 2 else stripe.lerp(Color("12a5b8"), 0.75))
					for q: Array in ([[i, j], [i + 1, j], [i, j + 1]] if i + j == fine - 1 else [[i, j], [i + 1, j], [i, j + 1], [i + 1, j], [i + 1, j + 1], [i, j + 1]]):
						cloth.add_vertex(at.call(q[0], q[1]))
		cloth.generate_normals()
		var sails := MeshInstance3D.new()
		sails.mesh = cloth.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.9
		mat.backlight_enabled = true
		mat.backlight = Color(0.35, 0.33, 0.28)
		sails.material_override = mat
		boat.add_child(sails)
		_boats.append(boat)
		_boat_rest.append(Vector3(spots[k].x, Shore.SEA_Y + 0.15, spots[k].z))

## A rubber duck as big as a house, off the start straight.
func _make_duck() -> void:
	_duck = Node3D.new()
	_duck_rest = Vector3(36, Shore.SEA_Y - 1.1, 33)
	add_child(_duck)
	var yellow := Surf.of(Color("ffd21e"), Surf.RUBBER)
	var parts := ToyParts.new(0.25, 0.8)
	parts.ball(Vector3(0, 1.9, 0), Vector3(2.9, 2.1, 3.6), yellow, Basis.IDENTITY, 3)
	parts.ball(Vector3(0, 3.1, -3.0), Vector3(1.2, 1.0, 1.5), yellow, Basis(Vector3.RIGHT, 0.7), 3)
	parts.ball(Vector3(0, 5.3, 1.9), Vector3(1.9, 1.85, 1.9), yellow, Basis.IDENTITY, 3)
	parts.ball(Vector3(0, 5.0, 3.75), Vector3(0.95, 0.26, 0.85), Color("ff7a12"), Basis(Vector3.RIGHT, -0.18), 2)
	parts.ball(Vector3(0, 4.72, 3.6), Vector3(0.75, 0.2, 0.7), Color("e85f08"), Basis(Vector3.RIGHT, 0.12), 2)
	for e: float in [-1.0, 1.0]:
		parts.ball(Vector3(e * 2.55, 2.3, -0.3), Vector3(0.7, 1.15, 1.9), yellow, Basis(Vector3.RIGHT, 0.2), 3)
		parts.ball(Vector3(e * 0.95, 5.85, 3.35), Vector3(0.36, 0.45, 0.26), Color("ffffff"), Basis.IDENTITY, 2)
		parts.ball(Vector3(e * 0.95, 5.85, 3.53), Vector3(0.22, 0.29, 0.16), Color("1c1d24"), Basis.IDENTITY, 2)
		parts.ball(Vector3(e * 0.87, 6.0, 3.68), Vector3.ONE * 0.07, Color("ffffff"))
	_add(_duck, parts)

func _make_lamp() -> void:
	if lamp == Vector3.INF:
		return
	var ball := SphereMesh.new()
	ball.radius = 0.75
	ball.height = 1.5
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.92, 0.6)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.85, 0.45)
	glow.emission_energy_multiplier = 2.2
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.material_override = glow
	node.position = lamp
	add_child(node)
