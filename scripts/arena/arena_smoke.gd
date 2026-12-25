class_name ArenaSmoke extends Node
## The headless checks and pictures of the Sandkasten ("-- --smoke --mode=explore --world=sandkasten").
##
##   --shots=<folder>   pictures on the way; --quick=N  the clock starts at N seconds
##   --stock=N          N bricks are in the jar from the start (pictures of the bigger figures)

const LIMIT := 130.0

var arena: BrickArena

var _shots := ""
var _next := 0
var _shot_times: Array[float] = [3.0, 11.0, 24.0, 40.0, 60.0, 80.0]
var _build_shots := 0
var _still := {}                 ## explorer -> longest time without moving
var _slow := {}
var _done := false
var _perf_frames: Array[float] = []

func _init(p_arena: BrickArena) -> void:
	arena = p_arena
	name = "ArenaSmoke"

func _ready() -> void:
	_shots = str(Game.smoke_args.get("shots", ""))
	if Game.smoke_args.has("sharp"):  # "--sharp=0.5": rougher pictures, four times as fast
		for node in arena.find_children("*", "SubViewport", true, false):
			(node as SubViewport).scaling_3d_scale = float(Game.smoke_args["sharp"])
	if Game.smoke_args.has("quick"):
		arena.clock = float(Game.smoke_args["quick"])
	for k in int(Game.smoke_args.get("stock", "0")):
		arena.jar.add(Brick.COLORS[k % 4])
		arena.collected += 1
		arena.landed += 1
	if arena.landed > 0:
		arena._hud.set_count(arena.landed)

func _process(delta: float) -> void:
	if Game.smoke_args.has("perf"):
		_perf_frames.append(delta)

func _physics_process(delta: float) -> void:
	if _done:
		return
	if arena.phase == BrickArena.Round.PLAY:
		for e in arena.explorers:
			_slow[e] = float(_slow.get(e, 0.0)) + delta if e.kart.speed() < 1.0 else 0.0
			_still[e] = maxf(float(_still.get(e, 0.0)), _slow[e])
		if _shots != "" and _next < _shot_times.size() and arena.play_time >= _shot_times[_next]:
			_next += 1
			_save("%d_play" % _next)
	elif _shots != "" and arena.phase == BrickArena.Round.BUILD and _build_shots < 2 and arena.figure.progress() > 0.3 + 0.45 * _build_shots:
		_build_shots += 1
		_save("build_%d" % _build_shots)
	elif _shots != "" and arena.phase == BrickArena.Round.PARTY and _build_shots < 4 and arena._phase_time > (1.3 if _build_shots < 3 else 6.0):
		_build_shots = maxi(_build_shots, 2) + 1
		_save("party_%d" % _build_shots)
	var over := arena.phase == BrickArena.Round.PARTY and arena._phase_time > (8.0 if _shots != "" else 5.5)
	if over or arena.play_time > float(Game.smoke_args.get("seconds", str(LIMIT))):
		_report()

func _save(title: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, title])

func _report() -> void:
	_done = true
	var ok := true
	print("SMOKE mode=Sandkasten speed=%s time=%.1fs bricks=%d level=%d figure=%s blocks=%d resets=%d spots=%d" % [
		Game.SPEED_NAMES[Game.speed_class], arena.play_time, arena.collected, arena.level,
		arena.figure.kind if arena.figure else "-", arena.figure.block_count() if arena.figure else 0, arena.resets, arena._spots.size()])
	for e in arena.everyone():
		print("SMOKE   %-16s bricks=%s driven=%.0fm backups=%d escapes=%d longest_stop=%.1fs" % [e.display_name,
			str(arena.by_player.get(e.player_index, "helper")), e.distance, e.assist.backups, e.assist.escapes, float(_still.get(e, 0.0))])
	if arena.phase != BrickArena.Round.PARTY or arena.figure == null or not arena.figure.finished:
		print("SMOKE   the figure was not finished")
		ok = false
	if not arena._end.visible:
		print("SMOKE   the buttons at the end never came")
		ok = false
	if arena.landed != arena.collected:
		print("SMOKE   %d bricks collected, %d in the jar" % [arena.collected, arena.landed])
		ok = false
	if Game.speed_class == Game.SpeedClass.KID and arena.resets > 0:
		print("SMOKE   helicopter rescues at Kid speed")
		ok = false
	if not Game.smoke_args.has("quick"):
		for e in arena.explorers:
			if e.assist.kid and arena.by_player[e.player_index] < 15:
				print("SMOKE   %s found only %d bricks" % [e.display_name, arena.by_player[e.player_index]])
				ok = false
			if (e.assist.kid or str(Game.smoke_args.get("input", "")) == "skilled") and float(_still.get(e, 0.0)) > 5.0:
				print("SMOKE   %s stood still for %.1f s" % [e.display_name, _still[e]])
				ok = false
	ok = RaceSmoke.album_has(["world_" + Game.world.id]) and ok
	ok = OpenWeather.lit(arena) and ok
	RaceSmoke.print_perf(_perf_frames, get_window().size, arena.explorers.size())
	print("SMOKE RESULT: %s" % ("PASS" if ok else "FAIL"))
	arena.set_physics_process(false)
	Game.quit_clean(0 if ok else 1)
