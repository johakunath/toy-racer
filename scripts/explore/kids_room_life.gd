class_name KidsRoomLife extends Node3D
## What lives in the "Kinderzimmer" (the still room comes from tools/kids_room.gd): the mushroom
## lamp with its switch on the floor (drive over it: dark, the stars glow, the karts have
## headlights; again: light), the friendly monster and the dust bunnies under the bed, little cars
## on the play rug that let everybody pass, marbles on their run, a mobile over the rug.
## At bedtime it stays dark and the lamp glows. No colliders; the headless checks do without it.

@export var monster := Transform3D()
@export var cave := Vector3.ZERO               ## the light under the bed
@export var dust := PackedVector3Array()       ## where the dust bunnies live
@export var lamp := Vector3.ZERO               ## foot of the shade
@export var switch_at := Vector3.ZERO
@export var marble_line := PackedVector3Array()
@export var marble_lift := Vector2.ZERO        ## x, z of the lift
@export var street := PackedVector2Array()     ## the closed street on the rug
@export var house_lights := PackedVector3Array()
@export var mobile := Vector3.ZERO
@export var blind := Vector3.ZERO              ## upper edge of the window, middle

const ROOM_LO := Vector3(-44, 0, -52)
const ROOM_HI := Vector3(44, 66, 52)
const SWITCH_REACH := 2.7
const DARK_SECONDS := 50.0       ## then the light comes back by itself
const SUN_LEFT := 0.06           ## what is left of the daylight in the dark
const AIR_LEFT := 0.3
const CAR_SPEED := 4.4
const CAR_COLORS: Array[Color] = [Color("e3241b"), Color("ffc21e"), Color("2f7fe8"), Color("2fb84a"), Color("ff7ab8")]
const LANE := 1.3
const STAR_GLOW := Color("d8ff9a")

var _time := 0.0
var _karts: Array[Node3D] = []
var _spots: Array[Vector3] = []
var _scan_wait := 0.0
var _rng := RandomNumberGenerator.new()

var _dark := false
var _dark_for := 0.0
var _asleep := false
var _on_switch := false
var _suns: Array[DirectionalLight3D] = []
var _sun_energy := PackedFloat32Array()
var _env: Environment
var _air := Vector2.ONE               ## ambient energy, background energy by day
var _mirror: ReflectionProbe
var _mirror_by_day := 1.0
var _night := 0.0                     ## 0 = day, 1 = dark
var _tween: Tween
var _shade_mat: StandardMaterial3D
var _lamp_light: OmniLight3D
var _star_mat: StandardMaterial3D
var _button: StandardMaterial3D
var _roller: Node3D
var _house: Array[OmniLight3D] = []
var _beams := {}                      ## kart -> SpotLight3D
var _click: AudioStreamPlayer3D

var _monster: Node3D
var _arm: Node3D
var _hello := 0.0
var _met := -99.0
var _giggle: AudioStreamPlayer3D
var _bunnies: Array[Dictionary] = []

var _cars: Array[Dictionary] = []
var _way := PackedFloat32Array()      ## metres along the street at each of its points
var _marbles: Array[MeshInstance3D] = []
var _marble_way: Curve3D
var _marble_long := 1.0
var _marble_down := 0.0
var _mobile: Node3D

func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	add_to_group(&"bedtime")
	_rng.seed = 31
	_make_lamp()
	_make_stars()
	_make_blind()
	_make_monster()
	_make_bunnies()
	_make_cars()
	_make_marbles()
	_make_mobile()
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	_scan_wait -= delta
	if _scan_wait <= 0.0:
		_scan_wait = 1.0
		_karts.clear()
		for node in get_tree().root.find_children("*", "Kart", true, false):
			_karts.append(node as Node3D)
	_spots.clear()
	for kart in _karts:
		if is_instance_valid(kart):
			_spots.append(kart.call("ground_position"))
	_watch_switch(delta)
	_aim_beams()
	_greet(delta)
	_scurry(delta)
	_drive_cars(delta)
	_roll_marbles()
	_mobile.rotation.y = _time * 0.16
	for k in _mobile.get_child_count():
		(_mobile.get_child(k) as Node3D).position.y += sin(_time * 0.9 + k * 1.3) * 0.12 * delta

