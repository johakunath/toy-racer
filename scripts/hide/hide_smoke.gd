class_name HideSmoke extends Node
## The headless checks and pictures of "Verstecken" ("-- --smoke --mode=hide --world=<id>").
##
##   --seconds=N        stop after N seconds (default 420)
##   --shots=<folder>   pictures on the way     --rounds=N  enough after N rounds (pictures)
##   --near=1           the search begins right beside the hiding place (pictures of the find)

var game: HideGame

var _night := 0.0
var _taken := {}
var _done := false
var _rolled := 0.0                       ## the furthest a hidden kart got from its hiding place
var _shines := false                     ## or gave itself away by its lights
var _perf_frames: Array[float] = []
var _starts: Array[float] = []

func _init(p_game: HideGame) -> void:
	game = p_game
	name = "HideSmoke"

func _ready() -> void:
	if Game.smoke_args.has("sharp"):
		for node in game.find_children("*", "SubViewport", true, false):
			(node as SubViewport).scaling_3d_scale = float(Game.smoke_args["sharp"])

func _process(delta: float) -> void:
	if Game.smoke_args.has("perf") and game.state == Explore.State.PLAYING:
		_perf_frames.append(delta)

func _physics_process(delta: float) -> void:
	if _done:
		return
	if Game.smoke_args.has("shots"):
		_pictures()
	if Game.smoke_args.has("near") and game.part == HideGame.Part.HIDE and game.part_time > 2.0 and game.spot == null:
		game._slip_in(false)
	if game.part == HideGame.Part.SEEK and game.hider and game.part_time > 1.0:
		_rolled = maxf(_rolled, Vector2(game.hider.kart.ground_position().x - game.spot.global_position.x, game.hider.kart.ground_position().z - game.spot.global_position.z).length())
		_shines = _shines or game.hider.kart.marker.visible or game.hider.kart.visual.visible
	if game.part == HideGame.Part.SEEK and _starts.size() <= game.round_nr:
		_starts.append(game.play_time)
		if Game.smoke_args.has("near") and game.spot:
			var at := game.map.open_spot(game.spot.global_position + game.spot.global_basis.z * 13.0)
			var way := game.spot.global_position - at
			game.seeker.kart.place(Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at))
	if game.state == Explore.State.NIGHT:
		_night += delta
	var enough := game.seek_times.size() >= int(Game.smoke_args.get("rounds", "99")) and game.part_time > 2.0
	if _night > 1.0 or enough or game.play_time > float(Game.smoke_args.get("seconds", "420")):
		_report(enough)

func _pictures() -> void:
	var tag := "%d_" % game.round_nr
	match game.part:
		HideGame.Part.HIDE:
			if game.number == 3:
				_shoot(tag + "1_count")
			if game.spot and game.number >= 7:
				_shoot(tag + "2_hidden")
		HideGame.Part.SEEK:
			if game.part_time > 2.0:
				_shoot(tag + "3_seek")
			for place in game.places:
				if place.open > 1.1 and place != game.spot:
					_shoot(tag + "4_surprise")
					if place.open > 3.0 and game.opened > 1:
						_shoot(tag + "5_surprise")
		HideGame.Part.FOUND:
			if game.part_time > 1.1:
				_shoot(tag + "6_found")

func _shoot(title: String) -> void:
	if not _taken.has(title):
		_taken[title] = true
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Game.smoke_args["shots"], title])

func _report(enough: bool) -> void:
	_done = true
	var took := PackedStringArray()
	for k in game.seek_times.size():
		took.append("%.0f s" % (game.seek_times[k] - _starts[k]))
	print("SMOKE mode=Verstecken world=%s speed=%s time=%.0fs rounds=%d places=%d opened=%d resets=%d state=%s seeking: %s" % [
		Game.world.id if Game.world else "?", Game.SPEED_NAMES[Game.speed_class], game.play_time, game.seek_times.size(), game.places.size(),
		game.opened, game.resets, Explore.State.keys()[game.state], ", ".join(took)])
	for e in game.explorers:
		print("SMOKE   %-12s kid=%s dist=%.0fm found=%d backups=%d escapes=%d" % [e.display_name, e.assist.kid, e.distance, e.found, e.assist.backups, e.assist.escapes])
	var ok := (enough or (game.seek_times.size() == HideGame.ROUNDS and game.state == Explore.State.NIGHT)) and game.places.size() >= 8
	if game.resets > 0 and Game.speed_class == Game.SpeedClass.KID:
		print("SMOKE   the helicopter had to come")
		ok = false
	if _rolled > 0.6 or _shines:
		print("SMOKE   the hidden kart rolled %.1f m away%s" % [_rolled, ", its colour could be seen" if _shines else ""])
		ok = false
	ok = OpenWeather.lit(game) and ok
	RaceSmoke.print_perf(_perf_frames, get_window().size, game.explorers.size())
	print("SMOKE RESULT: ", "PASS" if ok else "FAIL")
	game.set_physics_process(false)
	Game.quit_clean(0 if ok else 1)
