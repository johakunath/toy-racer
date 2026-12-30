extends Node
## Autoload "Game": what the next race should look like, the driver/kart catalog,
## saved settings, and scene switching. Menus write to it, the race scene reads it.

enum Mode { FREE_DRIVE, RACE, TIME_TRIAL, EXPLORE, RESCUE, DRAW, SITE }
enum SpeedClass { KID, NORMAL, FAST }
enum ControlMode { KID, FULL }
enum Play { SEARCH, HIDE, TAG }

const SPEED_FACTOR: Array[float] = [0.92, 1.05, 1.5]
## In the open worlds everybody drives this much slower than on a race track: there he has to find his
## way and turn off by himself (Johannes, 29 Dec 2026). Fast is there what Normal is on a track.
const OPEN_SPEED := 0.68
const SPEED_NAMES: Array[String] = ["Kind", "Normal", "Schnell"]
const MODE_NAMES: Array[String] = ["Freie Fahrt", "Rennen", "Zeitfahren", "Entdecken", "Einsatz", "Malen", "Baustelle"]
const CONTROL_NAMES: Array[String] = ["Kind", "Profi"]
const MAX_AI := 3

const PLAYER_COLORS: Array[Color] = [
	Color("e8483f"), Color("3b8beb"), Color("3fbf5f"), Color("f2b90f"),
	Color("a55de0"), Color("f08a24"),
]

const MENU_SCENE := "res://scenes/menu.tscn"
const RACE_SCENE := "res://scenes/race.tscn"
## The open living room (mode "Entdecken"): no track, no laps.
const EXPLORE_SCENE := "res://scenes/explore.tscn"
const RESCUE_SCENE := "res://scenes/rescue.tscn"
const HIDE_SCENE := "res://scenes/hide.tscn"
const TAG_SCENE := "res://scenes/tag.tscn"
## "Strecke malen": the sheet to paint on; the race on the painted track is an ordinary one.
const DRAW_SCENE := "res://scenes/draw.tscn"
## "Große Baustelle"; how far they have built is kept in its own file (the earth is large).
const SITE_SCENE := "res://scenes/site.tscn"

var mode := Mode.RACE
var speed_class := SpeedClass.KID
var ai_count := MAX_AI
## Sun (each track's own light), rain or night for the races. It only changes how a track looks.
var weather := Atmosphere.Weather.OWN
var players: Array[PlayerConfig] = []
var track: TrackDef
var music_on := true
var rumble_on := true
## Team race: all humans are one team against the AI toys (a race, scored by the best human).
var team_race := false

## Cup ("Pokal", one of `Cups.ALL`): three races in a row, each a lap shorter than usual (about ten minutes in
## all). Every racer gets stars by place in each race; after the last race everyone's stars are
## added up and every player gets a trophy. The computer drivers stay the same for the cup.
var cup_id := "teddy"
var _cup_surprise: TrackDef       ## the track behind the "?" of a cup, for as long as the cup lasts
var cup := false
var cup_round := 0
## Stars per racer (Racer.cup_key()): total so far and the last race's.
var cup_stars := {}
var cup_last := {}
## The computer drivers and karts of the first race, kept for the whole cup.
var cup_ai_drivers: Array[DriverDef] = []
var cup_ai_karts: Array[KartDef] = []

var drivers: Array[DriverDef] = []
var karts: Array[KartDef] = []
## Vehicles only the Kiez-Einsatz uses (KartDef.missions_only).
var mission_karts: Array[KartDef] = []
var tracks: Array[TrackDef] = []
## Open worlds for Entdecken (data/worlds) and the one picked.
var worlds: Array[WorldDef] = []
## The Kiez-Einsatz's missions (data/missions), in their order.
var missions: Array[MissionDef] = []
var world: WorldDef
## What they play in the open worlds: look for the lost things, "Verstecken" or "Fangen".
var play := Play.SEARCH

## Set by "-- --smoke" on the command line: the race runs itself and quits (used by tools/check.ps1).
var smoke := false
var smoke_args := {}

