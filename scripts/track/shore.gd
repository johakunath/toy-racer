class_name Shore extends RefCounted
## The coast of Sandburg-Strand, the same line as in assets/shaders/shore.gdshaderinc: land to the
## north (smaller z), sea to the south, a cape with the lighthouse in the east.

const SEA_Y := -0.5
const SLOPE := 0.06            ## metres down per metre toward the sea
const CAPE := Vector2(212.0, 48.0)

## z of the water's edge at x (calm water).
static func z_at(x: float) -> float:
	var bay := 1.4 * sin(x * 0.05) + 0.6 * sin(x * 0.13 + 1.0)
	var cape := 62.0 * exp(-pow((x - 212.0) / 34.0, 2.0)) + 40.0 * exp(-pow((x + 190.0) / 46.0, 2.0))
	return 12.0 + bay + cape

## Height of the beach and the sea bed at a spot: rises above every dune far inland.
static func bed(x: float, z: float) -> float:
	return maxf(SEA_Y - (z - z_at(x)) * SLOPE, -7.0)
