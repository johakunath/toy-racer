class_name HideHud extends Control
## The overlay of "Verstecken": the curtain with two shut eyes that counts to ten over the seeker's
## half, big words for each half, and four lights for the four rounds.

var _game: HideGame
var _curtain: HideCurtain
var _words: Array[Label] = []
var _big: Label
var _lights: Array[Panel] = []
var _hints: Array[PanelContainer] = []
var _word_left: Array[float] = [0.0, 0.0]

func _init(game: HideGame) -> void:
	_game = game
	name = "HideHud"
	theme = UiKit.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)

func _ready() -> void:
	var count := _game.explorers.size()
	_curtain = HideCurtain.new()
	add_child(_curtain)
	_curtain.visible = false
	for k in count:
		var word := MenuStyle.shadowed(UiKit.label("", 66, Color.WHITE, 18, UiKit.INK))
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.anchor_left = float(k) / count
		word.anchor_right = float(k + 1) / count
		word.offset_top = 46
		word.offset_bottom = 146
		word.modulate.a = 0.0
		add_child(word)
		_words.append(word)
		var card := _hint_card(_game.explorers[k])
		card.anchor_left = (k + 0.5) / count
		card.anchor_right = card.anchor_left
		card.anchor_top = 1.0
		card.anchor_bottom = 1.0
		card.grow_horizontal = GROW_DIRECTION_BOTH
		card.grow_vertical = GROW_DIRECTION_BEGIN
		card.offset_bottom = -96
		card.visible = false
		add_child(card)
		_hints.append(card)
	_big = MenuStyle.shadowed(UiKit.label("Gefunden!", 130, UiKit.SUN, 30, UiKit.INK))
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.pin(_big, PRESET_CENTER_TOP, Vector2(-700, 60), Vector2(1400, 180))
	_big.pivot_offset = Vector2(700, 90)
	_big.visible = false
	add_child(_big)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.pin(row, PRESET_CENTER_BOTTOM, Vector2(-200, -74), Vector2(400, 48))
	add_child(row)
	for k in HideGame.ROUNDS:
		var light := Panel.new()
		light.custom_minimum_size = Vector2(46, 46)
		light.pivot_offset = Vector2(23, 23)
		light.size_flags_vertical = SIZE_SHRINK_CENTER
		light.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.55), 23, UiKit.INK, 5))
		row.add_child(light)
		_lights.append(light)

## What the hider's button does: slip into a hiding place, later giggle.
func _hint_card(e: Explorer) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = MOUSE_FILTER_IGNORE
	var box := UiKit.box(Color(1, 1, 1, 0.92), 26, e.color, 6)
	box.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var key := KeyHints.use_key(e.source)
	if key != "":
		row.add_child(KeyHints.key(key, 62))
	row.add_child(UiKit.icon_rect("hide", 84, Color.WHITE))
	return card

func _word(e: Explorer, text: String, seconds: float) -> void:
	var k := _game.explorers.find(e)
	_words[k].text = text
	_words[k].modulate.a = 1.0
	_words[k].pivot_offset = _words[k].size * 0.5
	_words[k].add_theme_font_size_override("font_size", UiKit.fit_font_size(text, size.x / _words.size() - 60.0, 66, 34))
	_word_left[k] = seconds
	MenuStyle.bounce(_words[k], 0.6)

func new_round() -> void:
	_big.visible = false
	start()

## The seeker's half goes dark, the hider's says what to do.
func start() -> void:
	var count := _game.explorers.size()
	var k := _game.explorers.find(_game.seeker)
	_curtain.anchor_left = float(k) / count
	_curtain.anchor_right = float(k + 1) / count
	_curtain.anchor_bottom = 1.0
	_curtain.offset_left = 0.0
	_curtain.offset_right = 0.0
	_curtain.offset_bottom = 0.0
	_curtain.close(_game.seeker.color)
	if _game.hider:
		_word(_game.hider, "Versteck dich!", 6.0)
		_hints[_game.explorers.find(_game.hider)].visible = true

func count(number: int) -> void:
	_curtain.count(number)
	UiKit.play(self, "pop", -6.0)