## Tests switch this off so they never touch the family's saved colours and best times.
var save_enabled := true:
	set(on):
		save_enabled = on
		family.enabled = on
		site.enabled = on

## What the family has: options, picks, best times, painted tracks, stickers, the album.
var family := FamilySave.new()
## The "Große Baustelle" as they left it.
var site := SiteSave.new()

## The mouse pointer shows only while the mouse is in use: on the projector, with pads and
## keys, it would sit on a menu card (and light it up) or in the middle of the race.
var mouse_active := false
## The menu's mode page opens on the Pokal card after a cup.
var came_from_cup := false

## Picked in the sticker album ("--wish=<id>" in checks): the evening of the Einsatz begins with it.
var mission_wish := ""

## Seed of a "--smoke" run ("--seed=N" sets it; printed at the start of the run).
var smoke_seed := 0

var _track_before_cup: TrackDef
var _track_before_drawing: TrackDef

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false  # see _notification
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN  # until the mouse moves (see mouse_active)
	family.load_file()
	_parse_cmdline()
	if smoke or not smoke_args.is_empty():
		save_enabled = false  # test and screenshot runs
	if smoke:
		# Every random choice of a test run hangs on one number, so a failed run can be replayed.
		smoke_seed = int(smoke_args["seed"]) if smoke_args.has("seed") else int(randi() % 1000000)
		seed(smoke_seed)
		print("SMOKE seed=%d (replay with --seed=%d)" % [smoke_seed, smoke_seed])
	if smoke_args.has("stickers"):
		family.show_stickers(int(smoke_args["stickers"]))  # screenshots
	speed_class = clampi(family.option("speed_class", SpeedClass.KID), 0, 2) as SpeedClass
	ai_count = clampi(family.option("ai_count", MAX_AI), 0, MAX_AI)
	weather = clampi(int(smoke_args.get("weather", 0 if smoke else family.option("weather", 0))), 0, 2) as Atmosphere.Weather
	music_on = family.option("music", true)
	rumble_on = family.option("rumble", true)
	play = clampi(int(family.option("play", 0)), 0, Play.size() - 1) as Play
	_load_catalog()
	track = track_by_id(smoke_args.get("track", family.option("track", "")))
	# Test runs take the living room unless told otherwise (--world=<id>), whatever was saved.
	cup_id = Cups.of("" if smoke else family.option("cup", ""))["id"]
	world = world_by_id(smoke_args.get("world", "" if smoke else family.option("world", "")))
	if not OS.has_feature("editor") and not smoke and not OS.get_cmdline_user_args().has("--windowed"):
		# Exclusive fullscreen: lowest input lag and smooth 144 Hz on the monitor.
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)

## Godot 4.7 bug (rare crash, about 1 race in 300 on a busy machine): when a 3D sound's volume
## changes, the old values are freed a frame later even if the sound thread is still reading them.
## Taking its lock once a frame waits until it is done; that is all it does.
func _process(_delta: float) -> void:
	AudioServer.lock()
	AudioServer.unlock()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length_squared() > 4.0:
		_set_mouse_active(true)
	elif event is InputEventMouseButton:
		_set_mouse_active(true)
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		_set_mouse_active(false)

func _set_mouse_active(on: bool) -> void:
	if on == mouse_active:
		return
	mouse_active = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_HIDDEN
	if not on and DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN:
		# Out of the way too: a hidden pointer resting on a button would still light it up.
		get_viewport().warp_mouse(Vector2.ZERO)

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F11:
		var full := DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)

# --- Catalog -------------------------------------------------------------------------------

