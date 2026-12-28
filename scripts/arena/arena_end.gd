class_name ArenaEnd extends Control
## After a round of the Sandkasten: two big buttons at the bottom, the finished figure stays in sight.

const HOLD := 0.8                ## seconds before a press counts (somebody is still tapping gas)

var _again: Button
var _home: Button

func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -290
	row.offset_bottom = -40
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_again = UiKit.card_button("restart", "Nochmal", Vector2(300, 250), 120)
	_again.pressed.connect(func() -> void: Game.start_race())
	row.add_child(_again)
	_home = UiKit.card_button("home", "Menü", Vector2(300, 250), 120)
	_home.pressed.connect(func() -> void: Game.go_to_menu())
	row.add_child(_home)
	for button: Button in [_again, _home]:
		button.disabled = true

func open() -> void:
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	await get_tree().create_timer(HOLD).timeout
	_again.disabled = false
	_home.disabled = false
	_again.grab_focus()
