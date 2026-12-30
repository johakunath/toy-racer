class_name RescueActor extends Node3D
## A toy that takes part in a mission: one of his plush animals or a dinosaur, brought to a height,
## standing on the ground, looking to +z. It breathes, hops from place to place and dances.

const FOLDERS := ["res://assets/models/forest/%s.glb", "res://assets/models/toys/%s.glb", "res://assets/models/dinos/%s.glb", "res://assets/models/farm/%s.glb",
	"res://assets/models/garden/%s.glb", "res://assets/models/space/%s.glb", "res://assets/models/zoo/%s.glb"]

var tall := 1.0
var breath := 1.0                ## how lively it stands there (0 = like a statue)
var dancing := false
var body: Node3D                 ## what hops and turns; hats go on here

var _model: Node3D
var _time := randf() * 5.0
var _hop: Tween

func setup(id: String, p_tall: float) -> void:
	tall = p_tall
	name = "Actor_%s" % id
	body = Node3D.new()
	add_child(body)
	for folder: String in FOLDERS:
		if ResourceLoader.exists(folder % id):
			_model = (load(folder % id) as PackedScene).instantiate() as Node3D
			break
	if _model == null:
		push_error("Kiez-Einsatz: no toy or dinosaur called " + id)
		_model = Node3D.new()
	body.add_child(_model)
	var box := _box()
	if box.size.y > 0.001:
		var s := tall / box.size.y
		_model.scale = Vector3.ONE * s
		var c := box.get_center()
		_model.position = Vector3(-c.x * s, -box.position.y * s, -c.z * s)
	ToyLook.apply(body, ToyLook.Kind.DRIVER)

func _process(delta: float) -> void:
	_time += delta
	if dancing:
		body.rotation = Vector3(0, sin(_time * 4.0) * 0.5, sin(_time * 8.0) * 0.14)
		body.position.y = absf(sin(_time * 8.0)) * tall * 0.12
		body.scale = Vector3.ONE * (1.0 + 0.03 * sin(_time * 16.0))
	else:
		var s := sin(_time * 2.2) * 0.018 * breath
		body.scale = Vector3(1.0 - s, 1.0 + s, 1.0 - s)

func stop_dancing() -> void:
	dancing = false
	body.position.y = 0.0
	body.rotation = Vector3.ZERO

## One hop to a place in the parent's space, looking where it goes.
func hop_to(to: Vector3, high: float, seconds: float, turn := true) -> Tween:
	var from := position
	if turn and Vector2(to.x - from.x, to.z - from.z).length() > 0.2:
		rotation.y = atan2(to.x - from.x, to.z - from.z)
	if _hop:
		_hop.kill()
	_hop = create_tween()
	_hop.tween_method(func(s: float) -> void: position = from.lerp(to, s) + Vector3.UP * sin(s * PI) * high, 0.0, 1.0, seconds)
	return _hop

## A little shiver of joy, or because it tickles.
func wiggle(seconds := 0.6) -> void:
	var tween := create_tween()
	tween.tween_method(func(s: float) -> void: body.rotation.z = sin(s * 40.0) * 0.12 * (1.0 - s), 0.0, 1.0, seconds)

## The point on its front at a share of its height to the side and up (its own space).
func front_at(side: float, up: float) -> Vector3:
	var x := side * tall
	var y := up * tall
	var near := tall * 0.06
	var best := -INF
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := _chain(mi, self)
		for i in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var p := xf * v
				if absf(p.x - x) < near and absf(p.y - y) < near:
					best = maxf(best, p.z)
	return Vector3(x, y, best if best > -INF else tall * 0.3)

func _box() -> AABB:
	var box := AABB()
	var first := true
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh:
			var b := _chain(mi, body) * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
	return box

static func _chain(node: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf
