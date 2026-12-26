class_name TagSmoke extends Node
## The headless checks and pictures of "Fangen" ("-- --smoke --mode=tag --world=<id>").
##
##   --seconds=N        stop after N seconds (default 600)
##   --shots=<folder>   pictures on the way     --rounds=N  enough after N rounds (pictures)

const LONGEST := 90.0      ## seconds: so long may one chase take at most

var game: TagGame

var _night := 0.0
var _taken := {}
var _done := false
var _perf_frames: Array[float] = []

func _init(p_game: TagGame) -> void:
	game = p_game
	name = "TagSmoke"

func _process(delta: float) -> void:
	if Game.smoke_args.has("perf") and game.state == Explore.State.PLAYING:
		_perf_frames.append(delta)

func _physics_process(delta: float) -> void:
	if _done:
		return
	if Game.smoke_args.has("shots"):
		_pictures()
	if game.state == Explore.State.NIGHT:
		_night += delta
	var enough := game.chases.size() >= int(Game.smoke_args.get("rounds", "99")) and game.part_time > 2.0
	if _night > 1.0 or enough or game.play_time > float(Game.smoke_args.get("seconds", "600")):
		_report(enough)

func _pictures() -> void:
	var tag := "%d_" % game.round_nr
	RaceSmoke.doze(game, _soon(tag))
	match game.part:
		TagGame.Part.READY:
			if game.part_time > 1.5:
				_shoot(tag + "1_ready")
		TagGame.Part.CHASE:
			for at: float in [2.0, 5.0, 9.0]:
				if game.part_time > at:
					_shoot(tag + "2_chase%d" % at)
			var gap := game.runner.kart.ground_position().distance_to(game.catcher.kart.ground_position())
			if game.part_time > 2.0 and gap < 9.0:
				_shoot(tag + "3_near")
		TagGame.Part.CAUGHT:
			if game.part_time > 0.9:
				_shoot(tag + "4_caught")

## A picture is due within the next moment.
func _soon(tag: String) -> bool:
	match game.part:
		TagGame.Part.READY:
			return game.part_time > 1.5 - RaceSmoke.WAKE and not _taken.has(tag + "1_ready")
		TagGame.Part.CHASE:
			var gap := game.runner.kart.ground_position().distance_to(game.catcher.kart.ground_position())
			if gap < 12.0 and (not _taken.has(tag + "3_near") or game.part_time > TagGame.NOT_BEFORE):
				return true
			return [2.0, 5.0, 9.0].any(func(at: float) -> bool: return game.part_time > at - RaceSmoke.WAKE and not _taken.has(tag + "2_chase%d" % at))
		_:
			return not _taken.has(tag + "4_caught")

func _shoot(title: String) -> void:
	if not _taken.has(title):
		_taken[title] = true
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Game.smoke_args["shots"], title])

func _report(enough: bool) -> void:
	_done = true
	if Game.smoke_args.has("cost"):
		SceneCost.report(game, game.explorers[0].kart.ground_position())
	var took := PackedStringArray()
	var longest := 0.0
	for seconds in game.chases:
		took.append("%.0f s" % seconds)
		longest = maxf(longest, seconds)
	print("SMOKE mode=Fangen world=%s speed=%s time=%.0fs rounds=%d resets=%d state=%s chases: %s" % [
		Game.world.id if Game.world else "?", Game.SPEED_NAMES[Game.speed_class], game.play_time, game.chases.size(), game.resets,
		Explore.State.keys()[game.state], ", ".join(took)])
	for e in game.everybody():
		print("SMOKE   %-12s kid=%s dist=%.0fm caught=%d backups=%d escapes=%d" % [e.display_name, e.assist.kid, e.distance, e.found, e.assist.backups, e.assist.escapes])
	var ok := enough or (game.chases.size() == TagGame.ROUNDS and game.state == Explore.State.NIGHT)
	if longest > LONGEST:
		print("SMOKE   a chase took too long")
		ok = false
	if game.resets > 0 and Game.speed_class == Game.SpeedClass.KID:
		print("SMOKE   the helicopter had to come")
		ok = false
	ok = OpenWeather.lit(game) and ok
	RaceSmoke.print_perf(_perf_frames, get_window().size, game.explorers.size())
	print("SMOKE RESULT: ", "PASS" if ok else "FAIL")
	game.set_physics_process(false)
	Game.quit_clean(0 if ok else 1)
