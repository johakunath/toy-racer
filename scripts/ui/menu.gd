extends Control
## The menu: three pages, all usable without reading.
##   1. Mode:    Freie Fahrt / Rennen / Team (a race: all players against the toys) / Pokal
##               (three races in a row, Game.cup) / Zeitfahren
##   2. Options: Tempo (Kind / Normal / Schnell) and, for races, the number of AI karts
##   3. Players: press a button to join; each player picks driver, kart, control mode and colour
## Pages 1 and 2 use normal button focus (any pad or keyboard). Page 3 is per device.

enum Page { MODE, OPTIONS, PLAYERS }

const START_DELAY := 1.2
## A player just left his seat (B is also a kid's horn button): the others do not start
## without him for this long, so he can sit down again.
const LEFT_GRACE := 4.0
## A seat kept from the last race gives way after this long when its device stays silent
## while everybody else is ready (dad's keyboard must not block a kid who drives alone).
const IDLE_SEAT := 5.0
## A seat somebody joined but then left alone this long (a key pressed by accident, a pad put
## down) gives way the same way, so it cannot hold up the start for ever.
const SILENT_SEAT := 8.0
const QUIT_CONFIRM := 3.0  ## "Ende" needs a second press within this time

var _page := Page.MODE
var _pages := {}
var _mode_buttons := {}  ## Game.Mode -> its card
var _team_button: Button
var _cup_button: Button
var _cup_block: HBoxContainer
var _cup_buttons: Array[Button] = []
var _album_button: Button
var _album: AlbumBook
## How much bigger a picture card is than its picture.
const CARD_RIM := Vector2i(24, 60)

var _track_block: Control
var _world_block: Control
var _world_buttons: Array[Button] = []
var _hide_block: Control         ## Entdecken: look for the lost things, or play hide-and-seek
var _hide_buttons: Array[Button] = []
var _seat_block: Control         ## Einsatz: its picture
var _options_hint: Label         ## one line about the mode
var _options_title: Label
var _options_icon: TextureRect
var _speed_buttons: Array[Button] = []
var _track_buttons: Array[Button] = []
var _ai_row: Control
var _ai_buttons: Array[Button] = []
var _weather_block: Control
var _draw_block: Control
var _draw_row: HBoxContainer
var _site_block: Control
var _site_buttons: Array[Button] = []   ## go on, all over again
var _drawing: Drawing            ## a kept track they painted (null: paint a new one)
var _weather_buttons: Array[Button] = []
var _next_button: Button
var _slot_row: HBoxContainer
var _slots: Array[PlayerSlot] = []
var _sources: Array[InputSource] = []
var _start_timer := -1.0
var _grace := 0.0
var _idle_wait := 0.0
var _seated_before: Array[InputSource] = []  ## who sat where when the players page was left
var _quit_armed := 0.0
var _quit_button: Button
var _start_label: Label
var _swap_button: Button
var _music_button: Button
var _rumble_button: Button

func _ready() -> void:
	if Game.smoke:
		# The exported game cannot be started on another scene; "-- --smoke" jumps to the race.
		Game.start_race.call_deferred()
		return
	Game.mission_wish = ""
	theme = MenuStyle.theme()
	add_child(UiKit.background())
	if MenuBackdrop.wanted():
		add_child(MenuBackdrop.new())  # a slow flight over the tracks behind the cards
	Music.play("menu")
	_build_mode_page()
	_build_options_page()
	_build_players_page()
	Input.joy_connection_changed.connect(func(_device: int, _connected: bool) -> void: _refresh_sources())
	_refresh_sources()
	_show(Page.MODE)
	if Game.smoke_args.has("shot"):
		_dev_shot()
	elif Game.smoke_args.has("perf"):
		_dev_perf()

# --- Page 1: mode --------------------------------------------------------------------------

func _build_mode_page() -> void:
	var page := _new_page(Page.MODE)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 32)
	page.add_child(column)
	# The logo (or the cartoon title) gently bobs; the holder keeps the layout still.
	var logo := MenuStyle.logo(220)
	var logo_holder := MenuStyle.holder(logo)
	logo_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(logo_holder)
	MenuStyle.bob(logo)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	# Big coloured cards, one colour per mode: [icon, label, colour, mode, team, cup].
	var cards := [
		["wheel", Game.MODE_NAMES[Game.Mode.FREE_DRIVE], MenuStyle.MODE_COLORS[0], Game.Mode.FREE_DRIVE, false, false],
		["search", Game.MODE_NAMES[Game.Mode.EXPLORE], MenuStyle.EXPLORE_COLOR, Game.Mode.EXPLORE, false, false],
		["siren", Game.MODE_NAMES[Game.Mode.RESCUE], MenuStyle.RESCUE_COLOR, Game.Mode.RESCUE, false, false],
		["crayon", Game.MODE_NAMES[Game.Mode.DRAW], MenuStyle.DRAW_COLOR, Game.Mode.DRAW, false, false],
		["digger", Game.MODE_NAMES[Game.Mode.SITE], MenuStyle.SITE_COLOR, Game.Mode.SITE, false, false],
		["flag", Game.MODE_NAMES[Game.Mode.RACE], MenuStyle.MODE_COLORS[1], Game.Mode.RACE, false, false],
		["team", "Team", MenuStyle.MODE_COLORS[2], Game.Mode.RACE, true, false],
		["trophy", "Pokal", MenuStyle.MODE_COLORS[3], Game.Mode.RACE, false, true],
		["clock", Game.MODE_NAMES[Game.Mode.TIME_TRIAL], MenuStyle.MODE_COLORS[4], Game.Mode.TIME_TRIAL, false, false],
	]
	var card_size := Vector2(190, 390)
	var hint := MenuStyle.shadowed(UiKit.label("", 42, Color.WHITE, 14, UiKit.INK))
	for spec: Array in cards:
		var button := MenuStyle.mode_card(spec[0], spec[1], spec[2], card_size)
		button.pressed.connect(_on_mode_picked.bind(spec[3], spec[4], spec[5]))
		row.add_child(MenuStyle.holder(button))
		MenuStyle.pop_on_focus(button)
		button.focus_entered.connect(func() -> void: hint.text = _mode_hint(spec[3], spec[4], spec[5]))
		if spec[4]:
			_team_button = button
		elif spec[5]:
			_cup_button = button
		else:
			_mode_buttons[spec[3]] = button
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	# The last row: the sticker album in the middle, "Ende" at the right.
	var quit_row := HBoxContainer.new()
	column.add_child(quit_row)
	var balance := Control.new()
	balance.custom_minimum_size.x = 220
	quit_row.add_child(balance)
	_album_button = _make_album_button()
	var album_holder := MenuStyle.holder(_album_button)
	album_holder.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	quit_row.add_child(album_holder)
	# Two presses close the game: one stray press (down, then A) must not end the evening.
	var quit := UiKit.pill_button("exit", "Ende", Vector2(220, 84))
	_quit_button = quit
	quit.pressed.connect(_on_quit_pressed)
	quit.focus_exited.connect(_disarm_quit)
	quit.size_flags_vertical = Control.SIZE_SHRINK_END
	quit_row.add_child(quit)
	MenuStyle.pop_on_focus(quit, 1.05)

