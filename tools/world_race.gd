class_name WorldRace extends RoadBuilder
## A race track through an open world: the streets, bridges and houses are the world's own, the race
## only adds what a street race puts up for a day. The road builder lays its line through the world;
## the heights are measured on the world's own floors. Written by tools/build_world_race.gd:
## the world itself (as an instance, so it changes with the world), an even floor just above its
## streets, walls, a fence of toy bricks wherever the world has none of its own, jump, slide.

const OVER := 0.02               ## the race's road lies this far above the world's streets
const FENCE_AT := 0.3            ## a brick's middle, metres outside the wall
const BRICK := Vector3(0.5, 0.62, 1.44)
const BRICK_EVERY := 1.5
const TRAIN_ROOM := 1.9          ## metres a brick keeps from the middle of a rail
const PAD_LIFT := 0.045         ## the town draws its streets that much above the floor
const SLIDE_HALF := 2.75

var world: Node3D                ## the world standing in the tree, for measuring
var _space: PhysicsDirectSpaceState3D
var _parts := ToyParts.new(0.35, 0.5)
var _cfg := {}

func build(cfg: Dictionary, p_world: Node3D) -> Error:
	world = p_world
	_cfg = cfg
	_space = world.get_world_3d().direct_space_state
	_least_gap = cfg.get("least_gap", _least_gap)
	if cfg.has("jump"):
		# The lip on a point of the racing line (every 4th slice), or the line rounds it off and nobody flies.
		cfg["jump"] = snappedf(cfg["jump"], STEP * 4.0) + 0.3
	var err := lay_out(cfg)
	if err != OK:
		return err
	_look_for_solids()
	var root := _new_track(cfg)
	var town := (load(cfg["world"]) as PackedScene).instantiate() as Node3D
	town.name = "World"
	root.add_child(town)
	town.owner = root
	_add_walls(root)
	_add_floor(root)
	_add_course(root)
	_put_up_fence(root)
	_add_gate(root, 0, "Gate")
	if cfg.has("slide"):
		_slide(root, cfg["slide"])
	if cfg.has("flight"):
		_flight(root, cfg["flight"])
	for s: float in cfg.get("flags", []):
		_garland(s)
	_find_crowd(root, cfg.get("crowd", []))
	for spec: Array in cfg.get("banners", []):
		_banner(spec[0], spec[1], spec[2])
	var things := _parts.build()
	things.name = "Course"
	ResourceSaver.save(things.mesh, "res://scenes/tracks/%s_course.res" % _id)
	things.mesh = load("res://scenes/tracks/%s_course.res" % _id)
	var extras := Node3D.new()
	extras.name = "Extras"
	root.add_child(extras)
	extras.owner = root
	extras.add_child(things)
	things.owner = root
	var curve := _racing_line()
	_add_line(root, curve)
	var stars := TrackKit.add_stars(root, curve, cfg["stars"])
	var pads := TrackKit.add_pads(root, curve, cfg["pads"], ROAD_Y, _bank_at_s)
	for pad: Node3D in root.get_node("BoostPads").get_children():
		pad.position.y += PAD_LIFT
	err = TrackBuildCommon.save_scene(root, _id)
	if err == OK:
		err = TrackBuildCommon.write_track_def(_id, cfg["name"], cfg["sort"], curve, cfg["laps"])
	print("track written: res://scenes/tracks/%s.tscn  stars=%d  pads=%d  triangles=%d  err=%d" % [_id, stars, pads, _parts.triangles, err])
	root.free()
	return ERR_INVALID_DATA if err == OK and _problems > 0 else err

func _new_track(_unused: Dictionary) -> Track:
	# Loaded late: it uses things that name autoloads.
	var root: Track = load("res://scripts/track/world_track.gd").new()
	root.name = "Track"
	root.half_width = HALF_WIDTH
	return root

