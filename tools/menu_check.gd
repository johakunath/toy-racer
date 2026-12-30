extends SceneTree
## Plays through the menu like two people at the keyboard would, without a window:
## pick Rennen, go on, both join (W A S D left, arrows right), click around and swap sides
## (panels must only move on the swap button / Tab), both ready, race starts, pause, resume.
##
##   godot --headless --path . --fixed-fps 60 --script res://tools/menu_check.gd
##
## Every panel must keep one size (and one preview size), whatever is picked or joined.
##
## Exit code 0 = the whole flow works. Used by tools/check.ps1.

# This script must not name classes that use the Game autoload (PlayerSlot, Racer ...):
# it is compiled before autoloads exist. It talks to them through get() instead.
const JOINED := 1
const READY := 2

var _frame := 0
var _step := 0
var _album_step := 0
var _wait := 0
var _fails: Array[String] = []
var _checks := 0
var _game: Node
var _driver_before := 0
var _card_size := Vector2.ZERO
var _preview_size := Vector2.ZERO

func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 1:
		_game = get_root().get_node("Game")
		_game.save_enabled = false
		# Start from fresh settings: the family's saved picks (Profi on a keyboard, no AI ...)
		# must not change what this check expects. Nothing is written back.
		_game.family.start_blank()
		_game.set("ai_count", 3)
		_game.set("speed_class", 0)
		_game.players.clear()
		change_scene_to_file("res://scenes/menu.tscn")
		return false
	if _wait > 0:
		_wait -= 1
		return false
	_wait = 4
	if _album_step < 26:
		_album_step += 1
		_check_album()
		return false
	_step += 1
	var menu := current_scene
	match _step:
		1:
			_expect("menu scene is running", menu != null and menu.name == "Menu")
			_expect("drivers and karts are in the catalog", _game.drivers.size() >= 8 and _game.karts.size() >= 4)
			_check_missions()
			_action("ui_accept")                     # Rennen has the focus
		2:
			_expect("mode page leads to options", menu.get("_page") == 1 and _game.mode == 1)
			_check_race_page(menu)
			_check_cup_page(menu)
			_action("ui_accept")                     # Weiter has the focus
		3:
			_expect("options page leads to player selection", menu.get("_page") == 2)
			_expect("a race offers two seats", (menu.get("_slots") as Array).size() == 2)
			_key(KEY_ENTER)                          # arrow keys join first ...
		4:
			_expect("the arrow keys take the right seat", _slot(1).state == JOINED and _slot(0).state == 0 and _slot_id(1) == "kb2")
			_expect("new arrow-key players start in kid mode", _slot(1).control_mode == 0)
			_card_size = (_slot(1) as Control).size
			_preview_size = _preview(1).size
			_expect("a panel has a real size", _card_size.x > 300.0 and _card_size.y > 300.0 and _preview_size.y > 100.0)
			_expect("an empty panel is as big as a joined one", (_slot(0) as Control).size == _card_size)
			_key(KEY_SPACE)                          # ... then W A S D
		5:
			_expect("W A S D takes the left seat", _slot(0).state == JOINED and _slot_id(0) == "kb1")
			_expect("new W A S D players start as Profi", _slot(0).control_mode == 1)
			_expect("the two players have different colours", _slot(0).color_index != _slot(1).color_index)
			_expect_same_size("Profi (W A S D) and Kind (arrows)")
			_expect("a new player starts on the kart row, the top one", _slot(0).row == 1)
			_driver_before = _slot(0).kart_index
			_key(KEY_D)                              # W A S D: next kart
		6:
			_expect("left/right changes the kart", _slot(0).kart_index == (_driver_before + 1) % (_game.get("karts") as Array).size())
			_expect_same_size("another kart")
			# Back past the first kart: the toy vehicles come after the karts in the same row.
			var seated: int = _slot(0).driver_index
			_slot(0).handle({"left": true})
			_slot(0).handle({"left": true})
			_expect("the vehicle row offers our toy vehicles", (_game.get("drivers") as Array)[_slot(0).driver_index].is_vehicle)
			_slot(0).handle({"down": true})
			_expect("a toy vehicle skips the driver row", _slot(0).row == 2)
			_slot(0).handle({"up": true})
			_slot(0).handle({"right": true})
			_expect("a kart again brings the toy back into it", _slot(0).row == 1 and _slot(0).driver_index == seated)
			var faces_ok := true
			for i in 30:
				_slot(0).handle({"down": true} if i == 0 else {"right": true})
				faces_ok = faces_ok and not (_game.get("drivers") as Array)[_slot(0).driver_index].is_vehicle
			_expect("the driver row never offers a toy vehicle", faces_ok)
			_slot(0).handle({"up": true})
			_expect("Profi left, Kind right: the panels stay where they are", _sides_are("kb1", "kb2"))
			_click(_slot(1) as Control)              # a mouse click on the right panel
		7:
			_expect("a click on a panel does not swap the panels", _sides_are("kb1", "kb2"))
			_click(menu.get("_swap_button") as Control)
		8:
			_expect("the swap button swaps the sides", _sides_are("kb2", "kb1") and _slot(0).side == 0 and _slot(1).side == 1)
			_key(KEY_TAB)
		9:
			_expect("Tab swaps them back", _sides_are("kb1", "kb2"))
			_pick_driver(0, _longest_name_driver())
			_key(KEY_DOWN)                           # arrow keys: from the kart down to the driver row
		10:
			_expect_same_size("the longest driver name")
			_pick_driver(0, _vehicle_driver())
			_key(KEY_DOWN)                           # arrow keys: down to the control row
		11:
			_key(KEY_RIGHT)                          # arrow keys: Kind -> Profi
		12:
			_expect("the right player switched to full mode", _slot(1).control_mode == 1)
			_expect_same_size("a toy vehicle and Profi on both")
			_key(KEY_RIGHT)                          # and back: Profi -> Kind
		13:
			_expect("the right player is Kind again", _slot(1).control_mode == 0)
			_expect("changing the mode does not swap the panels", _sides_are("kb1", "kb2"))
			_key(KEY_SPACE)                          # W A S D ready
		14:
			_expect("W A S D is ready", _slot(0).state == READY)
			_key(KEY_Q)                              # changes their mind
		15:
			_expect("back makes a ready player un-ready", _slot(0).state == JOINED)
			_key(KEY_SPACE)
		16:
			_key(KEY_ENTER)                          # arrow keys ready
			_wait = 110                              # start delay, then the race scene loads
		17:
			_expect("the race scene started", menu != null and menu.name == "Race")
			_expect("two players were handed to the race", _game.players.size() == 2)
			if menu != null and menu.name == "Race":
				var humans: Array = menu.get("humans")
				_expect("the left panel drives the left half (W A S D, Profi)", humans.size() == 2
						and humans[0].source.id == "kb1" and humans[0].control_mode == 1)
				_expect("the right panel drives the right half (arrows, Kind)", humans.size() == 2
						and humans[1].source.id == "kb2" and humans[1].control_mode == 0)
				_expect("three AI karts joined", (menu.get("racers") as Array).size() == 5)
				_expect("each player has a HUD", (menu.get("huds") as Array).size() == 2)
			_wait = 300                              # countdown, then some driving
		18:
			_expect("the race is running after the countdown", menu.get("state") == 1)
			var kid: Object = (menu.get("humans") as Array)[1]
			_expect("the kid's kart drives by itself", kid.get("kart").speed() > 2.0)
			_key(KEY_ESCAPE)
		19:
			_expect("Esc pauses the race", paused)
			_action("ui_accept")                     # Weiter
		20:
			_expect("Weiter resumes the race", not paused)
			_check_soundtracks()
			return _finish()
	return false