func _load_catalog() -> void:
	drivers.clear()
	karts.clear()
	mission_karts.clear()
	tracks.clear()
	for res in _load_dir("res://data/tracks"):
		if res is TrackDef:
			tracks.append(res)
	tracks.sort_custom(func(a: TrackDef, b: TrackDef) -> bool: return a.sort_order < b.sort_order)
	worlds.clear()
	for res in _load_dir("res://data/worlds"):
		if res is WorldDef and ResourceLoader.exists((res as WorldDef).scene_path):
			worlds.append(res)
	worlds.sort_custom(func(a: WorldDef, b: WorldDef) -> bool: return a.sort_order < b.sort_order)
	missions.clear()
	for res in _load_dir("res://data/missions"):
		if res is MissionDef and str(smoke_args.get("mission", (res as MissionDef).id)) == (res as MissionDef).id:
			missions.append(res)
	missions.sort_custom(func(a: MissionDef, b: MissionDef) -> bool: return a.sort_order < b.sort_order)
	for res in _load_dir("res://data/drivers"):
		if res is DriverDef:
			drivers.append(res)
	for res in _load_dir("res://data/karts"):
		if res is KartDef:
			(mission_karts if (res as KartDef).missions_only else karts).append(res)
	drivers.sort_custom(func(a: DriverDef, b: DriverDef) -> bool:
		return a.sort_order < b.sort_order or (a.sort_order == b.sort_order and a.id < b.id))
	karts.sort_custom(func(a: KartDef, b: KartDef) -> bool:
		return a.sort_order < b.sort_order or (a.sort_order == b.sort_order and a.id < b.id))

## Tonight's missions: one per vehicle of a garage (MissionDef.fleet), in their order. First the
## police, fire engine and ambulance through all their missions, then the yard, then from the start.
## "--evening=N" picks the evening in checks.
func evening_missions() -> Array[MissionDef]:
	var evenings: Array[Array] = []
	var fleets: Array[String] = []
	for def in missions:
		if not fleets.has(def.fleet):
			fleets.append(def.fleet)
	for fleet in fleets:
		var by_vehicle := {}
		for def in missions:
			if def.fleet == fleet:
				by_vehicle.get_or_add(def.vehicle, []).append(def)
		var rounds := 0
		for all: Array in by_vehicle.values():
			rounds = maxi(rounds, all.size())
		for n in rounds:
			evenings.append(by_vehicle.values().map(func(all: Array) -> MissionDef: return all[n % all.size()]))
	var out: Array[MissionDef] = []
	if evenings.is_empty():
		return out
	# In the order of their missions, so the yard has its turn between the helpers' evenings.
	var first := func(evening: Array) -> int: return evening.map(func(def: MissionDef) -> int: return def.sort_order).max()
	evenings.sort_custom(func(a: Array, b: Array) -> bool: return first.call(a) < first.call(b))
	var wish := str(smoke_args.get("wish", mission_wish))
	if wish == "" and not smoke_args.has("evening") and (not smoke or smoke_args.has("premiere")):
		for def in missions:
			if def.premiere and family.album_count("mission_" + def.id) == 0:
				wish = def.id
	for all: Array in evenings:
		if wish != "" and all.any(func(def: MissionDef) -> bool: return def.id == wish):
			out.assign(all)
			out.sort_custom(func(a: MissionDef, b: MissionDef) -> bool: return a.sort_order < b.sort_order)
			# The wish comes first, then the others. On the building site one job stands on the one
			# before, so there only the later ones follow.
			while out[0].id != wish:
				var earlier: MissionDef = out.pop_front()
				if earlier.fleet != "site":
					out.append(earlier)
			return out
	var evening := int(smoke_args.get("evening", "0" if smoke else str(family.evenings())))
	out.assign(evenings[evening % evenings.size()])
	out.sort_custom(func(a: MissionDef, b: MissionDef) -> bool: return a.sort_order < b.sort_order)
	return out

## The first mission of an evening is done: next time the others have their turn.
func evening_begun() -> void:
	if mission_wish != "":
		return     # an extra evening: the others keep their turn
	family.count_evening()