## The way into the album: a red book cover; stickers that wait to be stuck in peek out of it.
func _make_album_button() -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(430, 136)
	var color := Album.COVER
	button.add_theme_stylebox_override("normal", MenuStyle.card(color, 34, color.darkened(0.35), 6, 14))
	button.add_theme_stylebox_override("hover", MenuStyle.card(color.lightened(0.08), 34, Color.WHITE, 6, 16))
	button.add_theme_stylebox_override("pressed", MenuStyle.card(color.darkened(0.12), 34, Color.WHITE, 6, 8))
	button.add_theme_stylebox_override("focus", MenuStyle.focus_ring(34))
	button.add_child(MenuStyle.lip(color, 34, 18.0))
	button.add_child(MenuStyle.gloss(26))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -12
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiKit.icon_rect("album", 96, Color.WHITE))
	row.add_child(UiKit.label("Album", 56, Color.WHITE, 14, color.darkened(0.55)))
	button.add_child(row)
	button.pressed.connect(_open_album)
	MenuStyle.pop_on_focus(button, 1.05)
	return button

## Up to three new stickers look over the button's edge.
func _show_waiting_stickers() -> void:
	for old in _album_button.find_children("Waiting*", "", false, false):
		old.queue_free()
	var fresh := Game.album_fresh().slice(-3)
	for k in fresh.size():
		var view := StickerView.new(fresh[k], 120.0, 1)
		view.name = "Waiting%d" % k
		view.position = Vector2(350 + 62 * k, -34 + 14 * (k % 2))
		view.rotation = 0.14 * (k - 1)
		_album_button.add_child(view)
		var wave := view.create_tween().set_loops()
		wave.tween_property(view, "rotation", view.rotation + 0.16, 0.6).set_trans(Tween.TRANS_SINE)
		wave.tween_property(view, "rotation", view.rotation - 0.16, 0.6).set_trans(Tween.TRANS_SINE)

func _open_album() -> void:
	UiKit.play(self, "select")
	var book := AlbumBook.new()
	(_pages[Page.MODE] as Control).hide()
	add_child(book)
	_album = book
	# A sticker pressed twice: straight to the seats.
	book.play.connect(func(id: String) -> void:
		_album = null
		if Game.play_sticker(id):
			_show(Page.PLAYERS))
	book.closed.connect(func() -> void:
		_album = null
		(_pages[Page.MODE] as Control).show()
		_show_waiting_stickers()
		_album_button.grab_focus())

func _on_quit_pressed() -> void:
	if _quit_armed > 0.0:
		Game.quit_clean()
		return
	_quit_armed = QUIT_CONFIRM
	_quit_button.text = "Ende?"
	_quit_button.add_theme_stylebox_override("normal", MenuStyle.card(UiKit.SUN, 28, UiKit.INK, 5, 10))
	MenuStyle.bounce(_quit_button, 0.9)
	UiKit.play(self, "click")

func _disarm_quit() -> void:
	_quit_armed = 0.0
	_quit_button.text = "Ende"
	_quit_button.remove_theme_stylebox_override("normal")

## What a mode is, in one line for whoever can read.
static func _mode_hint(mode: int, team: bool, cup: bool) -> String:
	if team:
		return "Ihr zwei zusammen gegen die Spielzeuge."
	if cup:
		return "Drei Rennen hintereinander, am Ende gibt es einen Pokal."
	return {
		Game.Mode.FREE_DRIVE: "Allein auf der Strecke fahren, ohne Gegner und ohne Ziel.",
		Game.Mode.RACE: "Ein Rennen gegen die Spielzeuge.",
		Game.Mode.TIME_TRIAL: "Allein gegen die eigene beste Zeit.",
		Game.Mode.EXPLORE: "Frei durch eine Welt fahren: Sachen suchen, Verstecken oder Fangen spielen.",
		Game.Mode.RESCUE: "Das Telefon klingelt: Fahrt mit Blaulicht hin und helft!",
		Game.Mode.DRAW: "Malt eine Linie, daraus wird eure eigene Rennstrecke.",
		Game.Mode.SITE: "Baggern, kippen, walzen, bauen: Aus einem Acker wird ein ganzes Viertel.",
	}.get(mode, "")

