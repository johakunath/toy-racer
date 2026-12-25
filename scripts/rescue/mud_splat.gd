class_name MudSplat extends Control
## Mud (or water, in other colours) on the camera's glass: fat blobs land on the picture, slide down slowly and are gone.

const STAY := 1.3
const GO := 1.7

class Blob:
	var at: Vector2
	var size: float
	var late: float
	var bits: Array[Vector3] = []    ## x, y, radius in shares of the size

var _dark: Color
var _light: Color
var _blobs: Array[Blob] = []
var _time := 0.0

func _init(count := 7, dark := Color(0.23, 0.13, 0.06), light := Color(0.36, 0.22, 0.11)) -> void:
	_dark = dark
	_light = light
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for k in count:
		var blob := Blob.new()
		# Round the edge of the picture, so what happens in the middle can be seen.
		var a := TAU * (k + rng.randf_range(-0.2, 0.2)) / count
		blob.at = Vector2(0.5 + cos(a) * rng.randf_range(0.34, 0.45), 0.46 + sin(a) * rng.randf_range(0.28, 0.4))
		blob.size = rng.randf_range(0.055, 0.1)
		blob.late = rng.randf_range(0.0, 0.25)
		for j in 11:
			var b := TAU * j / 11.0 + rng.randf_range(-0.2, 0.2)
			var far := rng.randf_range(0.55, 1.35)
			blob.bits.append(Vector3(cos(b) * far, sin(b) * far, rng.randf_range(0.5, 0.62) if far < 0.95 else rng.randf_range(0.12, 0.26)))
		_blobs.append(blob)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time > STAY + GO + 0.3:
		queue_free()

func _draw() -> void:
	for blob in _blobs:
		var t := _time - blob.late
		if t <= 0.0:
			continue
		var grow := 1.0 - pow(1.0 - clampf(t / 0.12, 0.0, 1.0), 3.0)
		var gone := smoothstep(STAY, STAY + GO, t)
		var r := blob.size * size.x * grow
		var mid := blob.at * size + Vector2(0, (0.012 * t + 0.16 * gone * gone) * size.y)
		var dark := Color(_dark, _dark.a * (1.0 - gone))
		var light := Color(_light, _light.a * (1.0 - gone))
		for pass_nr in 2:
			var color := dark if pass_nr == 0 else light
			var share := 1.0 if pass_nr == 0 else 0.8
			draw_circle(mid, r * 0.85 * share, color)
			for bit in blob.bits:
				draw_circle(mid + Vector2(bit.x, bit.y * (1.0 + gone * 0.8)) * r, bit.z * r * share, color)