func _keep_mesh(mesh: Mesh) -> Mesh:
	var path := "res://scenes/tracks/%s_road.res" % _id
	ResourceSaver.save(mesh, path)
	return load(path)

func _slice(s: float) -> int:
	return int(round(s / STEP))

# --- Heights: the world's own ----------------------------------------------------------------

## The world's floor near p (its height is a guess), or -INF.
func _surface(p: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.9, p + Vector3.DOWN * 2.6)
	while true:
		var hit := _space.intersect_ray(ray)
		if hit.is_empty():
			return -INF
		if (hit["collider"] as Node).is_in_group(&"drive"):
			return (hit["position"] as Vector3).y
		ray.exclude += [hit["rid"]]
	return -INF

func _profile(cfg: Dictionary, length: float) -> void:
	super(cfg, length)
	var floors := PackedFloat32Array()
	var tilts := PackedFloat32Array()      # left side higher: + (like _bank)
	floors.resize(_count)
	tilts.resize(_count)
	var guess := _base[0]
	for i in _count:
		# From where the floor was one step before: on top of a humpback bridge the given height is
		# too low, the ray would start inside the bridge and find the river bed.
		guess = guess if absf(guess - _base[i]) < 2.4 else _base[i]
		var middle := Vector3(_pos[i].x, guess, _pos[i].z)
		var left := _surface(middle - _right[i] * 2.6)
		var here := _surface(middle)
		var right := _surface(middle + _right[i] * 2.6)
		var y := maxf(here, (left + right) * 0.5)
		if y == -INF:
			y = maxf(left, right)
		if y == -INF:
			y = _base[i]
			if not _lift(i):
				_fault("s %.0f: no floor in the world near %s." % [i * STEP, middle])
				_problems += 1
		floors[i] = y
		guess = y
		tilts[i] = (left - right) / 5.2 if left > -INF and right > -INF else 0.0
	for i in _count:
		var sum := 0.0
		var lean := 0.0
		for k in range(-3, 4):
			sum += floors[posmod(i + k, _count)]
			lean += tilts[posmod(i + k, _count)]
		_h[i] = maxf(floors[i], sum / 7.0) + OVER - ROAD_Y + _h[i] - _base[i]
		_bank[i] = lean / 7.0
	if cfg.has("slide"):
		var slide: Dictionary = cfg["slide"]
		var i0 := _slice(slide["from"])
		var i1 := _slice(slide["to"])
		var up := float(slide["climb"])
		var crest := _h[i0] + float(slide["rise"])
		for i in range(i0, i1 + 1):
			var d := (i - i0) * STEP
			var flat := up + float(slide["flat"])
			if d < up:
				_h[i] = lerpf(_h[i0], crest, smoothstep(0.0, up, d))
			elif d < flat:
				_h[i] = crest
			else:
				var u := (d - flat) / ((i1 - i0) * STEP - flat)
				var n := float(slide["waves"])
				_h[i] = lerpf(crest, _h[i1], u - 0.86 * sin(TAU * n * u) / (TAU * n))
	if cfg.has("flight"):
		var flight: Dictionary = cfg["flight"]
		var i0 := _slice(flight["from"])
		var i1 := _slice(flight["to"])
		var from := _h[i0]
		var to := _h[i1]
		for i in range(i0, i1 + 1):
			_h[i] = _arc(from, to, flight["up"], float(i - i0) / (i1 - i0))
	for i in _count:
		# A rescued kart is set down on this line: it must never run inside a bridge.
		var top := _surface(Vector3(_pos[i].x, _h[i], _pos[i].z))
		if not _lift(i) and top - _h[i] > 0.5:
			_fault("s %.0f: the line is %.1f m inside the world's floor." % [i * STEP, top - _h[i]])
			_problems += 1
		_pos[i].y = _h[i]

## Height at u = 0..1 of a flight that rises `up` metres above its start.
static func _arc(from: float, to: float, up: float, u: float) -> float:
	var a := 2.0 * up + sqrt(4.0 * up * up + 4.0 * up * (from - to))
	return from + a * u - (a + from - to) * u * u

