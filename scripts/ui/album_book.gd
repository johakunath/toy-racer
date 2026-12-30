class_name AlbumBook extends Control
## The family's sticker album: a book on a wooden table. Left and right walk over the stickers and
## turn the pages, a press makes the sticker wobble and sing. A track, a world or a mission then
## shows a green arrow: one more press and it starts. New ones are stuck in while he watches. What
## is missing shows as a pale shape, so he can see what there is to win.
## Any device and the mouse work; Esc or B closes it.

signal closed
signal play(id: String)

const PAGE := Vector2(790, 800)
const TOP := 172.0
const MIDDLE := 960.0
const PAPER := Color("fff6df")
const FLIP := 0.17               ## seconds for half a turn
const STICK_EVERY := 0.6

var _pages: Array[Dictionary] = []
var _at := 0                     ## the open double page
var _cursor := Vector2i.ZERO     ## column (0..5 over both pages), row
var _sides: Array[Control] = [null, null]
var _spots := {}                 ## Vector2i -> StickerView
var _rows := 2
var _ring := Panel.new()
var _name_label: Label
var _go: Panel                   ## the green arrow on a sticker that can be played
var _tabs: Array[Panel] = []
var _busy := 0.0
var _walked := false             ## he moved the cursor himself on this page: it no longer jumps to new stickers
var _arrows: Array[Control] = []
var _book := Control.new()

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = MenuStyle.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	_pages = Album.pages()
	_add_table()
	add_child(_book)
	_book.set_anchors_preset(Control.PRESET_FULL_RECT)
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in _pages.size():
		_tabs.append(_add_tab(k))
	_add_cover()
	_name_label = UiKit.label("", 62, Color.WHITE, 16, UiKit.INK)
	_name_label.position = Vector2(360, 994)
	_name_label.size = Vector2(1200, 80)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name_label)
	for side in 2:
		_arrows.append(_add_arrow(side))
	var home := _add_button("home", Vector2(30, 30), 108)
	home.gui_input.connect(func(event: InputEvent) -> void:
		if _is_click(event):
			_close())
	_ring.add_theme_stylebox_override("panel", MenuStyle.focus_ring(46))
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_child(_ring)
	_ring.z_index = 3
	_go = _panel(MenuStyle.card(Color("2fae45"), 56, Color.WHITE, 7, 12), Rect2(0, 0, 112, 112))
	var arrow := UiKit.icon_rect("play", 64, Color.WHITE)
	arrow.position = Vector2(27, 24)
	_go.add_child(arrow)
	_go.pivot_offset = _go.size * 0.5
	_go.mouse_filter = Control.MOUSE_FILTER_STOP
	_book.add_child(_go)
	_go.z_index = 4
	_go.hide()
	_go.gui_input.connect(func(event: InputEvent) -> void:
		if _is_click(event):
			_press())
	# It opens where new stickers wait.
	var fresh := Game.family.album_fresh()
	for k in range(_pages.size() - 1, -1, -1):
		for id: String in _pages[k]["stickers"]:
			if fresh.has(id):
				_at = k
	_open_page()
	_stick_new()
	get_viewport().gui_release_focus()

func _add_table() -> void:
	var wood := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/table_wood.gdshader")
	mat.set_shader_parameter("grain", load("res://assets/surfaces/veneer_detail.webp"))
	wood.material = mat
	wood.set_anchors_preset(Control.PRESET_FULL_RECT)
	wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wood)
	var light := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.93, 0.75, 0.30))
	gradient.set_color(1, Color(0.12, 0.05, 0.0, 0.62))
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.42, 0.3)
	glow.fill_to = Vector2(1.1, 1.0)
	light.texture = glow
	light.set_anchors_preset(Control.PRESET_FULL_RECT)
	light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(light)

