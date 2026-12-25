class_name SceneCost extends RefCounted
## How much there is to draw, counted without a graphics card (`--cost=1` with `--looks=1`, printed at the
## end of a headless run). No frame rate: only good for comparing maps and for finding the one that is
## much heavier than the rest. Hidden things do not count; culling, LOD and distance fades are ignored.

const NEAR := 70.0  ## metres round the first kart

static func report(root: Node, near_to: Vector3) -> void:
	var faces := {}      ## mesh -> triangles
	var all := 0.0
	var near := 0.0
	var draws := 0
	var near_draws := 0
	var most := {}       ## name of the part -> triangles
	var pieces := {}     ## ... -> things drawn one by one
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var thing := node as GeometryInstance3D
		if not thing.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var times := 1
		if thing is MeshInstance3D:
			mesh = (thing as MeshInstance3D).mesh
		elif thing is MultiMeshInstance3D and (thing as MultiMeshInstance3D).multimesh:
			var multi := (thing as MultiMeshInstance3D).multimesh
			mesh = multi.mesh
			times = multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count
		elif thing is GPUParticles3D:
			mesh = (thing as GPUParticles3D).draw_pass_1
			times = (thing as GPUParticles3D).amount
		if mesh == null or times == 0:
			continue
		if not faces.has(mesh):
			faces[mesh] = _triangles(mesh)
		var count := float(faces[mesh]) * times
		all += count
		draws += mesh.get_surface_count()
		var box := thing.global_transform * thing.get_aabb()
		if box.grow(NEAR).has_point(near_to):
			near += count
			near_draws += mesh.get_surface_count()
		var part := _part(root, thing)
		most[part] = float(most.get(part, 0.0)) + count
		pieces[part] = int(pieces.get(part, 0)) + mesh.get_surface_count()
	var lamps := 0
	var shadows := 0
	for node in root.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light.is_visible_in_tree() and light.light_energy > 0.0 and not light is DirectionalLight3D:
			lamps += 1
			shadows += 1 if light.shadow_enabled else 0
	print("COST triangles=%.2fM near=%.2fM draws=%d near=%d lamps=%d with_shadow=%d" % [all / 1e6, near / 1e6, draws, near_draws, lamps, shadows])
	print("COST   triangles: ", _top(most, func(n: float) -> String: return "%.2fM" % (n / 1e6)))
	print("COST   draws: ", _top(pieces, func(n: int) -> String: return str(n)))
	if DisplayServer.get_name() != "headless":   # with a picture Godot counts what it really sent (all halves and shadows)
		print("COST   last frame: objects=%d draw_calls=%d triangles=%.2fM" % [Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])

static func _top(of: Dictionary, say: Callable) -> String:
	var names := of.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return of[a] > of[b])
	return ", ".join(names.slice(0, 8).map(func(n: String) -> String: return "%s %s" % [n.trim_prefix("World/Track/"), say.call(of[n])]))

static func _triangles(mesh: Mesh) -> int:
	var sum := 0
	for k in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(k)
		var index: Variant = arrays[Mesh.ARRAY_INDEX]
		var points: Variant = arrays[Mesh.ARRAY_VERTEX]
		if index is PackedInt32Array and not (index as PackedInt32Array).is_empty():
			sum += (index as PackedInt32Array).size() / 3
		elif points is PackedVector3Array:
			sum += (points as PackedVector3Array).size() / 3
	return sum

## Two steps below the scene's root: "OpenWorld/Garden", "World/Trees".
static func _part(root: Node, node: Node) -> String:
	return "/".join(str(root.get_path_to(node)).split("/").slice(0, 3))