func _nearest(to: Vector3) -> float:
	var best := INF
	for p in _spots:
		best = minf(best, p.distance_to(to))
	return best

func _light(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.2
	add_child(light)
	return light

func _sound(file: String, at: Vector3, db: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://assets/sfx/%s.wav" % file)
	player.bus = &"Effects"
	player.unit_size = 14.0
	player.max_distance = 70.0
	player.volume_db = db
	player.position = at
	add_child(player)
	return player

func _keep(node: Node3D) -> void:
	node.add_to_group(SurfaceLook.KEEP_GROUP)

# --- Lamp, switch, dark and light ----------------------------------------------------------------------

func _make_lamp() -> void:
	_shade_mat = StandardMaterial3D.new()
	_shade_mat.albedo_color = Color("ff5a48")
	_shade_mat.emission_enabled = true
	_shade_mat.emission = Color("ff6a3a")
	_shade_mat.emission_energy_multiplier = 0.5
	_shade_mat.roughness = 0.4
	var cap := SphereMesh.new()
	cap.radius = 3.6
	cap.height = 3.9
	cap.is_hemisphere = true
	cap.radial_segments = 44
	cap.rings = 14
	var shade := MeshInstance3D.new()
	shade.mesh = cap
	shade.material_override = _shade_mat
	shade.position = lamp
	_keep(shade)
	add_child(shade)
	var dots := ToyParts.new(0.4, 0.2)
	for spot: Array in [[0.3, 0.5, 0.62], [1.5, 0.85, 0.5], [2.5, 0.35, 0.55], [3.6, 0.7, 0.7], [4.7, 0.4, 0.5], [5.6, 0.8, 0.6], [0.9, 0.12, 0.4], [3.1, 0.1, 0.4], [5.1, 0.1, 0.42]]:
		var up := float(spot[1]) * PI * 0.5
		var d := Vector3(cos(up) * cos(spot[0]), sin(up) * 1.08, cos(up) * sin(spot[0]))
		var turn := Basis(Quaternion(Vector3.UP, d.normalized()))
		dots.ball(lamp + d * 3.58, Vector3(spot[2], 0.12, spot[2]), Color("fff8e8"), turn)
	dots.cylinder(lamp + Vector3(0, 0.04, 0), 3.5, 3.5, 0.1, Color("ffe6b8"), Basis.IDENTITY, 40)
	add_child(dots.build())
	_lamp_light = _light(lamp + Vector3(2.4, 1.0, -2.4), Color(1.0, 0.68, 0.4), 0.8, 46.0)
	_button = StandardMaterial3D.new()
	_button.albedo_color = Color("fff3c8")
	_button.emission_enabled = true
	_button.emission = Color("ffe08a")
	_button.emission_energy_multiplier = 0.6
	var parts := ToyParts.new()
	parts.cylinder(Vector3.ZERO, 1.7, 1.8, 0.06, Color.WHITE, Basis.IDENTITY, 36)
	var disc := parts.build(false)
	disc.material_override = _button
	disc.position = switch_at + Vector3(0, 0.08, 0)
	_keep(disc)
	add_child(disc)
	# A moon on the switch says what it does.
	var moon := PackedVector3Array()
	for k in 13:
		var a := lerpf(-1.9, 1.9, k / 12.0)
		moon.append(Vector3(sin(a) * 1.0, 0, -cos(a) * 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 12:
		var inner0 := Vector3(moon[k].x * 0.78, 0, moon[k].z * 0.5 + 0.42)
		var inner1 := Vector3(moon[k + 1].x * 0.78, 0, moon[k + 1].z * 0.5 + 0.42)
		for v: Vector3 in [moon[k], inner0, moon[k + 1], moon[k + 1], inner0, inner1]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var sign_mat := ToyParts.material(Color("2f4fc0"), 0.6).duplicate() as StandardMaterial3D
	sign_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var picture := MeshInstance3D.new()
	picture.mesh = st.commit()
	picture.material_override = sign_mat
	picture.position = switch_at + Vector3(0, 0.12, 0)
	picture.rotation.y = -0.5
	_keep(picture)
	add_child(picture)
	for p in house_lights:
		_house.append(_light(p, Color(1.0, 0.82, 0.55), 1.1, 11.0))
		var bulb := ToyParts.new()
		bulb.ball(p, Vector3.ONE * 0.45, Color("fff0c0"))
		var glow := bulb.build(false)
		glow.material_override = _glow_mat(Color("ffe6a8"), 2.2)
		_keep(glow)
		add_child(glow)
	_light(cave, Color(0.72, 0.5, 1.0), 1.5, 22.0)
	_light(cave + Vector3(-6, -1.0, -14), Color(1.0, 0.66, 0.36), 1.6, 15.0)
	_click = _sound("click", switch_at, 4.0)
	_click.pitch_scale = 0.6

static func _glow_mat(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

## Stars on the walls and on threads under the ceiling: pale by day, bright in the dark.
func _make_stars() -> void:
	_star_mat = _glow_mat(STAR_GLOW, 0.12)
	_star_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_star_mat.albedo_color = Color("f2f7d0")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := PI * 0.5 + TAU * k / 5.0
		for v: Vector3 in [Vector3(0, 0, 0.12), Vector3(cos(a), sin(a), 0), Vector3(cos(a + PI / 5.0), sin(a + PI / 5.0), 0) * 0.46,
				Vector3(0, 0, 0.12), Vector3(cos(a - PI / 5.0), sin(a - PI / 5.0), 0) * 0.46, Vector3(cos(a), sin(a), 0)]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(v)
	var star := st.commit()
	var places: Array[Transform3D] = []
	for wall in 4:
		var yaw: float = [0.0, PI, PI * 0.5, -PI * 0.5][wall]
		var turn := Basis(Vector3.UP, yaw)
		for k in 26:
			var u := _rng.randf()
			var y := _rng.randf_range(23.5, 62.0)
			var at := Vector3(lerpf(ROOM_LO.x + 2.0, ROOM_HI.x - 2.0, u), y, ROOM_LO.z + 0.25 if wall == 0 else ROOM_HI.z - 0.25)
			if wall >= 2:
				at = Vector3(ROOM_LO.x + 0.25 if wall == 2 else ROOM_HI.x - 0.25, y, lerpf(ROOM_LO.z + 2.0, ROOM_HI.z - 2.0, u))
			if wall == 0 and at.x > -4.0:
				continue      # the window
			if wall == 1 and absf(at.x - 15.0) < 10.0 and y < 43.0:
				continue      # the door
			places.append(Transform3D(turn * Basis(Vector3.BACK, _rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * _rng.randf_range(0.5, 1.5)), at))
	var threads := ToyParts.new()
	for k in 22:
		var at := Vector3(_rng.randf_range(-36, 36), _rng.randf_range(26.0, 40.0), _rng.randf_range(-44, 44))
		if Vector2(at.x - mobile.x, at.z - mobile.z).length() < 15.0:
			continue
		places.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * _rng.randf_range(1.0, 1.7)), at))
		threads.cylinder(Vector3(at.x, (at.y + ROOM_HI.y) * 0.5, at.z), 0.03, 0.03, ROOM_HI.y - at.y, Color("ffffff"), Basis.IDENTITY, 4)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = star
	multi.instance_count = places.size()
	for k in places.size():
		multi.set_instance_transform(k, places[k])
	var node := MultiMeshInstance3D.new()
	node.name = "Stars"
	node.multimesh = multi
	node.material_override = _star_mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_keep(node)
	add_child(node)
	add_child(threads.build(false))

## The roller blind: down in the dark, so no bright day looks in.
func _make_blind() -> void:
	const WIDE := 36.4
	const TALL := 45.0
	var box := ToyParts.new(0.5, 0.2)
	box.cylinder(blind + Vector3(0, 0.6, 0.5), 0.8, 0.8, WIDE + 1.0, Surf.of(Color("fff6e4"), Surf.PLASTIC), Basis(Vector3.BACK, PI * 0.5), 20)
	add_child(box.build(false))
	var cloth := ToyParts.new(0.4, 0.05)
	cloth.box(Vector3(0, -TALL * 0.5, 0), Vector3(WIDE, TALL, 0.1), Surf.of(Color("2b3f8f"), Surf.LINEN))
	cloth.cylinder(Vector3(0, -TALL, 0), 0.35, 0.35, WIDE, Surf.of(Color("e6b878"), Surf.WOOD_X), Basis(Vector3.BACK, PI * 0.5), 12)
	# A big moon asleep and dots of stars.
	var face := Basis(Vector3.RIGHT, PI * 0.5)
	cloth.cylinder(Vector3(-6, -16, 0.08), 6.2, 6.2, 0.06, Color("ffe27a"), face, 48)
	for x: float in [-8.2, -3.8]:
		cloth.box(Vector3(x, -15.6, 0.14), Vector3(2.0, 0.35, 0.06), Color("2b3f8f"))
	cloth.box(Vector3(-6, -19.0, 0.14), Vector3(1.8, 0.35, 0.06), Color("e2604a"))
	for k in 30:
		var at := Vector3(_rng.randf_range(-16.5, 16.5), -_rng.randf_range(2.0, 43.0), 0.08)
		if at.distance_to(Vector3(-6, -16, 0.08)) > 7.5:
			var r := _rng.randf_range(0.25, 0.7)
			cloth.cylinder(at, r, r, 0.06, Color("fff3b8"), face, 14)
	_roller = Node3D.new()
	_roller.position = blind
	_roller.add_child(cloth.build(false))
	_roller.scale.y = 0.02
	add_child(_roller)

func _watch_switch(delta: float) -> void:
	_button.emission_energy_multiplier = lerpf(0.5, 2.2, _night) + 0.35 * sin(_time * 2.6)
	if _asleep:
		return
	var near := _nearest(switch_at) < SWITCH_REACH
	if near and not _on_switch:
		_flip(not _dark)
	elif _dark:
		_dark_for += delta
		if _dark_for > DARK_SECONDS:
			_flip(false)
	_on_switch = near

func _flip(dark: bool) -> void:
	_dark = dark
	_dark_for = 0.0
	_click.play()
	_remember_day()
	_go_to(1.0 if dark else 0.0, 1.4 if dark else 0.7)

## The lights as they are by day, taken before the first change.
func _remember_day() -> void:
	if _env != null:
		return
	for node in get_parent().find_children("*", "DirectionalLight3D", true, false):
		_suns.append(node as DirectionalLight3D)
		_sun_energy.append((node as DirectionalLight3D).light_energy)
	var holder := get_parent().find_child("Environment", true, false) as WorldEnvironment
	_env = holder.environment if holder else Environment.new()
	_air = Vector2(_env.ambient_light_energy, _env.background_energy_multiplier)
	_mirror = get_parent().find_child("RoomMirror", true, false) as ReflectionProbe
	if _mirror:
		_mirror_by_day = _mirror.intensity

func _go_to(night: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_night, _night, night, seconds)

func _set_night(u: float) -> void:
	_night = u
	for k in _suns.size():
		_suns[k].light_energy = _sun_energy[k] * lerpf(1.0, SUN_LEFT, u)
	_env.ambient_light_energy = _air.x * lerpf(1.0, AIR_LEFT, u)
	_env.background_energy_multiplier = _air.y * lerpf(1.0, 0.12, u)
	if _mirror:
		_mirror.intensity = _mirror_by_day * lerpf(1.0, 0.12, u)
	_set_glow(u)

func _set_glow(u: float) -> void:
	_star_mat.emission_energy_multiplier = lerpf(0.12, 2.6, u)
	_shade_mat.emission_energy_multiplier = lerpf(0.5, 1.9, u)
	_lamp_light.light_energy = lerpf(0.8, 3.4, u)
	_roller.scale.y = lerpf(0.02, 1.0, u)
	for light in _house:
		light.light_energy = lerpf(1.1, 1.8, u)

## Two warm lights in front of every kart, on in the dark.
func _aim_beams() -> void:
	for kart in _karts:
		if not is_instance_valid(kart):
			continue
		if not _beams.has(kart):
			var beam := SpotLight3D.new()
			beam.light_color = Color(1.0, 0.93, 0.74)
			beam.spot_range = 34.0
			beam.spot_angle = 34.0
			beam.spot_attenuation = 0.8
			beam.light_specular = 0.3
			add_child(beam)
			_beams[kart] = beam
		var light: SpotLight3D = _beams[kart]
		light.light_energy = 9.0 * _night
		light.visible = _night > 0.02
		if light.visible:
			var forward: Vector3 = kart.call("forward")
			var at: Vector3 = (kart.call("ground_position") as Vector3) + Vector3(0, 1.1, 0) + forward * 1.2
			light.global_transform = Transform3D(Basis.looking_at(forward + Vector3(0, -0.12, 0), Vector3.UP), at)

func go_to_bed() -> void:
	_asleep = true
	var was := _night
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if was < 0.5:   # Explore dims the daylight itself: only the glowing things are ours
		_tween.tween_method(_set_glow, was, 1.0, 3.0)
	else:           # it is dark already: a little of the evening comes back
		_tween.tween_interval(3.1)
		_tween.tween_method(func(u: float) -> void:
			_env.ambient_light_energy = _air.x * u
			for k in _suns.size():
				_suns[k].light_energy = _sun_energy[k] * u * 0.5, AIR_LEFT * 0.3, 0.3, 2.0)
	for beam: SpotLight3D in _beams.values():
		beam.light_energy = 0.0
	_night = 0.0

# --- Under the bed -----------------------------------------------------------------------------------------

func _figure(model: String, size: float) -> Node3D:
	var node := (load("res://assets/models/kids/%s.glb" % model) as PackedScene).instantiate() as Node3D
	node.scale = Vector3.ONE * size
	add_child(node)
	ToyLook.apply(node, ToyLook.Kind.DRIVER)
	return node

func _make_monster() -> void:
	_monster = _figure("monster", 1.0)
	_monster.transform = monster
	_arm = _monster.find_child("arm", true, false) as Node3D
	_giggle = _sound("giggle", monster.origin + Vector3(0, 2, 0), -2.0)
	_giggle.pitch_scale = 0.62

func _greet(delta: float) -> void:
	var near := _nearest(monster.origin) < 17.0 and not _asleep
	if near and _hello < 0.1 and _time - _met > 9.0:
		_met = _time
		_giggle.play()
	_hello = move_toward(_hello, 1.0 if near else 0.0, delta * 2.0)
	var breath := 1.0 + 0.025 * sin(_time * 2.0)
	_monster.scale = Vector3(1.0 / breath, breath, 1.0 / breath)
	_monster.position.y = monster.origin.y + 0.5 * absf(sin(_time * 5.0)) * _hello
	if _arm:
		_arm.rotation.z = -0.9 + 0.9 * _hello + 0.45 * sin(_time * 9.0) * _hello

func _make_bunnies() -> void:
	for k in dust.size():
		var node := _figure("dust_bunny", 1.0 + 0.25 * sin(k * 2.0))
		node.position = dust[k]
		node.rotation.y = k * 1.7
		_bunnies.append({"node": node, "home": dust[k], "at": dust[k], "hop": k * 0.4, "yaw": k * 1.7})

## They hop out of a kart's way and come home when it is gone.
func _scurry(delta: float) -> void:
	for b in _bunnies:
		var at: Vector3 = b["at"]
		var home: Vector3 = b["home"]
		var go := home - at
		var fast := 1.4
		for p in _spots:
			var off := at - p
			off.y = 0.0
			if absf(p.y - at.y) < 3.0 and off.length() < 5.0:
				go = off.normalized() * 2.0 + (home - at) * 0.12
				fast = 7.0
		go.y = 0.0
		if go.length() > 0.2:
			at += go.normalized() * minf(fast * delta, go.length())
			at.x = clampf(at.x, ROOM_LO.x + 1.4, -21.6)
			at.z = clampf(at.z, ROOM_LO.z + 5.0, -3.0)
			b["yaw"] = lerp_angle(float(b["yaw"]), atan2(go.x, go.z), 1.0 - exp(-9.0 * delta))
			b["hop"] = float(b["hop"]) + delta * (3.2 if fast > 2.0 else 1.6)
			b["at"] = at
		var hop := absf(sin(float(b["hop"]) * PI)) if go.length() > 0.2 else 0.0
		var node: Node3D = b["node"]
		node.position = at + Vector3(0, hop * 0.9, 0)
		node.rotation.y = b["yaw"]

# --- Cars on the rug -------------------------------------------------------------------------------------------

func _make_cars() -> void:
	if street.size() < 3:
		return
	var sum := 0.0
	for k in street.size():
		_way.append(sum)
		if k + 1 < street.size():
			sum += street[k].distance_to(street[k + 1])
	for k in CAR_COLORS.size():
		var car := _wooden_car(CAR_COLORS[k], k)
		add_child(car)
		_cars.append({"node": car, "s": sum * k / CAR_COLORS.size(), "pace": 0.0, "shove": Vector3.ZERO, "tilt": 0.0, "side": 1.0 if k % 2 == 0 else -1.0})

func _wooden_car(color: Color, k: int) -> Node3D:
	var parts := ToyParts.new(0.4, 0.5)
	var paint := Surf.of(color, Surf.PAINTED)
	var wood := Surf.of(Color("e6b878"), Surf.WOOD_X)
	parts.add(BevelBox.arrays(Vector3(1.15, 0.55, 2.2), 0.2, 3), Transform3D(Basis.IDENTITY, Vector3(0, 0.58, 0)), paint)
	if k == 1:       # a van
		parts.add(BevelBox.arrays(Vector3(1.05, 0.75, 1.7), 0.2, 3), Transform3D(Basis.IDENTITY, Vector3(0, 1.12, -0.15)), wood)
	elif k == 3:     # a truck with logs
		parts.add(BevelBox.arrays(Vector3(1.05, 0.8, 0.7), 0.2, 3), Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0.6)), wood)
		for x: float in [-0.28, 0.28]:
			parts.cylinder(Vector3(x, 1.1, -0.42), 0.25, 0.25, 1.3, Color("8a5a30"), Basis(Vector3.RIGHT, PI * 0.5), 14)
	else:
		parts.add(BevelBox.arrays(Vector3(0.95, 0.6, 1.1), 0.25, 3), Transform3D(Basis.IDENTITY, Vector3(0, 1.05, -0.1)), wood)
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.68, 0.68]:
			parts.cylinder(Vector3(x, 0.34, z), 0.34, 0.34, 0.24, Color("2a2c34"), Basis(Vector3.BACK, PI * 0.5), 18)
			parts.cylinder(Vector3(x * 1.2, 0.34, z), 0.14, 0.14, 0.06, Color("ffd21e"), Basis(Vector3.BACK, PI * 0.5), 12)
		parts.ball(Vector3(x * 0.62, 0.62, 1.1), Vector3(0.14, 0.14, 0.08), Color("fff6c8"))
	var node := Node3D.new()
	node.add_child(parts.build())
	return node