## Arrow boards only stand on the ground.
func _find_decks() -> void:
	super()
	for i in _count:
		if _h[i] > 0.7:
			_deck[i] = 1

# --- What stands in the way ------------------------------------------------------------------

func _look_for_solids() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(HALF_WIDTH * 2.0, 1.5, STEP)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	var last := {}
	for i in _count:
		if _lift(i):
			continue
		var ahead := (_pos[posmod(i + 1, _count)] - _pos[posmod(i - 1, _count)]).normalized()
		query.transform = Transform3D(Basis(-_right[i], Vector3.UP, ahead).orthonormalized(), _pos[i] + Vector3.UP * 1.05)
		for hit in _space.intersect_shape(query, 8):
			var body := hit["collider"] as CollisionObject3D
			var shape := body.shape_owner_get_owner(body.shape_find_owner(int(hit["shape"]))) as Node3D
			var key := "%s/%s" % [body.name, shape.name]
			if i - int(last.get(key, -100)) > 12:
				print("  s %.0f: in the way: %s at %s" % [i * STEP, key, shape.global_position.snappedf(0.1)])
			last[key] = i

# --- The course ------------------------------------------------------------------------------

## What is painted on the streets for the race: the start line, arrow boards, the jump.
func _add_course(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector2(0, 1)
	var plate := func(i: int) -> bool: return _ramp_from >= 0 and i >= _ramp_from and i < _land_to
	_ribbon(st, -HALF_WIDTH, 0.0, up, HALF_WIDTH, 0.0, up, func(i: int) -> Color:
		if not plate.call(i):
			return Color.TRANSPARENT
		if i <= _ramp_to:
			return C_RAMP if (i >> 1) % 2 == 0 else C_BLACK
		return Color("e3241b") if (i >> 1) % 2 == 0 else C_KERB_WHITE)
	# Indoors the road is a tape stuck on the floor: asphalt with white lines.
	if _cfg.has("tape"):
		var stuck := func(i: int) -> bool: return _cfg["tape"].any(func(part: Array) -> bool: return i * STEP >= part[0] and i * STEP < part[1]) and not plate.call(i)
		_ribbon(st, -HALF_WIDTH, 0.0, up, HALF_WIDTH, 0.0, up, func(i: int) -> Color: return Color("4a4c5a") if stuck.call(i) else Color.TRANSPARENT)
		_mat = MAT_LINE
		for side: float in [-1.0, 1.0]:
			_ribbon(st, side * (HALF_WIDTH - 0.3 - 0.09), 0.012, up, side * (HALF_WIDTH - 0.3 + 0.09), 0.012, up,
				func(i: int) -> Color: return C_KERB_WHITE if stuck.call(i) else Color.TRANSPARENT)
		_ribbon(st, -0.09, 0.012, up, 0.09, 0.012, up, func(i: int) -> Color: return C_KERB_WHITE if stuck.call(i) and i > 1 and i < _count - 1 and (i >> 1) % 3 != 2 else Color.TRANSPARENT)
	_mat = MAT_LINE
	var squares := int(round(2.0 * HALF_WIDTH / STEP))
	for row in 3:
		for col in squares:
			var d0 := -HALF_WIDTH + col * STEP
			var color := C_KERB_WHITE if (row + col) % 2 == 0 else C_BLACK
			var v: Array[Vector3] = [_at(row - 1, d0, 0.012), _at(row - 1, d0 + STEP, 0.012), _at(row, d0 + STEP, 0.012), _at(row, d0, 0.012)]
			_quad(st, v, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], color,
				[Vector2(d0, row * STEP), Vector2(d0 + STEP, row * STEP), Vector2(d0 + STEP, (row + 1) * STEP), Vector2(d0, (row + 1) * STEP)])
	_mat = MAT_PLAIN
	# The jump's sides, down to the street.
	for side: float in [-1.0, 1.0]:
		for i in _count:
			if not plate.call(i):
				continue
			var a := _at(i, side * HALF_WIDTH, 0.0)
			var b := _at(i + 1, side * HALF_WIDTH, 0.0)
			var n := _right[i] * side
			_quad(st, [a, Vector3(a.x, 0.0, a.z), Vector3(b.x, 0.0, b.z), b], [n, n, n, n], C_BLACK)
	_mat = -1
	_add_chevrons(st)
	st.index()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.85
	st.set_material(material)
	var road := MeshInstance3D.new()
	road.name = "Road"
	road.mesh = _keep_mesh(st.commit())
	root.add_child(road)
	road.owner = root

