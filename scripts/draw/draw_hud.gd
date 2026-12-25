class_name DrawHud extends Control
## The overlay while the family paints: the drawing as a small map at the top, what each player does at
## the bottom of his half (crayon or stamp, with his keys), "Zum Start!" when the flag calls, and the
## sheet that turns over into the race.

const PAGE_SECONDS := 0.55
const HINT_SECONDS := 9.0

var _game: DrawGame
var _map: PaintedMap
var _word: Label
var _hints: Array[Control] = []
var _next: Array[TextureRect] = []
var _page: Panel
var _time := 0.0
var _called := false

func _init(game: DrawGame) -> void:
	_game = game
	name = "DrawHud"
	theme = UiKit.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)

func _ready() -> void:
	_map = PaintedMap.new()
	_map.drawing = _game.drawing
	UiKit.pin(_map, PRESET_CENTER_TOP, Vector2(-165, 18), Vector2(330, 236))
	add_child(_map)
	_word = MenuStyle.shadowed(UiKit.label("Mal deine Strecke!", 66, Color.WHITE, 18, UiKit.INK))
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.pin(_word, PRESET_CENTER_TOP, Vector2(-450, 262), Vector2(900, 90))
	add_child(_word)
	var count := _game.explorers.size()
	for k in count:
		var e := _game.explorers[k]
		var card := _hint_card(e)
		card.anchor_left = (k + 0.5) / count
		card.anchor_right = card.anchor_left
		card.anchor_top = 1.0
		card.anchor_bottom = 1.0
		card.grow_horizontal = GROW_DIRECTION_BOTH
		card.grow_vertical = GROW_DIRECTION_BEGIN
		card.offset_bottom = -26
		add_child(card)
		_hints.append(card)
	show_next(_game.next_kind())
	_page = Panel.new()
	_page.add_theme_stylebox_override("panel", UiKit.box(Color("fdfaf0"), 0))
	_page.mouse_filter = MOUSE_FILTER_IGNORE
	_page.size = get_viewport_rect().size * Vector2(1.1, 1.0)
	_page.position.x = get_viewport_rect().size.x * 1.05
	add_child(_page)

## "[<] [>] crayon" for the painter, "[Enter] tree" for whoever stamps; alone he gets both.
func _hint_card(e: Explorer) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = MOUSE_FILTER_IGNORE
	var box := UiKit.box(Color(1, 1, 1, 0.92), 26, e.color, 6)
	box.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	if e == _game.painter:
		for key in KeyHints.left_right(e.source) if not KeyHints.left_right(e.source).is_empty() else KeyHints.device_keys(e.source):
			row.add_child(KeyHints.key(key, 62))
		row.add_child(UiKit.icon_rect("crayon", 84, Color.WHITE))
	if _game.stampers.has(e):
		if e == _game.painter:
			var gap := Control.new()
			gap.custom_minimum_size.x = 22
			row.add_child(gap)
		var key := KeyHints.use_key(e.source)
		if key != "":
			row.add_child(KeyHints.key(key, 62))
		var picture := TextureRect.new()
		picture.custom_minimum_size = Vector2(92, 92)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(picture)
		_next.append(picture)
	return card

func show_next(kind: String) -> void:
	for picture in _next:
		picture.texture = load(Drawing.PICTURE % kind)
		picture.pivot_offset = picture.custom_minimum_size * 0.5
		MenuStyle.bounce(picture, 0.6)

func _process(delta: float) -> void:
	_time += delta
	_map.line = _game.line.points if _game.line else PackedVector2Array()
	for e in _game.explorers:
		var p := e.kart.ground_position()
		_map.dots[e.color] = Vector2(p.x, p.z)
	if _game.calls_home() and not _called:
		_called = true
		_word.text = "Zurück zum Start!"
		_word.modulate.a = 1.0
		MenuStyle.bounce(_word, 0.6)
		UiKit.play(self, "star")
	_map.beckon = 1.0 if _called else 0.0
	if not _called:
		_word.modulate.a = clampf(HINT_SECONDS * 0.6 - _time, 0.0, 1.0)

## The line is closed: only the big picture counts now.
func finish() -> void:
	_map.hide()
	_word.hide()
	for card in _hints:
		card.hide()

## The next page of the drawing pad slides over the screen; behind it the race is made.
func turn_page() -> void:
	var tween := create_tween()
	tween.tween_property(_page, "position:x", -20.0, PAGE_SECONDS * 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	UiKit.play(self, "slide", -6.0)
