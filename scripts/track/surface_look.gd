class_name SurfaceLook extends RefCounted
## Gives the plain toy colours of a world the feel of real materials when it loads: grass, asphalt,
## wood, fabric, plaster, plastic. The scenes keep their simple materials (so the builders and the
## headless checks need no textures); this swaps them for shaders that take the same colours.
## Called by Atmosphere for every track, Entdecken world and the menu's flyover.

const SURFACES := "res://assets/surfaces/"
## Order of the layers in toy.gdshader (its L_ constants).
const LAYERS: Array[String] = ["wood", "veneer", "linen", "carpet", "plaster", "rock", "bark", "cobble", "grass", "asphalt"]

static var _textures := {}
static var _shared := {}      ## key -> material, so equal surfaces share one

## Dresses everything under `root` that has a known kind of surface.
static func dress(root: Node) -> void:
	if Surf.unseen():
		return  # checks draw nothing
	# Scenery moves every drawn frame (_process), only karts move in physics steps.
	(root as Node3D).physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	dress_course(root)
	var grass := root.get_node_or_null("Grass") as MeshInstance3D
	if grass:
		grass.material_override = lawn()
	if TownLook.fits(root):
		TownLook.dress(root as Node3D)
	dress_things(root)

## The road of a track, and its gates.
static func dress_course(root: Node) -> void:
	if Surf.unseen():
		return
	var road := root.get_node_or_null("Road") as MeshInstance3D
	if road and road.mesh and road.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2:
		road.material_override = _road()
	# The plain gate at the start, and the one at the end of a race from A to B.
	for title: String in ["Gate", "FinishGate"]:
		var gate := root.get_node_or_null(title) as Node3D
		if gate and gate.visible and (title != "Gate" or root.get_node_or_null("StartGate") == null):
			gate.hide()
			var arch := StartGate.new()
			arch.transform = Transform3D(gate.basis.orthonormalized(), gate.position)
			root.add_child(arch)

