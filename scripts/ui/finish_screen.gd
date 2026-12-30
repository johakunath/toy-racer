class_name FinishScreen extends Control
## What lies over the podium (Podium, built by the race) when a race is over: a chequered wipe, the
## title, everybody's name over his kart, the family brick jar, the present and the buttons.
## The placing is there, but small. In a team race the title says how the team did. In a cup every
## name also shows the stars from this race and the stars so far, a row of track shapes shows how
## far the cup is, and after the last race the podium goes by stars and every player gets a trophy.

## The wipe is closed: whoever builds the podium does it now.
signal covered

const LOCK_SECONDS := 4.0  ## he keeps tapping gas after the line: the party must not be skipped
const CLOSE_SECONDS := 0.42
const OPEN_SECONDS := 0.5
const MEDALS: Array[Color] = [Color("ffc81e"), Color("dfe6ee"), Color("e0894a")]
const WIPE_SHADER := """
shader_type canvas_item;
uniform float shut = 0.0;      // 0 open, 1 closed
uniform float way = 1.0;       // 1: closing from the left, -1: opening to the right
uniform vec4 light : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(0.1, 0.14, 0.3, 1.0);
void fragment() {
	vec2 grid = vec2(16.0, 9.0);
	vec2 tile = floor(UV * grid);
	vec2 in_tile = abs(fract(UV * grid) - 0.5) * 2.0;
	float turn = way > 0.0 ? tile.x / 15.0 : 1.0 - tile.x / 15.0;
	turn = turn * 0.72 + 0.28 * fract(sin(dot(tile, vec2(12.9898, 78.233))) * 43758.5453);
	float grown = clamp((shut * 1.35 - turn) / 0.35, 0.0, 1.0);
	bool on = max(in_tile.x, in_tile.y) <= grown + 0.004 && grown > 0.0;
	COLOR = mod(tile.x + tile.y, 2.0) < 0.5 ? light : dark;
	COLOR.a = on ? 1.0 : 0.0;
}
"""

## For the podium: best first (a cup's end goes by stars), the team's place (0: no team race).
var order: Array[Racer] = []
var team_place := 0
var cup_end := false
var ghost_beaten := false     ## time trial: faster than the ghost

var _again: Button
var _lock := 0.0
var _buttons: HBoxContainer
var _present: Control
var _present_open := false
var _time := 0.0
var _wipe: ShaderMaterial
var _content: Control          ## everything but the wipe
var _tags: Array[Control] = []
var _podium: Podium
var _camera: Camera3D

func _init() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()

func open(racers: Array[Racer], humans: Array[Racer], new_record: bool, bricks := 0, team := false) -> void:
	visible = true
	_sort(racers, humans, team)
	_content = Control.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.visible = false
	add_child(_content)
	_make_top(humans, new_record, team)
	_make_bottom(bricks)

	var cover := ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = WIPE_SHADER
	_wipe = ShaderMaterial.new()
	_wipe.shader = shader
	_wipe.set_shader_parameter("dark", UiKit.INK)
	cover.material = _wipe
	add_child(cover)

	# Buttons wake up after a moment, so button mashing does not skip the party.
	_lock = LOCK_SECONDS
	UiKit.play(self, "applause", -2.0)
	var tween := create_tween()
	tween.tween_method(_set_wipe, 0.0, 1.0, CLOSE_SECONDS)
	tween.tween_callback(func() -> void: covered.emit())
	tween.tween_interval(0.08)
	tween.tween_callback(func() -> void:
		_content.visible = true
		_wipe.set_shader_parameter("way", -1.0))
	tween.tween_method(_set_wipe, 1.0, 0.0, OPEN_SECONDS)
	tween.tween_callback(cover.hide)

func _set_wipe(shut: float) -> void:
	_wipe.set_shader_parameter("shut", shut)

func _sort(racers: Array[Racer], humans: Array[Racer], team: bool) -> void:
	cup_end = Game.cup and Game.is_last_cup_race()
	order.assign(racers)
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.place < b.place)
	if cup_end:
		# Most stars first; on a tie the better place in the last race.
		order.sort_custom(func(a: Racer, b: Racer) -> bool:
			var sa := int(Game.cup_stars.get(a.cup_key(), 0))
			var sb := int(Game.cup_stars.get(b.cup_key(), 0))
			return sa > sb or (sa == sb and a.place < b.place))
	if team:
		team_place = order.size()
		for h in humans:
			team_place = mini(team_place, order.find(h) + 1)

