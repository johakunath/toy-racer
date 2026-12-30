class_name SiteBot extends ExploreBot
## A driver for the checks who knows what to do on the Baustelle: it follows the way and presses the
## key where there is work.

var wants := false
var lazy := false                ## touches nothing at all
var _clock := 0.0

func _read_raw(control_mode: int) -> Dictionary:
	if lazy:
		return {}
	var raw := super(control_mode)
	_clock += 1.0 / Engine.physics_ticks_per_second
	if guide == Vector3.ZERO:
		raw["accelerate"] = 0.35
		raw["steer"] = sin(_clock * 0.7)
	if wants:
		raw["use"] = fmod(_clock, 0.5) < 0.3
		if control_mode == Game.ControlMode.FULL:
			raw["accelerate"] = 0.22
	return raw