## The line under the title of the options page.
func _refresh_hint() -> void:
	var text := _mode_hint(Game.mode, Game.team_race, Game.cup)
	if Game.mode == Game.Mode.EXPLORE:
		if Game.world and Game.world.mode_scene != "":
			text = "Im Sandkasten Bausteine sammeln."
		else:
			text = ["Fahrt herum und findet acht verlorene Sachen.", "Einer versteckt sich, der andere sucht.", "Einer fängt den anderen, dann wird getauscht."][Game.play]
	_options_hint.text = text
	_options_hint.visible = not _track_block.visible

func _on_mode_picked(mode: int, team := false, cup := false) -> void:
	Game.mode = mode as Game.Mode
	Game.mission_wish = ""
	Game.team_race = team
	Game.cup = cup
	UiKit.play(self, "select")
	_show(Page.OPTIONS)

# --- Page 2: options -----------------------------------------------------------------------

func _build_options_page() -> void:
	var page := _new_page(Page.OPTIONS)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 13)
	page.add_child(column)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 24)
	_options_icon = UiKit.icon_rect("flag", 90, Color.WHITE)
	title_row.add_child(_options_icon)
	_options_title = MenuStyle.shadowed(UiKit.label("", 84, Color.WHITE, 22, UiKit.INK))
	title_row.add_child(_options_title)
	column.add_child(title_row)
	_options_hint = MenuStyle.shadowed(UiKit.label("", 40, Color.WHITE, 14, UiKit.INK))
	_options_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_options_hint)

	# Strecke: a picture of each track, in two rows; he picks by what he sees.
	var track_group := ButtonGroup.new()
	var tracks_box := VBoxContainer.new()
	tracks_box.add_theme_constant_override("separation", 14)
	column.add_child(tracks_box)
	_track_block = tracks_box
	var per_row := ceili(Game.tracks.size() / 2.0) if Game.tracks.size() > 5 else Game.tracks.size()
	var picture_width := clampi((1840 - 16 * (per_row - 1)) / per_row - CARD_RIM.x, 200, 330)
	var track_row: HBoxContainer = null
	for i in Game.tracks.size():
		if i % per_row == 0:
			track_row = HBoxContainer.new()
			track_row.alignment = BoxContainer.ALIGNMENT_CENTER
			track_row.add_theme_constant_override("separation", 16)
			tracks_box.add_child(track_row)
		var def := Game.tracks[i]
		var button := _picture_button(def.picture(), def.display_name, track_group, picture_width, 0.5, 30)
		if def.picture() == null:   # a brand-new track: the shape of its road until a picture is taken
			var shape := TrackIcon.new(def.outline)
			shape.set_anchors_preset(Control.PRESET_FULL_RECT)
			button.get_child(0).get_child(0).add_child(shape)
		button.pressed.connect(func() -> void: Game.track = def)
		track_row.add_child(button)
		_track_buttons.append(button)

	# Pokal only: the cups instead of the tracks, each with its trophy and its three races.
	var cup_group := ButtonGroup.new()
	_cup_block = HBoxContainer.new()
	_cup_block.alignment = BoxContainer.ALIGNMENT_CENTER
	_cup_block.add_theme_constant_override("separation", 16)
	column.add_child(_cup_block)
	for cup in Cups.ALL:
		var button := _cup_card(cup, cup_group)
		button.pressed.connect(func() -> void: Game.cup_id = cup["id"])
		_cup_block.add_child(button)
		_cup_buttons.append(button)

	# Welt (Entdecken only): the living room or the toy town, a picture and the name.
	var world_group := ButtonGroup.new()
	var world_row := _option_row(column, "Welt")
	_world_block = world_row.get_parent() as Control
	for def in Game.worlds:
		var button := _picture_button(def.picture, def.display_name, world_group, [456, 392, 300][clampi(Game.worlds.size() - 3, 0, 2)]) if def.picture \
				else _option_button([def.icon], def.display_name, world_group, Vector2(520, 150))
		button.pressed.connect(func() -> void:
			Game.world = def
			_hide_block.visible = def.mode_scene == ""
			_refresh_hint())
		world_row.add_child(button)
		_world_buttons.append(button)

	# Malen: a new sheet, or a track they have painted before. Filled when the page opens.
	_draw_row = _option_row(column, "Eure Strecken")
	_draw_block = _draw_row.get_parent()

	# Baustelle: go on where they stopped, or start with an empty field.
	var site_group := ButtonGroup.new()
	var site_row := _option_row(column, "Baustelle")
	_site_block = site_row.get_parent()
	for spec: Array in [["digger", "Weiterbauen"], ["restart", "Neu anfangen"]]:
		var button := _small_option([spec[0]], spec[1], site_group, 420)
		site_row.add_child(button)
		_site_buttons.append(button)

	# Spiel (Entdecken only): the lost things, hide-and-seek or tag. The Sandkasten has its own game.
	var hide_group := ButtonGroup.new()
	var hide_row := _option_row(column, "Spiel")
	_hide_block = hide_row.get_parent()
	for i in Game.Play.size():
		var button := _small_option([["search", "hide", "tag"][i]], ["Suchen", "Verstecken", "Fangen"][i], hide_group, 300)
		button.pressed.connect(func() -> void:
			Game.play = i as Game.Play
			_refresh_hint())
		hide_row.add_child(button)
		_hide_buttons.append(button)

	# Einsatz: its picture.
	_seat_block = _picture_card(load("res://assets/ui/einsatz/fahren.jpg") as Texture2D, 620)
	column.add_child(_seat_block)

	# Tempo, weather and opponents side by side.
	var settings_row := HBoxContainer.new()
	settings_row.alignment = BoxContainer.ALIGNMENT_CENTER
	settings_row.add_theme_constant_override("separation", 70)
	column.add_child(settings_row)

	# Tempo: one, two or three arrows.
	var speed_group := ButtonGroup.new()
	var speed_row := _option_row(settings_row, "Tempo")
	for i in 3:
		var icons: Array[String] = []
		for k in i + 1:
			icons.append("chevron")
		var button := _small_option(icons, Game.SPEED_NAMES[i], speed_group, 172)
		button.pressed.connect(func() -> void: Game.speed_class = i as Game.SpeedClass)
		speed_row.add_child(button)
		_speed_buttons.append(button)

	# Wetter: the track's own light, rain or night.
	var weather_group := ButtonGroup.new()
	var weather_row := _option_row(settings_row, "Wetter")
	_weather_block = weather_row.get_parent()
	for i in 3:
		var button := _small_option([["sun", "rain", "moon"][i]], ["Sonne", "Regen", "Nacht"][i], weather_group, 172)
		button.pressed.connect(func() -> void: Game.weather = i as Atmosphere.Weather)
		weather_row.add_child(button)
		_weather_buttons.append(button)

	# Gegner: zero to three robots.
	var ai_group := ButtonGroup.new()
	var ai_buttons_row := _option_row(settings_row, "Gegner")
	_ai_row = ai_buttons_row.get_parent()
	for i in Game.MAX_AI + 1:
		var icons: Array[String] = []
		for k in i:
			icons.append("robot")
		var button := _small_option(icons, str(i), ai_group, 128)
		button.pressed.connect(func() -> void: Game.ai_count = i)
		ai_buttons_row.add_child(button)
		_ai_buttons.append(button)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 40)
	column.add_child(nav)
	# Back, music and rumble are icons only; "Weiter" is the one big button with a word.
	var back := UiKit.pill_button("arrow_left", "", Vector2(160, 100))
	back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.pressed.connect(func() -> void: _show(Page.MODE))
	nav.add_child(back)
	_music_button = UiKit.pill_button("music", "", Vector2(160, 100))
	_music_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_music_button.pressed.connect(func() -> void:
		Game.music_on = not Game.music_on
		Game.save_options()
		_refresh_music_button()
		Music.refresh("menu"))
	nav.add_child(_music_button)
	_refresh_music_button()
	_rumble_button = UiKit.pill_button("gamepad", "", Vector2(160, 100))
	_rumble_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rumble_button.pressed.connect(func() -> void:
		Game.rumble_on = not Game.rumble_on
		Game.save_options()
		_refresh_rumble_button()
		if Game.rumble_on:
			for pad in Input.get_connected_joypads():
				Input.start_joy_vibration(pad, 0.4, 0.6, 0.25))
	nav.add_child(_rumble_button)
	_refresh_rumble_button()
	_next_button = UiKit.pill_button("arrow_right", "Weiter", Vector2(420, 112))
	_next_button.add_theme_font_size_override("font_size", 56)
	MenuStyle.primary(_next_button)
	_next_button.pressed.connect(func() -> void:
		Game.save_options()
		UiKit.play(self, "select")
		_show(Page.PLAYERS))
	nav.add_child(_next_button)
	for nav_button in nav.get_children():
		MenuStyle.pop_on_focus(nav_button as Control, 1.06)

