class_name TrackBuildCommon extends RefCounted
## Helpers shared by the track builders (tools/build_track.gd, tools/build_round_track.gd).

## Adds boost stars along the racing line. `rows` holds [metres from the start, [sideways offsets]].
static func add_stars(root: Node3D, curve: Curve3D, rows: Array) -> int:
	var stars := Node3D.new()
	stars.name = "Stars"
	root.add_child(stars)
	stars.owner = root
	var star_scene: PackedScene = load("res://scenes/boost_star.tscn")
	var number := 1
	for row in rows:
		var s: float = row[0]
		var here := curve.sample_baked(s, true)
		var ahead := curve.sample_baked(s + 0.5, true)
		var dir := (ahead - here)
		dir.y = 0.0
		dir = dir.normalized()
		var right := dir.cross(Vector3.UP)
		for lateral: float in row[1]:
			var star := star_scene.instantiate() as Node3D
			star.name = "Star%d" % number
			number += 1
			star.position = Vector3(here.x, here.y, here.z) + right * lateral
			stars.add_child(star)
			star.owner = root
	return number - 1

## Adds turbo arrows on the road. `rows` holds [metres from the start, [sideways offsets]].
## `bank_at` (optional) gives tan(bank) at a distance, so the arrows lie flat on banked road.
static func add_pads(root: Node3D, curve: Curve3D, rows: Array, road_y: float, bank_at := Callable()) -> int:
	var pads := Node3D.new()
	pads.name = "BoostPads"
	root.add_child(pads)
	pads.owner = root
	var number := 1
	for row in rows:
		var s: float = row[0]
		var here := curve.sample_baked(s, true)
		var ahead := curve.sample_baked(s + 0.5, true)
		var dir := (ahead - here)
		dir.y = 0.0
		dir = dir.normalized()
		var right := dir.cross(Vector3.UP)
		for lateral: float in row[1]:
			var pad := BoostPad.new()
			pad.name = "Pad%d" % number
			number += 1
			var bank: float = bank_at.call(s) if bank_at.is_valid() else 0.0
			var slope := (ahead - here)
			var forward := slope.normalized() if slope.length() > 0.001 else dir
			var origin := Vector3(here.x, here.y + road_y + 0.15 - lateral * bank, here.z) + right * lateral
			var up := (forward.cross(right) * -1.0).normalized()
			up = (up + right * bank).normalized()
			var side := up.cross(forward).normalized()
			pad.transform = Transform3D(Basis(side, up, up.cross(side) * -1.0).orthonormalized(), origin)
			pads.add_child(pad)
			pad.owner = root
	return number - 1

## Adds the node that sets up light, sky and weather when the track runs.
static func add_atmosphere(root: Node3D, look: int, center: Vector3, size: Vector3) -> void:
	var atmosphere := Atmosphere.new()
	atmosphere.name = "Atmosphere"
	atmosphere.look = look as Atmosphere.Look
	atmosphere.area_center = center
	atmosphere.area_size = size
	root.add_child(atmosphere)
	atmosphere.owner = root

## The floor the karts roll on: one big flat collider with its top at height 0.
static func add_ground_collider(root: Node3D) -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.position = Vector3(0, -0.5, 0)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(800, 1, 800)
	shape.shape = box
	ground.add_child(shape)
	root.add_child(ground)
	ground.owner = root
	shape.owner = root

## Writes data/tracks/<id>.tres: name, scene and the outline shown on the menu button.
static func write_track_def(id: String, display_name: String, sort_order: int, curve: Curve3D, laps := 5, finish := 0.0) -> Error:
	var points := PackedVector2Array()
	var length := finish if finish > 0.0 else curve.get_baked_length()  # a track from A to B: only the way down
	var count := 72
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in count:
		var p := curve.sample_baked(length * i / count, true)
		var q := Vector2(p.x, p.z)
		points.append(q)
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) * 0.5
	var half := maxf(hi.x - lo.x, hi.y - lo.y) * 0.5
	for i in count:
		points[i] = (points[i] - mid) / half
	var def := TrackDef.new()
	def.id = id
	def.display_name = display_name
	def.sort_order = sort_order
	def.scene_path = "res://scenes/tracks/%s.tscn" % id
	def.outline = points
	def.laps = laps
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/tracks"))
	return ResourceSaver.save(def, "res://data/tracks/%s.tres" % id)

static func save_scene(root: Node3D, id: String) -> Error:
	name_unnamed(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		return err
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/tracks"))
	var path := "res://scenes/tracks/%s.tscn" % id
	err = ResourceSaver.save(packed, path)
	if err == OK:
		err = stable_node_ids(path)
	return err

## Nodes added without a name get one from a counter that runs through the whole build
## ("@MeshInstance3D@105"), so a track built alone and built after another one would differ.
## They are named after their type and place among their siblings instead.
static func name_unnamed(node: Node) -> void:
	for i in node.get_child_count():
		var child := node.get_child(i)
		if String(child.name).begins_with("@"):
			child.name = "%s%d" % [child.get_class(), i]
		name_unnamed(child)

## Godot gives every node of a saved scene a random "unique_id", so a rebuild with no change
## would still change hundreds of lines in git. This rewrites them from the node's place in
## the scene (parent path and name): same scene, same file.
static func stable_node_ids(path: String) -> Error:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		return FileAccess.get_open_error()
	var name_re := RegEx.create_from_string('^\\[node name="([^"]*)"')
	var parent_re := RegEx.create_from_string(' parent="([^"]*)"')
	var id_re := RegEx.create_from_string(' unique_id=\\d+')
	var used := {}
	var lines := text.split("\n")
	for i in lines.size():
		var line := lines[i]
		if not line.begins_with("[node ") or not line.contains(" unique_id="):
			continue
		var name_match := name_re.search(line)
		var parent_match := parent_re.search(line)
		var key := (parent_match.get_string(1) if parent_match else "") + "/" + (name_match.get_string(1) if name_match else str(i))
		var node_id := (key.hash() & 0x7fffffff) | 1
		while used.has(node_id):
			node_id = (node_id + 2) & 0x7fffffff
		used[node_id] = true
		lines[i] = id_re.sub(line, " unique_id=%d" % node_id)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	return OK
