class_name RescueGarage extends Control
## The garage, full screen: three bays side by side (police 110, fire engine 112, ambulance 112; or
## the yard: digger, tractor, bin lorry) with the real vehicles in them. Left / right picks one, the gas (or OK) drives off.
## A wrong pick is no mistake: that vehicle honks hello and the right gate flashes. Left alone, the
## right one comes forward and waits for him.
## After a mission its vehicle rolls home here and a picture badge lights up. In the evening the
## gates close and the lights go out.

signal picked
signal parked
signal asleep

const SHOW_SECONDS := 7.0        ## without a button: then the right one is shown ...
const GO_SECONDS := 12.0         ## ... and then it goes
const BAY_GAP := 4.3
const INSIDE := -1.7             ## where a vehicle stands in its bay (z)
const OUTSIDE := 1.35
## fleet -> its bays from left to right: [model of the bay, vehicle]
const FLEETS := {
	"helpers": [["bay_police", "paper_polizei"], ["bay_fire", "feuerwehr"], ["bay_ambulance", "krankenwagen"]],
	"yard": [["bay_digger", "bagger"], ["bay_tractor", "paper_traktor"], ["bay_bins", "muellauto"]],
	"site": [["bay_digger", "bagger"], ["bay_mixer", "betonmischer"], ["bay_crane", "kran"]],
	"tow": [["bay_fire", "feuerwehr"], ["bay_tow", "abschlepper"], ["bay_crane", "kran"]],
}
const SCALE := {"paper_traktor": 1.7, "paper_polizei": 1.5}   ## the police car is the biggest toy; the others ...
const SCALE_KART := 2.05                ## ... need more to fill their bay (3.6 m wide)

enum Part { SHUT, CHOOSE, LEAVE, HOME, NIGHT }

class Bay:
	var vehicle := ""
	var node: Node3D
	var door: Node3D
	var visual: KartVisual
	var light: OmniLight3D
	var frame: Node3D
	var open := 0.0              ## the door: 0 shut, 1 open
	var out := 0.0               ## the vehicle: 0 in the bay, 1 in front of it
	var shake := 0.0
	var flash := 0.0

var chosen := 1
var part := Part.SHUT

var _bays: Array[Bay] = []
var _right := 0
var _time := 0.0
var _players: Array[Explorer] = []
var _stage := SubViewport.new()
var _env: Environment
var _sun: DirectionalLight3D
var _day_sun := Color.WHITE
var _bubble := Control.new()
var _bubble_picture: TextureRect
var _keys := HBoxContainer.new()
var _badges := HBoxContainer.new()
var _badge_cards: Array[Control] = []
var _touched := false
var _word: Label                 ## only while he picks

func _init(missions: int, fleet: String) -> void:
	name = "Garage"
	visible = false
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var container := SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	container.add_child(_stage)
	var light := studio(_stage, Environment.BG_COLOR)
	_env = light[0]
	_env.background_color = Color("8fd0ff")
	_env.ssao_enabled = true
	_sun = light[1]
	_day_sun = _sun.light_color
	_sun.directional_shadow_max_distance = 40.0
	var camera := Camera3D.new()
	camera.fov = 34.0
	_stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 3.6, 14.2), Vector3(0, 2.75, 0), Vector3.UP)
	camera.current = true
	_build_yard()
	for spec: Array in FLEETS[fleet]:
		_build_bay(spec[0], spec[1])
	_build_bubble()
	_keys.add_theme_constant_override("separation", 30)
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	_keys.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_keys.offset_top = -120
	_keys.offset_bottom = -24
	add_child(_keys)
	var word := UiKit.label("Wer kann helfen? Links und rechts wählen, dann Gas!", 44, Color.WHITE, 14, UiKit.INK)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	word.offset_top = -196
	word.offset_bottom = -126
	add_child(word)
	_word = word
	_badges.add_theme_constant_override("separation", 18)
	UiKit.pin(_badges, Control.PRESET_TOP_LEFT, Vector2(40, 36), Vector2(500, 150))
	add_child(_badges)
	for k in missions:
		_badges.add_child(_empty_badge())

