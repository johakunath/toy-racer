class_name RaceWeather extends Node3D
## What rain and night bring to a race besides light and sky (Atmosphere): the sound of the rain, and
## at night paper lanterns along the road, headlights, and a glow in the player's colour under his
## kart. Only for the eye and the ear: nothing here has a collider or touches a kart.

const SPACING := 17.0          ## metres of road between two lanterns, sides taking turns
const BESIDE := 0.55           ## metres outside the edge of the road (they stand in the barrier)
const STICK := 2.45            ## height of the stick
const LIGHT_REACH := 11.5
const PAPER: Array[Color] = [Color("ff3b2f"), Color("ffc21e"), Color("2f8bff"), Color("3fcf5a"), Color("ffe07a"), Color("ff8a1e")]
const WOOD := Color("8a5a34")
const DARK := Color("3a2a20")

var _track: Track
var _karts: Array[Kart] = []
var _players := {}             ## Kart -> the player's colour
var _headlights: Headlights
var _glows := {}               ## Kart -> OmniLight3D
var lanterns := 0              ## how many hang along the road (for the checks)

## `players`: the humans' karts and their colours.
func _init(track: Track, karts: Array[Kart], players: Dictionary) -> void:
	name = "RaceWeather"
	_track = track
	_karts = karts
	_players = players

func _ready() -> void:
	set_process(false)
	var air := _track.get_node_or_null("Atmosphere") as Atmosphere
	if air == null:
		return
	if Atmosphere.weather == Atmosphere.Weather.RAIN and air.falls() == WeatherFall.Kind.RAIN:
		loop_sound(self, "rain", -13.0)
	elif Atmosphere.weather == Atmosphere.Weather.NIGHT:
		if air.outdoors() and air.look != Atmosphere.Look.ALPINE:
			loop_sound(self, "crickets", -21.0)
		_headlights = Headlights.new()
		add_child(_headlights)
		for kart: Kart in _players:
			var glow := OmniLight3D.new()
			glow.light_color = _players[kart]
			glow.light_energy = 0.9
			glow.omni_range = 2.8
			glow.light_specular = 0.2
			add_child(glow)
			_glows[kart] = glow
		set_process(true)
		_hang_lanterns.call_deferred()

func _process(_delta: float) -> void:
	_headlights.follow(_karts)
	for kart: Kart in _glows:
		(_glows[kart] as OmniLight3D).global_position = kart.ground_position() + Vector3(0, 0.7, 0) - kart.forward() * 0.9

## The race is over and the karts are hidden: their lights go too.
func put_away_karts() -> void:
	set_process(false)
	if _headlights:
		_headlights.hide()
	for glow: OmniLight3D in _glows.values():
		glow.hide()

## A sound that goes on and on, everywhere (the open worlds use it too).
static func loop_sound(parent: Node, file: String, db: float) -> void:
	var stream := (load("res://assets/sfx/%s.wav" % file) as AudioStreamWAV).duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"Effects"
	player.volume_db = db
	player.autoplay = true
	parent.add_child(player)

# --- Lanterns ------------------------------------------------------------------------------

func _hang_lanterns() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var spots: Array[Array] = []
	for k in 6:
		spots.append([])
	var n := 0
	var ends := _track.finish_s + 30.0 if _track.finish_s > 0.0 else _track.length
	var s := SPACING * 0.5
	while s < ends:
		var side := 1.0 if n % 2 == 0 else -1.0
		var at := _place(s, side)
		if at == Vector3.INF:
			at = _place(s, -side)
		if at != Vector3.INF:
			var kind := n % 6
			var face := _track.pos_at(s - 13.0 if s > 13.0 or _track.finish_s <= 0.0 else 0.0) - at   # they look at the karts coming up
			spots[kind].append(Transform3D(Basis.looking_at(-Vector3(face.x, 0, face.z), Vector3.UP), at))
			var inward := (_track.pos_at(s) - at).normalized() * 0.9   # so it does not burn into what stands behind
			lantern_light(self, at + inward + Vector3(0, STICK + 0.4, 0), kind)
		n += 1
		s += SPACING
	lanterns = hang_up(self, spots)

