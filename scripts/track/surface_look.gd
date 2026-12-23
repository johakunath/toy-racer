class_name SurfaceLook extends RefCounted
## Gives the plain toy colours of a world the feel of real materials when it loads: grass, asphalt,
## wood, fabric, plaster, plastic. The scenes keep their simple materials (so the builders and the
## headless checks need no textures); this swaps them for shaders that take the same colours.
## Called by Atmosphere for every track, Entdecken world and the menu's flyover.

const SURFACES := "res://assets/surfaces/"

static var _textures := {}
static var _shared := {}      ## key -> material, so equal surfaces share one

## Dresses everything under `root` that has a known kind of surface.
static func dress(root: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return  # checks draw nothing
	var road := root.get_node_or_null("Road") as MeshInstance3D
	if road and road.mesh and road.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2:
		road.material_override = _road()
	var grass := root.get_node_or_null("Grass") as MeshInstance3D
	if grass:
		grass.material_override = lawn()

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
	return _shader_material("road", preload("res://assets/shaders/road.gdshader"), ["asphalt", "grass", "wood", "fabric"])

static func lawn() -> ShaderMaterial:
	return _shader_material("lawn", preload("res://assets/shaders/lawn.gdshader"), ["grass"])

## Meadows, woods and mountains round the track (Horizon).
static func hills(palette: String) -> ShaderMaterial:
	var mat := _shader_material("hills/" + palette, preload("res://assets/shaders/hills.gdshader"), ["grass", "rock"])
	mat.set_shader_parameter("lawn_stripes", 0.0)
	if palette == "autumn":
		mat.set_shader_parameter("wood_dark", Color("6b3416"))
		mat.set_shader_parameter("wood_light", Color("e08a2c"))
	return mat