## Every rescue vehicle has a bay in its garage, and an evening is one mission for each bay.
## Every track shows its picture and its whole name; rain and night can be picked for a race.
## The cups: a card each, with its trophy and three races; together they visit every track.
func _check_cup_page(menu: Node) -> void:
	menu.call("_on_mode_picked", 1, false, true)
	var cards := menu.get("_cup_buttons") as Array
	_expect("the cup page shows the cups and not the tracks", (menu.get("_cup_block") as Control).visible and not (menu.get("_track_block") as Control).visible)
	_expect("there is a card for every cup", cards.size() == Cups.ALL.size())
	var visited := {}
	for k in Cups.ALL.size():
		var cup := Cups.ALL[k]
		_expect("the %s has a trophy" % cup["name"], Cups.picture(cup["id"]) != null)
		(cards[k] as Button).pressed.emit()
		_game.call("pick_cup_surprise")
		var races := _game.call("cup_tracks") as Array
		_expect("the %s has three different races" % cup["name"], _game.cup_id == cup["id"] and races.size() == 3 and races[0] != races[1] and races[1] != races[2] and races[0] != races[2])
		for id: String in cup["tracks"]:
			visited[id] = true
	_expect("the cups visit every track", _game.tracks.all(func(def: Resource) -> bool: return visited.has(def.get("id"))))
	var right := 0.0
	for card: Control in cards:
		right = maxf(right, card.get_global_rect().end.x)
	_expect("all cups fit on the screen", right > 0.0 and right <= 1920.0)
	(cards[0] as Button).pressed.emit()
	menu.call("_on_mode_picked", 1)
	_expect("Rennen shows the tracks again", not (menu.get("_cup_block") as Control).visible and (menu.get("_track_block") as Control).visible and not _game.cup)