func _add_cover() -> void:
	var cover := _panel(MenuStyle.card(Album.COVER, 40, Album.COVER.darkened(0.3), 6, 30), Rect2(MIDDLE - PAGE.x - 34, TOP - 26, PAGE.x * 2 + 68, PAGE.y + 60))
	_book.add_child(cover)
	for k in 4:   # the edges of the pages underneath
		var inset := 5.0 * k
		_book.add_child(_panel(UiKit.box(PAPER.darkened(0.16 - 0.03 * k), 20, Color(0.45, 0.33, 0.18, 0.25), 1),
			Rect2(MIDDLE - PAGE.x - 14 + inset, TOP + 14 - inset * 0.8, PAGE.x * 2 + 28 - inset * 2.0, PAGE.y)))

func _panel(style: StyleBox, rect: Rect2) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

## A coloured tab for every chapter, sticking out of the book.
func _add_tab(k: int) -> Panel:
	var spec := _pages[k]
	var tab := _panel(MenuStyle.card(spec["color"], 26, Color.WHITE, 5, 8), Rect2(0, 0, 150, 150))
	var icon := UiKit.icon_rect(spec["icon"], 76, Color.WHITE)
	icon.position = Vector2(37, 14)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_child(icon)
	tab.mouse_filter = Control.MOUSE_FILTER_STOP
	tab.gui_input.connect(func(event: InputEvent) -> void:
		if _is_click(event):
			_turn_to(k))
	_book.add_child(tab)
	return tab

func _add_arrow(side: int) -> Control:
	var arrow := _add_button("arrow_left" if side == 0 else "arrow_right", Vector2(24 if side == 0 else 1804, 520), 92)
	arrow.gui_input.connect(func(event: InputEvent) -> void:
		if _is_click(event):
			_turn_to(_at + (1 if side else -1)))
	return arrow

## A round white button for the mouse; the keys do not need it.
func _add_button(icon_name: String, at: Vector2, side: float) -> Control:
	var button := _panel(MenuStyle.card(Color.WHITE, roundi(side * 0.5), Color(UiKit.INK, 0.2), 4, 10), Rect2(at, Vector2(side, side)))
	var icon := UiKit.icon_rect(icon_name, side * 0.62, UiKit.INK)
	icon.position = Vector2.ONE * side * 0.19
	button.add_child(icon)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(button)
	return button

static func _is_click(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	return button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT

# --- Pages -----------------------------------------------------------------------------------

## One side (0 left, 1 right) of double page k with its stickers.
func _make_side(k: int, side: int) -> Control:
	var page := Control.new()
	page.size = PAGE
	page.position = Vector2(MIDDLE - PAGE.x if side == 0 else MIDDLE, TOP)
	page.pivot_offset = Vector2(PAGE.x if side == 0 else 0.0, PAGE.y * 0.5)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := UiKit.box(PAPER, 0)
	style.set_corner_radius(CORNER_TOP_LEFT if side == 0 else CORNER_TOP_RIGHT, 22)
	style.set_corner_radius(CORNER_BOTTOM_LEFT if side == 0 else CORNER_BOTTOM_RIGHT, 22)
	page.add_child(_panel(style, Rect2(Vector2.ZERO, PAGE)))
	# A frame in the chapter's colour, and the shadow in the fold.
	page.add_child(_panel(UiKit.box(Color.TRANSPARENT, 30, Color(_pages[k]["color"], 0.55), 6), Rect2(26, 26, PAGE.x - 52, PAGE.y - 52)))
	var fold := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.35, 0.22, 0.05, 0.42))
	gradient.set_color(1, Color(0.35, 0.22, 0.05, 0.0))
	var shade := GradientTexture2D.new()
	shade.gradient = gradient
	shade.width = 128
	shade.height = 4
	fold.texture = shade
	fold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fold.flip_h = side == 0
	fold.position = Vector2(PAGE.x - 90 if side == 0 else 0.0, 0)
	fold.size = Vector2(90, PAGE.y)
	fold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(fold)
	var ids: Array = _pages[k]["stickers"]
	var rows := _rows_of(k)
	var side_px := 226.0 if rows == 2 else 208.0
	var cell := Vector2((PAGE.x - 90.0) / 3.0, (PAGE.y - 90.0) / rows)
	var fresh := Game.family.album_fresh()
	for i in ids.size():
		if i / (3 * rows) != side:
			continue
		var local := i % (3 * rows)
		var id: String = ids[i]
		var waiting := fresh.has(id)
		var view := StickerView.new(id, side_px, 0 if waiting else Game.family.album_count(id))
		view.position = Vector2(45, 45) + cell * Vector2(local % 3 + 0.5, local / 3 + 0.5) - view.size * 0.5
		view.rotation = 0.0 if Game.family.album_count(id) == 0 else (float(hash(id) % 100) / 100.0 - 0.5) * 0.24
		view.mouse_filter = Control.MOUSE_FILTER_STOP
		var spot := Vector2i(local % 3 + 3 * side, local / 3)
		view.mouse_entered.connect(func() -> void:
			if Game.mouse_active and _busy <= 0.0:
				_select(spot))
		view.gui_input.connect(func(event: InputEvent) -> void:
			if _is_click(event):
				_select(spot)
				_press())
		page.add_child(view)
		page.set_meta("spot_%d_%d" % [spot.x, spot.y], view)
	return page