## Title, how far the cup is, the time.
func _make_top(humans: Array[Racer], new_record: bool, team: bool) -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	column.offset_top = 14.0
	column.add_theme_constant_override("separation", 2)
	_content.add_child(column)
	var title := "Super gemacht!"
	if team:
		title = "Team gewinnt!" if team_place == 1 else "Super, Team!"
	if cup_end:
		title = "Pokal!"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	var picture := "trophy" if cup_end else "star"
	row.add_child(UiKit.icon_rect(picture, 96, UiKit.SUN))
	row.add_child(UiKit.label(title, 100, Color.WHITE, 26, UiKit.INK))
	row.add_child(UiKit.icon_rect(picture, 96, UiKit.SUN))
	column.add_child(row)
	if Game.cup:
		# In the corner: under the title it would cover the names on the podium.
		var races := _cup_progress()
		UiKit.pin(races, Control.PRESET_TOP_LEFT, Vector2(40, 34))
		_content.add_child(races)
	if Game.mode == Game.Mode.TIME_TRIAL and not humans.is_empty():
		var best := Game.family.best_time(Game.track, Game.speed_class)
		var text := "Zeit  %s" % UiKit.format_time(humans[0].finish_time)
		if new_record:
			text += "   Neuer Rekord!"
		elif ghost_beaten:
			text += "   Geist besiegt!"
		elif best > 0.0:
			text += "   Bestzeit  %s" % UiKit.format_time(best)
		var time_row := HBoxContainer.new()
		time_row.alignment = BoxContainer.ALIGNMENT_CENTER
		time_row.add_theme_constant_override("separation", 18)
		time_row.add_child(UiKit.icon_rect("ghost" if ghost_beaten else "clock", 72, Color.WHITE))
		time_row.add_child(UiKit.label(text, 58, UiKit.SUN if new_record or ghost_beaten else Color.WHITE, 16, UiKit.INK))
		column.add_child(time_row)

## The brick jar, the present and the buttons in one row; the corner on the right stays free for
## the sticker album (StickerPop).
func _make_bottom(bricks: int) -> void:
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -196.0
	row.offset_bottom = -26.0
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 34)
	_content.add_child(row)
	# A time trial has no bricks on the road, so its screen has no brick jar either.
	if Game.mode != Game.Mode.TIME_TRIAL and (bricks > 0 or Game.family.family_bricks() > 0):
		row.add_child(_jar_row(bricks))
	if Game.mode != Game.Mode.FREE_DRIVE:
		row.add_child(_make_present(170.0))
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 28)
	_buttons.modulate.a = 0.0
	row.add_child(_buttons)
	var button_size := Vector2(250, 170)
	if Game.cup and not cup_end:
		_again = UiKit.card_button("play", "Weiter", button_size, 84)
		_again.pressed.connect(func() -> void: Game.next_cup_race())
	elif Game.cup:
		_again = UiKit.card_button("restart", "Nochmal", button_size, 84)
		_again.pressed.connect(func() -> void: Game.start_cup())
	else:
		_again = UiKit.card_button("restart", "Nochmal", button_size, 84)
		_again.pressed.connect(func() -> void: Game.start_race())
	_again.disabled = true
	_buttons.add_child(_again)
	var home := UiKit.card_button("home", "Menü", button_size, 84)
	home.pressed.connect(func() -> void: Game.go_to_menu())
	home.disabled = true
	_buttons.add_child(home)

## The podium stands: every guest gets his name over his head.
func show_podium(podium: Podium, camera: Camera3D) -> void:
	_podium = podium
	_camera = camera
	for k in podium.guests.size():
		var tag := _make_tag(podium.guests[k].racer, k)
		tag.visible = false
		_content.add_child(tag)
		_content.move_child(tag, 0)
		_tags.append(tag)

func buttons_awake() -> bool:
	return _buttons != null and not _again.disabled

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_place_tags()
	if _present and not _present_open:
		# The wrapped present wobbles until it pops open, just before the buttons wake up.
		_present.rotation = sin(_time * 9.0) * 0.08
		if _time > LOCK_SECONDS - 0.6:
			_open_present()
	if _lock <= 0.0:
		return
	_lock -= delta
	if _lock <= 0.0:
		for button: Button in _buttons.get_children():
			button.disabled = false
		_buttons.modulate.a = 1.0
		_again.grab_focus()

func _place_tags() -> void:
	if _camera == null or not _camera.is_inside_tree():
		return
	for k in _tags.size():
		var tag := _tags[k]
		if not tag.visible and _podium.landed(k):
			tag.visible = true
			tag.scale = Vector2.ZERO
			tag.create_tween().tween_property(tag, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tag.pivot_offset = Vector2(tag.size.x * 0.5, tag.size.y)
		tag.position = _camera.unproject_position(_podium.head(k)) - tag.pivot_offset

## A name: big and in his colour for a player, small and white for a toy. In a cup with stars.
func _make_tag(racer: Racer, rank: int) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := racer.color if racer.is_human else Color(1, 1, 1, 0.92)
	panel.add_theme_stylebox_override("panel", UiKit.box(fill, 26, Color.WHITE if racer.is_human else Color(UiKit.INK, 0.35), 5 if racer.is_human else 3))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -2)
	panel.add_child(column)
	var most := 40 if racer.is_human else 28
	var size := UiKit.fit_font_size(racer.display_name, 230.0, most)
	if racer.is_human:
		column.add_child(UiKit.label(racer.display_name, size, Color.WHITE, 10, UiKit.INK))
	else:
		column.add_child(UiKit.label(racer.display_name, size, UiKit.INK))
	if Game.cup:
		column.add_child(_cup_stars(racer, rank))
	return panel

