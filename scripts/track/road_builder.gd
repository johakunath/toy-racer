class_name RoadBuilder extends RefCounted
## Builds the road of a round track along one smooth line: road, kerbs, barriers, embankments,
## decks and bridges, the floor and walls the karts touch, and the racing line. Nothing is a grid.
## The tracks made ahead of time use it (tools/round_track.gd, with the scenery round the road), and
## the tracks the family paints (DrawnTrack), while the game runs. So it names no autoload.
## The settings of a track ("cfg") are explained at the top of tools/build_round_track.gd.

## Looks of the road per zone ("zones": [[metres from the start, style], ...]; default "rennbahn").
const STYLES := {
	# Mountain (tools/track_alpine.gd): a groomed piste, blue ice, a stone viaduct, forest and
	# meadow tracks, plank bridges, and the lift: no road at all, only the line the cabins follow.
	"piste": {"road": Color("eef4ff"), "line": Color.TRANSPARENT, "kerb_a": Color("2f7fe8"), "kerb_b": Color("f3f6ff"),
		"barrier": Color("f4f8ff"), "skirt": Color("eef4ff"), "deck": true, "legs": false, "solid": true, "deck_color": Color("dfe9f8"), "mat": MAT_SNOW, "barrier_mat": MAT_SNOW_WALL},
	"eis": {"road": Color("8fd6f4"), "line": Color.TRANSPARENT, "kerb_a": Color("dff5ff"), "kerb_b": Color("5fb8ee"),
		"barrier": Color("7fd0f5"), "skirt": Color("bfe6fa"), "deck": true, "legs": false, "solid": true, "deck_color": Color("a6dcf6"), "mat": MAT_ICE, "barrier_mat": MAT_ICE},
	"viadukt": {"road": Color("b9b2a6"), "line": Color.TRANSPARENT, "kerb_a": Color("d8d0c2"), "kerb_b": Color("9c9488"),
		"barrier": Color("a49c90"), "skirt": Color("8a8378"), "deck": true, "legs": false, "deck_color": Color("8f887c"), "mat": MAT_COBBLES, "barrier_mat": MAT_WALL_STONE, "deck_mat": MAT_WALL_STONE},
	"pflaster": {"road": Color("b9b2a6"), "line": Color.TRANSPARENT, "kerb_a": Color("d8d0c2"), "kerb_b": Color("9c9488"),
		"barrier": Color("a49c90"), "skirt": Color("8a8378"), "deck": true, "legs": false, "solid": true, "deck_color": Color("8f887c"), "mat": MAT_COBBLES, "barrier_mat": MAT_WALL_STONE},
	"bergwald": {"road": Color("9a6c44"), "line": Color.TRANSPARENT, "kerb_a": Color("c98a4a"), "kerb_b": Color("8a5a30"),
		"barrier": Color("7a4c28"), "skirt": Color("3fb44a"), "deck": true, "legs": false, "solid": true, "deck_color": Color("6b4a2e"), "mat": MAT_FOREST_TRACK, "barrier_mat": MAT_LOG},
	"almweg": {"road": Color("b08a5c"), "line": Color.TRANSPARENT, "kerb_a": Color("e3241b"), "kerb_b": Color("f7f1e3"),
		"barrier": Color("a0692f"), "skirt": Color("3fb44a"), "deck": true, "legs": false, "solid": true, "deck_color": Color("7a5a38"), "mat": MAT_FOREST_TRACK, "barrier_mat": MAT_LOG},
	"bergbruecke": {"road": Color("b9803f"), "line": Color.TRANSPARENT, "kerb_a": Color("8a5a2c"), "kerb_b": Color("d9a35c"),
		"barrier": Color("8a5a2c"), "skirt": Color("8a5a2c"), "deck": true, "legs": false, "deck_color": Color("7a4c24"), "mat": MAT_WOOD, "barrier_mat": MAT_LOG},
	"luft_schnee": {"road": Color("eef4ff"), "line": Color.TRANSPARENT, "kerb_a": Color("2f7fe8"), "kerb_b": Color("f3f6ff"),
		"barrier": Color("f4f8ff"), "skirt": Color("eef4ff"), "deck": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_SNOW},
	"see": {"road": Color("d9b77c"), "line": Color.TRANSPARENT, "kerb_a": Color("e3241b"), "kerb_b": Color("f7f1e3"),
		"barrier": Color("2f7fe8"), "skirt": Color("3fb44a"), "deck": true, "legs": false, "solid": true, "open": true, "bare_edge": true, "mat": MAT_SAND},
	"seilbahn": {"road": Color("ffffff"), "line": Color.TRANSPARENT, "kerb_a": Color("ffffff"), "kerb_b": Color("ffffff"),
		"barrier": Color("ffffff"), "skirt": Color("ffffff"), "deck": true, "legs": false, "open": true, "bare_edge": true, "flat": true, "lift": true},
	# The street of an open world (tools/world_race.gd): only what the race adds is drawn.
	"strasse": {"road": Color("5a5d6b"), "line": Color("e9ecf5"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("e3241b"), "skirt": Color("5a5d6b"), "flat": true},
	"rennbahn": {"road": Color("4a4c5a"), "line": Color("e9ecf5"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2f7fe8"), "skirt": Color("3fb44a")},
	# Farm: a trodden field track between long rolls of straw.
	"feldweg": {"road": Color("a87848"), "line": Color.TRANSPARENT, "kerb_a": Color("c8281f"), "kerb_b": Color("f7f1e3"),
		"barrier": Color("e8bf55"), "skirt": Color("3fb44a"), "mat": MAT_FIELD_TRACK, "barrier_mat": MAT_STRAW},
	# Living room: a blue toy road on the wooden floor ...
	"holz": {"road": Color("2a6ae0"), "line": Color("f3f4f8"), "kerb_a": Color("ffc81e"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("e3241b"), "skirt": Color("c9874a"), "mat": MAT_PLASTIC},
	# ... a printed play-rug road ...
	"teppich": {"road": Color("4a4c5a"), "line": Color("f3f4f8"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2f7fe8"), "skirt": Color("e8483f"), "mat": MAT_RUG},
	# ... and an orange toy track in the play corner.
	"spielecke": {"road": Color("ff7412"), "line": Color("fff3c4"), "kerb_a": Color("8e44d8"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2fb84a"), "skirt": Color("3b8beb"), "mat": MAT_PLASTIC},
	# ... a giant ruler, the red blanket on the sofa, cushions to land on ...
	"lineal": {"road": Color("f0c878"), "line": Color("a8703c"), "kerb_a": Color("d9a04e"), "kerb_b": Color("f0c878"),
		"barrier": Color("e3241b"), "skirt": Color("c9874a"), "deck": true, "legs": false, "mat": MAT_WOOD},
	"decke": {"road": Color("b8323a"), "line": Color("ffe9c4"), "kerb_a": Color("f2b632"), "kerb_b": Color("f7efe0"),
		"barrier": Color("f2b632"), "skirt": Color("505256"), "deck": true, "legs": false, "flat": true, "mat": MAT_FABRIC},
	"kissen_gelb": {"road": Color("f2a71e"), "line": Color("fff6dc"), "kerb_a": Color("fff1c8"), "kerb_b": Color("f2a71e"),
		"barrier": Color("ffc84a"), "skirt": Color("d98f12"), "block": true, "mat": MAT_FABRIC},
	"kissen_blau": {"road": Color("1f93a8"), "line": Color("e8fbff"), "kerb_a": Color("d2f3f5"), "kerb_b": Color("1f93a8"),
		"barrier": Color("45b6c4"), "skirt": Color("167383"), "block": true, "mat": MAT_FABRIC},
	"kissen_rot": {"road": Color("dc3f63"), "line": Color("fff0f3"), "kerb_a": Color("ffd6df"), "kerb_b": Color("dc3f63"),
		"barrier": Color("f2708c"), "skirt": Color("b02c4c"), "block": true, "mat": MAT_FABRIC},
	# ... the wooden toy-train bridge and the runner on the coffee table.
	"holzbruecke": {"road": Color("e6b878"), "line": Color("fff1d2"), "kerb_a": Color("2f7fe8"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2fb84a"), "skirt": Color("c9874a"), "deck": true, "slats": Color("9a6532"), "mat": MAT_WOOD},
	"laeufer": {"road": Color("23707c"), "line": Color("ffe9c4"), "kerb_a": Color("ffb400"), "kerb_b": Color("f7efe0"),
		"barrier": Color("ffb400"), "skirt": Color("4a2c1a"), "deck": true, "legs": false, "flat": true, "mat": MAT_FABRIC},
	# Garden: the wooden garden bench (slats along the road, a deck on legs wherever raised) ...
	"bank": {"road": Color("c98a4b"), "line": Color("f6e7c8"), "kerb_a": Color("8a5a2e"), "kerb_b": Color("e7b86a"),
		"barrier": Color("2f9e4a"), "skirt": Color("3fb44a"), "deck": true, "slats": Color("8a5a2e"), "mat": MAT_WOOD},
	# Christmas: a green garland road spiralling up the tree, on toy-track legs ...
	"tanne": {"road": Color("1f8a3e"), "line": Color("ffd23a"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("ffd23a"), "skirt": Color("1f8a3e"), "deck": true, "lights": true, "flat": true, "mat": MAT_GARLAND},
	# ... and the sofa under a red blanket: a solid block down to the floor.
	"sofa": {"road": Color("c8102e"), "line": Color("f3f4f8"), "kerb_a": Color("f3f4f8"), "kerb_b": Color("c8102e"),
		"barrier": Color("505256"), "skirt": Color("505256"), "block": true, "mat": MAT_FABRIC},
	# Playground: soft red rubber with white lines ...
	"gummi": {"road": Color("b03a30"), "line": Color("f6f2e6"), "kerb_a": Color("2f7fe8"), "kerb_b": Color("ffc81e"),
		"barrier": Color("2f7fe8"), "skirt": Color("3fb44a"), "mat": MAT_RUBBER},
	"gummi_gruen": {"road": Color("2f8f7a"), "line": Color("f6f2e6"), "kerb_a": Color("ff7412"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("ff7412"), "skirt": Color("3fb44a"), "mat": MAT_RUBBER},
	# ... wooden boards under the climbing net and on the tower ...
	"kletternetz": {"road": Color("c98a4b"), "line": Color("f6e7c8"), "kerb_a": Color("e3241b"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("e3241b"), "skirt": Color("3fb44a"), "deck": true, "mat": MAT_WOOD},
	# ... the big yellow slide ...
	"rutsche": {"road": Color("f0a400"), "line": Color("ffe28a"), "kerb_a": Color("f7ad0c"), "kerb_b": Color("ee8a00"),
		"barrier": Color("ff7a00"), "skirt": Color("3fb44a"), "deck": true, "mat": MAT_PLASTIC},
	# ... and the parts whose floor comes from tools/track_play.gd: the seesaw's plank and the
	# loose boards of the wobbly bridge ("open" leaves the road out; karts still roll on it).
	"wippe": {"road": Color("ff7412"), "line": Color("f6f2e6"), "kerb_a": Color("ff7412"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("8e44d8"), "skirt": Color("3fb44a"), "deck": true, "open": true, "mat": MAT_PLASTIC},
	"wackelbruecke": {"road": Color("c98a4b"), "line": Color("f6e7c8"), "kerb_a": Color("8a5a2e"), "kerb_b": Color("e7b86a"),
		"barrier": Color("8a5a2e"), "skirt": Color("3fb44a"), "deck": true, "open": true, "bare_edge": true, "mat": MAT_WOOD},
	# Beach: damp sand by the water, a loose sand track over the dunes ...
	"strand": {"road": Color("b07f44"), "line": Color("fff6dc"), "kerb_a": Color("12a5b8"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("ff5a3c"), "skirt": Color("e2b567"), "skirt_mat": MAT_SAND, "mat": MAT_DAMP_SAND},
	"duene": {"road": Color("c18f4e"), "line": Color("fff6dc"), "kerb_a": Color("ff8a1e"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("12a5b8"), "skirt": Color("e2b567"), "skirt_mat": MAT_SAND, "mat": MAT_SAND},
	# ... the top of the castle wall and its courtyard (walls: tools/track_beach.gd) ...
	"mauer": {"road": Color("b98a48"), "line": Color("fff0c8"), "kerb_a": Color("b9853c"), "kerb_b": Color("e9c987"),
		"barrier": Color("d8a856"), "skirt": Color("d8a856"), "deck": true, "legs": false, "mat": MAT_DAMP_SAND},
	"burghof": {"road": Color("ad7c40"), "line": Color("fff0c8"), "kerb_a": Color("e3241b"), "kerb_b": Color("ffd23a"),
		"barrier": Color("d8a856"), "skirt": Color("d8a856"), "skirt_mat": MAT_SAND, "mat": MAT_DAMP_SAND},
	# ... wooden piers and drawbridges over the moat, and nothing at all under the jump.
	"steg": {"road": Color("c08d55"), "line": Color("f6e7c8"), "kerb_a": Color("12a5b8"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("e8dcc0"), "skirt": Color("e2b567"), "deck": true, "mat": MAT_WOOD},
	"zugbruecke": {"road": Color("a8703c"), "line": Color("f6e7c8"), "kerb_a": Color("6b4423"), "kerb_b": Color("c98a4b"),
		"barrier": Color("8a5a2e"), "skirt": Color("e2b567"), "deck": true, "legs": false, "mat": MAT_WOOD},
	"luft": {"road": Color("dcab60"), "line": Color("f6e7c8"), "kerb_a": Color("dcab60"), "kerb_b": Color("dcab60"),
		"barrier": Color("dcab60"), "skirt": Color("e2b567"), "deck": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_SAND},
	# Dinosaur country: a trodden clay path, black lava rock with glowing cracks on the volcano ...
	"dschungel": {"road": Color("a9683a"), "line": Color("fff0c8"), "kerb_a": Color("ffb21e"), "kerb_b": Color("f6efd8"),
		"barrier": Color("2f8f4a"), "skirt": Color("3fb44a"), "mat": MAT_SAND},
	"vulkan": {"road": Color("4a4852"), "line": Color("ffc07a"), "kerb_a": Color("ff6a1e"), "kerb_b": Color("35323c"),
		"barrier": Color("e8481c"), "skirt": Color("3a3640"), "deck": true, "legs": false, "deck_color": Color("3a3640"), "solid": true, "mat": MAT_BASALT},
	"luft_vulkan": {"road": Color("4a4852"), "line": Color("ffc07a"), "kerb_a": Color("ff6a1e"), "kerb_b": Color("35323c"),
		"barrier": Color("e8481c"), "skirt": Color("3a3640"), "deck": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_BASALT},
	# ... boards laid over old bones, and a ford where the river (tools/track_dino.gd) runs over the road.
	"knochen": {"road": Color("d9b98a"), "line": Color("fffaf0"), "kerb_a": Color("fff6e2"), "kerb_b": Color("c79a66"),
		"barrier": Color("fbf0d8"), "skirt": Color("3fb44a"), "deck": true, "legs": false, "deck_color": Color("a87c4e"), "mat": MAT_WOOD},
	"furt": {"road": Color("a9683a"), "line": Color("fff0c8"), "kerb_a": Color("ffb21e"), "kerb_b": Color("f6efd8"),
		"barrier": Color("2f8f4a"), "skirt": Color("3fb44a"), "open": true, "bare_edge": true, "mat": MAT_SAND},
	# Glowing glass in six colours between neon tubes, floating in space ("float": nothing below it).
	"regenbogen": {"road": Color("ffffff"), "line": Color("fff6d8"), "kerb_a": Color("ffd23c"), "kerb_b": Color("4a3aa8"),
		"barrier": Color("1f9dff"), "skirt": Color("2a2060"), "deck": true, "float": true, "legs": false, "deck_color": Color("2c2468"), "mat": MAT_RAINBOW, "barrier_mat": MAT_NEON, "deck_mat": MAT_RAINBOW},
	"luft_sterne": {"road": Color("ffffff"), "line": Color("fff6d8"), "kerb_a": Color("ffd23c"), "kerb_b": Color("4a3aa8"),
		"barrier": Color("38c8ff"), "skirt": Color("2a2060"), "deck": true, "float": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_RAINBOW},
	# Bathroom: deep blue mosaic on the floor, a striped towel, the enamel of the tub, ship's planks ...
	"mosaik": {"road": Color("1f5fa8"), "line": Color("f6fbff"), "kerb_a": Color("ffc81e"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("ff6a3c"), "skirt": Color("d5e9ee"), "mat": MAT_MOSAIC},
	"handtuch": {"road": Color("e8452e"), "line": Color("fff6e8"), "kerb_a": Color("fff6e8"), "kerb_b": Color("ffd23a"),
		"barrier": Color("fff1dc"), "skirt": Color("e8452e"), "deck": true, "legs": false, "deck_color": Color("fff1dc"), "solid": true, "mat": MAT_TOWEL},
	"wannenrand": {"road": Color("8fd3e0"), "line": Color("ffffff"), "kerb_a": Color("12a5b8"), "kerb_b": Color("ffffff"),
		"barrier": Color("ffb400"), "skirt": Color("f3f6f8"), "deck": true, "legs": false, "deck_color": Color("f3f6f8"), "mat": MAT_ENAMEL},
	"planke": {"road": Color("b9773c"), "line": Color("ffe9b8"), "kerb_a": Color("d8261c"), "kerb_b": Color("f6e7c8"),
		"barrier": Color("7a4a26"), "skirt": Color("8a5a2e"), "deck": true, "legs": false, "deck_color": Color("8a5a2e"), "mat": MAT_WOOD},
	"luft_wasser": {"road": Color("b9773c"), "line": Color("ffe9b8"), "kerb_a": Color("d8261c"), "kerb_b": Color("f6e7c8"),
		"barrier": Color("7a4a26"), "skirt": Color("8a5a2e"), "deck": true, "legs": false, "open": true, "bare_edge": true, "mat": MAT_WOOD},
	# ... sponge, the rubber mat in the washing machine, a step stool, a fluffy mat and toilet paper.
	"schwamm": {"road": Color("ffc83a"), "line": Color("fff6dc"), "kerb_a": Color("ff8a3c"), "kerb_b": Color("fff1c8"),
		"barrier": Color("58c0a0"), "skirt": Color("ffc83a"), "block": true, "skirt_mat": MAT_SPONGE, "mat": MAT_SPONGE},
	"trommel": {"road": Color("5a6478"), "line": Color("eaf2fa"), "kerb_a": Color("ffc81e"), "kerb_b": Color("2a3040"),
		"barrier": Color("38b8e0"), "skirt": Color("c3ccd8"), "deck": true, "legs": false, "deck_color": Color("c3ccd8"), "solid": true, "mat": MAT_RUBBER},
	"hocker": {"road": Color("e0a55a"), "line": Color("fff6dc"), "kerb_a": Color("2fb0a0"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("2fb0a0"), "skirt": Color("c9874a"), "deck": true, "deck_color": Color("c9874a"), "mat": MAT_WOOD},
	"badematte": {"road": Color("2fae9a"), "line": Color("eafff8"), "kerb_a": Color("eafff8"), "kerb_b": Color("ff8fa8"),
		"barrier": Color("ff8fa8"), "skirt": Color("2fae9a"), "block": true, "mat": MAT_TOWEL},
	"klopapier": {"road": Color("f1efe9"), "line": Color("9fc4e8"), "kerb_a": Color("ff8fa8"), "kerb_b": Color("ffffff"),
		"barrier": Color("7fb8f0"), "skirt": Color("d5e9ee"), "mat": MAT_TISSUE},
	# ... and the blue watering can's ramp.
	# A road the family has painted (DrawnTrack): wax on paper between crayons, bridges of card.
	"buntstift": {"road": Color("4b5064"), "line": Color("ffc81e"), "kerb_a": Color("e8402f"), "kerb_b": Color("fbf6e6"),
		"barrier": Color("e8402f"), "skirt": Color("efe6cf"), "skirt_mat": MAT_CARD, "deck_color": Color("f0d9a4"), "deck_mat": MAT_CARD,
		"flat": true, "mat": MAT_WAX_ROAD, "barrier_mat": MAT_CRAYONS, "kerb_mat": MAT_WAX_LINE, "line_mat": MAT_WAX_LINE},
	"kanne": {"road": Color("2f7fe8"), "line": Color("f3f4f8"), "kerb_a": Color("ffc81e"), "kerb_b": Color("f3f4f8"),
		"barrier": Color("1f5fc0"), "skirt": Color("3fb44a"), "mat": MAT_PLASTIC},
}
const C_CUSHION := Color("e0245e")
const C_PIPING := Color("ffd2e2")
const C_ISLAND := Color("2fb84a")

const HALF_WIDTH := 3.6      # centre line to the wall face (what the karts can use)
const ASPHALT := 3.0         # centre line to where the kerb starts
const ROAD_Y := -0.15        # kart models sit 0.15 m below the physics floor (Kenney kit)
const STEP := 0.75           # one slice of road every 0.75 m
const TREE_CLEARANCE := 10.5 # trees keep this far from the centre line, so cameras see past them
const BANK_PER_CURVATURE := 2.6  # bank angle (rad) per 1/m of smoothed curvature: tight corners bank ~8°
const MAX_BANK := 0.16           # radians (~9°)
const BANK_SMOOTH := 10          # slices averaged on each side, so banking eases in and out
const JUMP_RISE := 12.0          # metres of ramp up to the lip
const JUMP_HEIGHT := 1.3         # metres
const JUMP_FALL := 18.0          # metres of downhill landing after the lip
const SKIRT_SLOPE := 1.5         # embankment: metres outward per metre of height
const CHEVRON_CURVATURE := 1.0 / 24.0  # corners tighter than this get arrow boards
const BRIDGE_CLEARANCE := 2.6    # where the road crosses itself, one part must be this much higher
const FAR_ALONG := 30.0          # metres along the line: closer slices are the same bit of road
const DECK_THICK := 0.4          # a deck's underside this far below its road surface
const DECK_LEG := 0.45           # legs: square, this thick
const C_DECK := Color("9a6532")
const C_LEG := Color("6b4423")

## What a face of the road mesh is made of (its UV2.x), read by assets/shaders/road.gdshader.
const MAT_WOOD := 1
const MAT_FABRIC := 2
const MAT_PLASTIC := 3
const MAT_RUG := 4
const MAT_GARLAND := 5
const MAT_LINE := 10
const MAT_KERB := 11
const MAT_BARRIER := 12
const MAT_BANK := 13
const MAT_DECK := 14
const MAT_SIGN := 15
const MAT_FABRIC_SIDE := 16
const MAT_PLAIN := 17
const MAT_RUBBER := 20
const MAT_SAND := 21
const MAT_DAMP_SAND := 22
const MAT_BASALT := 23
const MAT_RAINBOW := 24
const MAT_NEON := 25
const MAT_MOSAIC := 26
const MAT_TOWEL := 27
const MAT_ENAMEL := 28
const MAT_SPONGE := 29
const MAT_TISSUE := 30
const MAT_FIELD_TRACK := 31
const MAT_STRAW := 32
const MAT_LOG := 18
const MAT_FOREST_TRACK := 19
const MAT_SNOW := 33
const MAT_ICE := 34
const MAT_SNOW_WALL := 35
const MAT_COBBLES := 36
const MAT_WALL_STONE := 37
const MAT_WAX_ROAD := 38
const MAT_CRAYONS := 39
const MAT_CARD := 40
const MAT_WAX_LINE := 41
const PART_KEYS := {MAT_BARRIER: "barrier_mat", MAT_DECK: "deck_mat", MAT_KERB: "kerb_mat", MAT_LINE: "line_mat"}

const C_KERB_RED := Color("e3241b")
const C_KERB_WHITE := Color("f3f4f8")
const C_GRASS := Color("3fb44a")
const C_BLACK := Color("2a2b33")
const C_RAMP := Color("ffc81e")

## Barrier cross-section: [metres outward from the wall face, metres above the road].
const BARRIER: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.0, 0.32), Vector2(0.07, 0.43), Vector2(0.19, 0.47),
	Vector2(0.37, 0.47), Vector2(0.49, 0.43), Vector2(0.56, 0.32), Vector2(0.56, -0.1),
]

var _id := ""
var _points: Array = []
var _pos := PackedVector3Array()
var _right := PackedVector3Array()
var _count := 0
var _length := 0.0                 # metres of the line
var _h := PackedFloat32Array()     # height of the centre line per slice (physics floor)
var _bank := PackedFloat32Array()  # tan(bank angle) per slice: + = left side higher
var _curv := PackedFloat32Array()  # smoothed signed curvature per slice, + = bends right
var _ramp_from := -1               # slices of the jump ramp (striped)
var _ramp_to := -1
var _land_to := -1                 # last slice of the landing slope
var _leg_foot := 0.0               # how far down the legs of decks go (into water, on the beach)
var _jump_style := "stripes"       # or "cushion": the whole jump is a sofa cushion
var _style_of := PackedInt32Array()  # zone style per slice, index into _styles
var _styles: Array[Dictionary] = []
var _fork := {}                    # the side lane, if the track has one (see Track.forks)
var _fork_side := 0.0
var _lane_w := 0.0
var _fork_c := PackedFloat32Array()  # lane centre offset from the line per slice (0 = no lane)
var _barrier_normals: Array[Vector2] = []
var _gaps: Array = []                 # barrier gaps ("gaps" in the track's config)
var _deck := PackedByteArray()        # 1 = a wooden deck on legs here (raised, no embankment)
var _base := PackedFloat32Array()     # height of the line from "point_heights" (0 without)
var _mat := -1                        # what the next faces are made of (MAT_...); -1 = the road's own
var _uv_across := Vector2(NAN, NAN)   # UV.x of the next ribbon's two edges; NAN = metres from the line
var _far := 40                        # slices: FAR_ALONG
## Layout faults found while building (also counted by TrackNature): the build then fails.
var _problems := 0

# --- The line ------------------------------------------------------------------------------

## Lays the line through the track's points, with zones, side lane, heights, banks and decks.
## Everything else is built from that.
func lay_out(cfg: Dictionary) -> Error:
	_id = cfg["id"]
	_problems = 0
	_points = cfg["points"]
	_gaps = cfg.get("gaps", [])
	_leg_foot = cfg.get("leg_foot", ROAD_Y - 0.03)
	_pos = PackedVector3Array()
	_right = PackedVector3Array()
	# --- The line ---
	var curve := Curve3D.new()
	curve.bake_interval = 0.2
	var n := _points.size()
	# "point_heights": one height per point (a spiral, a sofa); the road climbs smoothly between them.
	var ph: Array = cfg.get("point_heights", [])
	if not ph.is_empty() and ph.size() != n:
		_fault("point_heights needs one height per point (%d, not %d)." % [n, ph.size()])
		return ERR_INVALID_DATA
	var lift := func(k: int) -> float: return 0.0 if ph.is_empty() else float(ph[posmod(k, n)])
	for i in n + 1:
		var p: Vector2 = _points[i % n]
		var prev: Vector2 = _points[(i - 1 + n) % n]
		var next: Vector2 = _points[(i + 1) % n]
		var handle := (next - prev) / 6.0
		var hy: float = (float(lift.call(i + 1)) - float(lift.call(i - 1))) / 6.0
		curve.add_point(Vector3(p.x, lift.call(i), p.y), Vector3(-handle.x, -hy, -handle.y), Vector3(handle.x, hy, handle.y))
	var length := curve.get_baked_length()
	if cfg.get("print_points", false):
		# Metres along the lap of every point, to place stars, zones and things by point.
		var where := PackedStringArray()
		for k in n:
			var p: Vector2 = _points[k]
			where.append("%d:%.0f" % [k, curve.get_closest_offset(Vector3(p.x, lift.call(k), p.y))])
		_say("%s points at s: %s" % [cfg["id"], " ".join(where)])
	_length = length
	_count = int(round(length / STEP))
	_pos.resize(_count)
	_right.resize(_count)
	_base = PackedFloat32Array()
	_base.resize(_count)
	for i in _count:
		_pos[i] = curve.sample_baked(length * i / _count, true)
		_base[i] = _pos[i].y
		_pos[i].y = 0.0
	var min_radius := INF
	var tight_at := 0.0
	var cable: Dictionary = cfg.get("lift", {})
	var lift_from: float = cable.get("from", -1.0)
	var lift_to: float = cable.get("to", -1.0)
	for i in _count:
		var a := _pos[(i - 1 + _count) % _count]
		var b := _pos[(i + 1) % _count]
		var dir := (b - a).normalized()
		_right[i] = dir.cross(Vector3.UP).normalized()
	for i in _count:
		var d0 := (_pos[i] - _pos[(i - 3 + _count) % _count]).normalized()
		var d1 := (_pos[(i + 3) % _count] - _pos[i]).normalized()
		var turn := absf(d0.signed_angle_to(d1, Vector3.UP))
		if lift_from > 0.0 and i * STEP > lift_from and i * STEP < lift_to:
			continue
		if turn > 0.0001 and 3.0 * STEP / turn < min_radius:
			min_radius = 3.0 * STEP / turn
			tight_at = i * STEP
	if min_radius < HALF_WIDTH + 1.5:
		_fault("A corner is tighter than the road is wide.")
		return ERR_INVALID_DATA
	_say("%s line: length=%.1f m  slices=%d  tightest radius=%.1f m (at s %.0f)" % [_id, length, _count, min_radius, tight_at])

	_zones(cfg, length)
	_setup_fork(cfg, length)
	_profile(cfg, length)
	_far = int(FAR_ALONG / STEP)
	if not _check_gaps():
		return ERR_INVALID_DATA
	_find_decks()
	return OK

## The Track node, without anything in it.
func _new_track(cfg: Dictionary) -> Track:
	var root := Track.new()
	root.name = "Track"
	root.half_width = HALF_WIDTH
	if not _fork.is_empty():
		root.forks = [_fork]
	if cfg.has("looping"):
		root.loops = [cfg["looping"]]
	root.finish_s = cfg.get("finish", 0.0)
	return root

## The racing line follows the hills: one point every 3 m on the floor's centre line.
func _racing_line() -> Curve3D:
	var line := Curve3D.new()
	line.bake_interval = 0.2
	# Smooth handles (like the original line), so curvature has no spikes at the points.
	var picks: Array[int] = []
	for i in range(0, _count, 4):
		picks.append(i)
	var m := picks.size()
	for j in m + 1:
		var p := _pos[picks[j % m]]
		var handle := (_pos[picks[(j + 1) % m]] - _pos[picks[(j - 1 + m) % m]]) / 6.0
		line.add_point(p, -handle, handle)
	return line

func _add_line(root: Node3D, curve: Curve3D) -> void:
	var path := Path3D.new()
	path.name = "RacingLine"
	path.curve = curve
	root.add_child(path)
	path.owner = root

## What the builder has to tell (the tools print it; a track built while the game runs is quiet).
func _say(text: String) -> void:
	print(text)

func _fault(text: String) -> void:
	push_error(text)

## The road's mesh as the track keeps it (the tools save it in a file of its own).
func _keep_mesh(mesh: Mesh) -> Mesh:
	return mesh

# --- Height, banking ------------------------------------------------------------------------

## Fills the heights (hills, jump) and banking of every slice and lifts the centre line.
func _profile(cfg: Dictionary, length: float) -> void:
	_h.resize(_count)
	_bank.resize(_count)
	_curv.resize(_count)
	var raw := PackedFloat32Array()
	raw.resize(_count)
	for i in _count:
		var d0 := _pos[i] - _pos[(i - 3 + _count) % _count]
		var d1 := _pos[(i + 3) % _count] - _pos[i]
		d0.y = 0.0
		d1.y = 0.0
		raw[i] = d0.normalized().signed_angle_to(d1.normalized(), Vector3.DOWN) / (3.0 * STEP)
	for i in _count:
		var sum := 0.0
		for k in range(-BANK_SMOOTH, BANK_SMOOTH + 1):
			sum += raw[(i + k + _count) % _count]
		_curv[i] = sum / (2 * BANK_SMOOTH + 1)
	var lip: float = cfg.get("jump", -1000.0)
	var jump_h: float = cfg.get("jump_height", JUMP_HEIGHT)
	var jump_fall := JUMP_FALL * maxf(1.0, jump_h / JUMP_HEIGHT)  # a higher jump lands on a longer slope
	var more: Array = cfg.get("more_jumps", [])  # [[s of the lip, height], ...] beside the first one
	_jump_style = cfg.get("jump_style", "stripes")
	_ramp_from = -1
	_ramp_to = -1
	_land_to = -1
	for i in _count:
		var s := length * i / _count
		var h := _base[i]
		for hill: Array in cfg.get("hills", []):
			var s0: float = hill[0]
			var s1: float = hill[1]
			if s >= s0 and s <= s1:
				if hill.size() > 3:
					# A flat top, climbing over `ramp` metres at each end (a fifth number: another way down).
					var ramp: float = hill[3]
					var up := clampf((s - s0) / ramp, 0.0, 1.0)
					var down := clampf((s1 - s) / (float(hill[4]) if hill.size() > 4 else ramp), 0.0, 1.0)
					h += float(hill[2]) * 0.5 * (1.0 - cos(PI * minf(up, down)))
				else:
					h += float(hill[2]) * 0.5 * (1.0 - cos(TAU * (s - s0) / (s1 - s0)))
		if s >= lip - JUMP_RISE and s <= lip:
			var u := (s - (lip - JUMP_RISE)) / JUMP_RISE
			h += jump_h * u * u
			if _ramp_from < 0:
				_ramp_from = i
			_ramp_to = i
		elif s > lip and s <= lip + jump_fall:
			var u := (s - lip) / jump_fall
			h += jump_h * (1.0 - u) * (1.0 - u)
			_land_to = i
		var by_a_jump := s > lip - JUMP_RISE - 8.0 and s < lip + jump_fall + 4.0
		for other: Array in more:
			var at: float = other[0]
			var high: float = other[1]
			var fall := JUMP_FALL * maxf(1.0, high / JUMP_HEIGHT)
			if s >= at - JUMP_RISE and s <= at:
				h += high * pow((s - at + JUMP_RISE) / JUMP_RISE, 2.0)
			elif s > at and s <= at + fall:
				h += high * pow(1.0 - (s - at) / fall, 2.0)
			by_a_jump = by_a_jump or (s > at - JUMP_RISE - 8.0 and s < at + fall + 4.0)
		if h > _base[i] and _fork_c.size() > 0 and _fork_c[i] > 0.0:
			_fault("A hill or jump runs into the side lane (keep the fork on flat road).")
			_problems += 1
		# No banking on the start straight (grid, gate), on the jump and around a fork.
		var calm := s < 12.0 or s > length - 32.0 or by_a_jump
		if not _fork.is_empty() and s > float(_fork["from"]) - 12.0 and s < float(_fork["to"]) + 12.0:
			calm = true
		if _st(i).get("flat", false):
			calm = true  # a spiral: every turn exactly one rise higher than the one below
		var angle := 0.0 if calm else clampf(_curv[i] * BANK_PER_CURVATURE, -MAX_BANK, MAX_BANK)
		_bank[i] = tan(angle)
		_h[i] = h
	# Ease the bank in and out once more, then lift the road so its low edge never dips
	# under the flat ground.
	var eased := PackedFloat32Array()
	eased.resize(_count)
	for i in _count:
		var sum := 0.0
		for k in range(-BANK_SMOOTH, BANK_SMOOTH + 1):
			sum += _bank[(i + k + _count) % _count]
		eased[i] = sum / (2 * BANK_SMOOTH + 1)
	_bank = eased
	var top := 0.0
	for i in _count:
		_h[i] += (HALF_WIDTH + 0.6) * absf(_bank[i])
		_pos[i].y = _h[i]
		top = maxf(top, _h[i])
	_say("%s profile: highest point %.1f m, steepest bank %.1f°" % [_id, top, rad_to_deg(atan(_max_abs(_bank)))])

static func _max_abs(values: PackedFloat32Array) -> float:
	var m := 0.0
	for v in values:
		m = maxf(m, absf(v))
	return m

# --- Zones and the side lane ---------------------------------------------------------------

## Which road style every slice gets ("zones" in the track's config).
func _zones(cfg: Dictionary, length: float) -> void:
	var zones: Array = cfg.get("zones", [[0.0, "rennbahn"]])
	_styles.clear()
	var index_of := {}
	for zone: Array in zones:
		if not index_of.has(zone[1]):
			index_of[zone[1]] = _styles.size()
			_styles.append(STYLES[zone[1]])
	_style_of.resize(_count)
	for i in _count:
		var s := length * i / _count
		var pick := 0
		for zone: Array in zones:
			if s >= float(zone[0]):
				pick = index_of[zone[1]]
		_style_of[i] = pick

func _st(i: int) -> Dictionary:
	return _styles[_style_of[posmod(i, _count)]]

func _setup_fork(cfg: Dictionary, length: float) -> void:
	_fork = {}
	_fork_c = PackedFloat32Array()
	if not cfg.has("fork"):
		return
	var f: Dictionary = cfg["fork"]
	_fork = {"from": float(f["from"]), "to": float(f["to"]), "side": float(f["side"]),
		"offset": float(f["offset"]), "lane": float(f["lane"]), "ease": float(f["ease"])}
	_fork_side = _fork["side"]
	_lane_w = _fork["lane"]
	_fork_c.resize(_count)
	var tightest := INF
	for i in _count:
		_fork_c[i] = Track.fork_offset(_fork, length * i / _count)
	# The lane is on the inside or outside of the corners it runs along: check its radius.
	for i in _count:
		if _fork_c[i] <= 0.0:
			continue
		var a := _lane_point(i - 3)
		var b := _lane_point(i)
		var c := _lane_point(i + 3)
		var turn := absf((b - a).signed_angle_to(c - b, Vector3.UP))
		if turn > 0.0001:
			tightest = minf(tightest, (b - a).length() / turn * 2.0)
	_say("%s side lane: %.0f-%.0f m, %.1f m out, tightest radius %.1f m" % [_id, _fork["from"], _fork["to"], _fork["offset"], tightest])
	if tightest < _lane_w + 1.5:
		_fault("The side lane bends tighter than it is wide.")
		_problems += 1

## The lift's part of the line: no road, walls or floor there.
func _lift(i: int) -> bool:
	return _st(i).get("lift", false)

func _lane_c(i: int) -> float:
	return _fork_c[posmod(i, _count)] if not _fork_c.is_empty() else 0.0

## The side lane's outer wall (fork side, metres from the line; HALF_WIDTH where there is none).
func _lane_outer(i: int) -> float:
	return maxf(HALF_WIDTH, _lane_c(i) + _lane_w)

func _has_island(i: int) -> bool:
	return _lane_c(i) - _lane_w > HALF_WIDTH + Track.ISLAND_GAP

func _fork_open(i: int) -> bool:
	return _lane_c(i) + _lane_w > HALF_WIDTH + 0.001

func _lane_point(i: int) -> Vector3:
	var k := posmod(i, _count)
	return _pos[k] + _right[k] * (_fork_side * _lane_c(k))

## True if a thing of radius r at p stays clear of the road, the side lane and the barriers.
func _is_clear(p: Vector3, r: float) -> bool:
	if _distance_to_line(p) < HALF_WIDTH + 1.2 + r:
		return false
	for i in range(0, _count, 2):
		if _lane_c(i) > 0.0:
			var q := _lane_point(i)
			if Vector2(p.x - q.x, p.z - q.z).length() < _lane_w + 1.2 + r:
				return false
	return true

# --- Geometry helpers ----------------------------------------------------------------------

## Bank (as tan) at a distance along the line, for placing turbo arrows flat on the road.
func _bank_at_s(s: float) -> float:
	var length := _count * STEP
	return _bank[posmod(int(round(s / length * _count)), _count)]

## A point of road slice i: `d` metres to the right of the centre line, `h` metres above the road.
## Follows the slice's height and bank.
func _at(i: int, d: float, h: float) -> Vector3:
	var k := posmod(i, _count)
	return _pos[k] + _right[k] * d + Vector3(0, ROAD_Y + h - d * _bank[k], 0)

## A surface normal of slice i from a cross-section normal (sideways part, upward part).
func _normal(i: int, sideways: float, up: float) -> Vector3:
	var k := posmod(i, _count)
	return (_right[k] * (sideways + up * _bank[k]) + Vector3.UP * up).normalized()

func _quad(st: SurfaceTool, v: Array[Vector3], normals: Array[Vector3], color: Color, uv: Array[Vector2] = [], mat := -1) -> void:
	# Godot shows the side where the corners run clockwise. Flip the order if the face would
	# otherwise point away from its normals.
	var facing := (v[2] - v[0]).cross(v[1] - v[0])
	var order := [0, 1, 2, 0, 2, 3]
	if facing.dot(normals[0] + normals[1] + normals[2]) < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	if uv.is_empty():
		uv = [Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k: int in order:
		st.set_color(color)
		st.set_normal(normals[k])
		st.set_uv(uv[k])
		st.set_uv2(Vector2(mat if mat >= 0 else maxi(_mat, 0), 0.0))
		st.add_vertex(v[k])

## One ribbon along the whole track between two cross-section points.
## `color_at` picks the colour for slice i; returning a transparent colour skips the slice.
func _ribbon(st: SurfaceTool, d0: float, h0: float, n0: Vector2, d1: float, h1: float, n1: Vector2, color_at: Callable) -> void:
	_ribbon_v(st, func(_i: int) -> float: return d0, h0, n0, func(_i: int) -> float: return d1, h1, n1, color_at)

## The same with sideways offsets that change along the track: `d0`/`d1` give the offset at slice i.
func _ribbon_v(st: SurfaceTool, d0: Callable, h0: float, n0: Vector2, d1: Callable, h1: float, n1: Vector2, color_at: Callable) -> void:
	for i in _count:
		var color: Color = color_at.call(i)
		if color.a < 0.5:
			continue
		var a0: float = d0.call(i)
		var a1: float = d1.call(i)
		var b0: float = d0.call(i + 1)
		var b1: float = d1.call(i + 1)
		var v: Array[Vector3] = [_at(i, a0, h0), _at(i, a1, h1), _at(i + 1, b1, h1), _at(i + 1, b0, h0)]
		var normals: Array[Vector3] = [_normal(i, n0.x, n0.y), _normal(i, n1.x, n1.y), _normal(i + 1, n1.x, n1.y), _normal(i + 1, n0.x, n0.y)]
		var u0 := a0 if is_nan(_uv_across.x) else _uv_across.x
		var u1 := a1 if is_nan(_uv_across.y) else _uv_across.y
		var w0 := b0 if is_nan(_uv_across.x) else _uv_across.x
		var w1 := b1 if is_nan(_uv_across.y) else _uv_across.y
		_quad(st, v, normals, color, [Vector2(u0, i * STEP), Vector2(u1, i * STEP), Vector2(w1, (i + 1) * STEP), Vector2(w0, (i + 1) * STEP)],
			_style_mat(i))

## What the ribbon being drawn is made of at slice i: a style can bring its own barrier, deck, kerb and lines.
func _style_mat(i: int) -> int:
	if _mat < 0:
		return _road_mat(i)
	return _st(i).get(PART_KEYS[_mat], _mat) if PART_KEYS.has(_mat) else _mat

## What the road is made of at slice i.
func _road_mat(i: int) -> int:
	return MAT_FABRIC if _on_cushion(i) else int(_st(i).get("mat", 0))

## A rounded barrier on one side: its wall face is `base` metres (at slice i) from the line.
func _barrier(st: SurfaceTool, side: float, base: Callable, color_at: Callable) -> void:
	_mat = MAT_BARRIER
	for k in BARRIER.size() - 1:
		_uv_across = Vector2(k, k + 1) / (BARRIER.size() - 1.0)
		var p0 := BARRIER[k]
		var p1 := BARRIER[k + 1]
		_ribbon_v(st, func(i: int) -> float: return side * (float(base.call(i)) + p0.x), p0.y,
			Vector2(side * _barrier_normals[k].x, _barrier_normals[k].y),
			func(i: int) -> float: return side * (float(base.call(i)) + p1.x), p1.y,
			Vector2(side * _barrier_normals[k + 1].x, _barrier_normals[k + 1].y), color_at)
	_mat = -1
	_uv_across = Vector2(NAN, NAN)

# --- Road, kerbs, barriers -----------------------------------------------------------------

func _on_cushion(i: int) -> bool:
	return _jump_style == "cushion" and _ramp_from >= 0 and i >= _ramp_from and i <= _land_to

## Slices whose floor is built by the track's own things (seesaw plank, bridge boards).
func _open(i: int) -> bool:
	return _st(i).get("open", false)

## "gaps": [[from, to, side], ...] where the barrier is left out (a tube slide's mouth).
func _gap(i: int, side: float) -> bool:
	if _st(i).get("bare_edge", false):
		return true
	for gap: Array in _gaps:
		var s := posmod(i, _count) * STEP
		if side == float(gap[2]) and s >= float(gap[0]) and s <= float(gap[1]):
			return true
	return false

func _road_color(i: int) -> Color:
	if _open(i) or _lift(i):
		return Color.TRANSPARENT
	if _on_cushion(i):
		return C_CUSHION if (i >> 2) % 3 != 0 else C_CUSHION.darkened(0.14)  # quilted
	if _jump_style == "stripes" and _ramp_from >= 0 and i >= _ramp_from and i <= _ramp_to:
		return C_RAMP if (i >> 1) % 2 == 0 else C_BLACK
	return _st(i)["road"]

func _kerb_color(i: int) -> Color:
	if _open(i) or _lift(i):
		return Color.TRANSPARENT
	if _on_cushion(i):
		return C_PIPING if (i >> 1) % 2 == 0 else C_CUSHION.lightened(0.25)
	return _st(i)["kerb_a"] if (i >> 1) % 2 == 0 else _st(i)["kerb_b"]

func _barrier_color(i: int) -> Color:
	if _lift(i):
		return Color.TRANSPARENT
	return C_PIPING if _on_cushion(i) else _st(i)["barrier"]

func _add_road(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector2(0, 1)
	_ribbon(st, -ASPHALT, 0.0, up, ASPHALT, 0.0, up, _road_color)
	# Edge lines and a dashed centre line.
	_mat = MAT_LINE
	for side: float in [-1.0, 1.0]:
		_ribbon(st, side * (ASPHALT - 0.3), 0.012, up, side * (ASPHALT - 0.14), 0.012, up,
			func(i: int) -> Color: return Color.TRANSPARENT if _open(i) else (C_PIPING if _on_cushion(i) else _st(i)["line"]))
	_ribbon(st, -0.07, 0.012, up, 0.07, 0.012, up,
		func(i: int) -> Color: return _st(i)["line"] if (i >> 2) % 2 == 0 and not _on_cushion(i) and not _open(i) else Color.TRANSPARENT)
	# Kerbs, slightly raised toward the barrier.
	_mat = MAT_KERB
	for side: float in [-1.0, 1.0]:
		_ribbon(st, side * ASPHALT, 0.01, up, side * HALF_WIDTH, 0.05, up, _kerb_color)
	# Chequered start line: two rows of squares across the asphalt.
	_mat = MAT_LINE
	var squares := int(round(2.0 * ASPHALT / STEP))
	for row in 2:
		for col in squares:
			var d0 := -ASPHALT + col * STEP
			var color := C_KERB_WHITE if (row + col) % 2 == 0 else C_BLACK
			var v: Array[Vector3] = [_at(row - 1, d0, 0.016), _at(row - 1, d0 + STEP, 0.016), _at(row, d0 + STEP, 0.016), _at(row, d0, 0.016)]
			var normals: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
			_quad(st, v, normals, color, [Vector2(d0, row * STEP), Vector2(d0 + STEP, row * STEP), Vector2(d0 + STEP, (row + 1) * STEP), Vector2(d0, (row + 1) * STEP)])
	_mat = -1
	# Rounded barriers on both sides; on a fork's side the barrier runs along the lane's outside.
	var seg_normals: Array[Vector2] = []
	for k in BARRIER.size() - 1:
		var d := BARRIER[k + 1] - BARRIER[k]
		seg_normals.append(Vector2(-d.y, d.x).normalized())
	_barrier_normals.clear()
	for k in BARRIER.size():
		var a := seg_normals[maxi(k - 1, 0)]
		var b := seg_normals[mini(k, seg_normals.size() - 1)]
		_barrier_normals.append((a + b).normalized())
	for side: float in [-1.0, 1.0]:
		if not _fork.is_empty() and side == _fork_side:
			_barrier(st, side, _lane_outer, _barrier_color)
		else:
			_barrier(st, side, func(_i: int) -> float: return HALF_WIDTH,
				func(i: int) -> Color: return Color.TRANSPARENT if _gap(i, side) else _barrier_color(i))
	if not _fork.is_empty():
		_add_lane(st)
	# A bench's slats: dark gaps along the road.
	_mat = MAT_LINE
	for d: float in [-2.25, -0.75, 0.75, 2.25]:
		_ribbon(st, d - 0.05, 0.008, up, d + 0.05, 0.008, up,
			func(i: int) -> Color: return _st(i).get("slats", Color.TRANSPARENT))
	_mat = -1
	_add_skirts(st)
	_add_decks(st)
	_add_chevrons(st)
	st.index()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.85
	st.set_material(material)
	var mesh := st.commit()
	var road := MeshInstance3D.new()
	road.name = "Road"
	road.mesh = _keep_mesh(mesh)
	root.add_child(road)
	road.owner = root
	_say("road mesh: %d vertices" % mesh.surface_get_array_len(0))

## The side lane's road, its kerbs and the island with its two barriers.
func _add_lane(st: SurfaceTool) -> void:
	var sd := _fork_side
	var up := Vector2(0, 1)
	var kerb := HALF_WIDTH - ASPHALT
	var inner := func(i: int) -> float: return sd * (_lane_c(i) - _lane_w + kerb if _has_island(i) else HALF_WIDTH)
	var outer := func(i: int) -> float: return sd * (_lane_c(i) + _lane_w - kerb)
	var open := func(i: int) -> bool: return _lane_c(i) + _lane_w - kerb > HALF_WIDTH + 0.05 and _lane_c(i + 1) + _lane_w - kerb > HALF_WIDTH + 0.05
	if int(_st(0).get("mat", 0)) == MAT_FIELD_TRACK:
		_uv_across = Vector2(-2.3, 2.3)  # wheel tracks and weeds measured from the lane's own middle
	_ribbon_v(st, inner, 0.0, up, outer, 0.0, up,
		func(i: int) -> Color: return _road_color(i) if open.call(i) else Color.TRANSPARENT)
	_uv_across = Vector2(NAN, NAN)
	# A dashed middle line, so the lane reads as a road of its own.
	_mat = MAT_LINE
	_ribbon_v(st, func(i: int) -> float: return sd * _lane_c(i) - 0.07, 0.012, up,
		func(i: int) -> float: return sd * _lane_c(i) + 0.07, 0.012, up,
		func(i: int) -> Color: return _st(i)["line"] if _has_island(i) and (i >> 2) % 2 == 0 else Color.TRANSPARENT)
	# Kerb on the outside of the lane, and on the island side.
	_mat = MAT_KERB
	_ribbon_v(st, outer, 0.01, up, func(i: int) -> float: return sd * (_lane_c(i) + _lane_w), 0.05, up,
		func(i: int) -> Color: return _kerb_color(i) if open.call(i) else Color.TRANSPARENT)
	var island := func(i: int) -> bool: return _has_island(i) and _has_island(i + 1)
	_ribbon_v(st, func(i: int) -> float: return sd * (_lane_c(i) - _lane_w), 0.05, up, inner, 0.01, up,
		func(i: int) -> Color: return _kerb_color(i) if island.call(i) else Color.TRANSPARENT)
	# The island: a barrier facing the road, one facing the lane, a raised lawn between them.
	var island_color := func(i: int) -> Color: return _barrier_color(i) if island.call(i) else Color.TRANSPARENT
	_barrier(st, sd, func(_i: int) -> float: return HALF_WIDTH, island_color)
	_barrier(st, -sd, func(i: int) -> float: return -(_lane_c(i) - _lane_w), island_color)
	_mat = MAT_BANK
	var back := BARRIER[BARRIER.size() - 2].x
	_ribbon_v(st, func(_i: int) -> float: return sd * (HALF_WIDTH + back), 0.3, up,
		func(i: int) -> float: return sd * maxf(HALF_WIDTH + back, _lane_c(i) - _lane_w - back), 0.3, up,
		func(i: int) -> Color: return C_ISLAND if island.call(i) else Color.TRANSPARENT)
	_mat = -1

## Grass embankments from the barriers down to the lawn wherever the road is raised.
func _add_skirts(st: SurfaceTool) -> void:
	var edge := HALF_WIDTH + BARRIER[BARRIER.size() - 1].x
	for side: float in [-1.0, 1.0]:
		for i in _count:
			if _deck[i] or _deck[(i + 1) % _count] or _lift(i):
				continue  # a deck on legs instead (see _add_decks)
			var a := _at(i, side * edge, -0.1)
			var b := _at(i + 1, side * edge, -0.1)
			if _st(i).get("block", false):
				# A solid block (the sofa): straight sides down to the floor.
				if a.y - (ROAD_Y - 0.03) < 0.05 and b.y - (ROAD_Y - 0.03) < 0.05:
					continue
				var side_n := _right[posmod(i, _count)] * side
				_quad(st, [a, Vector3(a.x, ROAD_Y - 0.03, a.z), Vector3(b.x, ROAD_Y - 0.03, b.z), b],
					[side_n, side_n, side_n, side_n], _st(i)["skirt"],
					[Vector2(0, i * STEP), Vector2(1, i * STEP), Vector2(1, (i + 1) * STEP), Vector2(0, (i + 1) * STEP)], int(_st(i).get("skirt_mat", MAT_FABRIC_SIDE)))
				continue
			var rise_a := a.y - (ROAD_Y - 0.03)
			var rise_b := b.y - (ROAD_Y - 0.03)
			if rise_a < 0.05 and rise_b < 0.05:
				continue
			var ka := posmod(i, _count)
			var kb := posmod(i + 1, _count)
			var a_low := Vector3(_pos[ka].x, ROAD_Y - 0.03, _pos[ka].z) + _right[ka] * side * (edge + maxf(rise_a, 0.0) * SKIRT_SLOPE)
			var b_low := Vector3(_pos[kb].x, ROAD_Y - 0.03, _pos[kb].z) + _right[kb] * side * (edge + maxf(rise_b, 0.0) * SKIRT_SLOPE)
			var n := (_right[ka] * side + Vector3.UP * SKIRT_SLOPE).normalized()
			var v: Array[Vector3] = [a, a_low, b_low, b]
			var normals: Array[Vector3] = [n, n, n, n]
			var lawn: bool = _st(i)["skirt"] == C_GRASS and not _on_cushion(i)
			var out_mat := MAT_BANK if lawn else (MAT_FABRIC_SIDE if _on_cushion(i) else int(_st(i).get("skirt_mat", MAT_PLAIN)))
			_quad(st, v, normals, C_CUSHION if _on_cushion(i) else _st(i)["skirt"],
				[Vector2(0, i * STEP), Vector2(1, i * STEP), Vector2(1, (i + 1) * STEP), Vector2(0, (i + 1) * STEP)], out_mat)

## Red boards with white arrows on the outside of tight corners, pointing the way.
func _add_chevrons(st: SurfaceTool) -> void:
	var last := -100
	var boards := 0
	_mat = MAT_SIGN
	for i in _count:
		if absf(_curv[i]) < CHEVRON_CURVATURE or i - last < 8 or _deck[i] and not _st(i).get("solid", false) or _lift(i):
			continue
		if _fork_open(i) and -signf(_curv[i]) == _fork_side:
			continue
		last = i
		boards += 1
		var out := -signf(_curv[i])  # right bend: the outside is the left side
		var center := _at(i, out * (HALF_WIDTH + 1.1), 1.05)
		var tangent := (_pos[(i + 1) % _count] - _pos[(i - 1 + _count) % _count])
		tangent.y = 0.0
		tangent = tangent.normalized()
		var inward := -_right[i] * out
		var n := (-tangent * 0.8 + inward * 0.6).normalized()  # faces karts coming into the corner
		var across := Vector3.UP.cross(n).normalized()
		if across.dot(inward) < 0.0:
			across = -across  # arrows point toward the inside of the corner
		var normals: Array[Vector3] = [n, n, n, n]
		var corner := func(u: float, v: float, lift: float) -> Vector3:
			return center + across * u + Vector3.UP * v + n * lift
		_quad(st, [corner.call(-0.75, -0.45, 0.0), corner.call(0.75, -0.45, 0.0), corner.call(0.75, 0.45, 0.0), corner.call(-0.75, 0.45, 0.0)], normals, C_KERB_RED)
		for u0: float in [-0.5, -0.05]:
			_quad(st, [corner.call(u0, -0.35, 0.02), corner.call(u0 + 0.16, -0.35, 0.02), corner.call(u0 + 0.46, 0.0, 0.02), corner.call(u0 + 0.3, 0.0, 0.02)], normals, C_KERB_WHITE)
			_quad(st, [corner.call(u0 + 0.3, 0.0, 0.02), corner.call(u0 + 0.46, 0.0, 0.02), corner.call(u0 + 0.16, 0.35, 0.02), corner.call(u0, 0.35, 0.02)], normals, C_KERB_WHITE)
		# Post down to the ground.
		var foot := Vector3(center.x, ROAD_Y - 0.03, center.z)
		_quad(st, [foot - across * 0.06, foot + across * 0.06, center + across * 0.06 - Vector3.UP * 0.45, center - across * 0.06 - Vector3.UP * 0.45], normals, C_BLACK)
	_mat = -1
	_say("arrow boards: %d" % boards)

## The floor the karts drive on along the road: follows hills, jump and banking. The flat
## ground collider stays under everything else.
func _add_floor(root: Node3D) -> void:
	var faces := PackedVector3Array()
	var w := HALF_WIDTH + 0.6
	for i in _count:
		if _lift(i):
			continue
		var left := Vector2(w, w)     # at this slice and the next
		var right := Vector2(w, w)
		if _raised_lane(i):
			var wide := Vector2(_lane_outer(i), _lane_outer(i + 1)) + Vector2(0.6, 0.6)
			if _fork_side < 0.0:
				left = wide
			else:
				right = wide
		var a := _at(i, -left.x, -ROAD_Y)
		var b := _at(i, right.x, -ROAD_Y)
		var c := _at(i + 1, right.y, -ROAD_Y)
		var d := _at(i + 1, -left.y, -ROAD_Y)
		# Wound so the top is the front face: the kart's ground ray ignores back faces.
		faces.append_array([a, c, b, a, d, c])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.name = "RoadFloor"
	body.add_to_group(&"camera_ceiling", true)  # the chase camera ducks under a deck (ChaseCamera)
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	body.owner = root
	collision.owner = root

## Is there a side lane here that does not lie on the flat ground?
func _raised_lane(i: int) -> bool:
	return not _fork.is_empty() and _deck[posmod(i, _count)] == 1 and maxf(_lane_outer(i), _lane_outer(i + 1)) > HALF_WIDTH + 0.01

func _wall_quad(faces: PackedVector3Array, i: int, da: float, db: float) -> void:
	var a_low := _at(i, da, -0.4)
	var a_high := _at(i, da, _wall_top(i, da))
	var b_low := _at(i + 1, db, -0.4)
	var b_high := _at(i + 1, db, _wall_top(i + 1, db))
	faces.append_array([a_low, a_high, b_high, a_low, b_high, b_low])

## Invisible walls the karts bounce off, at the wall face on both sides.
func _add_walls(root: Node3D) -> void:
	var faces := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var on_fork := not _fork.is_empty() and side == _fork_side
		for i in _count:
			if _lift(i):
				continue
			var da := _lane_outer(i) if on_fork else HALF_WIDTH
			var db := _lane_outer(i + 1) if on_fork else HALF_WIDTH
			_wall_quad(faces, i, side * da, side * db)
	if not _fork.is_empty():
		# The island: walls on both its sides and across its two ends.
		var sd := _fork_side
		for i in _count:
			if _has_island(i) and _has_island(i + 1):
				_wall_quad(faces, i, sd * HALF_WIDTH, sd * HALF_WIDTH)
				_wall_quad(faces, i, sd * (_lane_c(i) - _lane_w), sd * (_lane_c(i + 1) - _lane_w))
			if _has_island(i) != _has_island(i + 1):
				var k := i + 1 if _has_island(i + 1) else i
				var a := _at(k, sd * HALF_WIDTH, -0.4)
				var b := _at(k, sd * HALF_WIDTH, 3.2)
				var c := _at(k, sd * (_lane_c(k) - _lane_w), 3.2)
				var d := _at(k, sd * (_lane_c(k) - _lane_w), -0.4)
				faces.append_array([a, b, c, a, c, d])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.name = "Walls"
	var material := PhysicsMaterial.new()
	material.friction = 0.0
	material.bounce = 0.1
	body.physics_material_override = material
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	body.owner = root
	collision.owner = root

# --- Bridges -------------------------------------------------------------------------------

## Slices this far apart along the line (either way round) are different bits of road.
func _apart(i: int, j: int) -> bool:
	var g := absi(i - j) % _count
	return mini(g, _count - g) >= _far

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Two bits of road must keep apart, except where one crosses over the other high enough.
## Two parts of the track side by side need at least this much from line to line.
var _least_gap := 2.0 * (HALF_WIDTH + 0.6) + 3.0

func _check_gaps() -> bool:
	var min_gap := INF
	var crossings := 0
	var where := Vector2i.ZERO
	for i in _count:
		for j in range(i + _far, _count):
			if not _apart(i, j):
				continue
			var flat := _flat(_pos[i], _pos[j])
			if absf(_h[i] - _h[j]) >= BRIDGE_CLEARANCE:
				if flat < 1.0:
					crossings += 1
				continue
			if flat < min_gap:
				min_gap = flat
				where = Vector2i(i, j)
	_say("%s: closest pass %.1f m (s %.0f at %.1f m high and s %.0f at %.1f m), bridges %d" % [
		_id, min_gap, where.x * STEP, _h[where.x], where.y * STEP, _h[where.y], crossings])
	if min_gap < _least_gap:
		_fault("Two parts of the track are too close together (raise one at least %.1f m higher to make a bridge)." % BRIDGE_CLEARANCE)
		return false
	return true

## Which raised slices are decks: in a "deck" zone, or with road passing underneath near enough
## that an embankment would bury it.
func _find_decks() -> void:
	_deck.resize(_count)
	_deck.fill(0)
	var edge := HALF_WIDTH + BARRIER[BARRIER.size() - 1].x
	for i in _count:
		var rise := _h[i]
		if rise < 0.25 and not _st(i).get("float", false):
			continue
		if _st(i).get("deck", false):
			_deck[i] = 1
			continue
		var reach := edge + rise * SKIRT_SLOPE + HALF_WIDTH + 1.0
		for j in _count:
			if _apart(i, j) and _h[j] < _h[i] - 1.0 and _flat(_pos[i], _pos[j]) < reach:
				_deck[i] = 1
				break

## Height of the lowest road passing over the point p (slice i's road, d sideways), or INF.
func _road_over(i: int, p: Vector3, reach: float) -> float:
	var k := posmod(i, _count)
	var best := INF
	for j in _count:
		if _apart(k, j) and _h[j] > _h[k] + 1.5 and _flat(p, _pos[j]) < reach:
			best = minf(best, _h[j])
	return best

## Is the road (another bit of it, lower) close under point p?
func _road_under(i: int, p: Vector3, reach: float) -> bool:
	var k := posmod(i, _count)
	for j in _count:
		if _apart(k, j) and _h[j] < _h[k] - 1.0 and _flat(p, _pos[j]) < reach:
			return true
	return false

## Top of the invisible wall at slice i, d sideways (metres above the road): low under a bridge,
## so it never reaches the karts driving over it.
func _wall_top(i: int, d: float) -> float:
	var k := posmod(i, _count)
	var over := _road_over(k, _at(k, d, 0.0), HALF_WIDTH + 1.6)
	if over == INF:
		return 3.2
	return minf(3.2, over - _h[k] - DECK_THICK - 0.4)

## Wooden decks: an underside, the edge boards and legs down to the lawn that keep off the road below.
func _add_decks(st: SurfaceTool) -> void:
	var edge := HALF_WIDTH + BARRIER[BARRIER.size() - 1].x
	var down := Vector2(0, -1)
	_mat = MAT_DECK
	var deck := func(i: int) -> bool: return _deck[posmod(i, _count)] == 1 and _deck[posmod(i + 1, _count)] == 1 and not _open(i)
	_ribbon(st, -edge, -DECK_THICK, down, edge, -DECK_THICK, down,
		func(i: int) -> Color: return _st(i).get("deck_color", C_DECK) if deck.call(i) else Color.TRANSPARENT)
	for side: float in [-1.0, 1.0]:
		_ribbon(st, side * edge, -0.1, Vector2(side, 0), side * edge, -DECK_THICK, Vector2(side, 0),
			func(i: int) -> Color: return (_st(i).get("deck_color", C_DECK) as Color).lightened(0.12) if deck.call(i) and not (_raised_lane(i) and side == _fork_side) else Color.TRANSPARENT)
	if not _fork.is_empty():
		var rim := func(i: int) -> float: return _fork_side * (_lane_outer(i) + edge - HALF_WIDTH)
		_ribbon_v(st, rim, -0.1, Vector2(_fork_side, 0), rim, -DECK_THICK, Vector2(_fork_side, 0),
			func(i: int) -> Color: return (_st(i).get("deck_color", C_DECK) as Color).lightened(0.12) if deck.call(i) and _raised_lane(i) else Color.TRANSPARENT)
	var legs := 0
	for i in range(0, _count, 4):
		if not deck.call(i) or not _st(i).get("legs", true):
			continue
		for side: float in [-1.0, 1.0]:
			var top := _at(i, side * (HALF_WIDTH - 0.2), -DECK_THICK)
			var foot := Vector3(top.x, _leg_foot, top.z)
			if top.y - (ROAD_Y - 0.03) < 0.3 or _road_under(i, top, HALF_WIDTH + 1.4):
				continue
			_leg(st, foot, top, i)
			legs += 1
	_say("decks: %d slices, %d legs" % [_deck.count(1), legs])

func _leg(st: SurfaceTool, foot: Vector3, top: Vector3, i: int) -> void:
	var k := posmod(i, _count)
	var across := _right[k] * (DECK_LEG * 0.5)
	var along := _right[k].cross(Vector3.UP).normalized() * (DECK_LEG * 0.5)
	var corners: Array[Vector3] = [across + along, -across + along, -across - along, across - along]
	for c in 4:
		var a := corners[c]
		var b := corners[(c + 1) % 4]
		var n := (a + b).normalized()
		var normals: Array[Vector3] = [n, n, n, n]
		_quad(st, [foot + a, foot + b, top + b, top + a], normals, C_LEG)

func _distance_to_line(p: Vector3) -> float:
	var best := INF
	for q in _pos:
		best = minf(best, Vector2(p.x - q.x, p.z - q.z).length_squared())
	return sqrt(best)

func _add_gate(root: Node3D, i: int, title: String) -> void:
	var gate := (load("res://assets/kenney_toy_car_kit/gate-finish.glb") as PackedScene).instantiate() as Node3D
	gate.name = title
	# The gate spans the road and both barriers; its front faces the karts coming up to the line.
	var forward := _pos[(i + 1) % _count] - _pos[posmod(i - 1, _count)]
	var yaw := atan2(-forward.x, -forward.z)
	gate.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 6.6), _pos[i] + Vector3(0, ROAD_Y, 0))
	root.add_child(gate)
	gate.owner = root
