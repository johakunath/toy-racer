class_name Headlights extends Node3D
## A warm light in front of every kart, for the dark (races at night, the Kinderzimmer with the lamp
## off). `strength` 0..1 fades them. Karts are plain nodes here: world builders load this script too.

const REACH := 34.0
const BRIGHT := 9.0

var strength := 1.0
var _beams := {}   ## kart -> its light

## Puts the lights where the karts are; call it every frame.
func follow(karts: Array) -> void:
	for kart: Variant in _beams.keys():
		if not is_instance_valid(kart):   # he sits in another one now
			(_beams[kart] as Node).queue_free()
			_beams.erase(kart)
	for kart: Node3D in karts:
		if not is_instance_valid(kart):
			continue
		if not _beams.has(kart):
			_beams[kart] = _beam()
		var light: SpotLight3D = _beams[kart]
		light.light_energy = BRIGHT * strength
		var body := kart.get("visual") as Node3D
		light.visible = strength > 0.02 and (body == null or body.visible)   # who hides shines on nothing
		if light.visible:
			var forward: Vector3 = kart.call("forward")
			var at: Vector3 = (kart.call("ground_position") as Vector3) + Vector3(0, 1.1, 0) + forward * 1.2
			light.global_transform = Transform3D(Basis.looking_at(forward + Vector3(0, -0.12, 0), Vector3.UP), at)

func _beam() -> SpotLight3D:
	var beam := SpotLight3D.new()
	beam.light_color = Color(1.0, 0.93, 0.74)
	beam.spot_range = REACH
	beam.spot_angle = 34.0
	beam.spot_attenuation = 0.8
	beam.light_specular = 0.3
	add_child(beam)
	return beam
