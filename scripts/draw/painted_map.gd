class_name PaintedMap extends Control
## A drawing as a small picture: the sheet with the line, the pictures and where the karts are. In
## the middle of the screen while the family paints, and on the menu's cards of the kept tracks.

const SHEET := Vector2(112.0, 78.0)      ## metres the sheet is big

var drawing: Drawing
var dots := {}                           ## colour -> Vector2 (metres on the sheet)
var line := PackedVector2Array()         ## the line so far (or the whole one)
var beckon := 0.0                        ## 0..1: how much the flag calls

static var _textures := {}

var _time := 0.0

func _init(p_drawing: Drawing = null) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	if p_drawing:
		drawing = p_drawing
		line = p_drawing.line

func _process(delta: float) -> void:
	if not dots.is_empty() or beckon > 0.0:
		_time += delta
		queue_redraw()

## Kept, because a drawn texture has to live as long as the picture shows.
static func _texture(kind: String) -> Texture2D:
	if not _textures.has(kind):
		_textures[kind] = load(Drawing.PICTURE % kind)
	return _textures[kind]

func _at(p: Vector2) -> Vector2:
	var room := size - Vector2(16, 16)
	var fit := minf(room.x / SHEET.x, room.y / SHEET.y)
	return size * 0.5 + p * fit

func _draw() -> void:
	var paper := Rect2(Vector2.ZERO, size)
	draw_style_box(UiKit.box(Color("fdfaf0"), 18, Color("d9cfb4"), 4), paper)
	var fit := minf((size.x - 16.0) / SHEET.x, (size.y - 16.0) / SHEET.y)
	for k in range(1, int(size.x / 26.0)):
		draw_line(Vector2(k * 26.0, 6), Vector2(k * 26.0, size.y - 6), Color(0.45, 0.68, 0.95, 0.35), 1.5)
	for k in range(1, int(size.y / 26.0)):
		draw_line(Vector2(6, k * 26.0), Vector2(size.x - 6, k * 26.0), Color(0.45, 0.68, 0.95, 0.35), 1.5)
	if line.size() > 1:
		var way := PackedVector2Array()
		for p in line:
			way.append(_at(p))
		if drawing and line == drawing.line:
			way.append(way[0])
		var color := drawing.color if drawing else UiKit.INK
		draw_polyline(way, color.darkened(0.35), maxf(4.4 * fit, 7.0), true)
		draw_polyline(way, color, maxf(3.0 * fit, 4.6), true)
	if drawing:
		for picture in drawing.pictures:
			var tall: float = Drawing.TALL[picture["kind"]] * fit * 1.25
			var foot := _at(picture["at"])
			draw_texture_rect(_texture(picture["kind"]), Rect2(foot - Vector2(tall * 0.5, tall * 0.8), Vector2(tall, tall)), false)
	if beckon > 0.0 and not line.is_empty():
		var beat := 0.5 + 0.5 * sin(_time * 7.0)
		draw_arc(_at(line[0]), (6.0 + 3.0 * beat) * fit, 0.0, TAU, 32, Color(UiKit.SUN, beckon), 5.0, true)
	for color: Color in dots:
		var p := _at(dots[color])
		draw_circle(p, 9.0, Color.WHITE)
		draw_circle(p, 6.5, color)