## The studio light of this mode's little stages. Returns [Environment, sun].
static func studio(into: Node, background: Environment.BGMode) -> Array:
	var paint := ProceduralSkyMaterial.new()
	paint.sky_top_color = Color(0.95, 0.97, 1.0)
	paint.sky_horizon_color = Color(0.5, 0.62, 0.82)
	paint.ground_horizon_color = Color(0.45, 0.5, 0.6)
	paint.ground_bottom_color = Color(0.3, 0.3, 0.34)
	paint.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = paint
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = background
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast = 1.45
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.35
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	into.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44, 28, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.8
	sun.light_angular_distance = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 12.0
	into.add_child(sun)
	return [env, sun]

## A picture that fills its place and has round corners.
static func framed(texture: Texture2D, radius: int) -> Panel:
	var mask := Panel.new()
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.add_theme_stylebox_override("panel", UiKit.box(Color.WHITE, radius))
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.name = "Picture"
	pic.texture = texture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(pic)
	return mask

# --- What it shows ---------------------------------------------------------------------------

## Pick the vehicle that can help. `picture`: what the caller showed.
func choose(vehicle: String, picture: Texture2D, players: Array[Explorer]) -> void:
	_open(Part.CHOOSE, vehicle, players)
	_bubble.visible = true
	_bubble_picture.texture = picture
	chosen = 1 if _right != 1 else 0      # never on the right one from the start: he looks first
	_touched = false
	for bay in _bays:
		bay.open = 0.0
		bay.out = 0.0
	UiKit.play(self, "garage_door", -4.0)
	for child in _keys.get_children():
		child.queue_free()
	for e in players:
		e.source.swallow_held()
		var sides := KeyHints.left_right(e.source)
		var ok := KeyHints.accept_key(e.source)
		var icons: Array[String] = []
		if sides.size() == 2:
			icons = [sides[0], ok, sides[1]]
		elif ok != "":
			icons = ["pad_stick", ok]
		for icon in icons:
			_keys.add_child(KeyHints.key(icon, 84))
		if e != players.back():
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(160, 0)
			_keys.add_child(gap)

## The vehicle comes home; badge number `index` lights up with `picture`.
func come_home(vehicle: String, index: int, picture: Texture2D, players: Array[Explorer]) -> void:
	_open(Part.HOME, vehicle, players)
	chosen = _right
	for bay in _bays:
		bay.open = 1.0
		bay.out = 0.0
	_bays[_right].out = 3.2
	_bays[_right].visual.play_trick()
	get_tree().create_timer(1.5, false).timeout.connect(_light_badge.bind(index, picture))

## Evening: gates shut one after the other, lights out.
## The sky behind the garage goes with the day: 0 = noon, 1 = sunset.
func turn_to_evening(u: float) -> void:
	_env.background_color = Color("8fd0ff").lerp(Color("ff9a6b"), u)
	_sun.light_color = _day_sun.lerp(Color("ffb27a"), u)

func good_night(players: Array[Explorer]) -> void:
	_open(Part.NIGHT, _bays[_right].vehicle, players)
	var dusk := create_tween().set_parallel(true)
	dusk.tween_property(_env, "background_color", Color("1c2450"), 3.4)
	dusk.tween_property(_env, "ambient_light_energy", 0.07, 3.4)
	dusk.tween_property(_sun, "light_energy", 0.06, 3.4)
	for k in _bays.size():
		get_tree().create_timer(0.6 + k * 0.9, false).timeout.connect(func() -> void: UiKit.play(self, "garage_door", -6.0))

func close() -> void:
	visible = false
	part = Part.SHUT
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _open(p: Part, vehicle: String, players: Array[Explorer]) -> void:
	part = p
	_time = 0.0
	_players = players
	visible = true
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_bubble.visible = false
	_keys.visible = p == Part.CHOOSE
	_word.visible = _keys.visible
	for k in _bays.size():
		if _bays[k].vehicle == vehicle:
			_right = k

# --- Every frame -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if part == Part.SHUT:
		return
	_time += delta
	match part:
		Part.CHOOSE:
			_tick_choice()
		Part.LEAVE:
			if _time > 1.0:
				part = Part.SHUT
				picked.emit()
				return
		Part.HOME:
			if _time > 4.4:
				part = Part.SHUT
				parked.emit()
				return
		Part.NIGHT:
			if _time > 5.0:
				part = Part.SHUT
				asleep.emit()
				return
	for k in _bays.size():
		_move_bay(k, delta)

