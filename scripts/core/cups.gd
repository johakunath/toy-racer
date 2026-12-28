class_name Cups extends RefCounted
## The cups ("Pokale"): three races in a row each, together they visit every track. The first one
## is the cup the family knows from the start. "?" is a surprise: any track of the other cups,
## another one every time (Game.start_cup picks it).
## Pictures for the menu and the album: assets/stickers/album/cup_<id>.png (tools/album_art.gd).

const SURPRISE := "?"
const ALL: Array[Dictionary] = [
	{"id": "teddy", "name": "Teddy-Pokal", "color": Color("ff8a5c"), "tracks": ["kurvenkurs", "wohnzimmer", "riesenrunde"]},
	{"id": "blume", "name": "Blumen-Pokal", "color": Color("86d14c"), "tracks": ["gartenrunde", "waldkurs", "spielplatz"]},
	{"id": "geschenk", "name": "Überraschung", "color": Color("ff8fb1"), "tracks": ["stadtrennen", "sofasprung", SURPRISE]},
	{"id": "dino", "name": "Dino-Pokal", "color": Color("4fc3b0"), "tracks": ["sandburg_strand", "piratenbad", "dino_vulkan"]},
	{"id": "stern", "name": "Stern-Pokal", "color": Color("8d7dff"), "tracks": ["bergab", "weihnachtsrunde", "sternenbahn"]},
]

## The cup with this id, or the first one.
static func of(id: String) -> Dictionary:
	for cup in ALL:
		if cup["id"] == id:
			return cup
	return ALL[0]

static func picture(id: String) -> Texture2D:
	return Album.picture("cup_" + id)
