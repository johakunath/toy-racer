class_name SiteHint extends Control
## At the bottom of a player's half: one line for whoever can read, and his key, large, when there is
## something to do in front of him and he does not press.

const LINE_SECONDS := 8.0
const WAITS := 3.5               ## seconds without a key until the picture of it comes
const LOST := 7.0                ## ... and the line comes back

var _line := UiKit.label("", 34, Color.WHITE, 10, UiKit.INK)
var _keys := HBoxContainer.new()
var _left := 0.0
var _since := 0.0                ## seconds something has been waiting for his key
var _time := 0.0
var _drawn := ""

func _init() -> void:
	name = "SiteHint"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var plate := UiKit.box(Color(UiKit.INK, 0.72), 24)
	plate.set_content_margin_all(10.0)
	plate.content_margin_left = 28.0
	plate.content_margin_right = 28.0
	_line.add_theme_stylebox_override("normal", plate)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.visible = false
	add_child(_line)
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys.add_theme_constant_override("separation", 20)
	_keys.visible = false
	add_child(_keys)

func tell(text: String) -> void:
	_line.text = text
	_left = LINE_SECONDS

func watch(rig: SiteRig, work: SiteWork, delta: float) -> void:
	_time += delta
	_left -= delta
	var text := work.line(rig)
	if text != "" and text != _line.text:
		tell(text)
	var driving := work.while_driving()
	var waits := (rig.busy and not rig.held) or (driving and rig.idle > 0.5)
	if rig.pressed or rig.held:
		waits = false
		_since = 0.0
	_since = _since + delta if waits else maxf(0.0, _since - delta)
	var show_key := _since > WAITS
	if show_key:
		var keys: Array[String] = KeyHints.left_right(rig.e.source) if driving else ([KeyHints.use_key(rig.e.source)] as Array[String])
		if driving and keys.is_empty():
			keys = ["pad_stick"]
		_draw_keys(keys)
	_keys.visible = show_key
	_line.visible = _left > 0.0 or _since > LOST or rig.quiet > 25.0
	_place()

func _draw_keys(keys: Array[String]) -> void:
	var name_of_all := ",".join(keys)
	if name_of_all == _drawn:
		return
	_drawn = name_of_all
	for child in _keys.get_children():
		_keys.remove_child(child)
		child.queue_free()
	for icon in keys:
		if icon != "":
			_keys.add_child(KeyHints.key(icon, clampf(size.y * 0.13, 60.0, 150.0)))

func _place() -> void:
	var wide := minf(size.x * 0.9, 1000.0)
	_line.custom_minimum_size.x = 0.0
	_line.size = Vector2(wide, 0)
	_line.position = Vector2((size.x - wide) * 0.5, size.y - _line.size.y - 22.0)
	if _keys.visible:
		_keys.reset_size()
		_keys.position = Vector2((size.x - _keys.size.x) * 0.5, size.y * 0.8 - _keys.size.y)
		for k in _keys.get_child_count():
			var one := _keys.get_child(k) as Control
			one.pivot_offset = one.size * 0.5
			one.scale = Vector2.ONE * (1.0 + 0.16 * maxf(0.0, sin(_time * 6.0 + k * PI)))
