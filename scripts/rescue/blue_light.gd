class_name BlueLight extends Node3D
## Blue lights and siren on a vehicle on its way to help: two lamps that take turns, a blue glow on
## the street, and a toy's "ta-tue-ta-ta" that steps back after the first seconds. The yard's
## vehicles (digger, tractor, bin lorry) have orange ones and no siren.

const FLASH := 2.6               ## turns a second
const LOUD := -11.0
const QUIET := -21.0
const LOUD_SECONDS := 5.0

var _lights: Array[OmniLight3D] = []
var _lamps: Array[StandardMaterial3D] = []
var _siren: AudioStreamPlayer3D
var _time := 0.0

## `top` and `width` of the vehicle; `sound` for the first vehicle only (two sirens are a racket).
func _init(top: float, width: float, sound: bool, blue := true) -> void:
	name = "BlueLight"
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var at := Vector3(side * width * 0.3, top + 0.03, 0.1)
		var light := OmniLight3D.new()
		light.light_color = Color(0.2, 0.45, 1.0) if blue else Color(1.0, 0.55, 0.1)
		light.omni_range = 7.0
		light.position = at + Vector3(side * 0.3, 0.3, 0)
		add_child(light)
		_lights.append(light)
		var lamp := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.09
		ball.height = 0.18
		lamp.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.4, 1.0) if blue else Color(1.0, 0.5, 0.05)
		mat.emission_enabled = true
		mat.emission = Color(0.15, 0.45, 1.0) if blue else Color(1.0, 0.45, 0.05)
		lamp.material_override = mat
		lamp.position = at
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
		_lamps.append(mat)
	if sound and blue:
		_siren = AudioStreamPlayer3D.new()
		var stream := load("res://assets/sfx/siren.wav") as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		_siren.stream = stream
		_siren.bus = &"Effects"
		_siren.volume_db = LOUD
		_siren.max_distance = 80.0
		add_child(_siren)

func _ready() -> void:
	if _siren:
		_siren.play()

## Arrived: the lights keep turning, the siren is off. On the way again: on, loud at first.
func sound(on: bool) -> void:
	if _siren and on != _siren.playing:
		_time = 0.0
		if on:
			_siren.play()
		else:
			_siren.stop()

func _process(delta: float) -> void:
	_time += delta
	for i in 2:
		var on := fposmod(_time * FLASH + i * 0.5, 1.0) < 0.5
		_lights[i].light_energy = 5.0 if on else 0.0
		_lamps[i].emission_energy_multiplier = 7.0 if on else 0.3
	if _siren:
		_siren.volume_db = move_toward(_siren.volume_db, LOUD if _time < LOUD_SECONDS else QUIET, delta * 5.0)
