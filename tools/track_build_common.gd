class_name TrackBuildCommon extends RefCounted
## Helpers shared by the track builders (tools/build_track.gd, tools/build_round_track.gd).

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

## All constants of a road builder, with those of the scripts it extends (RoundTrack extends RoadBuilder).
static func consts(builder: Object) -> Dictionary:
	var out := {}
	var script := builder.get_script() as Script
	while script:
		out.merge(script.get_script_constant_map())
		script = script.get_base_script()
	return out