func _check_race_page(menu: Node) -> void:
	var buttons := menu.get("_track_buttons") as Array
	_expect("the race page has a button for every track", buttons.size() == _game.tracks.size())
	for i in _game.tracks.size():
		_expect("%s has a picture on the race page" % _game.tracks[i].display_name, _game.tracks[i].picture() != null)
	var right := 0.0
	for button: Control in buttons:
		right = maxf(right, button.get_global_rect().end.x)
	_expect("all track pictures fit on the screen", right > 0.0 and right <= 1920.0)
	var weather := menu.get("_weather_buttons") as Array
	_expect("sun, rain and night are on offer", weather.size() == 3 and (menu.get("_weather_block") as Control).visible)
	(weather[2] as Button).pressed.emit()
	_expect("a press on the moon picks the night", int(_game.weather) == 2)
	(weather[0] as Button).pressed.emit()
	_expect("a press on the sun picks the track's own light", int(_game.weather) == 0)

func _check_missions() -> void:
	var fleets: Dictionary = (load("res://scripts/rescue/rescue_garage.gd") as GDScript).get_script_constant_map()["FLEETS"]
	var bays := func(fleet: String) -> Array: return fleets.get(fleet, []).map(func(bay: Array) -> String: return bay[1])
	for def: MissionDef in _game.missions:
		_expect("mission %s: its vehicle %s stands in the garage" % [def.id, def.vehicle], bays.call(def.fleet).has(def.vehicle))
	var seen := {}
	var args: Dictionary = _game.smoke_args
	for n in ceili(_game.missions.size() / 3.0):
		args["evening"] = str(n)
		var evening: Array[MissionDef] = _game.evening_missions()
		_expect("evening %d has one mission for each of three vehicles, at least one of them new" % n, evening.size() == 3 and evening.any(func(def: MissionDef) -> bool: return not seen.has(def.id)))
		for def in evening:
			seen[def.id] = true
	args.erase("evening")
	_expect("the evenings bring every mission", seen.size() == _game.missions.size())

