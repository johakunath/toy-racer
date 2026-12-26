class_name BubbleTrail extends MultiMeshInstance3D
## Soap bubbles behind the one who is being chased ("Fangen"): whoever has lost sight of him follows them.

const COUNT := 44
const GAP := 2.0          ## metres between two bubbles
const LIFE := 7.0
const RISE := 0.22        ## metres a second

var _born := PackedFloat32Array()
var _at: Array[Vector3] = []
var _size := PackedFloat32Array()
var _next := 0
var _time := 0.0
var _last := Vector3.INF

func _init() -> void:
	name = "BubbleTrail"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_born.resize(COUNT)
	_born.fill(-100.0)
	_at.resize(COUNT)
	_size.resize(COUNT)

func _ready() -> void:
	set_process(not Surf.unseen())
	if Surf.unseen():
		return
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 20
	ball.rings = 10
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/bubble.gdshader")
	look.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = ball
	many.instance_count = COUNT
	multimesh = many
	material_override = look
	custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))

## Every tick while he is being chased.
func follow(p: Vector3) -> void:
	if _last != Vector3.INF and _last.distance_to(p) < GAP:
		return
	_last = p
	_at[_next] = p + Vector3(randf_range(-0.8, 0.8), randf_range(0.7, 1.6), randf_range(-0.8, 0.8))
	_size[_next] = randf_range(0.5, 1.15)
	_born[_next] = _time
	_next = (_next + 1) % COUNT

func pop() -> void:
	_born.fill(-100.0)
	_last = Vector3.INF

func _process(delta: float) -> void:
	_time += delta
	for k in COUNT:
		var age := (_time - _born[k]) / LIFE
		var size := 0.0001
		if age < 1.0:
			size = _size[k] * smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(0.93, 1.0, age))
		var at := _at[k] + Vector3(sin(_time * 1.3 + k) * 0.15, age * LIFE * RISE + sin(_time * 1.9 + k * 2.0) * 0.08, 0)
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), at))
