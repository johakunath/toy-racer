class_name CraneRig extends RefCounted
## The long arm of a crane lorry in a job: turret, telescope, cable and hook, drawn from the hook's
## place. The folded arm on the lorry is hidden meanwhile.

var visual: KartVisual
var boom: Node3D
var hinge := Vector3.ZERO
var hook: Node3D
var cable: MeshInstance3D

var _arms: Array[Node3D] = []

func _init(job: RescueJob, p_visual: KartVisual) -> void:
	visual = p_visual
	var folded := visual.find_child("on-boom", true, false) as Node3D
	if folded:
		folded.hide()
	boom = job.model("boom", 1.0)
	for id: String in ["boom-a", "boom-b", "boom-c"]:
		_arms.append(boom.find_child(id, true, false) as Node3D)
	hinge = visual.transform * Vector3(0, 0.86, -0.36)
	boom.position = hinge
	hook = job.model("hook", 1.0)
	cable = make_cable(0.05, Color("2b2f3c"))
	job.add_child(cable)

## A cable one metre long; stretch() puts it between two points.
static func make_cable(thick: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = thick
	line.bottom_radius = thick
	line.height = 1.0
	line.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	line.material = mat
	node.mesh = line
	return node

static func stretch(node: Node3D, a: Vector3, b: Vector3) -> void:
	var way := b - a
	var long := maxf(way.length(), 0.01)
	var up := way / long
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(side, up * long, side.cross(up)), (a + b) * 0.5)

## The arm reaches to above the hook, `high` metres up; the cable leans by `lean` radians.
## Returns where the hook ends up.
func draw(at: Vector3, high: float, lean := 0.0) -> Vector3:
	var tip := Vector3(at.x, high, at.z)
	var way := tip - hinge
	boom.rotation.y = atan2(way.x, way.z)
	var up := atan2(way.y, Vector2(way.x, way.z).length())
	# Three pieces of six metres that overlap; for a longer reach they get a little longer.
	var out := maxf(0.0, way.length() - 6.0)
	var longer := maxf(1.0, (out * 0.5 + 0.7) / 6.0)
	for k in 3:
		var turn := Basis(Vector3.RIGHT, -up)
		_arms[k].transform = Transform3D(turn.scaled_local(Vector3(1, 1, longer)), turn * Vector3(0, 0, (out - 6.0 * (longer - 1.0)) * 0.5 * k))
	var end := tip + Vector3(0, -0.5, 0)
	var drop := maxf(0.2, end.y - at.y)
	var tilt := Basis(Vector3(0, 0, 1), lean)
	var place := end + tilt * Vector3(0, -drop, 0)
	cable.transform = Transform3D(tilt.scaled_local(Vector3(1, drop, 1)), (end + place) * 0.5)
	hook.transform = Transform3D(tilt, place + Vector3(0, 0.1, 0))
	return place

func remove() -> void:
	boom.queue_free()
	hook.queue_free()
	cable.queue_free()
