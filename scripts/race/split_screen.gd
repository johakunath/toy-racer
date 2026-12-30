class_name SplitScreen extends RefCounted
## What a race and Entdecken share for their players: one screen half with camera per player,
## an audio bus per half, cheaper sun shadows for two views, controller vibration, the gentle
## push between two karts, the pause button, and how a player's kart is dressed.

const KID_RUMBLE := 0.7          ## kid pads vibrate a little softer
const BUMP_DISTANCE := 1.25      ## metres between two karts that count as touching
const BUMP_HEIGHT := 1.5         ## metres one of them may be higher and still touch the other
const BUMP_MAX := 4.0            ## m/s: the most one tick of a kart-to-kart push may add
const SHADOW_REACH := 70.0       ## metres of sun shadow when the world is drawn twice

## One player's half of the screen.
class Screen extends RefCounted:
	var view: Control          ## the half itself: the HUD goes in here
	var camera: ChaseCamera

## The row that holds the players' halves, filling the window.
static func make_row(parent: Node) -> HBoxContainer:
	var screens := HBoxContainer.new()
	screens.name = "Screens"
	screens.set_anchors_preset(Control.PRESET_FULL_RECT)
	screens.add_theme_constant_override("separation", 0)
	parent.add_child(screens)
	SmoothPlay.watch(screens)
	return screens

## Adds one player's half: its own viewport and a chase camera on his kart. `calm` is the
## kid camera, `split` the setup for two halves, `world` the node that may hold "Atmosphere".
static func add_screen(row: HBoxContainer, kart: Kart, player_index: int, calm: bool, split: bool, world: Node) -> Screen:
	var screen := Screen.new()
	var view := Control.new()
	view.name = "View%d" % (player_index + 1)
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.clip_contents = true
	row.add_child(view)
	screen.view = view

	var container := SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(container)
	var viewport := SubViewport.new()
	# MSAA for edges plus SMAA for thin lines; no TAA (it smears moving karts).
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	viewport.audio_listener_enable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)

	var camera := ChaseCamera.new()
	camera.calm = calm
	if split:
		camera.use_split_screen_setup()
	viewport.add_child(camera)
	camera.attach(kart)
	# His own kart shows through walls only in his own half (XRay).
	camera.cull_mask &= ~XRay.others_mask(player_index)
	camera.current = true
	var atmosphere := Atmosphere.of(world)
	if atmosphere:
		camera.add_child(atmosphere.make_camera_weather())
	screen.camera = camera
	return screen

## An audio bus per player half, panned to that side, feeding the Engines bus.
static func player_bus(index: int, count: int) -> StringName:
	var bus_name := StringName("Player%d" % (index + 1))
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, bus_name)
		AudioServer.set_bus_send(bus, &"Engines")
		AudioServer.add_bus_effect(bus, AudioEffectPanner.new())
	var panner := AudioServer.get_bus_effect(bus, 0) as AudioEffectPanner
	panner.pan = 0.0 if count < 2 else lerpf(-0.6, 0.6, float(index) / (count - 1))
	return bus_name

## Two halves: each player's own engine plays on his side (left half = left speaker) instead of
## as a 3D sound that both cameras would hear.
static func own_engines(karts: Array[Kart]) -> void:
	for i in karts.size():
		karts[i].engine_db_offset = -2.0
		karts[i].use_own_engine(player_bus(i, karts.size()))

## Split screen draws the world twice: the sun's shadows get 2 splits and a shorter reach,
## which costs much less and is hard to tell apart on a half screen.
static func cheaper_shadows(world: Node) -> void:
	var sun := world.find_child("Sun", true, false) as DirectionalLight3D
	if sun:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = SHADOW_REACH

## Controller vibration for a human on a gamepad (off switch on the options page).
## `allowed` returns false while the pad should stay still (finished, bedtime).
static func wire_rumble(kart: Kart, source: InputSource, kid: bool, allowed: Callable) -> void:
	var pad := source as PadSource
	if pad == null:
		return
	var device := pad.device
	var scale := KID_RUMBLE if kid else 1.0
	kart.rumble_requested.connect(func(weak: float, strong: float, seconds: float) -> void:
		if Game.rumble_on and allowed.call():
			Input.start_joy_vibration(device, clampf(weak * scale, 0.0, 1.0), clampf(strong * scale, 0.0, 1.0), seconds))

## A human's kart: his colour under it, the family's stickers, and seen through walls.
static func dress_kart(kart: Kart, player_index: int, color: Color) -> void:
	kart.set_marker_color(color)
	kart.visual.add_stickers(Game.family.sticker_ids())
	if not (Game.smoke and Game.smoke_args.get("xray", "1") == "0"):  # --xray=0: A/B perf runs
		XRay.apply(kart.visual, player_index, color)

## Close enough to push each other? Not when one is on a bridge above the other, or jumps over him.
static func karts_touch(a: Kart, b: Kart) -> bool:
	var d := b.sphere.global_position - a.sphere.global_position
	return absf(d.y) <= BUMP_HEIGHT * maxf(a.giant.size, b.giant.size) \
		and Vector2(d.x, d.z).length() < BUMP_DISTANCE * (a.giant.size + b.giant.size) * 0.5

## Two karts push each other apart gently instead of colliding hard. A kid's kart is hardly
## moved: the other kart takes most of the push. Returns how fast they came together (m/s),
## or -1.0 when they do not touch.
static func soft_bump(a: Kart, b: Kart, a_kid: bool, b_kid: bool) -> float:
	var d := b.sphere.global_position - a.sphere.global_position
	d.y = 0.0
	var dist := d.length()
	var touching := BUMP_DISTANCE * (a.giant.size + b.giant.size) * 0.5
	if not karts_touch(a, b) or dist < 0.001:
		return -1.0
	var n := d / dist
	var closing := -(b.sphere.linear_velocity - a.sphere.linear_velocity).dot(n)
	# Capped: two karts set down on top of each other (a rescue) drift apart, not explode.
	var dv := minf((touching - dist) * 6.0 + maxf(closing, 0.0) * 0.5, BUMP_MAX)
	var share_a := 0.5
	if a_kid != b_kid:
		share_a = 0.2 if a_kid else 0.8
	if a.giant.on() != b.giant.on():
		# A giant stays on its way; a kid beside one is still pushed only a little.
		var small_kid := b_kid if a.giant.on() else a_kid
		var small_share := 0.4 if small_kid else 0.88
		share_a = 1.0 - small_share if a.giant.on() else small_share
	a.push(-n * dv * share_a)
	b.push(n * dv * (1.0 - share_a))
	return maxf(closing, 0.0)

## Esc or the pad's Start button.
static func is_pause_press(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		return true
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_START

## Is this the gamepad one of these players drives with? (A pad that went away pauses the game.)
static func is_players_pad(sources: Array[InputSource], device: int) -> bool:
	for source in sources:
		var pad := source as PadSource
		if pad and pad.device == device:
			return true
	return false