## The cards of "Malen": the empty sheet first (it is the one picked), then the kept drawings.
func _fill_drawings() -> void:
	for old in _draw_row.get_children():
		_draw_row.remove_child(old)
		old.queue_free()
	_drawing = null
	var group := ButtonGroup.new()
	var kept: Array[Drawing] = Game.drawings()
	var wide := 330 if kept.size() > 3 else 380
	for k in kept.size() + 1:
		var drawing: Drawing = kept[k - 1] if k > 0 else null
		var button := _picture_button(null, "Neu malen" if k == 0 else "Bild %d" % drawing.number, group, wide, 0.7)
		var sheet := PaintedMap.new(drawing)
		sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
		button.get_child(0).get_child(0).add_child(sheet)
		if k == 0:
			var crayon := UiKit.icon_rect("crayon", 170, Color.WHITE)
			crayon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
			sheet.add_child(crayon)
		button.pressed.connect(func() -> void: _drawing = drawing)
		_draw_row.add_child(button)
		button.button_pressed = k == 0

## Icon only: a faded pad means "no rumble".
func _refresh_rumble_button() -> void:
	_rumble_button.modulate = Color.WHITE if Game.rumble_on else Color(1, 1, 1, 0.4)

func _refresh_music_button() -> void:
	_music_button.icon = UiKit.icon("music" if Game.music_on else "music_off")

## A picture to look at, nothing to press.
func _picture_card(texture: Texture2D, wide: int) -> Control:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.custom_minimum_size = Vector2(wide, wide * 0.5625)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return picture