## Toy bricks along both sides, wherever there is ground for them and nothing of the world stands.
func _put_up_fence(root: Node3D) -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(BRICK.x - 0.08, BRICK.y, BRICK.z)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	var rails: Array[Curve3D] = []
	for node in world.find_children("*", "Node3D", true, false):
		if "rail" in node and node.get("rail") is Curve3D:
			rails.append(node.get("rail"))
	var places := PackedVector3Array()
	var turns := PackedFloat32Array()
	for side: float in [-1.0, 1.0]:
		var gone := BRICK_EVERY
		var number := 0
		for i in _count:
			var out := side * (HALF_WIDTH + FENCE_AT)
			var a := _at(i, out, 0.0)
			var b := _at(i + 1, out, 0.0)
			var way := a.distance_to(b)
			gone += way
			if gone < BRICK_EVERY:
				continue
			gone -= BRICK_EVERY
			number += 1
			if _lift(i) or _lift(i + 1) or _railed(i * STEP):
				continue
			var at := b.lerp(a, clampf(gone / maxf(way, 0.01), 0.0, 1.0))
			var ground := _surface(Vector3(at.x, _h[i], at.z))
			if ground == -INF or absf(ground - at.y) > 0.3 and not (_ramp_from >= 0 and i >= _ramp_from and i <= _land_to):
				continue
			if rails.any(func(rail: Curve3D) -> bool: return _flat(rail.get_closest_point(at), at) < TRAIN_ROOM and absf(at.y) < 2.0):
				continue
			var turn := atan2(b.x - a.x, b.z - a.z)
			query.transform = Transform3D(Basis(Vector3.UP, turn), Vector3(at.x, ground + BRICK.y * 0.5 + 0.12, at.z))
			if not _space.intersect_shape(query, 1).is_empty():
				continue
			places.append(Vector3(at.x, ground, at.z))
			turns.append(turn)
	root.set("fence", places)
	root.set("still", PackedStringArray(_cfg.get("still", [])))
	root.set("fence_look", _cfg.get("fence", 0))
	root.set("fence_turns", turns)
	print("fence: %d bricks" % places.size())

## A bridge with railings of its own ("railed": [[from, to], ...]).
func _railed(s: float) -> bool:
	return _cfg.get("railed", []).any(func(part: Array) -> bool: return s > part[0] and s < part[1])

# --- For the day of the race --------------------------------------------------------------------

const CLOTH: Array[Color] = [Color("e3241b"), Color("ffc21e"), Color("2fae4a"), Color("1f7fe0"), Color("ff7a12"), Color("9b4de0")]