func _tick_choice() -> void:
	var move := 0
	var go := false
	for e in _players:
		var poll := e.source.menu_poll()
		move += int(poll["right"]) - int(poll["left"])
		go = go or poll["accept"] or poll["up"]
	if _time < 0.7:
		return
	if move != 0:
		_touched = true
		chosen = clampi(chosen + signi(move), 0, _bays.size() - 1)
		UiKit.play(self, "click")
		_time = minf(_time, SHOW_SECONDS - 3.0)
	if go:
		_touched = true
		if chosen == _right:
			_leave()
		else:
			_wrong()
	elif _time > GO_SECONDS and Game.smoke:   # only in the checks: picking is his part
		chosen = _right
		_leave()
	elif _time > SHOW_SECONDS and chosen != _right:
		chosen = _right
		_bays[_right].flash = 1.5
		UiKit.play(self, "click")

func _wrong() -> void:
	var bay := _bays[chosen]
	bay.shake = 0.8
	bay.visual.play_trick()
	UiKit.play(self, "horn", -5.0)
	_bays[_right].flash = 2.2
	_time = minf(_time, SHOW_SECONDS - 4.0)

func _leave() -> void:
	part = Part.LEAVE
	_time = 0.0
	_bays[_right].visual.play_trick()
	UiKit.play(self, "star")
	UiKit.play(self, "horn", -5.0)

func _move_bay(k: int, delta: float) -> void:
	var bay := _bays[k]
	var is_chosen := k == chosen and part != Part.NIGHT
	var want_open := 1.0
	var want_out := 0.0
	var speed := 5.0
	match part:
		Part.CHOOSE:
			want_out = 1.0 if is_chosen else 0.0
		Part.LEAVE:
			want_out = 4.5 if k == _right else 0.0
			speed = 3.0
		Part.HOME:
			speed = 1.9
		Part.NIGHT:
			want_open = 0.0 if _time > 0.6 + k * 0.9 else 1.0
	bay.open = move_toward(bay.open, want_open, delta * 1.3)
	bay.out = lerpf(bay.out, want_out, 1.0 - exp(-speed * delta))
	bay.door.scale.y = lerpf(1.0, 0.1, smoothstep(0.0, 1.0, bay.open))
	bay.shake = maxf(0.0, bay.shake - delta)
	bay.flash = maxf(0.0, bay.flash - delta)
	var wobble := sin(bay.shake * 40.0) * 0.06 * minf(1.0, bay.shake * 2.0)
	bay.visual.position = Vector3(0, absf(wobble) * 1.5, lerpf(INSIDE, OUTSIDE, bay.out))
	bay.visual.rotation = Vector3(0, 0, wobble)
	bay.visual.animate_trick(delta)
	if bay.visual.driver:
		bay.visual.driver.animate(delta, 0.0, 0.3 if absf(want_out - bay.out) > 0.05 else 0.0, 0.0)
	bay.light.light_energy = bay.open * (2.4 if is_chosen else 1.1)
	var blink := bay.flash > 0.0 and fposmod(bay.flash, 0.36) < 0.22
	bay.frame.visible = blink or (is_chosen and part == Part.CHOOSE)
	var pulse := 1.0 + 0.012 * sin(_time * 7.0)
	bay.frame.scale = Vector3(pulse, pulse, 1.0)

# --- Building --------------------------------------------------------------------------------

