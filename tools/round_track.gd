class_name RoundTrack extends RoadBuilder
## One round track made ahead of time: the road (RoadBuilder) and the scenery round it, saved as a
## scene. Called by tools/build_round_track.gd for every entry of its list.

func build(cfg: Dictionary) -> Error:
	var err := lay_out(cfg)
	if err != OK:
		return err
	var root := _new_track(cfg)
	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	for p in _pos:
		lo = Vector3(minf(lo.x, p.x), 0, minf(lo.z, p.z))
		hi = Vector3(maxf(hi.x, p.x), 0, maxf(hi.z, p.z))
	var center := (lo + hi) * 0.5
	var size := hi - lo

	TrackKit.add_atmosphere(root, cfg["look"], center, size)
	TrackKit.add_ground_collider(root)
	_add_walls(root)
	_add_road(root)
	if cfg.has("room"):
		TrackRoom.add(root, self, cfg)
	elif cfg.get("world", "") == "xmas":
		LivingRoom.build(root, ROAD_Y - 0.03, [Color("efd9b4"), Color("d3a583")], [1, 2])
		TrackXmas.add(root, self, cfg)
		TrackXmasRoom.add(root, self, cfg)
	elif cfg.has("beach"):
		TrackBeach.add(root, self, cfg)
		_add_life(root, center, size)
	elif cfg.has("bath"):
		TrackBath.add(root, self, cfg)
	elif cfg.has("space"):
		TrackSpace.add(root, self, cfg)
		_add_life(root, center, size)
	elif cfg.has("alpine"):
		TrackAlpine.add(root, self, cfg)
	elif cfg.has("dino"):
		TrackDino.add(root, self, cfg)
		_add_life(root, center, size)
	else:
		_add_grass(root, center)
		TrackNature.add(root, self, cfg)
		TrackGarden.add(root, self, cfg)
		TrackPlay.add(root, self, cfg)
		TrackFair.add(root, self, cfg)
		TrackFarm.add(root, self, cfg)
		_add_trees(root, lo, hi, cfg.get("trees", {}), cfg.get("bare", []) + TrackFair.no_trees(cfg) + TrackFarm.no_trees(cfg))
		if not cfg.has("farm"):  # hay stands there
			_add_world_marks(root, cfg, _length)  # brick towers on a side lane's island
		_add_life(root, center, size)
	_add_gate(root, 0, "Gate")
	if cfg.has("finish"):
		_add_gate(root, int(round(float(cfg["finish"]) / STEP)), "FinishGate")
	_add_moment(root, cfg)

	_add_floor(root)
	var curve := _racing_line()
	_add_line(root, curve)
	var star_count := TrackKit.add_stars(root, curve, cfg["stars"])
	var pad_count := TrackKit.add_pads(root, curve, cfg["pads"], ROAD_Y, _bank_at_s)

	err = TrackBuildCommon.save_scene(root, _id)
	if err == OK:
		err = TrackBuildCommon.write_track_def(_id, cfg["name"], cfg["sort"], curve, cfg["laps"], cfg.get("finish", 0.0))
	print("track written: res://scenes/tracks/%s.tscn  stars=%d  pads=%d  err=%d" % [_id, star_count, pad_count, err])
	root.free()
	if err == OK and _problems > 0:
		print("%s: %d layout fault(s), see the errors above." % [_id, _problems])
		err = ERR_INVALID_DATA
	return err

func _keep_mesh(mesh: Mesh) -> Mesh:
	var mesh_path := "res://scenes/tracks/%s_road.res" % _id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/tracks"))
	ResourceSaver.save(mesh, mesh_path)
	return load(mesh_path)

## Living-room landmarks that hang on the road: a brick arch where the play corner starts and
## brick towers on the side lane's island.
func _add_world_marks(root: Node3D, cfg: Dictionary, length: float) -> void:
	if cfg.has("arch"):
		var i := posmod(int(round(float(cfg["arch"]) / length * _count)), _count)
		LivingRoom.brick_arch(root, _pos[i] + Vector3(0, ROAD_Y - 0.03, 0), _right[i], HALF_WIDTH + 1.6)
	if _fork.is_empty():
		return
	var first := -1
	var last := -1
	for i in _count:
		if _has_island(i) and _lane_c(i) - _lane_w - HALF_WIDTH > 2.9:
			if first < 0:
				first = i
			last = i
	if first < 0:
		return
	var towers := 3
	for t in towers:
		var i := first + int((last - first) * (t + 0.5) / towers)
		var mid := _fork_side * (HALF_WIDTH + _lane_c(i) - _lane_w) * 0.5
		var tangent := (_pos[(i + 1) % _count] - _pos[(i - 1 + _count) % _count])
		tangent.y = 0.0
		LivingRoom.brick_tower(root, _pos[i] + _right[i] * mid + Vector3(0, ROAD_Y + 0.27, 0), tangent.normalized(), 3 + t % 2 * 2, t)

## How far the fans' stand (28 x 5 metres, long side along `tangent`) is from the middle of the road.
func _stand_gap(spot: Vector3, tangent: Vector3) -> float:
	var gap := INF
	for p in _pos:
		var d := Vector2(p.x - spot.x, p.z - spot.z)
		var along := maxf(absf(d.x * tangent.x + d.y * tangent.z) - 14.0, 0.0)
		var off := maxf(absf(d.y * tangent.x - d.x * tangent.z) - 2.5, 0.0)
		gap = minf(gap, Vector2(along, off).length())
	return gap