## A string of pennants across the street between two striped poles.
func _garland(s: float) -> void:
	var i := _slice(s)
	var ends: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		var foot := _at(i, side * (HALF_WIDTH + 1.35), 0.0)
		var ground := _surface(foot)
		foot.y = ground if ground > -INF else foot.y
		for k in 6:
			_parts.cylinder(foot + Vector3(0, 0.5 + k, 0), 0.13, 0.13, 1.0, Color("f4f6fb") if k % 2 == 0 else CLOTH[int(s) % 6], Basis.IDENTITY, 10)
		_parts.ball(foot + Vector3(0, 6.1, 0), Vector3.ONE * 0.26, Color("ffc21e"))
		ends.append(foot + Vector3(0, 5.9, 0))
	var n := 13
	var last := ends[0]
	var ahead := (_pos[posmod(i + 1, _count)] - _pos[posmod(i - 1, _count)]).normalized()
	for k in range(1, n + 1):
		var u := float(k) / n
		var here := ends[0].lerp(ends[1], u) - Vector3(0, 1.1 * sin(PI * u), 0)
		_tube(last, here, 0.03, Color("f4f6fb"))
		var along := (here - last) * 0.42
		var mid := (last + here) * 0.5
		_parts.patch([mid - along, mid + along, mid + Vector3(0, -0.85, 0) + ahead * 0.06, mid + Vector3(0, -0.85, 0) + ahead * 0.06],
			[-ahead, -ahead, -ahead, -ahead], CLOTH[k % CLOTH.size()], true)
		last = here

## Where the spectators stand: [s, side, metres from the line, toy, height]. Whoever would stand in
## something moves along the street or further out; nobody stands on a road or in the river.
func _find_crowd(root: Node3D, rows: Array) -> void:
	var places := PackedVector4Array()
	var who := PackedStringArray()
	for row: Array in rows:
		var tall: float = row[4]
		var found := false
		for shift: Vector2 in [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 0), Vector2(0, 2), Vector2(6, 0), Vector2(-6, 0), Vector2(4, 2), Vector2(-4, 2), Vector2(9, 1), Vector2(-9, 1)]:
			var i := _slice(float(row[0]) + shift.x)
			var foot := _at(i, float(row[1]) * (float(row[2]) + shift.y), 0.0)
			if not _room_for(foot, tall * 0.42, places):
				continue
			foot.y = _surface(foot)
			var road := _pos[posmod(i - 6, _count)] - foot
			places.append(Vector4(foot.x, foot.y, foot.z, atan2(road.x, road.z)))
			who.append("%s:%.1f" % [row[3], tall])
			found = true
			break
		if not found:
			print("crowd: no room for the %s at s %.0f" % [row[3], row[0]])
	root.set("crowd", places)
	root.set("crowd_who", who)
	print("crowd: %d toys" % places.size())

## Free, dry, level ground for something `wide` metres in radius, away from the race and the others.
func _room_for(foot: Vector3, wide: float, others: PackedVector4Array) -> bool:
	var near := _surface(foot)
	if near == -INF or absf(near - foot.y) > 1.2:
		return false
	for k in 8:
		var y := _surface(foot + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * wide)
		if y == -INF or absf(y - near) > 0.35:
			return false
	for p in others:
		if Vector2(p.x - foot.x, p.z - foot.z).length() < 2.4:
			return false
	for i in _count:
		if absf(_pos[i].y - foot.y) < 4.0 and Vector2(_pos[i].x - foot.x, _pos[i].z - foot.z).length() < HALF_WIDTH + 1.0 + wide:
			return false
	var ball := SphereShape3D.new()
	ball.radius = wide
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = Vector3(foot.x, near + wide + 0.35, foot.z)
	return _space.intersect_shape(query, 1).is_empty()