func _on_street(s: float) -> Array[Vector2]:
	var long := _way[_way.size() - 1]
	s = fposmod(s, long)
	var k := clampi(_way.bsearch(s) - 1, 0, street.size() - 2)
	var a := street[k]
	var b := street[k + 1]
	return [a.lerp(b, inverse_lerp(_way[k], maxf(_way[k + 1], _way[k] + 0.001), s)), (b - a).normalized()]

## They drive on the right and wait for a kart in front of them; one that is bumped slides aside.
func _drive_cars(delta: float) -> void:
	for car in _cars:
		var side: float = car["side"]
		var spot := _on_street(car["s"])
		var dir := spot[1] * side
		var right := Vector2(-dir.y, dir.x)
		var at := Vector3(spot[0].x + right.x * LANE, 0.04, spot[0].y + right.y * LANE)
		var shove: Vector3 = car["shove"]
		var stop := false
		var pushed := false
		for p in _spots:
			var off := p - (at + shove)
			off.y = 0.0
			var d := off.length()
			if d < 6.0 and off.normalized().dot(Vector3(dir.x, 0, dir.y)) > 0.6:
				stop = true
			if d < 2.3 and d > 0.01:
				shove -= off / d * (2.3 - d)
				pushed = true
		if not pushed:
			shove = shove.move_toward(Vector3.ZERO, delta * 2.2)
		shove = shove.limit_length(4.0)
		car["shove"] = shove
		car["tilt"] = move_toward(float(car["tilt"]), 0.35 if pushed else 0.0, delta * 3.0)
		car["pace"] = move_toward(float(car["pace"]), 0.0 if stop or pushed or _asleep else CAR_SPEED, delta * 9.0)
		car["s"] = float(car["s"]) + float(car["pace"]) * side * delta
		var node: Node3D = car["node"]
		var bounce := 0.05 * absf(sin(_time * 11.0 + float(car["s"]))) * float(car["pace"]) / CAR_SPEED
		node.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)) * Basis(Vector3.BACK, float(car["tilt"]) * sin(_time * 14.0)), at + shove + Vector3(0, bounce, 0))