func _load_dir(dir_path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_warning("Catalog folder missing: " + dir_path)
		return out
	var seen := {}
	for file in dir.get_files():
		# Exported builds list "x.tres.remap" instead of "x.tres".
		var file_name := file.trim_suffix(".remap")
		if not file_name.ends_with(".tres") or seen.has(file_name):
			continue
		seen[file_name] = true
		var res := load(dir_path + "/" + file_name)
		if res:
			out.append(res)
	return out

## Unknown or empty id gives the first track.
func track_by_id(id: String) -> TrackDef:
	for t in tracks:
		if t.id == id:
			return t
	return tracks[0] if not tracks.is_empty() else null

## Unknown or empty id gives the first world (the living room).
func world_by_id(id: String) -> WorldDef:
	for w in worlds:
		if w.id == id:
			return w
	return worlds[0] if not worlds.is_empty() else null

func kart_by_id(id: String) -> KartDef:
	for k: KartDef in karts + mission_karts:
		if k.id == id:
			return k
	return karts[0] if not karts.is_empty() else null

## The kart a driver belongs in (DriverDef.favourite_kart), or null: none set, no such kart,
## or a toy that is a vehicle itself.
func favourite_kart(driver: DriverDef) -> KartDef:
	if driver == null or driver.is_vehicle or driver.favourite_kart == "":
		return null
	for k in karts:
		if k.id == driver.favourite_kart:
			return k
	return null

# --- Options ------------------------------------------------------------------------

func save_options() -> void:
	family.set_option("speed_class", speed_class)
	family.set_option("ai_count", ai_count)
	family.set_option("weather", weather)
	family.set_option("music", music_on)
	family.set_option("rumble", rumble_on)
	family.set_option("play", play)
	family.set_option("track", (track if track.drawing == null else _track_before_drawing).id if track else "")
	family.set_option("world", world.id if world else "")
	family.set_option("cup", cup_id)
	family.save()

# --- Cup ---------------------------------------------------------------------------------

## Laps of the next race: a cup race is one lap shorter (never less than one).
func race_laps() -> int:
	if track == null:
		return 1
	var laps := track.laps
	if smoke:
		laps = int(smoke_args.get("laps", mini(laps, 3)))  # test runs are short unless --laps says so
	return maxi(1, laps - 1) if cup else laps

func cup_tracks() -> Array[TrackDef]:
	var out: Array[TrackDef] = []
	for id: String in Cups.of(cup_id)["tracks"]:
		if id == Cups.SURPRISE:
			if _cup_surprise:
				out.append(_cup_surprise)
			continue
		var def := track_by_id(id)
		if def and def.id == id:
			out.append(def)
	if out.is_empty():
		out = tracks.slice(0, 3)
	return out

## Another surprise than the last time, and never one of the cup's own tracks.
func pick_cup_surprise() -> void:
	var own: Array = Cups.of(cup_id)["tracks"]
	var last := _cup_surprise
	var free := tracks.filter(func(def: TrackDef) -> bool: return not own.has(def.id) and def != last)
	_cup_surprise = free.pick_random() if not free.is_empty() else null

func is_last_cup_race() -> bool:
	return cup_round >= cup_tracks().size() - 1

## Starts a new cup from its first race (the menu's "Pokal" card, and "Nochmal" after a cup).
func start_cup() -> void:
	if not cup or _track_before_cup == null:
		_track_before_cup = track  # the family's own track pick comes back after the cup
	cup = true
	mode = Mode.RACE
	team_race = false
	cup_round = 0
	cup_stars.clear()
	cup_last.clear()
	cup_ai_drivers.clear()
	cup_ai_karts.clear()
	pick_cup_surprise()
	track = cup_tracks()[0]
	start_race()

func next_cup_race() -> void:
	cup_round = mini(cup_round + 1, cup_tracks().size() - 1)
	track = cup_tracks()[cup_round]
	start_race()

## Hands out this race's stars: last place 1, every place ahead one more.
func award_cup_stars(order: Array[Racer]) -> void:
	cup_last.clear()
	for i in order.size():
		var key := order[i].cup_key()
		var stars := order.size() - i
		cup_last[key] = stars
		cup_stars[key] = int(cup_stars.get(key, 0)) + stars

# --- Scene switching -----------------------------------------------------------------------

## A sticker of the album as a wish: sets mode and place. False when there is nothing to play.
func play_sticker(id: String) -> bool:
	if not Album.playable(id):
		return false
	var what := id.trim_prefix(id.get_slice("_", 0) + "_")
	mission_wish = ""
	team_race = false
	cup = false
	match id.get_slice("_", 0):
		"track":
			mode = Mode.DRAW if what == Album.PAINTED else Mode.RACE
			track = track_by_id(what)
		"world":
			mode = Mode.EXPLORE
			play = Play.SEARCH
			world = world_by_id(what)
		"mission":
			mode = Mode.RESCUE
			mission_wish = what
		"cup":
			mode = Mode.RACE
			cup = true
			cup_id = what
	return true

func start_race() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SITE_SCENE if mode == Mode.SITE else DRAW_SCENE if mode == Mode.DRAW else open_scene() if mode == Mode.EXPLORE or mode == Mode.RESCUE else RACE_SCENE)