## A brick tower with a flag beside the street: `side`, metres from the line.
func _banner(s: float, side: float, away: float) -> void:
	var i := _slice(s)
	var foot := _at(i, side * away, 0.0)
	var ground := _surface(foot)
	foot.y = ground if ground > -INF else foot.y
	var ahead := (_pos[posmod(i + 1, _count)] - _pos[posmod(i - 1, _count)]).normalized()
	var turned := Basis(_right[posmod(i, _count)], Vector3.UP, -ahead)
	for k in 4:
		var wide := 2.0 - (k / 2) * 0.5
		_parts.box(foot + Vector3(0, 0.45 + k * 0.9, 0), Vector3(wide, 0.88, wide), CLOTH[(k + int(s)) % 6], turned)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.4, 0.4]:
			_parts.cylinder(foot + turned * Vector3(x, 3.7, z), 0.2, 0.2, 0.2, CLOTH[(3 + int(s)) % 6], Basis.IDENTITY, 12)
	_parts.cylinder(foot + Vector3(0, 5.4, 0), 0.08, 0.08, 3.6, Color("f4f6fb"), Basis.IDENTITY, 8)
	# A chequered flag.
	for x in 5:
		for y in 4:
			var at := foot + Vector3(0, 7.0 - y * 0.34, 0) - ahead * (0.12 + x * 0.42)
			var wave := turned.x * 0.16
			_parts.patch([at + wave * sin(x * 1.3), at + wave * sin((x + 1) * 1.3) - ahead * 0.42, at + wave * sin((x + 1) * 1.3) - ahead * 0.42 - Vector3(0, 0.34, 0), at + wave * sin(x * 1.3) - Vector3(0, 0.34, 0)],
				[turned.x, turned.x, turned.x, turned.x], Color("f4f6fb") if (x + y) % 2 == 0 else Color("23242c"), true)

# --- The slide -------------------------------------------------------------------------------

## A wave slide for everybody (Track.tubes): a moving ramp up over the railing, then down in waves.
func _slide(track: Track, cfg: Dictionary) -> void:
	var i0 := _slice(cfg["from"])
	var i1 := _slice(cfg["to"])
	var way := PackedVector3Array()
	var leans := PackedVector3Array()
	for i in range(i0, i1 + 1):
		way.append(_at(i, 0.0, 0.0))
		leans.append((Vector3.UP + _right[i] * clampf(_curv[i] * 3.0, -0.3, 0.3)).normalized())
	var lengths := PackedFloat32Array([0.0])
	for k in range(1, way.size()):
		lengths.append(lengths[-1] + way[k].distance_to(way[k - 1]))
	var total := lengths[-1]
	var n := int(total / 0.5)
	var rail := PackedVector3Array()
	var ups := PackedVector3Array()
	var at := 0
	for k in n + 1:
		var d := total * k / n
		while at < way.size() - 2 and lengths[at + 1] < d:
			at += 1
		var u := clampf((d - lengths[at]) / maxf(lengths[at + 1] - lengths[at], 0.001), 0.0, 1.0)
		rail.append(way[at].lerp(way[at + 1], u))
		ups.append(leans[at].lerp(leans[at + 1], u).normalized())
	track.tubes = [{"from": cfg["from"], "to": cfg["to"], "side": 1.0, "grab": -99.0, "seconds": cfg["seconds"], "points": rail, "ups": ups,
		"top": float(cfg["climb"]) / total, "view": cfg["view"], "lift": true, "lanes": SLIDE_HALF - 1.1}]
	print("slide: %.0f m long, %.1f m down, %.0f m/s" % [total, rail[0].y - rail[-1].y, total / float(cfg["seconds"])])
	var yellow := Color("ffc21e")
	var climb := int(float(cfg["climb"]) / 0.5)
	# Each point's own frame, so the pieces join without a gap.
	var rights := PackedVector3Array()
	var normals := PackedVector3Array()
	for k in n + 1:
		var ahead := (rail[mini(k + 1, n)] - rail[maxi(k - 1, 0)]).normalized()
		rights.append(ahead.cross(ups[k]).normalized())
		normals.append(rights[k].cross(ahead).normalized())
	const GUTTER: Array[Vector2] = [Vector2(-SLIDE_HALF, 0.85), Vector2(-SLIDE_HALF + 0.22, 0.32), Vector2(-SLIDE_HALF + 0.8, 0.02),
		Vector2(SLIDE_HALF - 0.8, 0.02), Vector2(SLIDE_HALF - 0.22, 0.32), Vector2(SLIDE_HALF, 0.85)]
	for k in n:
		var color := (Color("3a3d4a") if k % 4 < 2 else Color("ff7a12")) if k < climb else (yellow if k % 12 < 6 else Color("ffd34d"))
		for e in GUTTER.size() - 1:
			var p := GUTTER[e]
			var q := GUTTER[e + 1]
			var level := e == 2
			var corners: Array[Vector3] = []
			var shades: Array[Vector3] = []
			for c: Array in [[k, p], [k + 1, p], [k + 1, q], [k, q]]:
				var at_k: int = c[0]
				var spot: Vector2 = c[1]
				corners.append(rail[at_k] + rights[at_k] * spot.x + normals[at_k] * spot.y)
				var tilt := 0.0 if absf(spot.x) < SLIDE_HALF - 0.5 else -signf(spot.x) * (0.55 if spot.y < 0.5 else 1.6)
				shades.append((normals[at_k] + rights[at_k] * tilt).normalized())
			_parts.patch(corners, shades, color if level else yellow, true)
		for side: float in [-1.0, 1.0]:
			_tube(rail[k] + rights[k] * side * SLIDE_HALF + normals[k] * 0.88, rail[k + 1] + rights[k + 1] * side * SLIDE_HALF + normals[k + 1] * 0.88,
				0.17, Color("e3241b"))
	_slide_gate(rail[0], rights[0])
	# Legs, where nothing of the race passes underneath.
	for k in range(climb + 2, n - 6, 9):
		var p := rail[k]
		if p.y < 2.4:
			break
		var across := (rail[k + 1] - p).cross(Vector3.UP).normalized()
		var foot := maxf(_surface(Vector3(p.x, 0.5, p.z)), 0.0)
		for side: float in [-1.0, 1.0]:
			_tube(p + across * side * (SLIDE_HALF - 0.2) - Vector3(0, 0.1, 0), Vector3(p.x, foot, p.z) + across * side * (SLIDE_HALF + 0.5), 0.2, Color("1f7fe0"))
			_parts.cylinder(Vector3(p.x, foot + 0.15, p.z) + across * side * (SLIDE_HALF + 0.5), 0.5, 0.6, 0.3, Color("1f7fe0"))
		_tube(p - across * (SLIDE_HALF - 0.1) - Vector3(0, 0.45, 0), p + across * (SLIDE_HALF - 0.1) - Vector3(0, 0.45, 0), 0.16, Color("1f7fe0"))

