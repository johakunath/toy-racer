class_name RainbowRoad extends MeshInstance3D
## The item "Regenbogen": for a few seconds the kart paints a rainbow on the road behind it. Whoever
## drives over it gets faster, also the friends behind: dad in front helps the kid that way. It stays
## for a while and then fades from its oldest end. The race asks carries() for every kart.

const PAINT := 6.0               ## seconds the kart paints
const LAST := 26.0               ## seconds a bit of rainbow stays
const HALF := 1.25               ## metres to each side
const STEP := 0.7                ## metres between two points
const HOP := 3.0                 ## a longer way between two points was a jump: no rainbow in the air
const FRESH := 0.2               ## seconds before the paint carries somebody else
const OWN := 5.0                 ## and before it carries the painter: not the bit under his wheels
const LIFT := 0.045

static var _shader: Shader

var painter: Kart
var metres := 0.0

var _time := 0.0
var _at := PackedVector3Array()
var _side := PackedVector3Array()
var _born := PackedFloat32Array()
var _way := PackedFloat32Array()
var _cut := PackedByteArray()    ## 1 = nothing between this point and the one before
var _box := AABB()
var _strip := ImmediateMesh.new()
var _look: ShaderMaterial

func _init(p_painter: Kart) -> void:
	painter = p_painter
	name = "RainbowRoad"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _ready() -> void:
	if Surf.unseen():
		return
	if _shader == null:
		_shader = load("res://assets/shaders/rainbow_road.gdshader")
	_look = ShaderMaterial.new()
	_look.shader = _shader
	_look.set_shader_parameter("last", LAST)
	material_override = _look
	mesh = _strip

func painting() -> bool:
	return _time < PAINT

func done() -> bool:
	return _time > PAINT and (_born.is_empty() or _time > _born[-1] + LAST)

## Every physics tick of the race.
func tick(delta: float) -> void:
	_time += delta
	if _look:
		_look.set_shader_parameter("now", _time)
	if not painting() or not is_instance_valid(painter) or not painter.colliding or painter.riding():
		return
	paint(painter.container.global_transform)

## One more bit of rainbow here (also for tools/look_shot.gd).
func paint(xform: Transform3D) -> void:
	var p := xform.origin
	var far := p.distance_to(_at[-1]) if not _at.is_empty() else INF
	if far < STEP:
		return
	var jumped := far > HOP
	_at.append(p)
	_side.append(xform.basis.x.normalized() * HALF)
	_born.append(_time)
	_cut.append(1 if jumped else 0)
	metres += 0.0 if jumped else far
	_way.append(metres)
	_box = AABB(p, Vector3.ZERO) if _at.size() == 1 else _box.expand(p)
	if _look:
		_draw(xform.basis.y)

## Is this kart on the rainbow right now?
func carries(kart: Kart) -> bool:
	var p := kart.ground_position()
	if _at.is_empty() or not kart.colliding or not _box.grow(HALF).has_point(p):
		return false
	var wait := OWN if kart == painter else FRESH
	for k in _at.size():
		var age := _time - _born[k]
		if age < wait:
			break  # the rest is younger still
		if age > LAST - 1.5:
			continue
		var d := _at[k] - p
		if absf(d.y) < 1.0 and d.x * d.x + d.z * d.z < HALF * HALF:
			return true
	return false

func _draw(up: Vector3) -> void:
	_strip.clear_surfaces()
	if _at.size() < 2:
		return
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in _at.size():
		var at := _at[k] + up * LIFT
		if _cut[k] == 1 and k > 0:
			# Two corners used twice: no strip across the jump.
			_corner(_at[k - 1] + up * LIFT + _side[k - 1], 1.0, k - 1)
			_corner(at - _side[k], 0.0, k)
		_corner(at - _side[k], 0.0, k)
		_corner(at + _side[k], 1.0, k)
	_strip.surface_end()

func _corner(at: Vector3, across: float, k: int) -> void:
	_strip.surface_set_normal(Vector3.UP)
	_strip.surface_set_uv(Vector2(across, _way[k]))
	_strip.surface_set_uv2(Vector2(_born[k], 0.0))
	_strip.surface_add_vertex(at)
