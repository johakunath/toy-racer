class_name FloorPlay extends Node3D
## What the floor of the "Kinderzimmer" does when a kart drives over it: the big piano plays a note
## per key, the dominoes fall one after the other (and stand up again by themselves), and the paint
## pots colour the tyres, so the karts paint tracks on the sheet and everywhere else.
## The still things come from tools/kids_room.gd. Only to look at and to listen to: no colliders,
## nothing built in the headless checks.

@export var piano := Rect2()                   ## the white keys on the ground (x, z)
@export var keys := 14
@export var dominoes := PackedVector2Array()   ## corners of their line
@export var paper := Rect2()
@export var paints := PackedVector3Array()
@export var paint_colors := PackedColorArray()

const SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11]
const KEY_COLORS: Array[Color] = [Color("ff4a3d"), Color("ff8a1e"), Color("ffd21e"), Color("4fc84a"), Color("2fb8e8"), Color("5a7af0"), Color("c05af0")]
const GLOW_SECONDS := 0.9
const GAP := 1.3                 ## metres between two dominoes
const TALL := 2.5
const CHAIN := 15.0              ## dominoes per second
const LIE := 1.18                ## radians: how far one leans when it lies on the next
const REST_SECONDS := 6.0
const RISING := -100.0           ## in _hit: this one is standing up again
const PAINT_WAY := 75.0          ## metres until the tyres are clean again
const PAINT_STEP := 0.42
const MARKS := 1600
const HALF_TRACK := 0.72         ## from the middle of the kart to its wheels

var _time := 0.0
var _karts: Array[Node3D] = []
var _scan_wait := 0.0
var _rng := RandomNumberGenerator.new()

var _glow: Array[StandardMaterial3D] = []
var _glowing := PackedFloat32Array()
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0
var _on_key := {}                ## kart -> the key it is on
var _notes: Array[MeshInstance3D] = []
var _note_age := PackedFloat32Array()
var _note := 0

var _multi: MultiMesh
var _at := PackedVector3Array()
var _yaw := PackedFloat32Array()
var _lean := PackedFloat32Array()     ## how far each has tipped, radians (signed: along the line or back)
var _hit := PackedFloat32Array()      ## when it is hit (INF = stands)
var _way := PackedFloat32Array()      ## +1 falls along the line, -1 back
var _ends_at := INF                   ## when the last one lies
var _stand_from := INF
var _popped := false
var _clacks: Array[AudioStreamPlayer3D] = []
var _clack := 0

var _marks: MultiMesh
var _next_mark := 0
var _tyres := {}                 ## kart -> {"color", "left", "last"}
var _splat: AudioStreamPlayer3D

func _ready() -> void:
	set_process(false)
	if Surf.unseen():
		return
	_rng.seed = 9
	_make_piano()
	_make_dominoes()
	_make_marks()
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	_scan_wait -= delta
	if _scan_wait <= 0.0:
		_scan_wait = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		var at: Vector3 = kart.call("ground_position")
		_touch_keys(kart, at)
		_touch_dominoes(at)
		_paint(kart, at)
	_fade_keys(delta)
	_tip(delta)

# --- The piano -------------------------------------------------------------------------------------

func _make_piano() -> void:
	var wide := piano.size.x / keys
	var quad := PlaneMesh.new()
	quad.size = Vector2(wide - 0.12, piano.size.y)
	for k in keys:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(KEY_COLORS[k % 7], 0.0)
		var plate := MeshInstance3D.new()
		plate.mesh = quad
		plate.material_override = mat
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plate.position = Vector3(piano.position.x + (k + 0.5) * wide, 0.026, piano.get_center().y)
		plate.add_to_group(SurfaceLook.KEEP_GROUP)
		add_child(plate)
		_glow.append(mat)
		_glowing.append(0.0)
	var sound: AudioStream = load("res://assets/sfx/piano.wav")
	for k in 6:
		var voice := AudioStreamPlayer.new()
		voice.stream = sound
		voice.bus = &"Effects"
		voice.volume_db = -5.0
		add_child(voice)
		_voices.append(voice)
	for k in 10:
		var parts := ToyParts.new(0.3, 0.6)
		var color := KEY_COLORS[k % 7]
		parts.ball(Vector3.ZERO, Vector3(0.42, 0.32, 0.3), color, Basis(Vector3.BACK, 0.35))
		parts.cylinder(Vector3(0.36, 0.85, 0), 0.07, 0.07, 1.7, color)
		parts.box(Vector3(0.62, 1.5, 0), Vector3(0.6, 0.26, 0.12), color, Basis(Vector3.BACK, -0.5))
		var note := parts.build(false)
		note.visible = false
		add_child(note)
		_notes.append(note)
		_note_age.append(9.0)

