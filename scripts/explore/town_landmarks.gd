class_name TownLandmarks extends Node3D
## The buildings of Spielzeugstadt that come as models instead of from the town builder's boxes:
## the bakery's baking oven beside it, the hospital, the dinosaur museum and the swing in the park
## (tools/blender/build_rescue_toys.py). Put up when the town loads, before the floor map is made,
## in Entdecken and in the Kiez-Einsatz, whose jobs play in front of them.
## The builder (tools/build_town.gd, CLEAR) keeps its trees away from here.

const TOWN := "spielzeugstadt"
const MODEL := "res://assets/models/rescue/%s.glb"
## id: [model, where its front stands (x, z), yaw (0 = looks south), solid boxes [middle, size] ...]
const LIST := {
	"bakery": ["oven", Vector2(-90.24, -20.32), 0.3, [[Vector3(9.95, 3, -1.1), Vector3(5.7, 6, 4.0)]]],
	"hospital": ["hospital", Vector2(31.4, -17.1), 0.2, [[Vector3(0, 5.5, -7), Vector3(22, 11, 14)], [Vector3(0, 2.2, 1.5), Vector3(6.4, 4.4, 3.2)]]],
	"museum": ["museum", Vector2(-71.5, -72.1), 1.45, [[Vector3(0, 5.5, -7.5), Vector3(24, 11, 15)], [Vector3(0, 3, 2.8), Vector3(17.5, 6, 5.8)], [Vector3(16.5, 4, -3), Vector3(5, 8, 9)]]],
	"swing": ["swing", Vector2(74, 76), -0.35, [[Vector3(-5.3, 2, 0), Vector3(1.2, 4, 6.6)], [Vector3(5.3, 2, 0), Vector3(1.2, 4, 6.6)]]],
}

static func build(world: Node3D) -> void:
	var all := TownLandmarks.new()
	all.name = "Landmarks"
	world.add_child(all)
	for id: String in LIST:
		var spec: Array = LIST[id]
		var place := Node3D.new()
		place.name = id
		place.transform = Transform3D(Basis(Vector3.UP, spec[2]), Vector3(spec[1].x, 0, spec[1].y))
		all.add_child(place)
		var model := (load(MODEL % spec[0]) as PackedScene).instantiate() as Node3D
		model.name = "Model"
		place.add_child(model)
		ToyLook.apply(model, ToyLook.Kind.KART)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		place.add_child(body)
		for box: Array in spec[3]:
			var shape := CollisionShape3D.new()
			var size := BoxShape3D.new()
			size.size = box[1]
			shape.shape = size
			shape.position = box[0]
			body.add_child(shape)
	# The long neck beside the museum can be seen from half the town.
	var brachio := RescueActor.new()
	brachio.setup("brachio", 17.0)
	brachio.position = Vector3(16.5, 0, -3)
	brachio.rotation.y = -0.5
	brachio.breath = 0.35
	all.get_node("museum").add_child(brachio)

## The landmark's node, or null where there are none.
static func find(world: Node, id: String) -> Node3D:
	return world.get_node_or_null("Landmarks/" + id) as Node3D
