class_name Modes extends RefCounted
## Everything there is to play, in the order of the menu's cards. The menu, Game and the checks read it from
## here, so a new mode is: a value at the end of `Mode`, an entry in `ALL`, its scene, and its own pictures
## (icon in assets/icons, sticker in Album).
##
##   id      on the command line ("--mode=<id>")      mode   what Game.mode is then
##   name    on the card    title   over the options page, if it is another one     hint   one line for the adult
##   scene   what starts; Entdecken has three, see PLAYS
##   options what the options page asks for: "track", "cup", "drawings", "site", "world", "seat", "ai", "weather"

enum Mode { FREE_DRIVE, RACE, TIME_TRIAL, EXPLORE, RESCUE, DRAW, SITE }

const RACE_SCENE := "res://scenes/race.tscn"
const RESCUE_SCENE := "res://scenes/rescue.tscn"
const ALL: Array[Dictionary] = [
	{"id": "free", "mode": Mode.FREE_DRIVE, "name": "Freie Fahrt", "icon": "wheel", "color": Color("2fb54f"), "scene": RACE_SCENE, "options": ["track", "weather"],
		"hint": "Allein auf der Strecke fahren, ohne Gegner und ohne Ziel."},
	{"id": "explore", "mode": Mode.EXPLORE, "name": "Entdecken", "icon": "search", "color": Color("14a89b"), "scene": "res://scenes/explore.tscn", "options": ["world", "weather"],
		"hint": "Frei durch eine Welt fahren: Sachen suchen, Verstecken oder Fangen spielen."},
	{"id": "rescue", "mode": Mode.RESCUE, "name": "Einsatz", "icon": "siren", "color": Color("e0442e"), "scene": RESCUE_SCENE, "options": ["seat"],
		"hint": "Das Telefon klingelt: Fahrt mit Blaulicht hin und helft!"},
	{"id": "draw", "mode": Mode.DRAW, "name": "Malen", "icon": "crayon", "color": Color("ec4f98"), "scene": "res://scenes/draw.tscn", "options": ["drawings", "ai", "weather"],
		"hint": "Malt eine Linie, daraus wird eure eigene Rennstrecke."},
	{"id": "site", "mode": Mode.SITE, "name": "Baustelle", "icon": "digger", "color": Color("e8a010"), "scene": "res://scenes/site.tscn", "options": ["site"],
		"hint": "Baggern, kippen, walzen, bauen: Aus einem Acker wird ein ganzes Viertel."},
	{"id": "race", "mode": Mode.RACE, "name": "Rennen", "icon": "flag", "color": Color("e83a3a"), "scene": RACE_SCENE, "options": ["track", "ai", "weather"],
		"hint": "Ein Rennen gegen die Spielzeuge."},
	{"id": "team", "mode": Mode.RACE, "team": true, "name": "Team", "title": "Team-Rennen", "icon": "team", "color": Color("2f7fee"), "scene": RACE_SCENE, "options": ["track", "ai", "weather"],
		"hint": "Ihr zwei zusammen gegen die Spielzeuge."},
	{"id": "cup", "mode": Mode.RACE, "cup": true, "name": "Pokal", "icon": "trophy", "color": Color("f39c12"), "scene": RACE_SCENE, "options": ["cup", "ai", "weather"],
		"hint": "Drei Rennen hintereinander, am Ende gibt es einen Pokal."},
	{"id": "trial", "mode": Mode.TIME_TRIAL, "name": "Zeitfahren", "icon": "clock", "color": Color("8e44ef"), "scene": RACE_SCENE, "options": ["track", "weather"],
		"hint": "Allein gegen die eigene beste Zeit."},
]
## What they play in the worlds of Entdecken, in the order of Game.Play.
const PLAYS: Array[Dictionary] = [
	{"id": "explore", "scene": "res://scenes/explore.tscn", "hint": "Fahrt herum und findet acht verlorene Sachen."},
	{"id": "hide", "scene": "res://scenes/hide.tscn", "hint": "Einer versteckt sich, der andere sucht."},
	{"id": "tag", "scene": "res://scenes/tag.tscn", "hint": "Einer fängt den anderen, dann wird getauscht."},
]

## The entry for what is picked.
static func of(mode: Mode, team := false, cup := false) -> Dictionary:
	var plain := {}
	for entry in ALL:
		if entry["mode"] == mode:
			if entry.get("team", false) == team and entry.get("cup", false) == cup:
				return entry
			if not entry.has("team") and not entry.has("cup"):
				plain = entry
	return plain

## By its name on the command line ("hide" and "tag" are played in Entdecken); unknown: a race.
static func by_id(id: String) -> Dictionary:
	for entry in ALL:
		if entry["id"] == ("explore" if play_of(id) > 0 else id):
			return entry
	return by_id("race")

static func play_of(id: String) -> int:
	for k in PLAYS.size():
		if PLAYS[k]["id"] == id:
			return k
	return 0

static func on_track(mode: Mode) -> bool:
	return of(mode)["scene"] == RACE_SCENE