## The panes of the living room's windows show the garden, or a snowy evening street.
static func dress_windows(root: Node, evening: bool, snowing := true, rain := false) -> void:
	if Surf.unseen():
		return
	var key := "window/%s/%s/%s" % [evening, snowing, rain]
	if not _shared.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/window.gdshader")
		mat.set_shader_parameter("clouds", texture("clouds_day"))
		mat.set_shader_parameter("noise_tex", texture("noise"))
		mat.set_shader_parameter("evening", 1.0 if evening else 0.0)
		mat.set_shader_parameter("snowing", 1.0 if snowing else 0.0)
		mat.set_shader_parameter("rain", 1.0 if rain else 0.0)
		_shared[key] = mat
	for node in root.find_children("Pane*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = _shared[key]

## Gives every plain, untextured material under `root` its real surface (toy.gdshader) and rounds
## the edges of simple boxes. Photos, glass, glowing and flat-coloured things stay as they are.
static func dress_things(root: Node) -> void:
	if Surf.unseen():
		return
	_grow_leaves(root)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.is_in_group(KEEP_GROUP):
			continue
		if mi.material_override:
			var plain := mi.material_override as StandardMaterial3D
			if _is_plain(plain):
				_round_box(mi, _kind(plain))
				mi.material_override = toy(plain)
			continue
		for k in mi.mesh.get_surface_count():
			var plain := mi.get_active_material(k) as StandardMaterial3D
			if _is_plain(plain):
				if k == 0:
					_round_box(mi, _kind(plain))
				mi.set_surface_override_material(k, toy(plain))
	for node in root.find_children("*", "MultiMeshInstance3D", true, false):
		var multi := node as MultiMeshInstance3D
		if _is_plain(multi.material_override as StandardMaterial3D) and not multi.is_in_group(KEEP_GROUP):
			multi.material_override = toy(multi.material_override as StandardMaterial3D)

## Leaf-green balls (pot plants, small bushes) become real leaves of the same size.
static func _grow_leaves(root: Node) -> void:
	var by_parent := {}
	var air := root.get_node_or_null("Atmosphere") as Atmosphere
	var palette := air.tree_palette() if air and air.outdoors() else "house"
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var ball := mi.mesh as SphereMesh
		var plain := mi.material_override as StandardMaterial3D
		if ball == null or not mi.visible or not _is_plain(plain) or Surf.kind_of(plain.albedo_color) != Surf.LEAVES:
			continue
		var size := mi.scale * ball.radius
		var places: Array[Transform3D] = []
		var parent := mi.get_parent() as Node3D
		if by_parent.has(parent):
			places = by_parent[parent]
		by_parent[parent] = places
		var turn := Basis(Vector3.UP, mi.position.x * 1.7 + mi.position.z)
		var fit := Vector3(size.x * 1.35, size.y * 2.3, size.z * 1.35)
		places.append(Transform3D(turn.scaled(fit), mi.position - Vector3(0, size.y * 1.05, 0)))
		mi.hide()
	# The Christmas tree: two firs in one another, thick from every side.
	for node in root.find_children("FirTree*", "Marker3D", true, false):
		var spot := node as Marker3D
		var tall := float(spot.get_meta("height", 20.0))
		var wide := float(spot.get_meta("radius", 7.0)) / 0.3
		var firs: Array[Transform3D] = []
		for k in 3:
			var grown := Basis(Vector3.UP, k * 2.2).scaled(Vector3(wide, tall, wide) * (1.0 - k * 0.06))
			firs.append(Transform3D(grown, Vector3(k * 0.02, 0, 0)))
		Foliage.plant(spot, firs, [Foliage.Kind.FIR], "house", false, true)
		for k in 2:   # its fairy lights shine on the floor, the road and the presents
			var glow := OmniLight3D.new()
			glow.light_color = Color(1.0, 0.72, 0.4)
			glow.light_energy = 5.0 - k * 2.0
			glow.omni_range = float(spot.get_meta("radius", 7.0)) * (4.2 - k)
			glow.omni_attenuation = 1.2
			glow.position = Vector3(0, tall * (0.3 + 0.45 * k), 0)
			glow.light_specular = 0.3
			spot.add_child(glow)
	for parent: Node3D in by_parent:
		Foliage.plant(parent, by_parent[parent], [Foliage.Kind.BUSH], palette)

## Nodes in this group keep the material they have.
const KEEP_GROUP := "keep_material"

static func _is_plain(mat: StandardMaterial3D) -> bool:
	return mat != null and mat.albedo_texture == null and not mat.emission_enabled \
		and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.next_pass == null \
		and mat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED \
		and mat.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED

## What a plain material is made of: named by its builder (Surf), else guessed from its shine.
static func _kind(mat: StandardMaterial3D) -> int:
	var kind := Surf.kind_of(mat.albedo_color)
	if kind == Surf.PLASTIC and mat.roughness >= 0.9:
		return Surf.PLUSH
	if kind == Surf.PLASTIC and mat.roughness >= 0.65:
		return Surf.PAINTED
	return kind

static func toy(plain: StandardMaterial3D) -> ShaderMaterial:
	var by_vertex := plain.vertex_color_use_as_albedo
	var kind := _kind(plain)
	var key := "toy/%s/%s/%d/%.2f/%.2f/%d" % [plain.albedo_color.to_html(), by_vertex, kind, plain.roughness,
		plain.clearcoat if plain.clearcoat_enabled else 0.0, plain.cull_mode]
	if _shared.has(key):
		return _shared[key]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/toy.gdshader")
	mat.set_shader_parameter("noise_tex", texture("noise"))
	mat.set_shader_parameter("details", _layers("_detail"))
	mat.set_shader_parameter("normals", _layers("_normal"))
	mat.set_shader_parameter("tint", Color(plain.albedo_color, 1.0))
	mat.set_shader_parameter("vertex_colors", by_vertex)
	mat.set_shader_parameter("kind", -1.0 if by_vertex and Surf.kind_of(plain.albedo_color) == 0 else float(kind))
	mat.set_shader_parameter("rough_base", clampf(plain.roughness * 0.75, 0.15, 1.0))
	mat.set_shader_parameter("coat_base", maxf(0.3, plain.clearcoat if plain.clearcoat_enabled else 0.0))
	_shared[key] = mat
	return mat

## All surfaces as one array texture, so one material can be wood here and wool there.
static func _layers(what: String) -> Texture2DArray:
	var key := "layers" + what
	if not _shared.has(key):
		var images: Array[Image] = []
		for layer in LAYERS:
			images.append(texture(layer + what).get_image())
		var array := Texture2DArray.new()
		if array.create_from_images(images) != OK:
			push_error("Surface textures differ in size or format: %s" % what)
		_shared[key] = array
	return _shared[key]

## Swaps a hard-edged box or cylinder for one with rounded edges.
static func _round_box(mi: MeshInstance3D, kind: int) -> void:
	mi.mesh = soft_mesh(mi.mesh, kind)

## A box or cylinder with rounded edges in place of a hard one; cushions get fat and soft.
static func soft_mesh(mesh: Mesh, kind: int) -> Mesh:
	if mesh is BoxMesh:
		var size := (mesh as BoxMesh).size
		var thin := minf(size.x, minf(size.y, size.z))
		if thin < 0.02 or size[size.max_axis_index()] > 80.0:
			return mesh
		if kind == Surf.LINEN and thin > 2.0:
			return BevelBox.mesh(size, thin * 0.3, 3, thin * 0.06)
		return BevelBox.mesh(size)
	if mesh is CylinderMesh:
		var cyl := mesh as CylinderMesh
		var wide := maxf(cyl.top_radius, cyl.bottom_radius)
		if wide < 0.05:
			return mesh
		return BevelBox.cylinder(cyl.top_radius, cyl.bottom_radius, cyl.height, maxi(cyl.radial_segments, 40 if wide > 2.0 else 20))
	return mesh
static func texture(file: String) -> Texture2D:
	if not _textures.has(file):
		_textures[file] = load(SURFACES + file + ".webp")
	return _textures[file]

static func _shader_material(key: String, shader: Shader, surfaces: Array[String]) -> ShaderMaterial:
	if _shared.has(key):
		return _shared[key]
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("noise_tex", texture("noise"))
	for surface in surfaces:
		mat.set_shader_parameter(surface + "_detail", texture(surface + "_detail"))
		mat.set_shader_parameter(surface + "_normal", texture(surface + "_normal"))
	_shared[key] = mat
	return mat

static func _road() -> ShaderMaterial:
	return _shader_material("road", preload("res://assets/shaders/road.gdshader"), ["asphalt", "grass", "wood", "fabric", "bark", "soil", "cobble"])

static func lawn() -> ShaderMaterial:
	return _shader_material("lawn", preload("res://assets/shaders/lawn.gdshader"), ["grass"])

## Meadows, woods and mountains round the track (Horizon).
static func hills(palette: String) -> ShaderMaterial:
	var mat := _shader_material("hills/" + palette, preload("res://assets/shaders/hills.gdshader"), ["grass", "rock"])
	mat.set_shader_parameter("lawn_stripes", 0.0)
	if palette == "alpine":
		mat.set_shader_parameter("snow_line", 58.0)
		mat.set_shader_parameter("rock_color", Color("7f8696"))
	if palette == "autumn":
		mat.set_shader_parameter("wood_dark", Color("7d3f1c"))
		mat.set_shader_parameter("wood_light", Color("c9812f"))
		mat.set_shader_parameter("haze_near", Color("f0b890"))
		mat.set_shader_parameter("haze_far", Color("c08aa8"))
	return mat