func hidden_now(e: Explorer) -> void:
	_word(e, "Pssst!", 2.5)

## Ten! He may look, and looks.
func eyes_open() -> void:
	_curtain.open()
	var who := "die Spielsachen"
	if _game.hider:
		who = _game.hider.display_name
		_word(_game.seeker, "Wo ist %s?" % who, 5.0)
	else:
		_word(_game.seeker, "Wer versteckt sich hier?", 5.0)

func peek(_e: Explorer, raw: Intent) -> void:
	if absf(raw.steer) > 0.5 or raw.horn or raw.use or raw.brake > 0.5:
		_curtain.tickle()

func found(round_nr: int) -> void:
	for word in _words:
		word.modulate.a = 0.0
	for card in _hints:
		card.visible = false
	_big.visible = true
	MenuStyle.bounce(_big, 0.3)
	var light := _lights[round_nr]
	var color := _game.seeker.color
	light.add_theme_stylebox_override("panel", UiKit.box(color, 23, UiKit.INK, 5))
	MenuStyle.bounce(light, 0.2)

func _process(delta: float) -> void:
	if _game.part == HideGame.Part.HIDE and not _curtain.visible and _game.seeker and _game.state == Explore.State.PLAYING:
		start()
	for k in _words.size():
		_word_left[k] -= delta
		if _word_left[k] < 0.0:
			_words[k].modulate.a = move_toward(_words[k].modulate.a, 0.0, delta * 2.0)
	if _game.state != Explore.State.PLAYING:
		_big.modulate.a = move_toward(_big.modulate.a, 0.0, delta * 0.8)