## Draws the lanterns: `spots` has the places of each of the six kinds. Returns how many there are.
static func hang_up(parent: Node3D, spots: Array[Array]) -> int:
	var count := 0
	for kind in spots.size():
		if spots[kind].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = lantern(kind)
		many.instance_count = spots[kind].size()
		for i in spots[kind].size():
			many.set_instance_transform(i, spots[kind][i])
		count += many.instance_count
		var node := MultiMeshInstance3D.new()
		node.name = "Lanterns%d" % kind
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
	SmoothPlay.thin_lanterns(parent.get_tree())
	return count

## A free place in the barrier at s, or INF: not on another piece of road, in a side lane, in a
## looping or on the lift, and only where there is a barrier to stand in and no roof.
func _place(s: float, side: float) -> Vector3:
	if _track.on_lift(s):
		return Vector3.INF
	for fork in _track.forks:
		if float(fork["side"]) == side and s > float(fork["from"]) - 6.0 and s < float(fork["to"]) + 6.0:
			return Vector3.INF
	for ring in _track.loops:
		if absf(s - float(ring["at"])) < float(ring["radius"]) * 2.0 + 8.0:
			return Vector3.INF
	for tube in _track.tubes:
		for mouth: float in [tube["from"], tube["to"]]:
			if float(tube["side"]) == side and absf(s - mouth) < 14.0:
				return Vector3.INF
	var at := _track.pos_at(s) + _track.right_at(s) * side * (_track.half_width + BESIDE)
	for i in range(0, _track.count, 2):
		var other := _track.sample_pos(i)
		if absf(other.y - at.y) < 5.0 and Vector2(other.x - at.x, other.z - at.z).length() < _track.half_width + BESIDE * 0.6:
			return Vector3.INF
	var space := get_world_3d().direct_space_state
	var down := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at - Vector3(0, 0.6, 0), 1)
	var up := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at + Vector3(0, STICK + 1.6, 0), 1)
	if space.intersect_ray(down).is_empty() or not space.intersect_ray(up).is_empty():
		return Vector3.INF
	return at

static func lantern_light(parent: Node3D, at: Vector3, kind: int) -> void:
	var color: Color = [PAPER[0], PAPER[4], PAPER[2], PAPER[1], PAPER[3], PAPER[5]][kind]
	var light := OmniLight3D.new()
	light.light_color = color.lerp(Color(1.0, 0.8, 0.5), 0.45)
	light.light_energy = 4.6
	light.omni_range = LIGHT_REACH
	light.omni_attenuation = 0.65
	light.light_specular = 0.6
	light.distance_fade_enabled = true
	light.distance_fade_begin = 46.0
	light.distance_fade_length = 18.0
	light.position = at
	light.add_to_group(&"lantern_light")
	parent.add_child(light)