## A race on a painted track (DrawnTrack.def_for); the track picked before comes back with the menu.
func race_on(painted: TrackDef) -> void:
	if track == null or track.drawing == null:
		_track_before_drawing = track
	track = painted
	mode = Mode.RACE
	team_race = false
	cup = false
	start_race()

## The scene of a mode without a race track (Entdecken's worlds, the Einsatz).
func open_scene() -> String:
	if mode == Mode.RESCUE:
		return RESCUE_SCENE
	if world and world.mode_scene != "":
		return world.mode_scene
	return [EXPLORE_SCENE, HIDE_SCENE, TAG_SCENE][play]

func go_to_menu() -> void:
	came_from_cup = cup
	if _track_before_cup != null:
		track = _track_before_cup
		_track_before_cup = null
	if track and track.drawing:
		mode = Mode.DRAW
		track = _track_before_drawing
	cup = false
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)

## Quit without leaving sounds playing: free the scene first, then exit.
func quit_clean(exit_code := 0) -> void:
	get_tree().paused = false
	var scene := get_tree().current_scene
	if scene:
		scene.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if exit_code == 0 and DisplayServer.get_name() != "headless":
		# Godot 4.7 can hang forever at exit while shaders still compile in the background (it waits
		# for jobs that nobody starts any more). Everything is saved by now, so just end the process.
		OS.kill(OS.get_process_id())
		return
	get_tree().quit(exit_code)

## The window's close button and Alt+F4 take the same way out.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_clean()

# --- Devices -------------------------------------------------------------------------------

## All devices that can join right now: two keyboard layouts plus every connected gamepad.
func list_sources() -> Array[InputSource]:
	var out: Array[InputSource] = [KeyboardSource.new(0), KeyboardSource.new(1)]
	var per_guid := {}
	for device in Input.get_connected_joypads():
		var guid := Input.get_joy_guid(device)
		var ordinal: int = per_guid.get(guid, 0)
		per_guid[guid] = ordinal + 1
		var pad := PadSource.new(device, ordinal)
		pad.label = "Controller %d" % (out.size() - 1)
		out.append(pad)
	return out

## Config for a player who did not go through the selection screen (dev runs, tests).
func make_player(source: InputSource, control_mode: int, color_index: int, driver_index: int, kart_index: int) -> PlayerConfig:
	var p := PlayerConfig.new()
	p.source = source
	p.control_mode = control_mode
	p.color_index = color_index
	p.driver = drivers[driver_index % drivers.size()] if not drivers.is_empty() else null
	p.kart = karts[kart_index % karts.size()] if not karts.is_empty() else null
	# Test runs: --kart=<id> puts the first player in that kart (screenshots of one vehicle).
	# (--kart=N with a number picks by menu order in race.gd instead.)
	if smoke and kart_index == 0 and smoke_args.has("kart") and not str(smoke_args["kart"]).is_valid_int():
		p.kart = kart_by_id(str(smoke_args["kart"]))
	return p

# --- Command line --------------------------------------------------------------------------

func _parse_cmdline() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--smoke":
			smoke = true
		elif arg.begins_with("--") and arg.contains("="):
			var parts := arg.trim_prefix("--").split("=", true, 1)
			smoke_args[parts[0]] = parts[1]