## Two big shut eyes on a blue curtain, and the number that is being counted.
class HideCurtain extends Control:
	const LASHES := 5
	var _color := Color.WHITE
	var _shown := 0.0            ## 0 = up, 1 = down over the half
	var _want := 0.0
	var _lid := 1.0              ## 1 = shut
	var _peek := 0.0
	var _cool := 0.0
	var _time := 0.0
	var _number: Label
	var _title: Label
	var _dots: Array[Dictionary] = []

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		clip_contents = true

	func _ready() -> void:
		_title = MenuStyle.shadowed(UiKit.label("Augen zu!", 76, Color.WHITE, 20, UiKit.INK))
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
		_title.offset_top = 70
		add_child(_title)
		_number = MenuStyle.shadowed(UiKit.label("", 260, UiKit.SUN, 40, UiKit.INK))
		_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_number.set_anchors_preset(PRESET_FULL_RECT)
		_number.anchor_top = 0.5
		_number.offset_top = 40
		_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_number)

	func close(color: Color) -> void:
		_color = color
		_want = 1.0
		_lid = 1.0
		visible = true
		_number.text = ""
		_dots.clear()

	func open() -> void:
		_want = 0.0
		_number.text = ""

	func count(number: int) -> void:
		_number.text = str(number)
		_number.pivot_offset = _number.size * 0.5
		MenuStyle.bounce(_number, 0.55)

	## A key while the eyes are shut: one eye blinks through, a bubble goes up.
	func tickle() -> void:
		if _cool > 0.0 or _want < 0.5:
			return
		_cool = 0.3
		_peek = 1.0
		_dots.append({"x": randf_range(0.1, 0.9), "y": 1.05, "r": randf_range(16.0, 44.0), "sway": randf() * TAU, "color": Game.PLAYER_COLORS[randi() % Game.PLAYER_COLORS.size()]})
		UiKit.play(self, "plop", -10.0)

	func _process(delta: float) -> void:
		_time += delta
		_cool -= delta
		_peek = move_toward(_peek, 0.0, delta * 2.5)
		_shown = move_toward(_shown, _want, delta * (2.6 if _want > 0.5 else 1.5))
		_lid = move_toward(_lid, 1.0 if _want > 0.5 else 0.0, delta * 5.0)
		if _want < 0.5 and _shown <= 0.0:
			visible = false
		for dot in _dots:
			dot["y"] -= delta * 0.28
		queue_redraw()

	func _draw() -> void:
		var drop := size.y * (1.0 - smoothstep(0.0, 1.0, _shown))
		_title.position.y = 70 - drop
		_number.position.y = size.y * 0.5 + 40 - drop
		draw_set_transform(Vector2(0, -drop))
		draw_rect(Rect2(Vector2(0, -40), size + Vector2(0, 40)), Color("2c469f"))
		# Folds of cloth, and stars.
		for k in 9:
			var x := size.x * (k + 0.5) / 9.0
			draw_rect(Rect2(x - size.x * 0.018, -40, size.x * 0.036, size.y + 40), Color(1, 1, 1, 0.045))
		for k in 26:
			var at := Vector2(fposmod(k * 0.381966 + 0.07, 1.0) * size.x, fposmod(k * 0.2718 + 0.13, 1.0) * size.y)
			draw_circle(at, 3.0 + k % 4 * 1.6, Color(1, 1, 1, 0.16 + 0.1 * sin(_time * 1.6 + k)))
		for dot in _dots:
			var at := Vector2((dot["x"] + 0.02 * sin(_time * 2.0 + dot["sway"])) * size.x, dot["y"] * size.y)
			draw_circle(at, dot["r"], Color(dot["color"], 0.5))
			draw_arc(at, dot["r"], 0.0, TAU, 28, Color(1, 1, 1, 0.75), 3.0, true)
			draw_circle(at - Vector2(dot["r"], dot["r"]) * 0.35, dot["r"] * 0.18, Color(1, 1, 1, 0.8))
		draw_rect(Rect2(0, size.y - 14, size.x, 14), _color)
		var r := minf(size.x * 0.13, 120.0)
		for side: float in [-1.0, 1.0]:
			var lid := _lid
			if side > 0.0:
				lid = minf(lid, 1.0 - 0.55 * _peek)
			_eye(Vector2(size.x * 0.5 + side * r * 1.32, size.y * 0.34), r, lid)
			draw_circle(Vector2(size.x * 0.5 + side * r * 2.35, size.y * 0.34 + r * 1.12), r * 0.34, Color("ff8fb0", 0.75))
		# He smiles: he knows what is coming.
		var mouth := Vector2(size.x * 0.5, size.y * 0.34 + r * 0.95)
		draw_arc(mouth, r * 0.42, 0.12 * PI, 0.88 * PI, 24, Color.WHITE, 13.0, true)

	func _eye(at: Vector2, r: float, lid: float) -> void:
		if lid < 0.97:
			draw_circle(at, r, Color.WHITE)
			draw_circle(at + Vector2(sin(_time * 2.0) * r * 0.2, r * 0.22), r * 0.5, UiKit.INK)
			draw_circle(at + Vector2(sin(_time * 2.0) * r * 0.2 - r * 0.16, r * 0.05), r * 0.14, Color.WHITE)
			# The lid comes down from above, as skin in the player's colour.
			var line := PackedVector2Array()
			var edge := lerpf(-r, r, lid)
			for k in 25:
				var a := PI + PI * k / 24.0
				line.append(at + Vector2(cos(a), sin(a)) * (r + 2.0))
			for k in 25:
				var x := cos(PI * k / 24.0) * (r + 2.0)
				var low := sqrt(maxf(r * r - minf(absf(x), r) * minf(absf(x), r), 0.0))
				line.append(at + Vector2(x, clampf(edge + 0.18 * r * (1.0 - x * x / (r * r)), -low, low)))
			if lid > 0.04:
				draw_colored_polygon(line, _color.lightened(0.15))
			draw_arc(at, r, 0.0, TAU, 48, UiKit.INK, 9.0, true)
			return
		draw_circle(at, r, _color.lightened(0.15))
		draw_arc(at, r, 0.0, TAU, 48, UiKit.INK, 9.0, true)
		draw_arc(at + Vector2(0, -r * 0.15), r * 0.72, 0.18 * PI, 0.82 * PI, 24, UiKit.INK, 12.0, true)
		for k in LASHES:
			var a := lerpf(0.22, 0.78, k / float(LASHES - 1)) * PI
			var way := Vector2(cos(a), sin(a))
			draw_line(at + Vector2(0, -r * 0.15) + way * r * 0.72, at + Vector2(0, -r * 0.15) + way * r * 0.98, UiKit.INK, 9.0, true)