## Six paper lanterns as children carry them in November: two round ones, moon, star, sun, balloon.
static func lantern(kind: int) -> Mesh:
	var parts := ToyParts.new()
	parts.cylinder(Vector3(0, STICK * 0.5 - 0.15, 0), 0.045, 0.06, STICK + 0.3, WOOD, Basis.IDENTITY, 8)
	var c := Vector3(0, STICK + 0.55, 0)
	match kind:
		0, 2, 4:   # a paper ball with folds, two colours in turn
			var line := PackedVector2Array()
			for j in 25:
				var u := j / 24.0
				var a := lerpf(-PI * 0.44, PI * 0.44, u)
				line.append(Vector2(cos(a) * 0.56 * (1.0 + (0.035 if j % 2 == 0 else -0.035)), sin(a) * 0.52))
			var two: Array[Color] = [PAPER[kind if kind < 4 else 3], PAPER[4 if kind < 4 else 1]]
			parts.turned(c, line, two, 8)
			for y: float in [-0.53, 0.53]:
				parts.cylinder(c + Vector3(0, y, 0), 0.15, 0.17, 0.09, DARK, Basis.IDENTITY, 10)
			_face(parts, c + Vector3(0, 0.02, 0.555), 0.8)
		1:         # a crescent moon
			var moon := PackedVector2Array()
			for j in 17:
				var a := lerpf(deg_to_rad(52), deg_to_rad(308), j / 16.0)
				moon.append(Vector2(cos(a), sin(a)) * 0.66)
			for j in 13:
				var a := lerpf(deg_to_rad(-66), deg_to_rad(66), j / 12.0)
				moon.append(Vector2(0.56 - cos(a) * 0.42 - 0.02, sin(a) * 0.55))
			_slab(parts, c, moon, 0.24, PAPER[4])
			parts.ball(c + Vector3(-0.3, 0.12, 0.13), Vector3(0.06, 0.07, 0.03), DARK, Basis.IDENTITY, 0)
			parts.ball(c + Vector3(-0.27, -0.14, 0.13), Vector3(0.12, 0.025, 0.03), DARK, Basis(Vector3.BACK, 0.35), 0)
		3:         # a star
			_slab(parts, c, _rays(5, 0.74, 0.36), 0.26, PAPER[1])
			_face(parts, c + Vector3(0, 0, 0.135), 0.75)
		5:         # the sun: rays behind a round face
			_slab(parts, c - Vector3(0, 0, 0.03), _rays(12, 0.74, 0.5), 0.12, PAPER[0])
			_slab(parts, c, _rays(20, 0.47, 0.47), 0.26, PAPER[1])
			_face(parts, c + Vector3(0, 0, 0.135), 0.9)
	var node := parts.build(false)
	var mesh := node.mesh as ArrayMesh
	node.free()
	for i in mesh.get_surface_count():
		var color := (mesh.surface_get_material(i) as StandardMaterial3D).albedo_color
		if color != WOOD and color != DARK:
			var paper := StandardMaterial3D.new()
			paper.albedo_color = color
			paper.roughness = 0.9
			paper.emission_enabled = true
			paper.emission = color
			paper.emission_energy_multiplier = 1.7
			mesh.surface_set_material(i, paper)
	return mesh

static func _rays(points: int, far: float, near: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in points * 2:
		var a := PI * 0.5 + PI * j / points
		out.append(Vector2(cos(a), sin(a)) * (far if j % 2 == 0 else near))
	return out

## Two eyes and a smile.
static func _face(parts: ToyParts, at: Vector3, size: float) -> void:
	for x: float in [-0.13, 0.13]:
		parts.ball(at + Vector3(x, 0.08, 0) * size, Vector3(0.045, 0.06, 0.03) * size, DARK, Basis.IDENTITY, 0)
	for k in 5:
		var a := lerpf(-PI * 0.82, -PI * 0.18, k / 4.0)
		parts.ball(at + Vector3(cos(a) * 0.15, sin(a) * 0.13 + 0.02, 0) * size, Vector3(0.03, 0.03, 0.025) * size, DARK, Basis.IDENTITY, 0)

## A flat paper shape `deep` thick, seen from +Z.
static func _slab(parts: ToyParts, at: Vector3, outline: PackedVector2Array, deep: float, color: Color) -> void:
	var picks := Geometry2D.triangulate_polygon(outline)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	for front: float in [1.0, -1.0]:
		var base := points.size()
		for p in outline:
			points.append(at + Vector3(p.x, p.y, front * deep * 0.5))
			normals.append(Vector3(0, 0, front))
		for k in range(0, picks.size(), 3):
			var a := outline[picks[k + 1]] - outline[picks[k]]
			var b := outline[picks[k + 2]] - outline[picks[k]]
			var clockwise := a.cross(b) < 0.0
			var flip := clockwise != (front > 0.0)
			order.append_array([base + picks[k], base + picks[k + (2 if flip else 1)], base + picks[k + (1 if flip else 2)]])
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	parts.add(arrays, Transform3D.IDENTITY, color)
	for k in outline.size():
		var p := outline[k]
		var q := outline[(k + 1) % outline.size()]
		var out := Vector3(q.y - p.y, p.x - q.x, 0).normalized()
		if Geometry2D.is_point_in_polygon((p + q) * 0.5 + Vector2(out.x, out.y) * 0.004, outline):
			out = -out
		var half := Vector3(0, 0, deep * 0.5)
		parts.patch([at + Vector3(p.x, p.y, 0) - half, at + Vector3(q.x, q.y, 0) - half, at + Vector3(q.x, q.y, 0) + half, at + Vector3(p.x, p.y, 0) + half] as Array[Vector3],
			[out, out, out, out] as Array[Vector3], color)
