extends SceneTree
## Looks for scenery that sticks into the driving lane (a tree on the road, a prop that slid over
## the edge): every triangle of every mesh in the track's scene, half a metre to two metres above the road.
##   godot --windowed --resolution 160x90 --path . --script res://tools/lane_check.gd -- --track=kurvenkurs
## (needs a window: without one Godot does not remember where trees and flowers stand.)
## Prints one line per thing: LANE <track> <node> s=from..to, how far from the line, how many points.
## Things that move are seen where they stand after a second. Not everything it lists is a fault
## (gates, tunnels and curtains hang over the road on purpose): look at the place.

const LOW := 0.55
const HIGH := 2.0
const EDGE := 0.45               ## metres inside the wall that do not count
const CELL := 4.0
const SKIP := ["Stars/", "Pads/", "Bricks/"]
const STEP := 0.45               ## metres between points on a big triangle

var _frame := 0
var _track: Node3D
var _id := ""
var _cells := {}                 ## Vector2i -> samples (index) near it
var _pos: PackedVector3Array
var _right: PackedVector3Array
var _half := 3.0
var _found := {}

func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 1:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--track="):
				_id = arg.trim_prefix("--track=")
		_track = (load("res://scenes/tracks/%s.tscn" % _id) as PackedScene).instantiate() as Node3D
		root.add_child(_track)
	if _frame < 40:
		return false
	_scan()
	quit()
	return true

func _scan() -> void:
	var length: float = _track.get("length")
	_half = float(_track.get("half_width")) - EDGE
	var n := int(length)
	for k in n:
		var at: Transform3D = _track.call("transform_at", float(k), 0.0)
		_pos.append(at.origin)
		_right.append(Vector3(at.basis.x.x, 0, at.basis.x.z).normalized())
		var c := Vector2i(floori(at.origin.x / CELL), floori(at.origin.z / CELL))
		for i in range(-1, 2):
			for j in range(-1, 2):
				var key := c + Vector2i(i, j)
				if not _cells.has(key):
					_cells[key] = PackedInt32Array()
				var list: PackedInt32Array = _cells[key]
				list.append(k)
				_cells[key] = list
	for node in _track.find_children("*", "GeometryInstance3D", true, false):
		var path := str(_track.get_path_to(node))
		if not (node as Node3D).is_visible_in_tree() or SKIP.any(func(s: String) -> bool: return path.begins_with(s)):
			continue
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			_look(node, (node as MeshInstance3D).mesh, (node as Node3D).global_transform)
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh and (node as MultiMeshInstance3D).multimesh.mesh:
			var many := (node as MultiMeshInstance3D).multimesh
			if many.transform_format != MultiMesh.TRANSFORM_3D or many.mesh.get_faces().size() > 60000:
				continue
			for k in many.instance_count:
				_look(node, many.mesh, (node as Node3D).global_transform * many.get_instance_transform(k))
	var keys := _found.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _found[a]["n"] > _found[b]["n"])
	for key: String in keys:
		var f: Dictionary = _found[key]
		if f["n"] >= 3:
			print("LANE %s %s s=%d..%d side=%.1f..%.1f up=%.1f..%.1f n=%d at=%s" % [_id, key, f["a"], f["b"], f["l"], f["r"], f["lo"], f["hi"], f["n"], f["at"].snapped(Vector3.ONE * 0.1)])
	print("LANE CHECK %s done, %d m, %d things" % [_id, n, keys.size()])

func _look(node: Node, mesh: Mesh, xf: Transform3D) -> void:
	var box := xf * mesh.get_aabb()
	if not _near(box.position, box.end):
		return
	var faces := mesh.get_faces()
	for k in range(0, faces.size(), 3):
		var a := xf * faces[k]
		var b := xf * faces[k + 1]
		var c := xf * faces[k + 2]
		if absf(a.x - b.x) + absf(a.z - b.z) + absf(a.x - c.x) + absf(a.z - c.z) < 1.2:
			_point(node, (a + b + c) / 3.0)
			continue
		if not _near(a.min(b).min(c), a.max(b).max(c)):
			continue
		var parts := clampi(int(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / STEP) + 1, 1, 60)
		for i in parts + 1:
			for j in parts + 1 - i:
				_point(node, a + (b - a) * (float(i) / parts) + (c - a) * (float(j) / parts))

func _near(from: Vector3, to: Vector3) -> bool:
	var a := Vector2i(floori(from.x / CELL), floori(from.z / CELL))
	var b := Vector2i(floori(to.x / CELL), floori(to.z / CELL))
	if (b.x - a.x + 1) * (b.y - a.y + 1) > 400:
		return true
	for i in range(a.x, b.x + 1):
		for j in range(a.y, b.y + 1):
			if _cells.has(Vector2i(i, j)):
				return true
	return false

func _point(node: Node, p: Vector3) -> void:
	var key := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	if not _cells.has(key):
		return
	for k: int in _cells[key]:
		var d := p - _pos[k]
		if d.y < LOW or d.y > HIGH:
			continue
		var side := d.dot(_right[k])
		if absf(side) > _half or Vector2(d.x, d.z).length_squared() - side * side > 0.3:
			continue
		var id := "%s#%d" % [str(_track.get_path_to(node)), k / 12]
		if not _found.has(id):
			_found[id] = {"n": 0, "a": k, "b": k, "l": side, "r": side, "lo": d.y, "hi": d.y, "at": p}
		var f: Dictionary = _found[id]
		f["n"] += 1
		f["a"] = mini(f["a"], k)
		f["b"] = maxi(f["b"], k)
		f["l"] = minf(f["l"], side)
		f["r"] = maxf(f["r"], side)
		f["lo"] = minf(f["lo"], d.y)
		f["hi"] = maxf(f["hi"], d.y)
		return
