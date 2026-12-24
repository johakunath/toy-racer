class_name TurfField extends Node3D
## Dense short grass over the whole lawn: many small tufts that always stand round the camera
## (assets/shaders/turf.gdshader moves them along, in every player's half on its own), so the
## lawn looks deep up close and costs the same on every track. Where grass may grow, how high the
## ground is there and how tall it grows comes from a small picture the track builder makes
## (TrackNature): red = height over the lawn, green = grass or not, blue = tall or mown.

const HEIGHT_RANGE := 8.0        ## metres of ground height the picture's red channel covers
## The two layers: metres of a tile, tufts per square metre, size of a tuft.
const NEAR := [40.0, 15.0, 1.0]
const FAR := [104.0, 2.6, 1.9]

## The picture (RGB8), its corner on the ground and metres per pixel.
@export var map: Image
@export var origin := Vector2.ZERO
@export var cell := 0.5
## Height of the flat lawn.
@export var ground_y := -0.18
## Mown stripes on the lawn (0 to 1), as on the ground under it.
@export var stripes := 1.0
## Metres of ground height the picture's red channel covers (mountains need more).
@export var height_range := HEIGHT_RANGE

var _picture: ImageTexture

func _ready() -> void:
	if map == null or DisplayServer.get_name() == "headless":
		return
	add_to_group(&"turf")
	_picture = ImageTexture.create_from_image(map)
	add_child(_layer(NEAR, _picture, 0.0))
	add_child(_layer(FAR, _picture, NEAR[0]))

## Takes the grass away in a circle (a pond that comes for a while) until regrow().
func clear(at: Vector2, radius: float) -> void:
	if _picture == null:
		return
	var bare := map.duplicate() as Image
	var middle := (at - origin) / cell
	var r := radius / cell
	for y in range(maxi(int(middle.y - r), 0), mini(int(middle.y + r) + 2, map.get_height())):
		for x in range(maxi(int(middle.x - r), 0), mini(int(middle.x + r) + 2, map.get_width())):
			if Vector2(x + 0.5, y + 0.5).distance_to(middle) < r:
				var c := bare.get_pixel(x, y)
				bare.set_pixel(x, y, Color(c.r, 0.0, c.b))
	_picture.update(bare)

func regrow() -> void:
	if _picture:
		_picture.update(map)

func _layer(spec: Array, texture: Texture2D, hole: float) -> MultiMeshInstance3D:
	var size: float = spec[0]
	var side := int(size * sqrt(float(spec[1])))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = _tuft(6 if hole == 0.0 else 5)
	multi.instance_count = side * side
	var step := size / side
	# In mixed order: SmoothPlay draws only the first part of them on slow PCs.
	var order := range(side * side)
	for k in range(order.size() - 1, 0, -1):
		var other := rng.randi_range(0, k)
		var keep: int = order[k]
		order[k] = order[other]
		order[other] = keep
	for i in side * side:
		var place: int = order[i]
		var at := Vector3(((place % side) + rng.randf()) * step, 0.0, ((place / side) + rng.randf()) * step)
		var grow: float = float(spec[2]) * rng.randf_range(0.75, 1.3)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(grow, grow * rng.randf_range(0.8, 1.2), grow))
		multi.set_instance_transform(i, Transform3D(basis, at))
		multi.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/turf.gdshader")
	material.set_shader_parameter("noise_tex", preload("res://assets/surfaces/noise.webp"))
	material.set_shader_parameter("turf_map", texture)
	material.set_shader_parameter("map_origin", origin)
	material.set_shader_parameter("map_size", Vector2(map.get_width(), map.get_height()) * cell)
	material.set_shader_parameter("height_range", height_range)
	material.set_shader_parameter("ground_y", ground_y)
	material.set_shader_parameter("tile", size)
	material.set_shader_parameter("hole", hole)
	material.set_shader_parameter("lawn_stripes", stripes)
	var node := MultiMeshInstance3D.new()
	node.name = "Near" if hole == 0.0 else "Far"
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 100, 4000))
	return node

## A small tuft of thin blades, each bent outward: UV.y = 0 at the root, 1 at the tip.
static func _tuft(blades: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for j in blades:
		var a := TAU * j / blades + rng.randf_range(-0.5, 0.5)
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-out.z, 0.0, out.x)
		var root := out * rng.randf_range(0.01, 0.1)
		var h := rng.randf_range(0.12, 0.23)
		var lean := rng.randf_range(0.03, 0.12)
		var w := rng.randf_range(0.013, 0.021)
		var mid := root + out * lean * 0.35 + Vector3(0, h * 0.55, 0)
		var tip := root + out * lean + Vector3(0, h, 0)
		for v: Array in [[root - side * w, 0.0], [root + side * w, 0.0], [mid + side * w * 0.8, 0.55],
				[root - side * w, 0.0], [mid + side * w * 0.8, 0.55], [mid - side * w * 0.8, 0.55],
				[mid - side * w * 0.8, 0.55], [mid + side * w * 0.8, 0.55], [tip, 1.0]]:
			st.set_normal((Vector3.UP + out * 0.5).normalized())
			st.set_uv(Vector2(j, v[1]))
			st.add_vertex(v[0])
	st.index()
	return st.commit()
