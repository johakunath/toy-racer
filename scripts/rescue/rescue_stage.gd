class_name RescueStage extends SubViewportContainer
## The big stage of a job: one camera in the town, one picture for everybody, over the split screen.
## The halves underneath stop drawing meanwhile.

const FRAMED_FOR := 16.0 / 9.0    ## the jobs' pictures are made for this shape

var line_top := 0.03           ## where the line stands (share of the height)
var camera := Camera3D.new()
var fov := 42.0                  ## of a wide picture, top to bottom

var _viewport := SubViewport.new()
var _under: Control
var _eye := Vector3.ZERO
var _at := Vector3.FORWARD
var _tween: Tween
var _time := 0.0
var _keys := HBoxContainer.new()   ## which keys to press, while a job waits
var _line := UiKit.label("", 46, Color.WHITE, 12, UiKit.INK)   ## what to do, for whoever can read

func _init(under: Control) -> void:
	_under = under
	name = "Stage"
	stretch = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	_viewport.audio_listener_enable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.near = 0.2
	camera.far = 1500.0
	for i in XRay.MAX_PLAYERS:
		camera.cull_mask &= ~XRay.layer(i)  # nothing hides the vehicles here
	_viewport.add_child(camera)
	_keys.visible = false
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys.add_theme_constant_override("separation", 30)
	add_child(_keys)
	_line.theme = UiKit.theme()
	_line.visible = false
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plate := UiKit.box(Color(UiKit.INK, 0.72), 30)
	plate.set_content_margin_all(14.0)
	plate.content_margin_left = 40.0
	plate.content_margin_right = 40.0
	_line.add_theme_stylebox_override("normal", plate)
	add_child(_line)

func open(eye: Vector3, at: Vector3, p_fov: float) -> void:
	visible = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	draw_halves(false)
	_eye = eye
	_at = at
	fov = p_fov
	camera.current = true
	_aim()

## For the checks' pictures: nothing is drawn while no picture is due.
func sleep(on: bool) -> void:
	_viewport.disable_3d = on

func close() -> void:
	visible = false
	_keys.visible = false
	_line.visible = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	draw_halves(true)

## Glides to another view.
func move(eye: Vector3, at: Vector3, p_fov: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_eye", eye, seconds)
	_tween.tween_property(self, "_at", at, seconds)
	_tween.tween_property(self, "fov", p_fov, seconds)

func _process(delta: float) -> void:
	if visible:
		_time += delta
		_aim()
		if _keys.visible:
			_beat_keys()

## What to do now, in one line at the top ("" = nothing).
func show_line(text: String) -> void:
	_line.visible = text != ""
	if text == "":
		return
	if _line.text != text:
		_line.text = text
		_line.add_theme_font_size_override("font_size", UiKit.fit_font_size(text, size.x * 0.86, 46, 24))
	_line.reset_size()
	_line.position = Vector2((size.x - _line.size.x) * 0.5, size.y * line_top)

## The job waits for a press: each player's left and right key, large, at the bottom.
func show_keys(on: bool) -> void:
	if on == _keys.visible:
		return
	_keys.visible = on
	if not on:
		return
	for child in _keys.get_children():
		_keys.remove_child(child)
		child.queue_free()
	var high := clampf(size.y * 0.13, 60.0, 150.0)
	for cfg in Game.players:
		var icons := KeyHints.left_right(cfg.source)
		if icons.is_empty():
			icons = ["pad_stick"]
		for icon in icons:
			_keys.add_child(KeyHints.key(icon, high))
	_beat_keys()

## Left, right, left, right: they jump in turns.
func _beat_keys() -> void:
	_keys.reset_size()
	_keys.position = Vector2((size.x - _keys.size.x) * 0.5, size.y * 0.96 - _keys.size.y)
	for k in _keys.get_child_count():
		var one := _keys.get_child(k) as Control
		one.pivot_offset = one.size * 0.5
		one.scale = Vector2.ONE * (1.0 + 0.16 * maxf(0.0, sin(_time * 6.0 + k * PI)))

## A slow breath, so the picture is never quite still.
func _aim() -> void:
	var sway := Vector3(sin(_time * 0.35) * 0.35, sin(_time * 0.5) * 0.12, 0.0)
	camera.look_at_from_position(_eye + sway, _at, Vector3.UP)
	# On a narrower screen it sees more above and below instead of less at the sides.
	var shape := size.x / maxf(size.y, 1.0)
	camera.fov = fov if shape >= FRAMED_FOR else rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) * FRAMED_FOR / shape))

func draw_halves(on: bool) -> void:
	for node in _under.find_children("*", "SubViewport", true, false):
		(node as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

## Follows something that moves: call every frame instead of move().
func look(eye: Vector3, at: Vector3, p_fov: float) -> void:
	if _tween:
		_tween.kill()
	_eye = eye
	_at = at
	fov = p_fov
