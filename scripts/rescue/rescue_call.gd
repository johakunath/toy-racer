class_name RescueCall extends Control
## Someone needs help: the big red phone rings over the whole screen. Picked up (any button, or by
## itself after a while), a bubble shows a live picture of who calls and what is wrong. The mission's name
## stands under it.
## `answered` comes when everybody is ready to go. Both players look at the same picture.

signal answered

const RING_SECONDS := 5.0       ## then it answers by itself
const TELL_SECONDS := 1.4       ## the bubble is seen at least this long ...
const GO_SECONDS := 8.0         ## ... and at most this long without a button

enum Part { SHUT, RINGING, TELLING }

var picture := SubViewport.new()     ## the live picture of the scene; the garage shows it, too

var _part := Part.SHUT
var _time := 0.0
var _players: Array[Explorer] = []
var _phone: Node3D
var _handset: Node3D
var _handset_rest := Transform3D.IDENTITY
var _stage := SubViewport.new()
var _bubble := Control.new()
var _number: Label
var _keys := HBoxContainer.new()
var _go: Label
var _title: Label                ## the mission's name, for whoever can read
var _ring := AudioStreamPlayer.new()
var _waves: Array[Panel] = []
var _camera := Camera3D.new()

## `world_parent`: where the town is drawn (the picture looks into it).
func _init(world_parent: Node) -> void:
	name = "Call"
	visible = false
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size = Vector2i(1060, 760)
	picture.msaa_3d = Viewport.MSAA_4X
	picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	world_parent.add_child(picture)
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.fov = 42.0
	_camera.far = 1200.0
	picture.add_child(_camera)
	add_child(UiKit.background(Color("39508f"), Color("1a2450")))
	_build_phone()
	_build_bubble()
	_number = UiKit.label("112", 170, Color.WHITE, 26, UiKit.INK)
	UiKit.pin(_number, Control.PRESET_BOTTOM_LEFT, Vector2(120, -270), Vector2(560, 200))
	add_child(_number)
	_keys.add_theme_constant_override("separation", 26)
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	_keys.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_keys.offset_left = 700
	_keys.offset_top = -150
	_keys.offset_bottom = -40
	add_child(_keys)
	_title = UiKit.label("", 56, Color.WHITE, 16, UiKit.INK)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.anchor_left = 0.42
	_title.anchor_right = 0.97
	_title.anchor_top = 0.785
	_title.anchor_bottom = 0.86
	add_child(_title)
	_ring.stream = LoopSound.of("phone_ring")
	_ring.bus = &"Effects"
	_ring.volume_db = -6.0
	add_child(_ring)

func open(mission: MissionDef, job: RescueJob, players: Array[Explorer]) -> void:
	_players = players
	_part = Part.RINGING
	_time = 0.0
	visible = true
	_number.text = mission.phone if mission.phone != "" else "Bauhof"
	_number.add_theme_font_size_override("font_size", 170 if mission.phone != "" else 120)
	var view := job.picture()
	var scene := mission.scene_transform(job.picture_stop())
	_camera.look_at_from_position(scene * view[0], scene * view[1], Vector3.UP)
	picture.render_target_update_mode = SubViewport.UPDATE_ONCE  # warms up; live once the bubble opens
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_bubble.scale = Vector2.ZERO
	_title.text = mission.display_name
	_title.add_theme_font_size_override("font_size", UiKit.fit_font_size(_title.text, 1000.0, 56, 30))
	_title.visible = false
	_ring.play()
	for child in _keys.get_children():
		child.queue_free()
	for e in players:
		e.source.swallow_held()
		var icon := KeyHints.accept_key(e.source)
		if icon != "":
			_keys.add_child(KeyHints.key(icon, 92))
	_go = UiKit.label("Los!", 64, Color.WHITE, 16, UiKit.INK)
	_keys.add_child(_go)
	_keys.modulate.a = 0.4   # bright once the bubble is up

func close() -> void:
	visible = false
	_part = Part.SHUT
	_ring.stop()
	picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED

## The picture as it is now, for the garage's badge (null in a headless run, with --looks=1 too:
## nothing is drawn there that could be copied).
func snapshot() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var image := picture.get_texture().get_image()
	return ImageTexture.create_from_image(image) if image else null

func telling() -> bool:
	return _part == Part.TELLING and _time > TELL_SECONDS