func _option_row(parent: Control, title: String) -> HBoxContainer:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 6)
	parent.add_child(block)
	block.add_child(MenuStyle.shadowed(UiKit.label(title, 40, Color.WHITE, 12, UiKit.INK)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	block.add_child(row)
	return row

func _option_button(icons: Array[String], text: String, group: ButtonGroup, min_size := Vector2(380, 120)) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = group
	button.custom_minimum_size = min_size
	var content := BoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 4)
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for icon_name in icons:
		content.add_child(UiKit.icon_rect(icon_name, 54 if icon_name == "robot" else 44, UiKit.INK))
	var text_label := UiKit.label(text, 44)
	content.add_child(text_label)
	if not icons.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(10, 0)
		content.add_child(gap)
		content.move_child(gap, content.get_child_count() - 2)
	button.add_child(content)
	MenuStyle.pop_on_focus(button, 1.05)
	return button

## A small, almost square option: icons above, one short word below.
func _small_option(icons: Array, text: String, group: ButtonGroup, wide: float) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = group
	button.custom_minimum_size = Vector2(wide, 126)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 0)
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not icons.is_empty():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 0)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for icon_name: String in icons:
			var painted := icon_name in ["sun", "rain", "moon", "search", "hide", "tag"]
			row.add_child(UiKit.icon_rect(icon_name, 72 if painted else 38 if icons.size() > 2 else 46, Color.WHITE if painted else UiKit.INK))
		content.add_child(row)
	var label := UiKit.label(text, 32 if not icons.is_empty() else 52)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(label)
	button.add_child(content)
	MenuStyle.pop_on_focus(button, 1.05)
	return button

## An option with a big picture and the name under it: he picks by what he sees.
func _picture_button(texture: Texture2D, text: String, group: ButtonGroup, wide: int, shape := 0.5625, font := 44) -> Button:
	var high := roundi(wide * shape)
	var button := _option_button([], text, group, Vector2(wide, high) + Vector2(CARD_RIM))
	var content := button.get_child(0) as BoxContainer
	content.vertical = true
	var picture := UiKit.rounded_picture(high, 20)
	picture.custom_minimum_size = Vector2(wide, high)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(picture.get_child(0) as TextureRect).texture = texture
	(picture.get_child(0) as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	content.add_child(picture)
	content.move_child(picture, 0)
	var label := content.get_child(1) as Label
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# A long name must stay inside its card.
	var size := mini(font, 36) if wide < 350 else font
	while size > 18 and label.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide - 6:
		size -= 1
	label.add_theme_font_size_override("font_size", size)
	return button

## One cup to pick: its trophy big on its colour, below it small pictures of its three races.
func _cup_card(cup: Dictionary, group: ButtonGroup) -> Button:
	const WIDE := 326
	const TALL := 230
	const SMALL := Vector2(102, 62)
	var button := _option_button([], cup["name"], group, Vector2(WIDE, TALL + SMALL.y + 26) + Vector2(CARD_RIM))
	var content := button.get_child(0) as BoxContainer
	content.vertical = true
	var label := content.get_child(0) as Label
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 38)
	var back := Panel.new()
	back.custom_minimum_size = Vector2(WIDE, TALL)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", UiKit.box(cup["color"], 20))
	var trophy := TextureRect.new()
	trophy.texture = Cups.picture(cup["id"])
	trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trophy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	trophy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(trophy)
	content.add_child(back)
	content.move_child(back, 0)
	var races := HBoxContainer.new()
	races.alignment = BoxContainer.ALIGNMENT_CENTER
	races.add_theme_constant_override("separation", 10)
	races.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id: String in cup["tracks"]:
		races.add_child(UiKit.track_picture(null if id == Cups.SURPRISE else Game.track_by_id(id), SMALL))
	content.add_child(races)
	content.move_child(races, 1)
	return button

# --- Page 3: players -----------------------------------------------------------------------

func _build_players_page() -> void:
	var page := _new_page(Page.PLAYERS)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	page.add_child(column)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 20)
	title_row.add_child(UiKit.icon_rect("gamepad", 70, Color.WHITE))
	title_row.add_child(MenuStyle.title("Wer fährt mit?", 62, UiKit.SUN))
	column.add_child(title_row)
	_slot_row = HBoxContainer.new()
	_slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_slot_row.add_theme_constant_override("separation", 30)
	column.add_child(_slot_row)
	# Between the two panels: one big button that swaps the sides (also Tab or a pad's View button).
	_swap_button = Button.new()
	_swap_button.icon = UiKit.icon("swap")
	_swap_button.expand_icon = true
	_swap_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_swap_button.custom_minimum_size = Vector2(150, 150)
	_swap_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_swap_button.add_theme_constant_override("icon_max_width", 96)
	# Never takes focus: Space or Enter must not press it by accident.
	_swap_button.focus_mode = Control.FOCUS_NONE
	_swap_button.pressed.connect(_swap_sides)
	_slot_row.add_child(_swap_button)
	_start_label = UiKit.label("", 54, UiKit.SUN, 16, UiKit.INK)
	_start_label.custom_minimum_size = Vector2(0, 66)
	column.add_child(_start_label)

func _enter_players_page() -> void:
	for slot in _slots:
		slot.queue_free()
	_slots.clear()
	# Only the time trial is for one driver. Free drive has two seats too ("catch Papa" needs a
	# kid and a grown-up); one player alone just leaves the other seat empty.
	var slot_count := 1 if Game.mode == Game.Mode.TIME_TRIAL else 2
	for i in slot_count:
		var slot := PlayerSlot.new(i if slot_count > 1 else -1)
		slot.taken_colors = _colors_taken_by_others
		_slot_row.add_child(slot)
		_slots.append(slot)
	_place_swap_button()
	# Players from the last race (or from before going back a page) are already in their
	# seats. Such a seat is "kept": see IDLE_SEAT.
	var returning: Array[InputSource] = _seated_before.duplicate()
	var same_sides := not returning.is_empty()
	if returning.is_empty():
		for cfg in Game.players:
			returning.append(cfg.source)
	var seat := 0
	for i in returning.size():
		var source := returning[i]
		if source == null or not source.is_connected_now() or _find_source(source.id) == null:
			continue
		# The same side as before where that seat exists and is free, else the next free seat.
		var want := i if same_sides and i < slot_count and _slots[i].state == PlayerSlot.SlotState.EMPTY else -1
		while want < 0 and seat < slot_count:
			if _slots[seat].state == PlayerSlot.SlotState.EMPTY:
				want = seat
			seat += 1
		if want < 0:
			break
		_slots[want].join(_find_source(source.id), want)
		_slots[want].kept = true
	_seated_before.clear()
	_grace = 0.0
	_idle_wait = 0.0
	for source in _sources:
		source.swallow_held()
	_start_timer = -1.0
	_start_label.text = ""

