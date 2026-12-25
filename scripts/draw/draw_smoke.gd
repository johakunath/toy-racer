class_name DrawSmoke extends Node
## The headless checks and pictures of "Strecke malen" ("-- --smoke --mode=draw"). It watches the line
## being painted and closed; the race on the painted track then goes on under RaceSmoke, which prints
## the result (--seconds counts from the start of that race).
##
##   --shots=<folder>  pictures on the way     --only=draw  stop before the race
##   --sheet=N         the drawing is there already (Drawing.sample): straight to the show

const LIMIT := 75.0              ## seconds until the line has to be closed

var game: DrawGame

var _shots := ""
var _taken := {}
var _done := false

func _init(p_game: DrawGame) -> void:
	game = p_game
	name = "DrawSmoke"

func _ready() -> void:
	_shots = str(Game.smoke_args.get("shots", ""))
	if Game.smoke_args.has("sharp"):  # "--sharp=0.5": rougher pictures, four times as fast
		for node in game.find_children("*", "SubViewport", true, false):
			(node as SubViewport).scaling_3d_scale = float(Game.smoke_args["sharp"])

func _physics_process(_delta: float) -> void:
	if _done:
		return
	if Game.smoke_args.has("sheet") and game.step == DrawGame.Step.PAINT and game.play_time > 0.3:
		var ready_made := Drawing.sample(int(Game.smoke_args["sheet"]))
		game.line.points.clear()
		game.line.draw(ready_made.line)
		for picture in ready_made.pictures:
			game.lay_picture(picture["kind"], picture["at"], picture["turn"])
		game._close()
	if _shots != "":
		match game.step:
			DrawGame.Step.PAINT:
				for at: float in [2.0, 9.0, 18.0]:
					if game.play_time > at:
						_shoot("1_paint_%02d" % int(at))
				if game.calls_home():
					_shoot("2_calls")
			DrawGame.Step.HOLD:
				if game.step_time > DrawGame.HOLD_SECONDS * 0.92:
					_shoot("3_sheet")
			DrawGame.Step.TIDY:
				if game.step_time > DrawGame.TIDY_SECONDS + 0.1:
					_shoot("3_tidy")
			DrawGame.Step.RISE:
				if game.step_time > DrawGame.RISE_SECONDS * 0.72:
					_shoot("4_rise")
			DrawGame.Step.STAND:
				if game.step_time > 0.75:
					_shoot("5_pop_up")
				if game.step_time > DrawGame.STAND_SECONDS * 0.95:
					_shoot("6_start")
	if game.step == DrawGame.Step.PAINT and game.play_time > LIMIT:
		_report(false, "the line is still open after %.0f s (%.0f m)" % [LIMIT, game.line.length])
	elif game.step == DrawGame.Step.LEAVE and not _done:
		var painted := DrawnTrack.line_of(game.drawing)
		var waiting := game.explorers.all(func(e: Explorer) -> bool: return absf(e.kart.ground_position().y) < 4.0)
		var ok := waiting and game.resets == 0 and painted.length() >= PaintedLine.LENGTH.x * 0.9
		print("SMOKE painted: %.0f m of line in %.1f s, %d pictures, %d rescues; the track: %.0f m, %d bridges, %d loops left out, %d laps, on it %d of the pictures" % [
			game.line.length, game.play_time, game.drawing.pictures.size(), game.resets, painted.length(), painted.bridges, painted.dropped, game.def.laps, game.kept_pictures])
		if not ok:
			_report(false, "painting went wrong")
		elif Game.smoke_args.get("only", "") == "draw":
			_report(true, "")
		# Who drove by the floor map in the test now follows the racing line.
		for player in Game.players:
			if player["source"] is ExploreBot:
				var bot := AiSource.new()
				bot.id = player["source"].id
				bot.label = player["source"].label
				bot.skill = 1.0
				player["source"] = bot
		_done = true

func _shoot(title: String) -> void:
	if not _taken.has(title):
		_taken[title] = true
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, title])

func _report(ok: bool, why: String) -> void:
	_done = true
	if why != "":
		print("SMOKE   ", why)
	print("SMOKE RESULT: ", "PASS" if ok else "FAIL")
	game.set_physics_process(false)
	Game.quit_clean(0 if ok else 1)