func _process(delta: float) -> void:
	if _part == Part.SHUT:
		return
	_time += delta
	var pressed := false
	for e in _players:
		var poll := e.source.menu_poll()
		pressed = pressed or poll["accept"] or poll["up"]
	if _part == Part.RINGING:
		# Two rounds of shaking per ring, like the sound.
		var beat := fposmod(_time, 1.6)
		var shaking := 1.0 if beat < 0.36 or (beat > 0.42 and beat < 0.8) else 0.0
		_phone.rotation = Vector3(0, 0.25, sin(_time * 62.0) * 0.045 * shaking)
		_handset.transform = _handset_rest.translated(Vector3(0, absf(sin(_time * 40.0)) * 0.07 * shaking, 0))
		_number.scale = Vector2.ONE * (1.0 + 0.05 * shaking * sin(_time * 30.0))
		for k in _waves.size():
			var t := fposmod(_time * 1.2 + k * 0.5, 1.0)
			_waves[k].modulate.a = (1.0 - t) * 0.6
			_waves[k].scale = Vector2.ONE * lerpf(0.55, 1.25, t)
		if (pressed and _time > 0.6) or _time > RING_SECONDS:
			_pick_up()
	elif _part == Part.TELLING:
		_handset.transform = _handset_rest.translated(Vector3(0, 0.34 + sin(_time * 9.0) * 0.03, 0.25)).rotated_local(Vector3.FORWARD, 0.22)
		_phone.rotation = Vector3(0, 0.25, 0)
		_go.scale = Vector2.ONE * (1.0 + 0.06 * sin(_time * 6.0))
		if (pressed and _time > TELL_SECONDS) or _time > GO_SECONDS:
			UiKit.play(self, "select")
			_part = Part.SHUT
			answered.emit()

func _pick_up() -> void:
	_part = Part.TELLING
	_time = 0.0
	_keys.modulate.a = 1.0
	_title.visible = true
	picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_ring.stop()
	for w in _waves:
		w.modulate.a = 0.0
	_number.scale = Vector2.ONE
	UiKit.play(self, "gift", -3.0)
	var pop := create_tween()
	_bubble.pivot_offset = Vector2(-60, _bubble.size.y * 0.55)
	pop.tween_property(_bubble, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _build_phone() -> void:
	for k in 2:
		var wave := Panel.new()
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.set_border_width_all(14)
		ring.border_color = UiKit.SUN
		ring.set_corner_radius_all(400)
		ring.corner_detail = 24
		wave.add_theme_stylebox_override("panel", ring)
		UiKit.pin(wave, Control.PRESET_CENTER_LEFT, Vector2(50, -420), Vector2(700, 700))
		wave.pivot_offset = Vector2(350, 350)
		wave.modulate.a = 0.0
		wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(wave)
		_waves.append(wave)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.pin(container, Control.PRESET_CENTER_LEFT, Vector2(30, -470), Vector2(740, 760))
	add_child(container)
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	container.add_child(_stage)
	RescueGarage.studio(_stage, Environment.BG_CLEAR_COLOR)
	var camera := Camera3D.new()
	camera.fov = 32.0
	_stage.add_child(camera)
	_phone = (load(RescueJob.MODEL % "phone") as PackedScene).instantiate() as Node3D
	ToyLook.apply(_phone, ToyLook.Kind.KART)
	_stage.add_child(_phone)
	_handset = _phone.find_child("handset", true, false) as Node3D
	_handset_rest = _handset.transform
	camera.look_at_from_position(Vector3(0, 2.2, 6.4), Vector3(0, 1.15, 0), Vector3.UP)
	camera.current = true

func _build_bubble() -> void:
	_bubble.anchor_left = 0.42
	_bubble.anchor_right = 0.97
	_bubble.anchor_top = 0.06
	_bubble.anchor_bottom = 0.77
	add_child(_bubble)
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(8, 380), Vector2(-110, 560), Vector2(8, 520)])
	tail.color = UiKit.PAPER
	_bubble.add_child(tail)
	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", MenuStyle.card(UiKit.PAPER, 70, Color.TRANSPARENT, 0, 20))
	_bubble.add_child(frame)
	var holder := MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, 26)
	_bubble.add_child(holder)
	holder.add_child(RescueGarage.framed(picture.get_texture(), 52))