func _colors_taken_by_others(asking: PlayerSlot) -> Array:
	var taken := []
	for slot in _slots:
		if slot != asking and slot.state != PlayerSlot.SlotState.EMPTY:
			taken.append(slot.color_index)
	return taken

func _refresh_sources() -> void:
	var fresh := Game.list_sources()
	var merged: Array[InputSource] = []
	var old: Array[InputSource] = _sources.duplicate()
	for cfg in Game.players:
		if cfg.source != null and not old.has(cfg.source):
			old.append(cfg.source)
	var connected := Input.get_connected_joypads()
	for source in fresh:
		var known: InputSource = null
		var pad := source as PadSource
		if pad:
			# The pad we know on this device number is this pad. Two pads of one model share
			# their id scheme (model + order switched on), and the order shifts when one of
			# them drops out: matching by id would hand dad's seat to the kid's pad.
			for o in old:
				if o is PadSource and (o as PadSource).device == pad.device and not merged.has(o):
					known = o
		if known == null:
			for o in old:
				var taken := o is PadSource and connected.has((o as PadSource).device)
				if o.id == source.id and not merged.has(o) and not (pad and taken):
					known = o
			# A pad that came back on another device number.
			if known is PadSource and pad:
				(known as PadSource).device = pad.device
				known.label = source.label
		merged.append(known if known != null else source)
	_sources = merged
	for slot in _slots:
		if slot.state != PlayerSlot.SlotState.EMPTY and _find_source(slot.source.id) == null:
			slot.leave()
			_grace = LEFT_GRACE     # a pad that drops out must not start the race without him

func _find_source(id: String) -> InputSource:
	for source in _sources:
		if source.id == id:
			return source
	return null

func _slot_of(source: InputSource) -> PlayerSlot:
	for slot in _slots:
		if slot.state != PlayerSlot.SlotState.EMPTY and slot.source == source:
			return slot
	return null

func _process(delta: float) -> void:
	if _quit_armed > 0.0:
		_quit_armed -= delta
		if _quit_armed <= 0.0:
			_disarm_quit()
	if _page != Page.PLAYERS:
		return
	var joined := 0
	for source in _sources:
		var poll := source.menu_poll()
		var slot := _slot_of(source)
		if slot != null:
			slot.handle(poll)
			if slot.state == PlayerSlot.SlotState.EMPTY:
				_grace = LEFT_GRACE  # he left his seat: give him time to come back
		else:
			# Left or right takes the seat on that side. The join button takes the device's home
			# seat (W A S D left, arrow keys right), else the first free one.
			var want := -1
			if _slots.size() > 1 and poll.get("left", false):
				want = 0
			elif _slots.size() > 1 and poll.get("right", false):
				want = 1
			elif poll.get("accept", false):
				var home := _home_seat(source)
				if home >= 0 and _slots[home].state == PlayerSlot.SlotState.EMPTY:
					want = home
				else:
					for k in _slots.size():
						if _slots[k].state == PlayerSlot.SlotState.EMPTY:
							want = k
							break
			# Pushing toward a seat somebody has already taken: the free seat instead.
			if want >= 0 and _slots[want].state != PlayerSlot.SlotState.EMPTY:
				want = 1 - want if _slots.size() > 1 and _slots[1 - want].state == PlayerSlot.SlotState.EMPTY else -1
			if want >= 0 and _slots[want].state == PlayerSlot.SlotState.EMPTY:
				_slots[want].join(source, want)
				source.swallow_held()
	var all_ready := true
	var idle: Array[PlayerSlot] = []
	for slot in _slots:
		slot.modulate.a = 1.0
		if slot.state == PlayerSlot.SlotState.JOINED:
			slot.silent_for += delta
		if slot.state == PlayerSlot.SlotState.JOINED and (slot.kept or slot.silent_for >= SILENT_SEAT):
			idle.append(slot)  # kept from the last race and nothing pressed yet, or left alone
		elif slot.state != PlayerSlot.SlotState.EMPTY:
			joined += 1
			all_ready = all_ready and slot.state == PlayerSlot.SlotState.READY
	_grace = maxf(_grace - delta, 0.0)
	if joined > 0 and all_ready and not idle.is_empty():
		# Everybody who is here is ready: a silent kept seat fades and then gives way.
		_idle_wait += delta
		for slot in idle:
			slot.modulate.a = lerpf(1.0, 0.35, _idle_wait / IDLE_SEAT)
			if _idle_wait >= IDLE_SEAT:
				slot.leave()
		all_ready = false
	else:
		_idle_wait = 0.0
		all_ready = all_ready and idle.is_empty() and _grace <= 0.0
	if joined > 0 and all_ready:
		if _start_timer < 0.0:
			_start_timer = START_DELAY
			_start_label.text = "Los geht's!"
		_start_timer -= delta
		if _start_timer <= 0.0:
			_start_race()
	else:
		_start_timer = -1.0
		_start_label.text = ""