## A leap that everybody makes: a trampoline at its start, a somersault through three hoops that hang
## from balloons, and a soft landing on a mat between cushions.
func _flight(track: Track, cfg: Dictionary) -> void:
	var i0 := _slice(cfg["from"])
	var i1 := _slice(cfg["to"])
	const N := 60
	var rail := PackedVector3Array()
	var ups := PackedVector3Array()
	var from := _at(i0, 0.0, 0.0)
	var to := _at(i1, 0.0, 0.0)
	for k in N + 1:
		var u := float(k) / N
		var f := lerpf(i0, i1, u)
		var at := _at(int(f), 0.0, 0.0).lerp(_at(int(f) + 1, 0.0, 0.0), f - int(f))
		at.y = _arc(from.y, to.y, cfg["up"], u)
		rail.append(at)
		ups.append(Vector3.UP)
	track.tubes = [{"from": cfg["from"], "to": cfg["to"], "side": 1.0, "grab": -99.0, "seconds": cfg["seconds"], "points": rail, "ups": ups,
		"top": 0.3, "view": cfg["view"], "lift": true, "lanes": 1.7, "nose": 0.3, "flip": 1.0}]
	print("flight: %.0f m far, from %.1f m to %.1f m high" % [_flat(from, to), from.y, to.y])
	var ahead := (rail[1] - rail[0])
	ahead.y = 0.0
	ahead = ahead.normalized()
	# The trampoline: legs, springy black cloth, a fat blue rim.
	var spot := from - ahead * 2.0 + Vector3(0, 0.02, 0)
	_parts.cylinder(spot, 2.75, 2.75, 0.05, Color("23242c"), Basis.IDENTITY, 40)
	for k in 32:
		var a := k * TAU / 32.0
		var b := (k + 1) * TAU / 32.0
		_tube(spot + Vector3(cos(a), 0.03, sin(a)) * 3.0, spot + Vector3(cos(b), 0.03, sin(b)) * 3.0, 0.24, CLOTH[3] if k % 4 < 2 else Color("f4f6fb"))
	# The hoops.
	for k in 3:
		var u: float = [0.2, 0.46, 0.7][k]
		var j := int(u * N)
		var way := (rail[j + 1] - rail[j - 1]).normalized()
		var side := way.cross(Vector3.UP).normalized()
		var over := side.cross(way).normalized()
		var middle := rail[j] + Vector3(0, 0.6, 0)
		const R := 3.5
		for e in 40:
			var a := e * TAU / 40.0
			var b := (e + 1) * TAU / 40.0
			_tube(middle + (side * cos(a) + over * sin(a)) * R, middle + (side * cos(b) + over * sin(b)) * R, 0.19, CLOTH[[0, 1, 2][k]] if e % 4 < 2 else Color("f4f6fb"))
		for b in 3:
			var knot := middle + (side * sin((b - 1) * 0.7) + over * cos((b - 1) * 0.7)) * R
			var balloon := knot + side * (b - 1) * 1.1 + Vector3(0, 3.6 + 0.5 * (b % 2), 0)
			_tube(knot, balloon, 0.03, Color("f4f6fb"))
			_parts.ball(balloon + Vector3(0, 1.0, 0), Vector3(1.05, 1.25, 1.05), CLOTH[(k * 2 + b) % 6])
			_parts.cylinder(balloon - Vector3(0, 0.25, 0), 0.02, 0.22, 0.35, CLOTH[(k * 2 + b) % 6])
	# The mat, and cushions along it.
	var way_out := (rail[N] - rail[N - 1])
	way_out.y = 0.0
	way_out = way_out.normalized()
	var turned := Basis(way_out.cross(Vector3.UP), Vector3.UP, -way_out)
	for k in 4:
		_parts.box(to + way_out * (k * 2.6 - 4.4) + Vector3(0, 0.02, 0), Vector3(HALF_WIDTH * 2.0, 0.05, 2.56), CLOTH[3] if k % 2 == 0 else CLOTH[1], turned)

