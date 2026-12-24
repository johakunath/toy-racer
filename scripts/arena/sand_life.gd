class_name SandLife extends BeachLife
## What the Sandkasten gets when it loads: the real sand, flags on the castle, and the toy digger
## that keeps digging. The still things come from tools/build_sandbox.gd.

@export var digger := Transform3D.IDENTITY

var _boom: Node3D
var _stick: Node3D
var _scoop: Node3D
var _cab: Node3D

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	_dress_sand()
	var sand := get_parent().get_node_or_null("Sand") as MeshInstance3D
	if sand:
		(sand.material_override as ShaderMaterial).set_shader_parameter("inland", 1.0)
	# The mist of the wide landscapes would bleach a view right across the sandbox.
	var air := get_parent().find_child("Environment", true, false) as WorldEnvironment
	if air and air.environment:
		air.environment.fog_density = 0.0007
	_hoist_flags()
	_make_digger()
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	# Dig, lift, turn, tip out, turn back.
	var t := fmod(_time, 9.0)
	var down := smoothstep(0.0, 1.6, t) * (1.0 - smoothstep(2.4, 3.8, t))
	var turn := smoothstep(3.6, 5.2, t) * (1.0 - smoothstep(6.8, 8.6, t))
	var tip := smoothstep(5.2, 5.9, t) * (1.0 - smoothstep(6.4, 7.2, t))
	_cab.rotation.y = 1.5 * turn
	_boom.rotation.x = 0.15 + 0.42 * down
	_stick.rotation.x = 1.55 - 0.35 * down + 0.2 * turn
	_scoop.rotation.x = 0.5 + 0.9 * smoothstep(1.6, 2.6, t) * (1.0 - tip)

func _make_digger() -> void:
	var yellow := Surf.of(Color("ffb915"), Surf.PAINTED)
	var dark := Color("2f3440")
	var grey := Surf.of(Color("8b95a5"), Surf.METAL)
	var base := Node3D.new()
	base.name = "Digger"
	base.transform = digger
	add_child(base)
	var p := ToyParts.new(0.45, 0.4)
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(s * 1.75, 0.75, 0), Vector3(1.0, 1.3, 5.0), dark)
		for k in 4:
			p.cylinder(Vector3(s * 2.27, 0.75, -1.8 + k * 1.2), 0.45, 0.45, 0.12, yellow, Basis(Vector3.BACK, PI * 0.5), 16)
	p.box(Vector3(0, 1.25, 0), Vector3(2.6, 0.7, 3.4), grey)
	_add(base, p)
	_cab = Node3D.new()
	_cab.position = Vector3(0, 1.7, 0)
	base.add_child(_cab)
	p = ToyParts.new(0.45, 0.4)
	p.box(Vector3(0, 0.75, -0.5), Vector3(3.6, 1.4, 4.2), yellow)
	p.box(Vector3(0, 1.6, -1.9), Vector3(3.2, 0.7, 1.4), Color("ffd36b"))
	p.box(Vector3(-0.95, 2.35, 0.6), Vector3(1.6, 2.0, 1.9), Color("9fdcff"))
	p.box(Vector3(-0.95, 3.45, 0.6), Vector3(1.9, 0.25, 2.2), yellow)
	for q: Vector2 in [Vector2(-1.75, -0.3), Vector2(-0.15, -0.3), Vector2(-1.75, 1.5), Vector2(-0.15, 1.5)]:
		p.box(Vector3(q.x, 2.35, q.y), Vector3(0.16, 2.1, 0.16), yellow)
	p.cylinder(Vector3(1.3, 2.6, -1.6), 0.18, 0.18, 1.3, dark)
	for s: float in [-1.0, 1.0]:
		p.ball(Vector3(-0.95 + s * 0.4, 2.75, 1.58), Vector3(0.2, 0.26, 0.08), Color.WHITE)
		p.ball(Vector3(-0.95 + s * 0.38, 2.72, 1.65), Vector3(0.1, 0.14, 0.05), dark)
	_add(_cab, p)
	_boom = _joint(_cab, Vector3(0.75, 1.2, 1.4))
	p = ToyParts.new(0.45, 0.4)
	p.box(Vector3(0, 1.7, 1.5), Vector3(0.6, 0.75, 4.6), yellow, Basis(Vector3.RIGHT, -0.85))
	_add(_boom, p)
	_stick = _joint(_boom, Vector3(0, 3.4, 3.0))
	p = ToyParts.new(0.45, 0.4)
	p.box(Vector3(0, 0, 1.5), Vector3(0.5, 0.55, 3.4), yellow)
	p.cylinder(Vector3.ZERO, 0.4, 0.4, 0.8, dark, Basis(Vector3.BACK, PI * 0.5), 16)
	_add(_stick, p)
	_scoop = _joint(_stick, Vector3(0, 0, 3.1))
	p = ToyParts.new(0.45, 0.4)
	p.box(Vector3(0, -0.1, 0.5), Vector3(1.5, 0.9, 0.18), grey)
	p.box(Vector3(0, -0.5, 0.1), Vector3(1.5, 0.18, 1.0), grey)
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(s * 0.7, -0.1, 0.1), Vector3(0.14, 0.9, 1.0), grey)
	p.ball(Vector3(0, -0.1, 0.05), Vector3(0.62, 0.42, 0.45), Surf.of(Color("edc577"), Surf.SAND))
	_add(_scoop, p)

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	return joint