## Two keyboard players: W A S D sits left, the arrow keys sit right (DECISIONS.md).
func _home_seat(source: InputSource) -> int:
	if _slots.size() > 1 and source is KeyboardSource:
		return clampi((source as KeyboardSource).layout, 0, 1)
	return -1

## Panels stay where they are; only this swaps them (button, Tab, or a pad's View button).
## The panel order is the screen order of the race: left panel = left half.
func _swap_sides() -> void:
	if _slots.size() < 2:
		return
	var a := _slots[0]
	_slots[0] = _slots[1]
	_slots[1] = a
	_slots[0].set_side(0)
	_slots[1].set_side(1)
	_place_swap_button()
	_start_timer = -1.0
	_grace = 0.0
	UiKit.play(self, "pop")

## Order in the row: left panel, swap button, right panel. The button shows only with two seats.
func _place_swap_button() -> void:
	if _slots.size() > 1:
		_slot_row.move_child(_slots[0], 0)
		_slot_row.move_child(_swap_button, 1)
		_slot_row.move_child(_slots[1], 2)
	_swap_button.visible = _slots.size() > 1

func _start_race() -> void:
	Game.players.clear()
	for slot in _slots:
		if slot.state == PlayerSlot.SlotState.READY:
			Game.players.append(slot.config())
	set_process(false)
	if Game.cup:
		Game.start_cup()
	elif Game.mode == Game.Mode.SITE:
		if _site_block.visible and _site_buttons[1].button_pressed:
			Game.forget_site()
		Game.start_race()
	elif Game.mode == Game.Mode.DRAW and _drawing:
		Game.race_on(DrawnTrack.def_for(_drawing))
	else:
		Game.start_race()

# --- Page switching ------------------------------------------------------------------------

func _new_page(page: Page) -> CenterContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_pages[page] = center
	return center

func _show(page: Page) -> void:
	if _page == Page.PLAYERS and page != Page.PLAYERS:
		# Going back keeps the seats and the picks for the way forward again.
		_seated_before.clear()
		for slot in _slots:
			_seated_before.append(slot.source if slot.state != PlayerSlot.SlotState.EMPTY else null)
			if slot.state != PlayerSlot.SlotState.EMPTY:
				slot.save_prefs()
	_page = page
	for key: Page in _pages:
		(_pages[key] as Control).visible = key == page
	MenuStyle.page_in(_pages[page] as Control)
	match page:
		Page.MODE:
			_show_waiting_stickers()
			(_cup_button if Game.cup or Game.came_from_cup else _team_button if Game.team_race else _mode_buttons[Game.mode] as Button).grab_focus()
			Game.came_from_cup = false
		Page.OPTIONS:
			_options_title.text = "Pokal" if Game.cup else "Team-Rennen" if Game.team_race else Game.MODE_NAMES[Game.mode]
			_options_icon.texture = UiKit.icon("trophy" if Game.cup else "team" if Game.team_race else ["wheel", "flag", "clock", "search", "siren", "crayon", "digger"][Game.mode])
			# A cup has its own three tracks; Entdecken has no track (it picks a world below).
			_cup_block.visible = Game.cup
			for k in Cups.ALL.size():
				if Cups.ALL[k]["id"] == Game.cup_id:
					_cup_buttons[k].button_pressed = true
			_track_block.visible = not Game.cup and Game.mode in [Game.Mode.FREE_DRIVE, Game.Mode.RACE, Game.Mode.TIME_TRIAL]
			_draw_block.visible = Game.mode == Game.Mode.DRAW
			if _draw_block.visible:
				_fill_drawings()
			_site_block.visible = Game.mode == Game.Mode.SITE and not Game.site_progress().is_empty()
			_site_buttons[0].button_pressed = true
			# Entdecken picks a world instead (when there is more than one).
			_world_block.visible = Game.mode == Game.Mode.EXPLORE and Game.worlds.size() > 1
			var world_index := Game.worlds.find(Game.world)
			if world_index >= 0:
				_world_buttons[world_index].button_pressed = true
			_hide_block.visible = Game.mode == Game.Mode.EXPLORE and Game.world != null and Game.world.mode_scene == ""
			_hide_buttons[Game.play].button_pressed = true
			_seat_block.visible = Game.mode == Game.Mode.RESCUE
			_ai_row.visible = Game.mode == Game.Mode.RACE or Game.mode == Game.Mode.DRAW
			_speed_buttons[Game.speed_class].button_pressed = true
			_weather_block.visible = not Game.mode in [Game.Mode.RESCUE, Game.Mode.SITE]  # its scenes are lit for the day
			_weather_buttons[Game.weather].button_pressed = true
			var track_index := Game.tracks.find(Game.track)
			if track_index >= 0:
				_track_buttons[track_index].button_pressed = true
			# Team is "us against the toys": there is always at least one toy (the race adds it).
			_ai_buttons[0].visible = not Game.team_race
			_ai_buttons[maxi(Game.ai_count, 1) if Game.team_race else Game.ai_count].button_pressed = true
			_refresh_hint()
			_next_button.grab_focus()
		Page.PLAYERS:
			_enter_players_page()

func _unhandled_input(event: InputEvent) -> void:
	if _page == Page.OPTIONS and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_show(Page.MODE)
	elif _page == Page.PLAYERS:
		# Esc always goes back. A pad's B button goes back only when nobody has joined yet,
		# because inside a panel B means "leave my seat".
		var key := event as InputEventKey
		var button := event as InputEventJoypadButton
		var anyone := false
		for slot in _slots:
			anyone = anyone or slot.state != PlayerSlot.SlotState.EMPTY
		if (key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) \
				or (button and button.pressed and button.button_index == JOY_BUTTON_B and not anyone):
			get_viewport().set_input_as_handled()
			_show(Page.OPTIONS)