## A wrapped present (red box, yellow ribbon) with this race's new sticker inside.
func _make_present(height: float) -> Control:
	var holder := CenterContainer.new()
	var side := clampf(height * 0.7, 110.0, 150.0)
	holder.custom_minimum_size = Vector2(0, side + 10.0)
	var box := Control.new()
	box.custom_minimum_size = Vector2(side, side)
	box.pivot_offset = Vector2(side, side) * 0.5
	holder.add_child(box)
	var wrap := Panel.new()
	wrap.name = "Wrap"
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.add_theme_stylebox_override("panel", UiKit.box(Color("e8243c"), 14, Color.WHITE, 5))
	box.add_child(wrap)
	for vertical: bool in [true, false]:
		var ribbon := ColorRect.new()
		ribbon.color = UiKit.SUN
		ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if vertical:
			ribbon.anchor_left = 0.42
			ribbon.anchor_right = 0.58
			ribbon.anchor_bottom = 1.0
		else:
			ribbon.anchor_top = 0.42
			ribbon.anchor_bottom = 0.58
			ribbon.anchor_right = 1.0
		wrap.add_child(ribbon)
	var bow := UiKit.icon_rect("star", side * 0.45, UiKit.SUN)
	bow.position = Vector2(side * 0.275, -side * 0.3)
	wrap.add_child(bow)
	var inside := TextureRect.new()
	inside.name = "Inside"
	inside.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inside.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.visible = false
	inside.texture = Game.family.sticker_texture(Game.family.last_sticker) if Game.family.last_sticker != "" else UiKit.icon("item_superstar")
	box.add_child(inside)
	_present = box
	return holder

func _open_present() -> void:
	_present_open = true
	_present.rotation = 0.0
	(_present.get_node("Wrap") as Control).visible = false
	(_present.get_node("Inside") as Control).visible = true
	_present.scale = Vector2.ONE * 0.3
	var tween := create_tween()
	tween.tween_property(_present, "scale", Vector2.ONE * 1.25, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_present, "scale", Vector2.ONE, 0.25)
	UiKit.play(self, "pop")
	UiKit.play(self, "star", -3.0)

## The cup so far: a picture per race; this one ringed, next ones dim, a surprise stays a "?".
func _cup_progress() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	var tracks := Game.cup_tracks()
	var ids: Array = Cups.of(Game.cup_id)["tracks"]
	for i in tracks.size():
		var panel := PanelContainer.new()
		var here := i == Game.cup_round
		var fill := Color(1, 1, 1, 0.9) if i <= Game.cup_round else Color(1, 1, 1, 0.3)
		panel.add_theme_stylebox_override("panel", UiKit.box(fill, 24, UiKit.SUN if here else UiKit.INK, 8 if here else 3))
		var secret: bool = i > Game.cup_round and ids[i] == Cups.SURPRISE
		var picture := UiKit.track_picture(null if secret else tracks[i], Vector2(94, 54))
		picture.modulate.a = 1.0 if i <= Game.cup_round else 0.55
		panel.add_child(picture)
		row.add_child(panel)
	return row

## A name's cup line: this race's stars as little stars, and the total so far.
func _cup_stars(racer: Racer, _rank: int) -> Control:
	var key := racer.cup_key()
	var ink := Color.WHITE if racer.is_human else UiKit.INK
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	if not cup_end and int(Game.cup_last.get(key, 0)) > 0:
		row.add_child(UiKit.label("+%d" % int(Game.cup_last.get(key, 0)), 30, UiKit.SUN, 9, UiKit.INK))
	row.add_child(UiKit.icon_rect("star", 38, UiKit.SUN))
	row.add_child(UiKit.label("%d" % int(Game.cup_stars.get(key, 0)), 36, ink, 8 if racer.is_human else 0, UiKit.INK))
	return row

## The family jar: bricks from this race plus everything collected before.
func _jar_row(bricks: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.add_child(UiKit.icon_rect("brick", 80, Color.WHITE))
	if bricks > 0:
		row.add_child(UiKit.label("+%d" % bricks, 64, UiKit.SUN, 16, UiKit.INK))
	# The jar: everything the family has collected so far.
	var jar := PanelContainer.new()
	jar.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.85), 30, UiKit.INK, 5))
	jar.add_child(UiKit.label("%d" % Game.family.family_bricks(), 54, UiKit.INK))
	row.add_child(jar)
	return row
