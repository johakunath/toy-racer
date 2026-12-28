class_name Surf extends RefCounted
## What a toy colour is made of. The kind travels in the alpha of the colour (255 = plain plastic,
## 247 = the next one ...), so every builder can say "this brown is wood" without other data:
## Surf.of(Color("8d4a28"), Surf.WOOD_X). Plain materials and the headless checks ignore it;
## SurfaceLook reads it when a world loads and toy.gdshader draws it.

enum {
	PLASTIC,      ## shiny toy plastic (every colour that says nothing)
	WOOD_X, WOOD_Y, WOOD_Z,          ## raw wood, grain along that axis
	VENEER_X, VENEER_Y, VENEER_Z,    ## polished wood
	LINEN,        ## sofa, curtains, cushions
	WOOL,         ## rugs, knitted things
	PLASTER,      ## painted walls
	ROCK, BARK, COBBLE, GRASS,
	HILL,         ## toy mountain: grass, rock and snow; colour red = height 0..1
	LEAVES,       ## hedge, bushes, plants
	GIFT,         ## wrapping paper, pattern after the colour
	FOAM,         ## puzzle mats
	METAL,
	NEEDLES,      ## Christmas tree
	PAPER,        ## matt card, books
	SATIN,        ## ribbons
	PLUSH,        ## soft toys
	CERAMIC,      ## glazed pots, mugs
	SOIL,
	PAINTED,      ## painted wood: silky, a hint of grain
	BOOK,         ## book spines: title bands and gold lines
	BAUBLE,       ## Christmas tree balls: tinted mirrors
	STREET,       ## asphalt and the lines painted on it
	SAND,         ## damp sand: sandbox, castles, beach
	RUBBER,       ## soft playground floor, pressed from granules
	GLOW,         ## lamps and neon: shines in its own colour (the last number that fits)
}

const STEP := 8

static var _unseen := -1

## Nobody looks: the checks skip everything that is only there for the eye. With `--looks=1` it is
## built all the same, so a mistake in that code shows without a graphics card.
static func unseen() -> bool:
	if _unseen < 0:
		_unseen = 1 if DisplayServer.get_name() == "headless" and not "--looks=1" in OS.get_cmdline_user_args() else 0
	return _unseen == 1

static func of(color: Color, kind: int) -> Color:
	return Color(color.r, color.g, color.b, (255.0 - kind * STEP) / 255.0)

static func kind_of(color: Color) -> int:
	return clampi(roundi((1.0 - color.a) * 255.0 / STEP), 0, 31)

## The kind with its grain along the longest side of a box (for WOOD_X and VENEER_X).
static func along(kind: int, size: Vector3) -> int:
	if kind != WOOD_X and kind != VENEER_X:
		return kind
	return kind + size.max_axis_index()