## Tab (or a pad's View button) swaps the sides. Read before the GUI, so focus moves never eat it.
func _input(event: InputEvent) -> void:
	if _page == Page.PLAYERS and _is_swap_press(event):
		get_viewport().set_input_as_handled()
		_swap_sides()

func _is_swap_press(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_TAB:
		return true
	var button := event as InputEventJoypadButton
	return button != null and button.pressed and button.button_index == JOY_BUTTON_BACK

# --- Dev helper: "-- --shot=<png> --page=mode|options|players" saves a picture of a page ---

func _dev_shot() -> void:
	var page_name: String = Game.smoke_args.get("page", "mode")
	if page_name == "album" or Game.smoke_args.has("album"):
		# "--page=album --album=N": double page N of an album that is about half full, two stickers new.
		# "--page=mode --album=N": the button with waiting stickers.
		Game.set("_settings", ConfigFile.new())
		var earned: Array[String] = []
		for page: Dictionary in Album.pages():
			for id: String in page["stickers"]:
				for times in [0, 1, 1, 2, 0, 4, 1][hash(id) % 7]:
					earned.assign([id])
					Game.earn(earned)
		var here: Array = Album.pages()[int(Game.smoke_args.get("album", "0"))]["stickers"].filter(func(id: String) -> bool: return Game.album_count(id) > 0)
		Game.album_seen(Game.album_fresh().filter(func(id: String) -> bool: return not here.slice(1, 4).has(id)))
		_show_waiting_stickers()
		if page_name == "album":
			_open_album()
			if Game.smoke_args.has("go"):    # "--go=1": the arrow of a sticker that can be played
				_album.call_deferred("_press")
		elif Game.smoke_args.has("pop"):
			# "--pop=N": N new stickers land at the edge of the picture, as after a race.
			StickerPop.show_new(self, Album.pages()[0]["stickers"].slice(0, int(Game.smoke_args["pop"])), 0.0)
	elif page_name != "mode":
		# "--mode=free|explore|trial|team|cup": the pages as that mode shows them.
		var mode_name: String = Game.smoke_args.get("mode", "race")
		Game.mode = {"free": Game.Mode.FREE_DRIVE, "trial": Game.Mode.TIME_TRIAL, "explore": Game.Mode.EXPLORE, "rescue": Game.Mode.RESCUE, "draw": Game.Mode.DRAW, "site": Game.Mode.SITE}.get(mode_name, Game.Mode.RACE)
		Game.team_race = mode_name == "team"
		Game.play = clampi(int(Game.smoke_args.get("play", "0")), 0, 2) as Game.Play
		if mode_name == "site":
			Game.set("_site", {"project": 1, "phase": 2})
		if mode_name == "draw":  # an album of painted tracks to look at
			Game.set("_settings", ConfigFile.new())
			for k in 4:
				Game.keep_drawing(Drawing.sample(3 - k))
		Game.cup = mode_name == "cup"
		_show(Page.OPTIONS)
	if page_name == "join":
		_show(Page.PLAYERS)
		set_process(false)
	if page_name == "players":
		_show(Page.PLAYERS)
		# Both on the keyboard, as a new family would see it: W A S D (Profi) left,
		# arrow keys (Kind) right and ready. "--swap=1" presses the swap button.
		Game.set("_settings", ConfigFile.new())
		# "--pad=1": two (pretend) pads instead of the two keyboard halves, left Profi.
		var pads: bool = Game.smoke_args.get("pad", "0") == "1"
		_slots[0].join(PadSource.new(0, 0) if pads else _sources[0], 0)
		_slots[1].join(PadSource.new(1, 1) if pads else _sources[1], 1)
		if pads:
			_slots[0].control_mode = Game.ControlMode.FULL
		_slots[1].handle({"accept": true})
		# "--driver=N": the left player shows driver N (menu order), to look at a new toy in its kart.
		if Game.smoke_args.has("driver"):
			_slots[0].driver_index = posmod(int(Game.smoke_args["driver"]), Game.drivers.size())
		_slots[0].handle({"down": true})
		if Game.smoke_args.get("swap", "0") == "1":
			_swap_sides()
		set_process(false)
	await get_tree().create_timer(float(Game.smoke_args.get("shot_at", "1.0"))).timeout
	get_viewport().get_texture().get_image().save_png(Game.smoke_args["shot"])
	Game.quit_clean()

## "-- --perf=<page> [--seconds=N]": average frame rate of a menu page (run with --disable-vsync).
func _dev_perf() -> void:
	var page_name: String = Game.smoke_args.get("perf", "mode")
	if page_name == "players":
		Game.mode = Game.Mode.RACE
		_show(Page.PLAYERS)
		Game.set("_settings", ConfigFile.new())
		_slots[0].join(_sources[0], 0)
		_slots[1].join(_sources[1], 1)
		set_process(false)
	await get_tree().create_timer(2.0).timeout
	var seconds := float(Game.smoke_args.get("seconds", "10"))
	var frames := Engine.get_frames_drawn()
	var start := Time.get_ticks_usec()
	var last := start
	var worst := 0
	while Time.get_ticks_usec() - start < seconds * 1000000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
	var fps := (Engine.get_frames_drawn() - frames) / ((Time.get_ticks_usec() - start) / 1000000.0)
	print("MENU PERF page=%s backdrop=%s fps=%.1f worst_frame_ms=%.1f" % [page_name,
		Game.smoke_args.get("backdrop", "1"), fps, worst / 1000.0])
	Game.quit_clean()