# --- Marbles, mobile ----------------------------------------------------------------------------------------------

func _make_marbles() -> void:
	if marble_line.size() < 2:
		return
	_marble_way = Curve3D.new()
	_marble_way.bake_interval = 0.3
	for p in marble_line:
		_marble_way.add_point(p)
	_marble_down = _marble_way.get_baked_length()
	var end := marble_line[marble_line.size() - 1]
	var start := marble_line[0]
	_marble_way.add_point(Vector3(marble_lift.x, end.y - 0.4, marble_lift.y))
	_marble_way.add_point(Vector3(marble_lift.x, start.y + 0.6, marble_lift.y))
	_marble_way.add_point(start)
	_marble_long = _marble_way.get_baked_length()
	var ball := SphereMesh.new()
	ball.radius = 0.56
	ball.height = 1.12
	ball.radial_segments = 28
	ball.rings = 14
	for k in 7:
		var marble := MeshInstance3D.new()
		marble.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.albedo_color = CAR_COLORS[k % 5].lightened(0.1)
		mat.roughness = 0.06
		mat.metallic = 0.25
		mat.clearcoat_enabled = true
		mat.rim_enabled = true
		mat.rim = 0.6
		mat.emission_enabled = true
		mat.emission = CAR_COLORS[k % 5]
		mat.emission_energy_multiplier = 0.25
		marble.material_override = mat
		_keep(marble)
		add_child(marble)
		_marbles.append(marble)

