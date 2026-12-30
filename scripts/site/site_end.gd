class_name SiteEnd extends Control
## After a project: build on, or stop for today. The finished thing stays in sight.

signal picked(what: String)

const HOLD := 0.8                ## seconds before a press counts (somebody is still digging)

var _row := HBoxContainer.new()

func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 40)
	_row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_row.offset_top = -290
	_row.offset_bottom = -40
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)

func open(all_built: bool) -> void:
	for child in _row.get_children():
		child.queue_free()
	var buttons: Array[Button] = []
	var specs := [["digger", "Freies Baggern" if all_built else "Weiterbauen", "on"], ["home", "Feierabend", "home"]]
	if all_built:
		specs.insert(1, ["restart", "Neu anfangen", "new"])
	for spec: Array in specs:
		var button := UiKit.card_button(spec[0], spec[1], Vector2(360, 250), 120)
		button.disabled = true
		button.pressed.connect(func() -> void: picked.emit(spec[2]))
		_row.add_child(button)
		buttons.append(button)
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	await get_tree().create_timer(HOLD).timeout
	for button in buttons:
		button.disabled = false
	buttons[0].grab_focus()