func _rows_of(k: int) -> int:
	return 2 if (_pages[k]["stickers"] as Array).size() <= 12 else 3

func _open_page() -> void:
	for side in 2:
		if _sides[side]:
			_sides[side].queue_free()
		_sides[side] = _make_side(_at, side)
		_book.add_child(_sides[side])
	_after_turn()

func _after_turn() -> void:
	_rows = _rows_of(_at)
	_spots.clear()
	for side in 2:
		for x in 6:
			for y in _rows:
				var key := "spot_%d_%d" % [x, y]
				if _sides[side].has_meta(key):
					_spots[Vector2i(x, y)] = _sides[side].get_meta(key)
	_book.move_child(_ring, -1)
	_place_tabs()
	for side in 2:
		_arrows[side].visible = (_at > 0) if side == 0 else (_at < _pages.size() - 1)
	if not _spots.has(_cursor):
		_cursor = Vector2i(clampi(_cursor.x, 0, 5), 0)
		if not _spots.has(_cursor):
			_cursor = Vector2i.ZERO
	_select(_cursor, false)

func _place_tabs() -> void:
	var x := MIDDLE - PAGE.x + 40.0
	# As wide as there is room for: with many chapters they get narrower.
	var each := minf(168.0, (PAGE.x * 2.0 - 62.0) / _tabs.size())
	for k in _tabs.size():
		var tab := _tabs[k]
		tab.position.x = x
		tab.size.x = each - 18.0
		(tab.get_child(tab.get_child_count() - 1) as Control).position.x = (tab.size.x - 76.0) * 0.5
		var tween := tab.create_tween()
		tween.tween_property(tab, "position:y", TOP - (134.0 if k == _at else 104.0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		x += each

func _turn_to(k: int) -> void:
	if _busy > 0.0 or k < 0 or k >= _pages.size() or k == _at:
		return
	var on := k > _at
	_busy = FLIP * 2.0 + 0.05
	_go.hide()
	_at = k
	UiKit.play(self, "page", -3.0)
	_ring.hide()
	_walked = false
	_cursor = Vector2i(0 if on else 5, _cursor.y)
	# The leaf that turns: its front is the old page on that side, its back the new one opposite.
	var lifted := 1 if on else 0
	var front := _sides[lifted]
	var under := _make_side(k, lifted)
	var back := _make_side(k, 1 - lifted)
	var stays := _sides[1 - lifted]
	_book.add_child(under)
	_book.move_child(under, front.get_index())
	_book.add_child(back)
	back.scale.x = 0.0
	back.hide()
	_sides[lifted] = under
	_sides[1 - lifted] = back
	var tween := create_tween()
	tween.tween_property(front, "scale:x", 0.0, FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(front, "modulate", Color(0.72, 0.68, 0.6), FLIP)
	tween.tween_callback(func() -> void:
		front.queue_free()
		back.show()
		back.modulate = Color(0.72, 0.68, 0.6))
	tween.tween_property(back, "scale:x", 1.0, FLIP).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(back, "modulate", Color.WHITE, FLIP)
	tween.tween_callback(func() -> void:
		stays.queue_free()
		_ring.show()
		_after_turn()
		_stick_new())

## The stickers of this page nobody has seen yet are stuck in, one after the other.
func _stick_new() -> void:
	var ids: Array = _pages[_at]["stickers"].filter(func(id: String) -> bool: return Game.family.album_fresh().has(id))
	if ids.is_empty():
		return
	var delay := 0.55
	for spot: Vector2i in _spots:
		var view: StickerView = _spots[spot]
		if not ids.has(view.id):
			continue
		var place := StickerView.new(view.id, view.size.x, 0)   # its place stays visible underneath
		place.position = view.position
		view.get_parent().add_child(place)
		view.get_parent().move_child(place, view.get_index())
		view.rotation = (float(hash(view.id) % 100) / 100.0 - 0.5) * 0.24
		view.slap(delay)
		var last := spot
		var here := _at
		get_tree().create_timer(delay + 0.3).timeout.connect(func() -> void:
			if not is_instance_valid(self) or _at != here or _busy > 0.0:
				return
			UiKit.play(self, "star", -5.0)
			if not _walked:
				_select(last, false))
		delay += STICK_EVERY
	Game.family.album_seen(ids)

# --- Cursor ----------------------------------------------------------------------------------

func _select(spot: Vector2i, sound := true) -> void:
	if not _spots.has(spot):
		return
	if sound and spot != _cursor:
		UiKit.play(self, "click", -8.0)
	if spot != _cursor:
		_go.hide()
	_cursor = spot
	var view: StickerView = _spots[spot]
	var on := view.get_parent() as Control
	_ring.size = view.size + Vector2(26, 26)
	_ring.pivot_offset = _ring.size * 0.5
	_ring.position = on.position + view.position - Vector2(13, 13)
	_ring.scale = Vector2.ONE * 0.86
	var tween := _ring.create_tween()
	tween.tween_property(_ring, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_name_label.text = Album.title(view.id) if Game.family.album_count(view.id) > 0 else "?"

func _press() -> void:
	if not _spots.has(_cursor):
		return
	_walked = true
	var view: StickerView = _spots[_cursor]
	if Game.family.album_count(view.id) == 0:
		UiKit.play(self, "plop", -6.0)
		view.wobble()
		return
	if _go.visible:
		UiKit.play(get_parent(), "select")
		play.emit(view.id)
		queue_free()
		return
	view.wobble()
	if Album.playable(view.id):
		_show_go(view)
	var sound := Album.sound(view.id)
	var player := AudioStreamPlayer.new()
	player.stream = load("res://assets/sfx/%s.wav" % sound[0])
	player.pitch_scale = sound[1]
	player.volume_db = -3.0
	player.bus = &"Effects"
	add_child(player)
	player.play()
	get_tree().create_timer(2.2).timeout.connect(player.queue_free)   # the siren would sing for ever

func _show_go(view: StickerView) -> void:
	_go.position = (view.get_parent() as Control).position + view.position + view.size - _go.size * 0.72
	_go.scale = Vector2.ONE * 0.2
	_go.show()
	_book.move_child(_go, -1)
	var tween := _go.create_tween()
	tween.tween_interval(0.25)
	tween.tween_property(_go, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_go, "scale", Vector2.ONE * 1.14, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_go, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)

func _move(way: Vector2i) -> void:
	_walked = true
	var next := _cursor + way
	if way.x != 0:
		while next.x >= 0 and next.x < 6 and not _spots.has(next):
			next.x += way.x      # a gap at the end of the page
		if next.x < 0 or next.x > 5:
			_turn_to(_at + way.x)
			return
	if _spots.has(next):
		_select(next)

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var ways := {"ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT, "ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN}
	for action: String in ways:
		# A stick sends an event for every tremble: only the push counts, held keys repeat.
		if event.is_action_pressed(action, true) and (not event is InputEventJoypadMotion or Input.is_action_just_pressed_by_event(action, event)):
			get_viewport().set_input_as_handled()
			if _busy <= 0.0:
				_move(ways[action])
			return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_press()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

func _process(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)

func _close() -> void:
	UiKit.play(get_parent(), "select")
	closed.emit()
	queue_free()