func _touch_keys(kart: Node3D, at: Vector3) -> void:
	var key := -1
	if at.y < 0.7 and piano.has_point(Vector2(at.x, at.z)):
		key = clampi(int((at.x - piano.position.x) / piano.size.x * keys), 0, keys - 1)
	if key == int(_on_key.get(kart, -1)):
		return
	_on_key[kart] = key
	if key >= 0:
		press(key)

func press(key: int) -> void:
	_glowing[key] = GLOW_SECONDS
	var voice := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	@warning_ignore("integer_division")
	voice.pitch_scale = pow(2.0, (SCALE[key % 7] + 12 * (key / 7)) / 12.0)
	voice.play()
	var note := _notes[_note]
	_note_age[_note] = 0.0
	note.position = Vector3(piano.position.x + (key + 0.5) * piano.size.x / keys, 0.6, piano.position.y + 1.0)
	_note = (_note + 1) % _notes.size()

func _fade_keys(delta: float) -> void:
	for k in _glowing.size():
		if _glowing[k] > 0.0:
			_glowing[k] = maxf(_glowing[k] - delta, 0.0)
			_glow[k].albedo_color.a = 0.9 * smoothstep(0.0, 0.6, _glowing[k])
	for k in _notes.size():
		var u := _note_age[k] / 1.7
		_note_age[k] += delta
		_notes[k].visible = u < 1.0
		if u < 1.0:
			_notes[k].position += Vector3(sin(_time * 3.0 + k) * 0.7, 2.6, -0.5) * delta
			_notes[k].scale = Vector3.ONE * (0.2 + 0.65 * smoothstep(0.0, 0.2, u)) * smoothstep(1.0, 0.7, u)
			_notes[k].rotation.y = sin(_time * 2.0 + k) * 0.5

# --- Dominoes ----------------------------------------------------------------------------------------

func _make_dominoes() -> void:
	if dominoes.size() < 2:
		return
	# A smooth line through the corners, one domino every GAP metres.
	var curve := Curve2D.new()
	for k in dominoes.size():
		var handle := (dominoes[mini(k + 1, dominoes.size() - 1)] - dominoes[maxi(k - 1, 0)]) / 5.0
		curve.add_point(dominoes[k], -handle, handle)
	var length := curve.get_baked_length()
	var n := int(length / GAP)
	for k in n:
		var p := curve.sample_baked(k * GAP)
		var q := curve.sample_baked(minf(k * GAP + 0.2, length))
		var d := (q - p).normalized()
		_at.append(Vector3(p.x, 0, p.y))
		_yaw.append(atan2(d.x, d.y))
		_lean.append(0.0)
		_hit.append(INF)
		_way.append(1.0)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _lifted(BevelBox.arrays(Vector3(1.35, TALL, 0.42), 0.09, 2), Vector3(0, TALL * 0.5, 0)))
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.35
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.6
	mesh.surface_set_material(0, paint)
	var dots := ToyParts.new(0.4, 0.4)
	for side: float in [-1.0, 1.0]:
		dots.box(Vector3(0, TALL * 0.5, side * 0.215), Vector3(1.0, 0.07, 0.02), Color("fffaf0"))
		for spot: Vector2 in [Vector2(-0.32, 0.42), Vector2(0.32, 0.9), Vector2(0.0, 0.66), Vector2(-0.32, 1.62), Vector2(0.32, 1.62), Vector2(-0.32, 2.1), Vector2(0.32, 2.1)]:
			dots.cylinder(Vector3(spot.x, spot.y, side * 0.215), 0.15, 0.15, 0.02, Color("fffaf0"), Basis(Vector3.RIGHT, PI * 0.5), 12)
	var white := dots.build().mesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, white.surface_get_arrays(0))
	mesh.surface_set_material(1, ToyParts.material(Color("fffaf0"), 0.4, 0.4))
	_multi = MultiMesh.new()
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_colors = true
	_multi.mesh = mesh
	_multi.instance_count = n
	for k in n:
		_multi.set_instance_color(k, KEY_COLORS[k % 7])
		_set_domino(k)
	var node := MultiMeshInstance3D.new()
	node.name = "Dominoes"
	node.multimesh = _multi
	node.add_to_group(SurfaceLook.KEEP_GROUP)
	add_child(node)
	for k in 5:
		var clack := AudioStreamPlayer3D.new()
		clack.stream = load("res://assets/sfx/click.wav")
		clack.bus = &"Effects"
		clack.unit_size = 14.0
		clack.max_distance = 60.0
		add_child(clack)
		_clacks.append(clack)

