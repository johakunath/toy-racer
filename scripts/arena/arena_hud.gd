class_name ArenaHud extends Control
## Top middle of the screen, for the whole family: a sand clock, and a tube that fills with
## bricks up to three pictures of what can be built. No numbers to read.

const TUBE := Vector2(760, 54)
const PICTURE := 128

var _clock := SandClock.new()
var _fill: Panel
var _icons: Array[TextureRect] = []
var _holders: Array[Panel] = []
var _marks: Array[int] = []
var _reached := -1
var _shown := 0.0
var _goal := 0.0
var _full := 1

class SandClock extends Control:
	var left := 1.0            ## 1 = just turned over, 0 = run out
	var shake := 0.0
	func _init() -> void:
		custom_minimum_size = Vector2(118, 146)
	func _process(delta: float) -> void:
		shake += delta
		pivot_offset = size * 0.5
		rotation = 0.09 * sin(shake * 16.0) if left < 0.17 and left > 0.0 else 0.0
		queue_redraw()
	func _draw() -> void:
		var w := size.x
		var mid := size.y * 0.5
		var wood := Color("9a5a2c")
		var sand := Color("ffc55c")
		var half := func(y: float) -> float:  # the glass's half width at y
			var t := absf(y - mid) / (mid - 16.0)
			return 5.0 + 38.0 * smoothstep(0.0, 0.75, t)
		var glass := PackedVector2Array()
		var back := PackedVector2Array()
		for k in 25:
			var y := 14.0 + (size.y - 28.0) * k / 24.0
			glass.append(Vector2(w * 0.5 + half.call(y), y))
			back.append(Vector2(w * 0.5 - half.call(y), y))
		back.reverse()
		glass.append_array(back)
		draw_colored_polygon(glass, Color(0.88, 0.97, 1.0, 0.95))
		var heap := func(y0: float, y1: float) -> void:
			if y1 - y0 < 1.0:
				return
			var right := PackedVector2Array()
			var left_side := PackedVector2Array()
			for k in 13:
				var y := lerpf(y0, y1, k / 12.0)
				right.append(Vector2(w * 0.5 + half.call(y) - 3.0, y))
				left_side.append(Vector2(w * 0.5 - half.call(y) + 3.0, y))
			left_side.reverse()
			right.append_array(left_side)
			draw_colored_polygon(right, sand)
		var tall := mid - 24.0
		heap.call(mid - tall * pow(left, 0.7), mid - 1.0)
		heap.call(size.y - 17.0 - tall * pow(1.0 - left, 0.7), size.y - 17.0)
		if left > 0.0:
			draw_line(Vector2(w * 0.5, mid - 2.0), Vector2(w * 0.5, size.y - 18.0), sand, 4.0)
		draw_polyline(glass, UiKit.INK, 4.0, true)
		for y: float in [0.0, size.y - 17.0]:
			draw_style_box(UiKit.box(wood, 8, Color("6e3c18"), 4), Rect2(6, y, w - 12, 18))

func _init(marks: Array[int]) -> void:
	_marks = marks
	_full = roundi(marks[2] * 1.12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	var wood := UiKit.box(Color("9a5a2c"), 30, Color("6e3c18"), 6)
	wood.content_margin_left = 26
	wood.content_margin_right = 60
	wood.content_margin_top = 10
	wood.content_margin_bottom = 10
	wood.shadow_color = Color(0, 0, 0, 0.3)
	wood.shadow_size = 10
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", wood)
	panel.add_child(row)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = 12
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	row.add_child(_clock)
	var gauge := Control.new()
	gauge.custom_minimum_size = Vector2(TUBE.x, 146)
	row.add_child(gauge)
	var tube := Panel.new()
	tube.add_theme_stylebox_override("panel", UiKit.box(Color("fff3dc"), 27, UiKit.INK, 5))
	tube.position = Vector2(0, 46)
	tube.size = TUBE
	gauge.add_child(tube)
	_fill = Panel.new()
	_fill.add_theme_stylebox_override("panel", UiKit.box(UiKit.SUN, 20))
	_fill.position = Vector2(7, 53)
	_fill.size = Vector2(0, TUBE.y - 14)
	gauge.add_child(_fill)
	for k in 3:
		var holder := Panel.new()
		holder.add_theme_stylebox_override("panel", UiKit.box(Color("fff3dc"), 30, UiKit.INK, 5))
		holder.size = Vector2.ONE * PICTURE
		holder.pivot_offset = holder.size * 0.5
		holder.position = Vector2(TUBE.x * _marks[k] / _full - PICTURE * 0.5, 9)
		gauge.add_child(holder)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2.ONE * 7
		icon.size = Vector2.ONE * (PICTURE - 14)
		icon.modulate = Color(0.27, 0.15, 0.07, 0.75)
		holder.add_child(icon)
		_icons.append(icon)
		_holders.append(holder)

func set_picture(level: int, picture: Texture2D) -> void:
	_icons[level].texture = picture

func set_time(left: float) -> void:
	_clock.left = clampf(left, 0.0, 1.0)

func set_count(count: int) -> void:
	_goal = minf(float(count) / _full, 1.0)
	for k in 3:
		if k > _reached and count >= _marks[k]:
			_reach(k)

func _reach(level: int) -> void:
	_reached = level
	_icons[level].modulate = Color.WHITE
	_holders[level].add_theme_stylebox_override("panel", UiKit.box(Color("fff8c8"), 30, UiKit.SUN, 7))
	UiKit.play(self, "found")
	var tween := create_tween()
	tween.tween_property(_holders[level], "scale", Vector2.ONE * 1.4, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_holders[level], "scale", Vector2.ONE, 0.25)

func _process(delta: float) -> void:
	_shown = lerpf(_shown, _goal, 1.0 - exp(-delta * 7.0))
	_fill.size.x = maxf((TUBE.x - 14.0) * _shown, 0.0)
	_fill.visible = _fill.size.x > 14.0
