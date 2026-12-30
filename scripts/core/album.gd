class_name Album extends RefCounted
## The family's sticker album: one sticker for every track, every cup, every mission, every lost thing, every
## vehicle and every toy. A sticker comes the first time something is done, and from the third time
## on it glitters. Pictures: assets/stickers/album/<id>.png (tools/album_art.gd draws them from the
## models). Where they are earned: Game.family.earn() (race finish, mission done, thing found).

const PICTURE := "res://assets/stickers/album/%s.png"
const COVER := Color("c0392f")
const PAINTED := "gemalt"         ## the sticker for a race on a track of their own (DrawnTrack.ID)
const GLITTERS := 3              ## from this many times on
## The lost things of all worlds, each once.
const FINDS := ["sock", "remote", "crayon", "puzzle", "brick", "dummy", "car", "dino", "kite", "boot", "shovel", "ball", "can", "duck", "carrot", "strawberry",
	"slipper", "dice", "spinning_top", "marble", "book", "toothbrush", "crown", "torch"]
const FIND_NAMES := {"sock": "Socke", "remote": "Fernbedienung", "crayon": "Buntstift", "puzzle": "Puzzleteil", "brick": "Baustein", "dummy": "Schnuller",
	"car": "Auto", "dino": "Dino", "kite": "Drachen", "boot": "Gummistiefel", "shovel": "Schaufel", "ball": "Ball", "can": "Gießkanne", "duck": "Ente",
	"carrot": "Möhre", "strawberry": "Erdbeere",
	"slipper": "Hausschuh", "dice": "Würfel", "spinning_top": "Kreisel", "marble": "Murmel", "book": "Buch", "toothbrush": "Zahnbürste", "crown": "Krone", "torch": "Taschenlampe"}

## The projects of the Große Baustelle (SitePlan.PROJECTS; here again, because tools load the album first).
const SITES := {"road": "Die Straße", "house": "Das Haus", "tower": "Der Turm", "lake": "Der See", "hill": "Die Sprungschanze", "bridge": "Die Brücke", "playground": "Der Spielplatz"}

## The double pages in order: icon, colour of the tab, stickers. A chapter with more than 18 has two.
static func pages() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_chapter(out, "flag", Color("2fb54f"), _game().tracks.map(func(t: TrackDef) -> String: return "track_" + t.id) + ["track_" + PAINTED] + _game().worlds.map(func(w: WorldDef) -> String: return "world_" + w.id) + Cups.ALL.map(func(c: Dictionary) -> String: return "cup_" + c["id"]))
	_chapter(out, "siren", Color("2f7fee"), _game().missions.map(func(m: MissionDef) -> String: return "mission_" + m.id))
	_chapter(out, "digger", Color("e8a010"), SITES.keys().map(func(s: String) -> String: return "site_" + s))
	_chapter(out, "search", Color("14a89b"), FINDS.map(func(f: String) -> String: return "find_" + f))
	_chapter(out, "wheel", Color("f39c12"), (_game().karts + _game().mission_karts).map(func(k: KartDef) -> String: return "kart_" + k.id))
	_chapter(out, "team", Color("8e44ef"), _game().drivers.map(func(d: DriverDef) -> String: return "toy_" + d.id))
	return out

## The autoload by its path: Game uses this class, and tool scripts are compiled before autoloads exist.
static func _game() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Game")

static func _chapter(out: Array[Dictionary], icon: String, color: Color, ids: Array) -> void:
	var leaves := maxi(1, ceili(ids.size() / 18.0))
	var each := ceili(float(ids.size()) / leaves)
	for k in leaves:
		out.append({"icon": icon, "color": color, "stickers": ids.slice(k * each, (k + 1) * each), "first": k == 0})

static func picture(id: String) -> Texture2D:
	var path := PICTURE % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

## What it says under a sticker.
static func title(id: String) -> String:
	var kind := id.get_slice("_", 0)
	var rest := id.trim_prefix(kind + "_")
	match kind:
		"find":
			return FIND_NAMES.get(rest, "")
		"track":
			return "Selbst gemalt" if rest == PAINTED else _name_of(_game().tracks, rest)
		"world":
			return _name_of(_game().worlds, rest)
		"cup":
			return Cups.of(rest)["name"]
		"mission":
			return _name_of(_game().missions, rest)
		"site":
			return SITES.get(rest, "")
		"kart":
			return _name_of(_game().karts + _game().mission_karts, rest)
		"toy":
			return _name_of(_game().drivers, rest)
	return ""

static func _name_of(defs: Array, id: String) -> String:
	for def: Resource in defs:
		if def.get("id") == id:
			return def.get("display_name")
	return ""

## Tracks, worlds, missions and cups can be played straight from the album.
static func playable(id: String) -> bool:
	return id.get_slice("_", 0) in ["track", "world", "mission", "cup"]

## The sound a sticker makes when he presses it: [sound, how high].
static func sound(id: String) -> Array:
	const OWN := {"track_kurvenkurs": ["neigh", 1.0], "track_dino_vulkan": ["dino", 0.8], "track_piratenbad": ["screech", 1.2], "mission_dino": ["dino", 1.8],
		"mission_katze": ["meow", 1.0], "mission_enten": ["quack", 0.9], "mission_schal": ["dino", 0.7], "mission_flagge": ["screech", 1.0], "mission_felsen": ["crack", 1.0],
		"mission_baeckerei": ["giggle", 1.0], "mission_schaum": ["fizz", 1.0], "mission_muell": ["burp", 1.0], "mission_zahnweh": ["brush", 1.0],
		"mission_ampel": ["beep_low", 1.0], "mission_unfall": ["horn", 1.2], "mission_wackelei": ["boing", 1.0], "mission_blumen": ["dino", 1.2], "mission_rutsche": ["slide", 1.0],
		"mission_pumpe": ["squelch", 1.0], "mission_eiswagen": ["munch", 1.0], "mission_baum": ["sleepy", 0.8],
		"mission_grube": ["sleepy", 1.0], "mission_haus": ["found", 1.0], "find_duck": ["quack", 1.3], "find_dino": ["dino", 1.6], "toy_paper_katze": ["meow", 1.0],
		"toy_paper_dino": ["dino", 1.4], "kart_feuerwehr": ["siren", 1.0], "kart_krankenwagen": ["siren", 1.15], "toy_paper_polizei": ["whistle", 1.0], "kart_heli": ["rotor", 1.0], "site_lake": ["splash", 1.0], "site_hill": ["boing", 1.0], "site_house": ["found", 1.0]}
	if OWN.has(id):
		return OWN[id]
	return [{"find": "pop", "kart": "horn", "toy": "friend_happy"}.get(id.get_slice("_", 0), "star"), 1.0]

## The stickers for what somebody drives: the vehicle, and the toy in it.
static func seat_stickers(kart: KartDef, driver: DriverDef) -> Array[String]:
	var out: Array[String] = []
	if kart and not (driver and driver.is_vehicle):
		out.append("kart_" + kart.id)
	if driver:
		out.append("toy_" + driver.id)
	return out