## Outdoors: a stand of cheering fans just before the start line (on whichever side has
## room) and the Duplo plane circling the track high up.
func _add_life(root: Node3D, center: Vector3, size: Vector3) -> void:
	var i := posmod(_count - int(14.0 / STEP), _count)
	var sides: Array[float] = [1.0, -1.0]
	if _leg_foot < -1.0:
		sides.reverse()  # on the beach the right side belongs to the waves
	for side in sides:
		var spot := _pos[i] + _right[i] * side * (HALF_WIDTH + 4.6)
		spot.y = ROAD_Y - 0.03
		if not _is_clear(spot, 1.6):
			continue
		var tangent := _pos[(i + 1) % _count] - _pos[i]
		tangent = Vector3(tangent.x, 0, tangent.z).normalized()
		# On the inside of a bend its corners would stand on the road: a little further out then.
		while _stand_gap(spot, tangent) < HALF_WIDTH + 0.9:
			spot += _right[i] * side * 0.25
		# The stand's long side runs along the road; its fans face the road.
		var yaw := atan2(-side * tangent.z, side * tangent.x)
		LivingRoom.outdoor_life(root, spot, yaw, Vector3(center.x, 0, center.z), maxf(size.x, size.z) * 0.4)
		return
	push_warning("No room for the fans at the start of %s." % _id)

# --- Scenery -------------------------------------------------------------------------------

func _add_grass(root: Node3D, center: Vector3) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000.0, 4000.0)  # reaches past the haze, so no edge is ever visible
	var material := StandardMaterial3D.new()
	material.albedo_color = C_GRASS
	material.roughness = 0.95
	plane.material = material
	var grass := MeshInstance3D.new()
	grass.name = "Grass"
	grass.mesh = plane
	grass.position = Vector3(center.x, ROAD_Y - 0.03, center.z)
	root.add_child(grass)
	grass.owner = root

## `opts` (a track's "trees"): "max" trees at most, only between "z" = [north, south], none
## within "clear" = [[Vector2(x, z), radius], ...], "pines": false for leafy trees only.
func _add_trees(root: Node3D, lo: Vector3, hi: Vector3, opts: Dictionary, bare: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261122
	var noise := FastNoiseLite.new()
	noise.seed = 99
	noise.frequency = 0.035
	var spots: Array[Vector3] = []
	for attempt in 12000:
		var p := Vector3(rng.randf_range(lo.x - 55.0, hi.x + 55.0), 0, rng.randf_range(lo.z - 55.0, hi.z + 55.0))
		var dist := _distance_to_line(p)
		if dist < TREE_CLEARANCE:
			continue
		if opts.has("z") and (p.z < float(opts["z"][0]) or p.z > float(opts["z"][1])):
			continue
		var blocked := false
		for spot: Array in opts.get("clear", []):
			var c: Vector2 = spot[0]
			if Vector2(p.x - c.x, p.z - c.y).length() < float(spot[1]):
				blocked = true
		if blocked or TrackNature.is_bare(bare, p.x, p.z, 4.0):
			continue
		# Woods in clumps, with clearings in between; thicker far from the road.
		var wooded := noise.get_noise_2d(p.x, p.z) * 0.5 + 0.5
		if rng.randf() > wooded * (0.35 + minf(dist / 60.0, 0.65)):
			continue
		var crowded := false
		for q in spots:
			if p.distance_squared_to(q) < 3.4 * 3.4:
				crowded = true
				break
		if crowded:
			continue
		spots.append(p)
		if spots.size() >= int(opts.get("max", clampi(int(_count * STEP * 1.05), 300, 650))):
			break
	var kinds := [
		{"name": "Trees", "path": "res://assets/kenney_toy_car_kit/tree.glb", "min": 5.0, "max": 7.5},
		{"name": "Pines", "path": "res://assets/kenney_toy_car_kit/tree-pine.glb", "min": 6.0, "max": 9.5},
	]
	for k in kinds.size():
		var kind: Dictionary = kinds[k]
		var mine: Array[Transform3D] = []
		for i in spots.size():
			var leafy: bool = noise.get_noise_2d(spots[i].z * 2.0, spots[i].x * 2.0) > 0.0 or not opts.get("pines", true)
			if leafy == (k == 0):
				var s := rng.randf_range(kind["min"], kind["max"])
				mine.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)),
					Vector3(spots[i].x, ROAD_Y - 0.02, spots[i].z)))
		var node := Scatter.new()
		node.name = kind["name"]
		node.source_scene = load(kind["path"])
		node.placements = mine
		root.add_child(node)
		node.owner = root
		print("%s: %d" % [kind["name"], mine.size()])

## The track's one special thing (toy train bridge, caterpillar tunnel, pillow fort): see
## tools/track_moments.gd.
func _add_moment(root: Node3D, cfg: Dictionary) -> void:
	if not cfg.has("moment"):
		return
	var moment: Dictionary = (cfg["moment"] as Dictionary).duplicate()
	if _ramp_from >= 0:
		moment["from_slice"] = _ramp_from  # where the jump (the sofa cushion) starts and ends
		moment["to_slice"] = _land_to
	var with_slices := cfg.duplicate()
	with_slices["moment"] = moment
	TrackMoments.new(_pos, _right, _bank, _curv, STEP, ROAD_Y, HALF_WIDTH).build(root, with_slices)
