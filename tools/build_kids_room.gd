extends SceneTree
## Builds the "Kinderzimmer", an open world for the "Entdecken" mode:
##
##   godot --headless --path . --script res://tools/build_kids_room.gd
##
## Writes scenes/worlds/kinderzimmer.tscn and its meshes (kinderzimmer_*.res): the room from
## tools/kids_room.gd, light, floor, turbo arrows and the markers the mode reads at runtime
## (Spots/Start0.., Spots/Park0.., Finds/<id>, Friends/<id>; see build_open_room.gd).
## To move a hiding place: change FINDS below, run this, run the checks.

const OUT := "res://scenes/worlds/kinderzimmer.tscn"

## The lost things in the order of the Fundkiste: [id, position, friend or ""].
const FINDS := [
	["slipper", Vector3(-27.0, 0, -14.6), ""],                 # under the bed
	["dice", Vector3(6.0, 0, -8.8), ""],                       # on the play rug
	["spinning_top", Vector3(30.0, 0, -37.0), ""],             # on the painting paper
	["marble", Vector3(26.8, 0, 17.6), ""],                    # beside the marble run
	["book", Vector3(-24.4, 0, 19.6), ""],                     # among the dominoes
	["toothbrush", Vector3(-29.0, 8.0, -18.0), "bad"],         # on the bed; somebody in the doll house's bathroom needs it
	["crown", Vector3(29.4, 0, 37.0), "koenig"],               # by the dressing-up chest; the lion on the bed lost it
	["torch", Vector3(33.0, 0, -13.6), "hoehle"],              # in the doll house's kitchen; the bear sits in the dark
]
## Toy friends: [id, model, height in metres, position, facing (radians, 0 = south)].
const FRIENDS := [
	["koenig", "maehnenloewe", 7.0, Vector3(-38.4, 8.0, -36.4), 1.2],
	["bad", "dino", 5.6, Vector3(38.4, 0, -1.6), -PI * 0.5],
	["hoehle", "baer", 5.2, Vector3(-39.4, 0, -33.4), 1.0],
]
const STARTS := [Vector2(10.6, 42.6), Vector2(18.6, 42.6)]
const PARKING := [Vector2(9.0, 40.5), Vector2(14.0, 40.5), Vector2(19.0, 40.5), Vector2(4.0, 39.0)]
const PADS := [[Vector2(6.0, 4.0), PI], [Vector2(26.6, -2.0), PI], [Vector2(-30.0, -21.0), 0.0]]

func _process(_delta: float) -> bool:
	var root := Node3D.new()
	root.name = "OpenWorld"
	root.set_meta("room_lo", KidsRoom.K_LO)
	root.set_meta("room_hi", KidsRoom.K_HI)
	root.set_meta("floor_y", 0.02)
	TrackBuildCommon.add_atmosphere(root, Atmosphere.Look.LIVING_ROOM, Vector3.ZERO, Vector3(88, 0, 104))
	TrackBuildCommon.add_ground_collider(root)
	(root.get_node("Ground") as Node).add_to_group(&"drive", true)
	var room := KidsRoom.new()
	room.raise(root)

	var spots := _node(root, "Spots")
	for i in STARTS.size():
		_marker(spots, "Start%d" % i, Vector3(STARTS[i].x, 0, STARTS[i].y), PI)
	for i in PARKING.size():
		_marker(spots, "Park%d" % i, Vector3(PARKING[i].x, 0, PARKING[i].y), PI)
	var finds := _node(root, "Finds")
	for spec: Array in FINDS:
		_marker(finds, spec[0], spec[1], 0.0).set_meta("for", spec[2])
	var friends := _node(root, "Friends")
	for spec: Array in FRIENDS:
		var m := _marker(friends, spec[0], spec[3], spec[4])
		m.set_meta("model", spec[1])
		m.set_meta("height", spec[2])
	var pads := _node(root, "BoostPads")
	for spec: Array in PADS:
		var pad := BoostPad.new()
		pad.name = "Pad%d" % (pads.get_child_count() + 1)
		pad.transform = Transform3D(Basis(Vector3.UP, spec[1]), Vector3((spec[0] as Vector2).x, 0.18, (spec[0] as Vector2).y))
		pads.add_child(pad)
		pad.owner = root

	TrackBuildCommon.name_unnamed(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	if err == OK:
		err = TrackBuildCommon.stable_node_ids(OUT)
	print("kids' room written: %s  solids=%d  err=%d" % [OUT, room.solids.get_child_count(), err])
	root.free()
	quit(0 if err == OK else 1)
	return true

func _node(root: Node3D, node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	root.add_child(node)
	node.owner = root
	return node

func _marker(parent: Node3D, marker_name: String, at: Vector3, yaw: float) -> Marker3D:
	var m := Marker3D.new()
	m.name = marker_name
	m.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	parent.add_child(m)
	m.owner = parent.owner
	return m
