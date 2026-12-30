class_name StickerView extends Control
## One sticker of the album (Album): its picture with a soft shadow, or only its place while the
## family does not have it yet. From the third time on it glitters.

var id := ""

var _shadow := TextureRect.new()
var _picture := TextureRect.new()
var _mat := ShaderMaterial.new()

func _init(p_id: String, side: float, times: int) -> void:
	id = p_id
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = load("res://assets/shaders/sticker.gdshader")
	for rect: TextureRect in [_shadow, _picture]:
		rect.texture = Album.picture(id)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rect)
	_shadow.modulate = Color(0.16, 0.10, 0.03, 0.30)
	_shadow.position.y = side * 0.03
	_picture.material = _mat
	set_times(times)

## How often it was earned: 0 = only the place.
func set_times(times: int) -> void:
	_shadow.visible = times > 0
	_mat.set_shader_parameter("empty", 0.0 if times > 0 else 1.0)
	_mat.set_shader_parameter("glitter", 1.0 if times >= Album.GLITTERS else 0.0)

## Lands on the page: from big and high to flat, with a tilt of its own.
func slap(delay := 0.0, seconds := 0.32) -> void:
	set_times(maxi(1, Game.family.album_count(id)))
	scale = Vector2.ONE * 2.3
	modulate.a = 0.0
	var tilt := rotation
	rotation = tilt + 0.5
	var tween := create_tween()
	tween.tween_interval(maxf(delay, 0.001))
	tween.tween_property(self, "modulate:a", 1.0, seconds * 0.5)
	tween.parallel().tween_property(self, "scale", Vector2.ONE * 0.94, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "rotation", tilt, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: UiKit.play(self, "pop", -2.0))
	tween.tween_property(self, "scale", Vector2.ONE * 1.12, 0.12).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)

## Pressed: it wobbles.
func wobble() -> void:
	pivot_offset = size * 0.5
	var tilt := rotation
	var tween := create_tween()
	tween.tween_method(func(s: float) -> void:
		rotation = tilt + sin(s * 22.0) * 0.22 * (1.0 - s)
		scale = Vector2.ONE * (1.0 + 0.28 * sin(s * PI)), 0.0, 1.0, 0.7)
