class_name MenuSmoke extends Node
## Pictures and frame rates of the menu's pages for development, only there when asked for:
## "-- --shot=<png> --page=mode|options|players|join|album" and "-- --perf=<page>".

var menu: Menu

func _init(p_menu: Menu) -> void:
	menu = p_menu
	name = "MenuSmoke"

func _ready() -> void:
	if Game.smoke_args.has("shot"):
		_shot()
	else:
		_perf()

func _shot() -> void:
	var page_name: String = Game.smoke_args.get("page", "mode")
	if page_name == "album" or Game.smoke_args.has("album"):
		# "--page=album --album=N": double page N of an album that is about half full, two stickers new.
		# "--page=mode --album=N": the button with waiting stickers.
		Game.family.start_blank()
		var earned: Array[String] = []
		for page: Dictionary in Album.pages():
			for id: String in page["stickers"]:
				for times in [0, 1, 1, 2, 0, 4, 1][hash(id) % 7]:
					earned.assign([id])
					Game.family.earn(earned)
		var here: Array = Album.pages()[int(Game.smoke_args.get("album", "0"))]["stickers"].filter(func(id: String) -> bool: return Game.family.album_count(id) > 0)
		Game.family.album_seen(Game.family.album_fresh().filter(func(id: String) -> bool: return not here.slice(1, 4).has(id)))
		menu._show_waiting_stickers()
		if page_name == "album":
			menu._open_album()
			if Game.smoke_args.has("go"):    # "--go=1": the arrow of a sticker that can be played
				menu._album.call_deferred("_press")
		elif Game.smoke_args.has("pop"):
			# "--pop=N": N new stickers land at the edge of the picture, as after a race.
			StickerPop.show_new(menu, Album.pages()[0]["stickers"].slice(0, int(Game.smoke_args["pop"])), 0.0)
	elif page_name != "mode":
		# "--mode=free|explore|trial|team|cup": the pages as that mode shows them.
		var mode_name: String = Game.smoke_args.get("mode", "race")
		Game.mode = Modes.by_id(mode_name)["mode"]
		Game.team_race = mode_name == "team"
		Game.play = clampi(int(Game.smoke_args.get("play", "0")), 0, 2) as Game.Play
		if mode_name == "site":
			Game.site.pretend({"project": 1, "phase": 2})
		if mode_name == "draw":  # an album of painted tracks to look at
			Game.family.start_blank()
			for k in 4:
				Game.family.keep_drawing(Drawing.sample(3 - k))
		Game.cup = mode_name == "cup"
		menu._show(Menu.Page.OPTIONS)
	if page_name == "join":
		menu._show(Menu.Page.PLAYERS)
		menu.set_process(false)
	if page_name == "players":
		menu._show(Menu.Page.PLAYERS)
		# Both on the keyboard, as a new family would see it: W A S D (Profi) left,
		# arrow keys (Kind) right and ready. "--swap=1" presses the swap button.
		Game.family.start_blank()
		# "--pad=1": two (pretend) pads instead of the two keyboard halves, left Profi.
		var pads: bool = Game.smoke_args.get("pad", "0") == "1"
		menu._slots[0].join(PadSource.new(0, 0) if pads else menu._sources[0], 0)
		menu._slots[1].join(PadSource.new(1, 1) if pads else menu._sources[1], 1)
		if pads:
			menu._slots[0].control_mode = Game.ControlMode.FULL
		menu._slots[1].handle({"accept": true})
		# "--driver=N": the left player shows driver N (menu order), to look at a new toy in its kart.
		if Game.smoke_args.has("driver"):
			menu._slots[0].driver_index = posmod(int(Game.smoke_args["driver"]), Game.drivers.size())
		menu._slots[0].handle({"down": true})
		if Game.smoke_args.get("swap", "0") == "1":
			menu._swap_sides()
		menu.set_process(false)
	await get_tree().create_timer(float(Game.smoke_args.get("shot_at", "1.0"))).timeout
	get_viewport().get_texture().get_image().save_png(Game.smoke_args["shot"])
	Game.quit_clean()

## "-- --perf=<page> [--seconds=N]": average frame rate of a menu page (run with --disable-vsync).
func _perf() -> void:
	var page_name: String = Game.smoke_args.get("perf", "mode")
	if page_name == "players":
		Game.mode = Game.Mode.RACE
		menu._show(Menu.Page.PLAYERS)
		Game.family.start_blank()
		menu._slots[0].join(menu._sources[0], 0)
		menu._slots[1].join(menu._sources[1], 1)
		menu.set_process(false)
	await get_tree().create_timer(2.0).timeout
	var seconds := float(Game.smoke_args.get("seconds", "10"))
	var frames := Engine.get_frames_drawn()
	var start := Time.get_ticks_usec()
	var last := start
	var worst := 0
	while Time.get_ticks_usec() - start < seconds * 1000000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
	var fps := (Engine.get_frames_drawn() - frames) / ((Time.get_ticks_usec() - start) / 1000000.0)
	print("MENU PERF page=%s backdrop=%s fps=%.1f worst_frame_ms=%.1f" % [page_name,
		Game.smoke_args.get("backdrop", "1"), fps, worst / 1000.0])
	Game.quit_clean()
