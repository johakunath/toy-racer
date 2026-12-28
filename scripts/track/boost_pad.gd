class_name BoostPad extends Area3D
## A glowing arrow strip on the road. Drive over it for a short turbo, no button needed.
## Built in code so the track builders can drop pads anywhere along the racing line.

const SIZE := Vector2(2.4, 3.4)   ## width across the road, length along it (metres)
const COOLDOWN := 0.6             ## per kart, so one pass gives one boost
const BOOST_SECONDS := 1.0        ## a clear, felt turbo (like the turbo item: 1.0 s at 0.35)
const BOOST_STRENGTH := 0.45      ## share of extra top speed
const KART_LAYER := 8             ## the kart balls' collision layer (scenes/kart.tscn)

static var _mesh: ArrayMesh
static var _material: ShaderMaterial

var _arrows: MeshInstance3D
var _time := 0.0
var _last_hit := {}

func _ready() -> void:
	monitoring = true
	monitorable = false
	# The pads are made with BoostPad.new(): without this they look for layer 1 and never
	# see a kart (the kart balls are on layer 8, like the stars and bricks expect).
	collision_layer = 0
	collision_mask = KART_LAYER
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIZE.x, 1.6, SIZE.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.6
	add_child(collision)
	if _mesh == null:
		_mesh = _build_mesh()
		_material = ShaderMaterial.new()
		_material.shader = preload("res://assets/shaders/boost_pad.gdshader")
		_material.set_shader_parameter("half_size", SIZE * 0.5)
		_material.set_shader_parameter("noise_tex", preload("res://assets/surfaces/noise.webp"))
	_arrows = MeshInstance3D.new()
	_arrows.mesh = _mesh
	_arrows.material_override = _material
	_arrows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrows.position.y = -0.13
	add_child(_arrows)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_time += delta

func _on_body_entered(body: Node) -> void:
	# Not typed as Kart: track builder tools load this script before the Game autoload exists.
	var kart := body.get_parent()
	if kart == null or not kart.has_method("pad_boost") or kart.get("frozen"):
		return
	var now := _time  # game time: headless checks run faster than real time
	if now - float(_last_hit.get(kart.get_instance_id(), -10.0)) < COOLDOWN:
		return
	_last_hit[kart.get_instance_id()] = now
	kart.call("pad_boost", BOOST_SECONDS, BOOST_STRENGTH)

## A flat plate; the arrows running over it toward +Z come from the shader.
static func _build_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := SIZE * 0.5
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_normal(Vector3.UP)
		st.set_uv(corner * half)
		st.add_vertex(Vector3(corner.x * half.x, 0.0, corner.y * half.y))
	st.generate_tangents()
	return st.commit()