func _build_yard() -> void:
	var yard := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 40)
	yard.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("5a6072")
	paint.roughness = 0.9
	yard.material_override = paint
	yard.position.z = 10.0
	_stage.add_child(yard)
	for spec: Array in [[Vector3(0, -0.02, -12), Vector3(80, 0.1, 18), Color("5fb85a")], [Vector3(0, 0.06, 2.7), Vector3(60, 0.12, 0.18), Color("e9e4d4")]]:
		var box := BoxMesh.new()
		box.size = spec[1]
		var strip := MeshInstance3D.new()
		strip.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = spec[2]
		mat.roughness = 0.85
		strip.material_override = mat
		strip.position = spec[0]
		_stage.add_child(strip)
	# Round trees and hills behind the garage.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 15:
		var ball := SphereMesh.new()
		ball.radius = rng.randf_range(1.6, 3.4) if k < 10 else 9.0
		ball.height = ball.radius * 2.0
		var tree := MeshInstance3D.new()
		tree.mesh = ball
		var leaf := StandardMaterial3D.new()
		leaf.albedo_color = Color("3f9a4a").lerp(Color("7cc85a"), rng.randf()) if k < 10 else Color("79c274")
		leaf.roughness = 0.9
		tree.material_override = leaf
		tree.position = Vector3((k - 4.5) * 3.6, rng.randf_range(1.0, 2.2), rng.randf_range(-12, -8)) if k < 10 else Vector3((k - 12) * 13.0, -4.5, -24)
		_stage.add_child(tree)

func _build_bay(model_id: String, vehicle: String) -> void:
	var bay := Bay.new()
	bay.vehicle = vehicle
	bay.node = (load(RescueJob.MODEL % model_id) as PackedScene).instantiate() as Node3D
	ToyLook.apply(bay.node, ToyLook.Kind.KART)
	bay.node.position.x = (_bays.size() - 1) * BAY_GAP
	_stage.add_child(bay.node)
	bay.door = bay.node.find_child("door", true, false) as Node3D
	bay.visual = KartVisual.new()
	bay.visual.scale = Vector3.ONE * float(SCALE.get(vehicle, SCALE_KART))
	bay.node.add_child(bay.visual)
	var seat := Rescue.seat_for(vehicle, null)
	bay.visual.build(seat[0], seat[1])
	bay.light = OmniLight3D.new()
	bay.light.light_color = Color(1.0, 0.9, 0.7)
	bay.light.omni_range = 6.0
	bay.light.position = Vector3(0, 2.6, -0.6)
	bay.node.add_child(bay.light)
	bay.frame = Node3D.new()
	bay.node.add_child(bay.frame)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = UiKit.SUN
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for part_spec: Array in [[Vector3(-2.02, 2.0, 0.32), Vector3(0.16, 4.2, 0.1)], [Vector3(2.02, 2.0, 0.32), Vector3(0.16, 4.2, 0.1)], [Vector3(0, 4.12, 0.32), Vector3(4.2, 0.16, 0.1)]]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part_spec[1]
		bar.mesh = box
		bar.material_override = glow
		bar.position = part_spec[0]
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bay.frame.add_child(bar)
	_bays.append(bay)

func _build_bubble() -> void:
	_bubble.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bubble.offset_left = -190
	_bubble.offset_right = 190
	_bubble.offset_top = 18
	_bubble.offset_bottom = 252
	add_child(_bubble)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(158, 226), Vector2(190, 272), Vector2(222, 226)])
	tail.color = UiKit.PAPER
	_bubble.add_child(tail)
	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", MenuStyle.card(UiKit.PAPER, 44, Color.TRANSPARENT, 0, 12))
	_bubble.add_child(frame)
	var holder := MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, 14)
	_bubble.add_child(holder)
	var picture := framed(null, 34)
	_bubble_picture = picture.get_node("Picture")
	holder.add_child(picture)

func _empty_badge() -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(150, 150)
	var ring := Panel.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.PAPER, 0.4), 75, Color(UiKit.PAPER, 0.9), 8))
	card.add_child(ring)
	_badge_cards.append(card)
	return card

func _light_badge(index: int, picture: Texture2D) -> void:
	if index >= _badge_cards.size():
		return
	var card := _badge_cards[index]
	var pic := framed(picture, 75) if picture else framed(UiKit.icon("star"), 75)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(pic)
	var ring := Panel.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := UiKit.box(Color.WHITE, 75, UiKit.SUN, 12)
	style.draw_center = false
	ring.add_theme_stylebox_override("panel", style)
	card.add_child(ring)
	card.pivot_offset = Vector2(75, 75)
	card.scale = Vector2.ONE * 2.6
	create_tween().tween_property(card, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	UiKit.play(self, "found", -2.0)