## The sticker album: every sticker has its picture and name, new ones wait at the button and are
## stuck in when the page is open, the keys walk and turn the pages, Esc closes it.
func _check_album() -> void:
	var menu := current_scene
	var album: GDScript = load("res://scripts/core/album.gd")
	var pages: Array = album.call("pages")
	var book: Node = menu.get("_album")
	match _album_step:
		1:
			var seen := {}
			for page: Dictionary in pages:
				_expect("an album page has 1 to 18 stickers", page["stickers"].size() in range(1, 19))
				for id: String in page["stickers"]:
					_expect("sticker %s has a picture" % id, album.call("picture", id) != null)
					_expect("sticker %s has a name" % id, album.call("title", id) != "")
					_expect("sticker %s is there once" % id, not seen.has(id))
					_expect("sticker %s has a sound" % id, ResourceLoader.exists("res://assets/sfx/%s.wav" % album.call("sound", id)[0]))
					seen[id] = true
			var ids: Array[String] = [pages[0]["stickers"][1], pages[0]["stickers"][1], "nonsense"]
			_expect("a first sticker is new once", _game.family.earn(ids).size() == 1 and _game.family.album_count(ids[0]) == 2)
			_expect("a second time it is not new", _game.family.earn(ids.slice(0, 1)).is_empty() and _game.family.album_count(ids[0]) == 3)
			_expect("it waits to be stuck in", _game.family.album_fresh().size() == 1)
			(menu.get("_album_button") as Button).grab_focus()
			_action("ui_accept")
		2:
			_expect("the album opens", book != null and book.get("_at") == 0)
			_expect("the new sticker is stuck in", _game.family.album_fresh().is_empty())
			_action("ui_right")
		3:
			_expect("right walks to the next sticker", book.get("_cursor") == Vector2i(1, 0))
			_action("ui_accept")                     # it wobbles
			_action("ui_left")
		4:
			_expect("left walks back", book.get("_cursor") == Vector2i(0, 0))
			_action("ui_left")
			for k in 6:
				_action("ui_right")
			_wait = 40                               # the page turns
		5:
			_expect("walking over the edge turns the page", book.get("_at") == 1)
			_action("ui_left")
			_wait = 40
		6:
			_expect("and back", book.get("_at") == 0 and book.get("_cursor").x == 5)
			_action("ui_cancel")
		7:
			_expect("Esc closes the album", menu.get("_album") == null)
			_expect("the cards are back", (menu.get("_album_button") as Button).is_visible_in_tree())
			(menu.get("_album_button") as Button).grab_focus()
			_action("ui_accept")
		8:
			_action("ui_right")
			_action("ui_accept")                     # the track's sticker: it sings ...
		9:
			_expect("a track's sticker shows the arrow to play", (book.get("_go") as Control).visible)
			_action("ui_accept")                     # ... and once more: off we go
			_wait = 10
		10:
			_expect("a sticker pressed twice leads to the seats", menu.get("_album") == null and menu.get("_page") == 2)
			_expect("with its track", _game.mode == 1 and "track_" + _game.track.id == pages[0]["stickers"][1])
			_expect("a vehicle is not a place to go to", not _game.play_sticker("kart_heli"))
			_expect("a mission's sticker is a wish", _game.play_sticker("mission_beton") and _game.mode == 4)
			var wished: Array[MissionDef] = _game.evening_missions()
			_expect("on the building site only what comes after it follows", wished.size() == 2 and wished[0].id == "beton" and wished[1].id == "haus")
			_game.play_sticker("mission_schaukel")
			wished = _game.evening_missions()
			_expect("elsewhere the whole evening follows", wished.size() == 3 and wished[0].id == "schaukel")
			_key(KEY_ESCAPE)
		11:
			_expect("Esc goes back to the options", menu.get("_page") == 1)
			_action("ui_cancel")
		12:
			_expect("and to the first page", menu.get("_page") == 0)
		13:
			_game.mission_wish = ""
			_game.mode = 1
			_game.track = _game.tracks[0]
			_game.family.start_blank()
			(menu.get("_mode_buttons")[1] as Button).grab_focus()
		14:
			# "Malen": without a kept drawing only the empty sheet is on offer.
			(menu.get("_mode_buttons")[5] as Button).grab_focus()
			_action("ui_accept")
		15:
			_expect("the Malen card opens its page", menu.get("_page") == 1 and _game.mode == 5)
			_expect("it offers a sheet, not the tracks", (menu.get("_draw_block") as Control).visible and not (menu.get("_track_block") as Control).visible)
			_expect("first only the empty sheet", (menu.get("_draw_row") as Control).get_child_count() == 1)
			_action("ui_cancel")
			# Six painted, four are kept, the newest first.
			var sample := (load("res://scripts/draw/drawing.gd") as GDScript)
			for k in 6:
				_game.family.keep_drawing(sample.call("sample", k % 4))
			var kept: Array = _game.family.drawings()
			_expect("the album keeps four drawings, the newest first", kept.size() == 4 and kept[0].number == 6 and kept[3].number == 3)
			var before: Object = sample.call("sample", 1)
			_expect("a kept drawing is the one they painted", kept[0].pictures.size() == before.pictures.size() and kept[0].line[0].distance_to(before.line[0]) < 0.2)
		16:
			(menu.get("_mode_buttons")[5] as Button).grab_focus()
			_action("ui_accept")
			_wait = 10
		17:
			var row := menu.get("_draw_row") as Control
			_expect("the empty sheet and the four drawings", row.get_child_count() == 5)
			var last := row.get_child(4) as Button
			_expect("they fit on the screen", last.get_global_rect().end.x <= 1920.0)
			_expect("a new sheet is the first choice", menu.get("_drawing") == null)
			last.pressed.emit()
			_expect("a press picks a kept drawing", menu.get("_drawing") != null and menu.get("_drawing").number == 3)
			_action("ui_cancel")
			_game.family.start_blank()
		18:
			# "Baustelle": the first time there is nothing to choose; later: go on, or all over again.
			_game.site.pretend({})
			(menu.get("_mode_buttons")[6] as Button).grab_focus()
			_action("ui_accept")
		19:
			_expect("the Baustelle card opens its page", menu.get("_page") == 1 and _game.mode == 6)
			_expect("no weather, no tracks there", not (menu.get("_weather_block") as Control).visible and not (menu.get("_track_block") as Control).visible)
			_action("ui_cancel")
			_game.site.pretend({"project": 2, "phase": 1})
		20:
			(menu.get("_mode_buttons")[6] as Button).grab_focus()
			_action("ui_accept")
		21:
			_expect("a district begun: go on is picked", (menu.get("_site_block") as Control).visible and (menu.get("_site_buttons")[0] as Button).button_pressed)
			_action("ui_cancel")
			_game.site.pretend({})
		22:
			# "Entdecken": look for the lost things, or play hide-and-seek in the same worlds.
			(menu.get("_mode_buttons")[3] as Button).grab_focus()
			_action("ui_accept")
		23:
			_expect("the Entdecken card opens its page", menu.get("_page") == 1 and _game.mode == 3)
			var play: Array = menu.get("_hide_buttons")
			_expect("it offers hide-and-seek", (menu.get("_hide_block") as Control).visible and play.size() == 3)
			_expect("it offers rain and night", (menu.get("_weather_block") as Control).visible)
			_expect("looking for the lost things is picked at first", (play[0] as Button).button_pressed and _game.open_scene() == "res://scenes/explore.tscn")
			(play[1] as Button).button_pressed = true
			play[1].pressed.emit()
			_expect("Verstecken starts its own scene", _game.open_scene() == "res://scenes/hide.tscn")
			play[2].pressed.emit()
			_expect("Fangen starts its own scene", _game.open_scene() == "res://scenes/tag.tscn")
			play[1].pressed.emit()
			for k in _game.worlds.size():
				(menu.get("_world_buttons")[k] as Button).pressed.emit()
				var own: bool = _game.worlds[k].mode_scene != ""
				_expect("%s: %s" % [_game.worlds[k].id, "keeps its own game" if own else "can be played"], (menu.get("_hide_block") as Control).visible != own
						and _game.open_scene() == (_game.worlds[k].mode_scene if own else "res://scenes/hide.tscn"))
			_expect("a world's sticker means the lost things", _game.play_sticker("world_garten") and _game.play == 0)
			_game.play = 0
			_game.world = _game.worlds[0]
			_action("ui_cancel")
		24:
			# "Einsatz": always in the vehicle.
			(menu.get("_mode_buttons")[4] as Button).grab_focus()
			_action("ui_accept")
		25:
			_expect("the Einsatz card opens its page", menu.get("_page") == 1 and _game.mode == 4)
			_expect("it shows its picture and a line", (menu.get("_seat_block") as Control).visible and (menu.get("_options_hint") as Label).text != "" and not (menu.get("_hide_block") as Control).visible)
			_expect("it means driving", _game.open_scene() == "res://scenes/rescue.tscn")
			_expect("a mission's sticker means driving", _game.play_sticker("mission_beton") and _game.open_scene() == "res://scenes/rescue.tscn")
			_game.set("mission_wish", "")
			_action("ui_cancel")
		26:
			_game.mode = 1
			_game.family.start_blank()
			(menu.get("_mode_buttons")[1] as Button).grab_focus()

