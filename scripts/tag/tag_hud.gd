class_name TagHud extends Control
## The overlay of "Fangen": who does what in each half, the countdown, a face at the edge of the
## picture that shows where the other one is, and six lights for the six rounds.

const FACE := 104.0
const EDGE := 74.0

var _game: TagGame
var _words: Array[Label] = []
var _word_left: Array[float] = [0.0, 0.0]
var _numbers: Array[Label] = []
var _faces: Array[Face] = []
var _lights: Array[Panel] = []
var _big: Label

func _init(game: TagGame) -> void:
	_game = game
	name = "TagHud"
	theme = UiKit.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)

func _ready() -> void:
	var count := _game.explorers.size()
	for k in count:
		var half := Control.new()
		half.mouse_filter = MOUSE_FILTER_IGNORE
		half.clip_contents = true
		half.anchor_left = float(k) / count
		half.anchor_right = float(k + 1) / count
		half.anchor_bottom = 1.0
		add_child(half)
		var other := _other(_game.explorers[k])
		var face := Face.new(other)
		half.add_child(face)
		_faces.append(face)
		var word := MenuStyle.shadowed(UiKit.label("", 66, Color.WHITE, 18, UiKit.INK))
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
		word.offset_top = 46
		word.offset_bottom = 146
		word.modulate.a = 0.0
		half.add_child(word)
		_words.append(word)
		var number := MenuStyle.shadowed(UiKit.label("", 240, UiKit.SUN, 40, UiKit.INK))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.set_anchors_preset(PRESET_FULL_RECT)
		number.offset_bottom = -260
		half.add_child(number)
		_numbers.append(number)
	_big = MenuStyle.shadowed(UiKit.label("Hab dich!", 130, UiKit.SUN, 30, UiKit.INK))
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.pin(_big, PRESET_CENTER_TOP, Vector2(-700, 60), Vector2(1400, 180))
	_big.pivot_offset = Vector2(700, 90)
	_big.visible = false
	add_child(_big)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	UiKit.pin(row, PRESET_CENTER_BOTTOM, Vector2(-250, -74), Vector2(500, 48))
	add_child(row)
	for k in TagGame.ROUNDS:
		var light := Panel.new()
		light.custom_minimum_size = Vector2(46, 46)
		light.pivot_offset = Vector2(23, 23)
		light.size_flags_vertical = SIZE_SHRINK_CENTER
		light.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.55), 23, UiKit.INK, 5))
		row.add_child(light)
		_lights.append(light)

func _other(e: Explorer) -> Explorer:
	for other in _game.everybody():
		if other != e:
			return other
	return e

func _word(e: Explorer, text: String, seconds: float) -> void:
	var k := _game.explorers.find(e)
	if k < 0:
		return  # the toy reads nothing
	_words[k].text = text
	_words[k].modulate.a = 1.0
	_words[k].pivot_offset = _words[k].size * 0.5
	_words[k].add_theme_font_size_override("font_size", UiKit.fit_font_size(text, size.x / _words.size() - 60.0, 66, 34))
	_word_left[k] = seconds
	MenuStyle.bounce(_words[k], 0.6)

func new_round() -> void:
	_big.visible = false
	_word(_game.catcher, "Fang %s!" % _game.runner.display_name, 5.0)
	_word(_game.runner, "Fahr weg!", 4.0)

## 3, 2, 1: only over the half of the one who waits.
func count(number: int) -> void:
	var k := _game.explorers.find(_game.catcher)
	if k < 0:
		return
	_numbers[k].text = str(number)
	_numbers[k].pivot_offset = _numbers[k].size * 0.5
	MenuStyle.bounce(_numbers[k], 0.55)

func off_you_go() -> void:
	for number in _numbers:
		number.text = ""

func caught(round_nr: int) -> void:
	for word in _words:
		word.modulate.a = 0.0
	_big.visible = true
	_big.modulate.a = 1.0
	MenuStyle.bounce(_big, 0.3)
	var light := _lights[round_nr]
	light.add_theme_stylebox_override("panel", UiKit.box(_game.catcher.color, 23, UiKit.INK, 5))
	MenuStyle.bounce(light, 0.2)

func _process(delta: float) -> void:
	for k in _words.size():
		_word_left[k] -= delta
		if _word_left[k] < 0.0:
			_words[k].modulate.a = move_toward(_words[k].modulate.a, 0.0, delta * 2.0)
	var playing := _game.state == Explore.State.PLAYING
	if not playing:
		_big.modulate.a = move_toward(_big.modulate.a, 0.0, delta * 0.8)
	for k in _faces.size():
		_faces[k].visible = playing and _game.part != TagGame.Part.CAUGHT
		if _faces[k].visible:
			_place_face(_faces[k], _game.views[k], (_faces[k].get_parent() as Control).size)

## Over the other kart when it is in the picture, else at the edge on the side to turn to.
func _place_face(face: Face, camera: Camera3D, room: Vector2) -> void:
	var p := face.who.kart.ground_position() + Vector3(0, 3.0, 0)
	var seen := camera.global_transform.affine_inverse() * p
	var at := Vector2(room.x * 0.5, room.y * 0.45)
	var side := 0.0
	var inside := false
	if seen.z < -0.5:
		var picture := camera.get_viewport().get_visible_rect().size
		at = camera.unproject_position(p) / picture * room
		inside = at.x > EDGE and at.x < room.x - EDGE
	if not inside:
		side = 1.0 if seen.x > 0.0 else -1.0
		at.x = room.x - EDGE if side > 0.0 else EDGE
	at.y = clampf(at.y - FACE * 0.5, 210.0, room.y - 260.0)
	face.aim(at, side, get_process_delta_time())

## A round picture of a toy with a tip that points to it.
class Face extends Control:
	var who: Explorer
	var _side := 0.0
	var _placed := false

	func _init(p_who: Explorer) -> void:
		who = p_who
		mouse_filter = MOUSE_FILTER_IGNORE
		size = Vector2(FACE, FACE)
		pivot_offset = size * 0.5
		var ring := Panel.new()
		ring.mouse_filter = MOUSE_FILTER_IGNORE
		ring.size = size
		ring.add_theme_stylebox_override("panel", UiKit.box(who.color, int(FACE * 0.5), UiKit.INK, 4))
		add_child(ring)
		var inner := FACE - 18.0
		var pic := UiKit.rounded_picture(inner, int(inner * 0.5))
		pic.position = Vector2.ONE * 9.0
		pic.size = Vector2(inner, inner)
		var driver := who.kart.visual.driver_def
		if driver and driver.portrait:
			(pic.get_child(0) as TextureRect).texture = driver.portrait
		add_child(pic)

	func aim(at: Vector2, side: float, delta: float) -> void:
		var corner := at - size * 0.5
		position = position.lerp(corner, minf(1.0, delta * 12.0)) if _placed else corner
		_placed = true
		if side != _side:
			_side = side
			queue_redraw()

	func _draw() -> void:
		var middle := size * 0.5
		var out := Vector2(_side, 0) if _side != 0.0 else Vector2(0, 1)
		var across := Vector2(-out.y, out.x)
		var base := middle + out * (FACE * 0.5 - 6.0)
		draw_colored_polygon(PackedVector2Array([base + across * 26.0, base + out * 30.0, base - across * 26.0]), UiKit.INK)
		draw_colored_polygon(PackedVector2Array([base + across * 17.0, base + out * 21.0, base - across * 17.0]), who.color)