static func _lifted(arrays: Array, by: Vector3) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k in points.size():
		points[k] += by
	arrays[Mesh.ARRAY_VERTEX] = points
	return arrays

## Tipped over its lower edge, the way it falls.
func _set_domino(k: int) -> void:
	var turn := Basis(Vector3.UP, _yaw[k])
	var lean := _lean[k]
	var edge := Vector3(0, 0, 0.21 * signf(lean))
	var tilt := Basis(Vector3.RIGHT, lean)
	_multi.set_instance_transform(k, Transform3D(turn * tilt, _at[k] + turn * (edge - tilt * edge)))

func _touch_dominoes(at: Vector3) -> void:
	if at.y > 1.0 or _at.is_empty() or _ends_at < INF:
		return
	for k in _at.size():
		if absf(_lean[k]) < 0.2 and Vector2(_at[k].x - at.x, _at[k].z - at.z).length_squared() < 2.6:
			_start_chain(k)
			return

func _start_chain(from: int) -> void:
	for k in _at.size():
		_hit[k] = _time + absi(k - from) / CHAIN
		_way[k] = 1.0 if k >= from else -1.0
	_ends_at = _time + maxi(from, _at.size() - 1 - from) / CHAIN + 0.5
	_popped = false

func _tip(delta: float) -> void:
	if _ends_at == INF:
		return
	for k in _at.size():
		if _hit[k] == INF or _hit[k] == RISING or _time < _hit[k]:
			continue
		var before := _lean[k]
		var last := (_way[k] > 0.0 and k == _at.size() - 1) or (_way[k] < 0.0 and k == 0)
		var lie := 1.5 if last else LIE
		var u := clampf((_time - _hit[k]) / 0.32, 0.0, 1.0)
		_lean[k] = _way[k] * lie * u * u
		if before == 0.0 and k % 2 == 0:
			var clack := _clacks[_clack]
			_clack = (_clack + 1) % _clacks.size()
			clack.position = _at[k] + Vector3.UP
			clack.pitch_scale = 0.8 + 0.5 * float(k) / _at.size()
			clack.play()
		if _lean[k] != before:
			_set_domino(k)
	if not _popped and _time > _hit[_at.size() - 1] + 0.3:
		_popped = true
		var room := get_parent().get_node_or_null("RoomLife")
		if room:
			room.call("pop_jack", 4.0)
	if _time < _ends_at + REST_SECONDS:
		return
	# One after the other they stand up again; one that a kart stands on waits.
	var all := true
	for k in _at.size():
		var turn_of := _ends_at + REST_SECONDS + k * 0.05
		if _hit[k] == INF:
			continue
		if _time < turn_of or _somebody_at(_at[k]):
			all = false
			continue
		_lean[k] = move_toward(_lean[k], 0.0, delta * 4.0)
		_set_domino(k)
		if _lean[k] == 0.0:
			_hit[k] = INF
		else:
			_hit[k] = RISING
			all = false
	if all:
		_ends_at = INF

## For the checks: one stone is pushed; do all fall, and do all stand again half a minute later?
func domino_drill() -> bool:
	if _at.is_empty():
		_make_dominoes()
	_karts.clear()   # nobody drives on in this drill: a kart standing there would keep them down for ever
	_start_chain(_at.size() / 3)
	var down := _ends_at
	var fell := 0
	for step in 60 * 30:
		_time += 1.0 / 60.0
		_tip(1.0 / 60.0)
		if fell == 0 and _time >= down:
			for k in _at.size():
				fell += 1 if absf(_lean[k]) > 1.0 else 0
	var stand := _ends_at == INF
	for k in _at.size():
		stand = stand and _lean[k] == 0.0
	print("SMOKE   dominoes: %d of %d fell, all stand again: %s" % [fell, _at.size(), stand])
	return stand and fell == _at.size()

