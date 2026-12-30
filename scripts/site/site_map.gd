class_name SiteMap extends OpenMap
## The floor map of the Baustelle: earth never gets steeper than a kart can climb, so neighbouring
## cells join over a bigger step, and the heights follow the digging, some cells every tick.

const STEEP := 1.7
const EACH := 60

var _next := 0

func _joining(flat: int, h: float) -> int:
	for level in levels:
		var j := level * plane + flat
		if blocked[j] == 0 and absf(height[j] - h) <= STEEP:
			return j
	return -1

## `least`: nobody gets lower than this (the water carries them).
func follow(earth: Earth, least := -100.0) -> void:
	for k in EACH:
		_next = (_next + 1) % plane
		if levels == 1 or height[_next + plane] < -999.0:   # not under the bridge
			height[_next] = maxf(earth.height_at(center(_next)), least)

## After a house was put up or a bridge was laid.
func forget() -> void:
	_known.resize(0)
	_joined.clear()
