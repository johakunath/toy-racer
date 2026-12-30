class_name SiteHud extends Control
## Top middle: the six projects as pictures (done ones shine, the one they build is large) and a tube
## that fills while the present step gets done. Nothing to read.

const TUBE := Vector2(420, 30)

var _holders: Array[Panel] = []
var _icons: Array[TextureRect] = []
var _fill: Panel
var _goal := 0.0
var _shown := 0.0
var _project := -1

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plank := UiKit.box(Color("9a5a2c"), 26, Color("6e3c18"), 5)
	plank.set_content_margin_all(12)
	plank.shadow_color = Color(0, 0, 0, 0.3)
	plank.shadow_size = 8
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", plank)
	panel.add_child(column)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = 10
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	for p: Dictionary in SitePlan.PROJECTS:
		var holder := Panel.new()
		holder.custom_minimum_size = Vector2.ONE * 64
		row.add_child(holder)
		var icon := UiKit.icon_rect(p["icon"], 48, UiKit.INK)
		icon.position = Vector2.ONE * 8
		icon.size = Vector2.ONE * 48
		holder.add_child(icon)
		_holders.append(holder)
		_icons.append(icon)
	var tube := Panel.new()
	tube.custom_minimum_size = TUBE
	tube.add_theme_stylebox_override("panel", UiKit.box(Color("fff3dc"), 15, UiKit.INK, 4))
	column.add_child(tube)
	_fill = Panel.new()
	_fill.add_theme_stylebox_override("panel", UiKit.box(UiKit.SUN, 11))
	_fill.position = Vector2(5, 5)
	_fill.size = Vector2(0, TUBE.y - 10)
	tube.add_child(_fill)

func show_project(project: int, share: float) -> void:
	_goal = clampf(share, 0.0, 1.0)
	if share <= 0.0:
		_shown = 0.0
	if project == _project:
		return
	_project = project
	for k in _holders.size():
		var now := k == project
		var done := k < project
		_holders[k].add_theme_stylebox_override("panel", UiKit.box(UiKit.SUN if done else Color("fff8e8") if now else Color("c08a5c"), 18, UiKit.INK if now or done else Color("8a5a34"), 5 if now else 3))
		_icons[k].modulate = UiKit.INK if done or now else Color(0.3, 0.17, 0.08, 0.6)

func _process(delta: float) -> void:
	_shown = lerpf(_shown, _goal, 1.0 - exp(-delta * 7.0))
	_fill.size.x = (TUBE.x - 10.0) * _shown
	_fill.visible = _fill.size.x > 12.0