func _check_soundtracks() -> void:
	var music := root.get_node("Music")
	# Exercise the real players without audible output or writes to saved options.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"), true)
	var music_was_on: bool = _game.music_on
	_game.music_on = true
	music.set("play_in_checks", true)
	for track: TrackDef in _game.tracks:
		music.call("play_race", track.id)
		var title := "race" if track.id == "kurvenkurs" else "race_" + track.id
		var extension := ".wav" if track.id == "kurvenkurs" else ".ogg"
		_expect_music(music, title + extension)
		music.call("hurry")
		_expect_music(music, title + "_final" + extension)
	for world: WorldDef in _game.worlds:
		music.call("play_world", world.id)
		_expect_music(music, "explore_" + world.id + ".ogg")
	_game.music_on = false
	music.call("refresh", "menu")
	_expect("the music switch clears the selected soundtrack", music.get("_current") == "")
	music.set("play_in_checks", false)
	_game.music_on = music_was_on

func _expect_music(music: Node, filename: String) -> void:
	var players: Array = music.get("_players")
	var player := players[music.get("_active")] as AudioStreamPlayer
	var stream := player.stream
	_expect(filename + " plays on the Music bus", player.playing and player.bus == &"Music"
			and stream != null and stream.resource_path.get_file() == filename)
	var looping := false
	if stream is AudioStreamOggVorbis:
		looping = (stream as AudioStreamOggVorbis).loop
	elif stream is AudioStreamWAV:
		looping = (stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
	_expect(filename + " loops", looping)

func _finish() -> bool:
	if _fails.is_empty():
		print("MENU CHECK: PASS (%d checks)" % _checks)
	else:
		for f in _fails:
			print("MENU CHECK: wrong: ", f)
		print("MENU CHECK: FAIL (%d of %d)" % [_fails.size(), _checks])
	_game.quit_clean(0 if _fails.is_empty() else 1)
	_wait = 100000
	return false

## Both panels (and their kart pictures) as big as the first joined panel was.
func _expect_same_size(what: String) -> void:
	for i in 2:
		_expect("panel %d keeps its size with %s" % [i, what], (_slot(i) as Control).size == _card_size)
		_expect("preview %d keeps its size with %s" % [i, what], _preview(i).size == _preview_size)

func _preview(i: int) -> Control:
	return _slot(i).get("_preview") as Control

func _pick_driver(slot: int, index: int) -> void:
	if index < 0:
		return
	_slot(slot).driver_index = index
	_slot(slot).call("_refresh")

func _longest_name_driver() -> int:
	var best := -1
	var drivers: Array = _game.get("drivers")
	for i in drivers.size():
		if best < 0 or String(drivers[i].display_name).length() > String(drivers[best].display_name).length():
			best = i
	return best

func _vehicle_driver() -> int:
	var drivers: Array = _game.get("drivers")
	for i in drivers.size():
		if drivers[i].is_vehicle:
			return i
	return -1

func _slot(i: int) -> Object:
	return (current_scene.get("_slots") as Array)[i]

func _slot_id(i: int) -> String:
	var source: Object = _slot(i).source
	return source.id if source != null else ""

## True when the left panel belongs to device `left` and the right one to `right`,
## both in the list and on screen.
func _sides_are(left: String, right: String) -> bool:
	var a := _slot(0) as Control
	var b := _slot(1) as Control
	return _slot_id(0) == left and _slot_id(1) == right and a.get_index() < b.get_index()

## A left mouse click in the middle of a control.
func _click(target: Control) -> void:
	if target == null:
		_expect("click target exists", false)
		return
	# Straight into the root viewport in its own coordinates: the headless window is tiny.
	var at := target.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	get_root().push_input(move, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_root().push_input(event, true)

func _expect(what: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_fails.append(what)

## Press and release an input action (as any pad or key bound to it would).
func _action(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

## Tap a key: down now, up two frames later.
func _key(code: Key) -> void:
	_send_key(code, true)
	create_timer(0.034).timeout.connect(_send_key.bind(code, false))

func _send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