## The way in: two fat posts with balls, a banner with arrows pointing up and over.
func _slide_gate(at: Vector3, right: Vector3) -> void:
	var ahead := Vector3.UP.cross(right).normalized()
	var turned := Basis(right, Vector3.UP, right.cross(Vector3.UP))
	for side: float in [-1.0, 1.0]:
		var foot := at + right * side * (SLIDE_HALF + 0.75)
		for k in 5:
			_parts.cylinder(foot + Vector3(0, 0.55 + k * 1.1, 0), 0.42, 0.42, 1.1, Color("1f7fe0") if k % 2 == 0 else Color("f4f6fb"), Basis.IDENTITY, 18)
		_parts.ball(foot + Vector3(0, 6.0, 0), Vector3.ONE * 0.75, Color("ffc21e"))
	_parts.box(at + Vector3(0, 4.75, 0), Vector3(SLIDE_HALF * 2.0 + 1.0, 1.5, 0.35), Color("e3241b"), turned)
	for k in 3:
		var mid := at + right * (k - 1) * 1.7 + Vector3(0, 4.75, 0) - ahead * 0.2
		for side: float in [-1.0, 1.0]:
			_tube(mid + right * side * 0.5 + Vector3(0, -0.25, 0), mid + Vector3(0, 0.35, 0), 0.12, Color("ffffff"))

func _tube(a: Vector3, b: Vector3, r: float, color: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	_parts.cylinder((a + b) * 0.5, r, r, a.distance_to(b) + r * 0.3, color, Basis(x, y, x.cross(y)), 12)