func _somebody_at(p: Vector3) -> bool:
	for kart in _karts:
		if is_instance_valid(kart) and (kart.call("ground_position") as Vector3).distance_squared_to(p) < 9.0:
			return true
	return false

# --- Paint ---------------------------------------------------------------------------------------------

func _make_marks() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.44, 0.62)
	_marks = MultiMesh.new()
	_marks.transform_format = MultiMesh.TRANSFORM_3D
	_marks.use_colors = true
	_marks.mesh = quad
	_marks.instance_count = MARKS
	for k in MARKS:
		_marks.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -5, 0)))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.35
	var node := MultiMeshInstance3D.new()
	node.name = "Marks"
	node.multimesh = _marks
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-60, -1, -60), Vector3(120, 4, 120))
	node.add_to_group(SurfaceLook.KEEP_GROUP)
	add_child(node)
	_splat = AudioStreamPlayer3D.new()
	_splat.stream = load("res://assets/sfx/splash.wav")
	_splat.bus = &"Effects"
	_splat.unit_size = 10.0
	_splat.volume_db = -6.0
	_splat.pitch_scale = 1.7
	add_child(_splat)

func _paint(kart: Node3D, at: Vector3) -> void:
	if at.y > 0.6:
		return
	for k in paints.size():
		if Vector2(paints[k].x - at.x, paints[k].z - at.z).length_squared() < 3.6:
			var tyres: Dictionary = _tyres.get(kart, {})
			if tyres.is_empty() or tyres["color"] != paint_colors[k] or float(tyres["left"]) < PAINT_WAY - 8.0:
				_splash(paints[k], paint_colors[k])
			_tyres[kart] = {"color": paint_colors[k], "left": PAINT_WAY, "last": at if tyres.is_empty() else tyres["last"]}
	if not _tyres.has(kart):
		return
	var tyre: Dictionary = _tyres[kart]
	var way: Vector3 = at - (tyre["last"] as Vector3)
	way.y = 0.0
	if way.length() < PAINT_STEP:
		return
	tyre["last"] = at
	if way.length() > 3.0 or piano.grow(1.0).has_point(Vector2(at.x, at.z)):
		return   # put somewhere else, or on the keys
	tyre["left"] = float(tyre["left"]) - way.length()
	if float(tyre["left"]) <= 0.0:
		_tyres.erase(kart)
		return
	var color: Color = tyre["color"]
	color.a = 0.95 * smoothstep(0.0, 1.0, float(tyre["left"]) / PAINT_WAY)
	var turn := Basis(Vector3.UP, atan2(way.x, way.z))
	for side: float in [-1.0, 1.0]:
		var y := 0.054 + 0.00002 * (_next_mark % 200)
		_marks.set_instance_transform(_next_mark, Transform3D(turn, Vector3(at.x, y, at.z) + turn * Vector3(side * HALF_TRACK, 0, 0)))
		_marks.set_instance_color(_next_mark, color)
		_next_mark = (_next_mark + 1) % MARKS

## Drops of paint fly up round the kart.
func _splash(at: Vector3, color: Color) -> void:
	_splat.position = at
	_splat.play()
	for k in 14:
		var drop := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = _rng.randf_range(0.1, 0.24)
		ball.height = ball.radius * 2.0
		ball.radial_segments = 10
		ball.rings = 6
		drop.mesh = ball
		drop.material_override = ToyParts.material(color, 0.3, 0.5)
		add_child(drop)
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 14.0) * _rng.randf_range(1.6, 3.4)
		var up := _rng.randf_range(1.6, 3.2)
		var tween := create_tween()
		tween.tween_method(func(u: float) -> void: drop.position = at + out * u + Vector3.UP * (0.3 + up * 4.0 * u * (1.0 - u)), 0.0, 1.0, _rng.randf_range(0.55, 0.8))
		tween.tween_callback(drop.queue_free)