func _roll_marbles() -> void:
	var round_seconds := _marble_down / 7.5 + (_marble_long - _marble_down) / 5.0
	for k in _marbles.size():
		var t := fposmod(_time + round_seconds * k / _marbles.size(), round_seconds)
		var s := t * 7.5 if t < _marble_down / 7.5 else _marble_down + (t - _marble_down / 7.5) * 5.0
		_marbles[k].position = _marble_way.sample_baked(s) + Vector3(0, 0.1, 0)

func _make_mobile() -> void:
	_mobile = Node3D.new()
	_mobile.position = mobile
	add_child(_mobile)
	var bars := ToyParts.new(0.5, 0.3)
	var beech := Surf.of(Color("e6b878"), Surf.WOOD_X)
	bars.cylinder(Vector3(0, (ROOM_HI.y - mobile.y) * 0.5, 0), 0.08, 0.08, ROOM_HI.y - mobile.y, Color("ffffff"), Basis.IDENTITY, 6)
	for a: float in [0.0, PI * 0.5]:
		bars.cylinder(Vector3.ZERO, 0.32, 0.32, 23.0, beech, Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.5), 14)
	bars.ball(Vector3.ZERO, Vector3.ONE * 0.9, Color("ffc21e"))
	for k in 4:
		var d := Vector3.RIGHT.rotated(Vector3.UP, k * PI * 0.5) * 11.2
		bars.cylinder(d + Vector3(0, -2.6, 0), 0.05, 0.05, 5.2, Color("ffffff"), Basis.IDENTITY, 5)
		var thing := ToyParts.new(0.4, 0.4)
		match k:
			0:  # a cloud
				for puff: Array in [[-1.7, 0.0, 1.3], [0.0, 0.5, 1.8], [1.8, 0.0, 1.35], [0.4, -0.5, 1.5]]:
					thing.ball(Vector3(puff[0], puff[1], 0), Vector3(puff[2], puff[2], float(puff[2]) * 0.8), Surf.of(Color("ffffff"), Surf.PLUSH))
			1:  # a plane
				thing.ball(Vector3.ZERO, Vector3(0.9, 0.9, 2.8), Color("e3241b"))
				thing.box(Vector3(0, 0.1, 0.4), Vector3(6.4, 0.22, 1.5), Color("ffc21e"))
				thing.box(Vector3(0, 0.2, -2.3), Vector3(2.6, 0.18, 0.9), Color("ffc21e"))
				thing.box(Vector3(0, 0.9, -2.4), Vector3(0.2, 1.5, 0.9), Color("2f7fe8"))
				thing.ball(Vector3(0, 0.7, 0.6), Vector3(0.55, 0.5, 0.9), Color("9ad8ff"))
			2:  # a moon with a cap
				thing.ball(Vector3.ZERO, Vector3(1.9, 1.9, 0.8), Surf.of(Color("ffe27a"), Surf.PLUSH))
				thing.cylinder(Vector3(0.3, 2.2, 0), 0.1, 1.3, 2.0, Surf.of(Color("2f7fe8"), Surf.PLUSH), Basis(Vector3.BACK, -0.4), 20)
				thing.ball(Vector3(1.0, 3.1, 0), Vector3.ONE * 0.4, Color("ffffff"))
				for x: float in [-0.6, 0.6]:
					for z: float in [-0.7, 0.7]:
						thing.ball(Vector3(x, 0.3, z), Vector3(0.18, 0.26, 0.14), Color("2a2c34"))
			3:  # a balloon with a basket
				thing.ball(Vector3(0, 0.6, 0), Vector3(1.9, 2.2, 1.9), Color("9b4de0"))
				thing.cylinder(Vector3(0, 0.6, 0), 1.94, 1.94, 0.5, Color("ffc21e"), Basis.IDENTITY, 30)
				thing.box(Vector3(0, -2.4, 0), Vector3(1.0, 0.8, 1.0), Surf.of(Color("c98d52"), Surf.WOOL))
				for x: float in [-0.45, 0.45]:
					thing.cylinder(Vector3(x, -1.7, 0), 0.05, 0.05, 1.2, Color("8a5a30"), Basis.IDENTITY, 5)
		var node := Node3D.new()
		node.position = d + Vector3(0, -6.4, 0)
		node.rotation.y = -k * PI * 0.5
		node.add_child(thing.build())
		_mobile.add_child(node)
	_mobile.add_child(bars.build(false))
