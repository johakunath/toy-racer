class_name DispatchSmoke extends Node
## The headless checks and pictures of the "Leitstelle" ("-- --smoke --mode=dispatch ...").
##   --seconds=N        stop after N seconds (default 600)
##   --evening=N        whose calls (Dispatch.pick_calls)
##   --picks=right|wrong|none    what the players do: "right" sends the vehicle that is needed after
##                      a moment, "wrong" first sends another one, "none" (default) touches nothing
##   --calls=N          a short evening of N calls
##   --shots=<folder>   pictures on the way     --until=N   enough after N calls (pictures)

const LONGEST := 60.0            ## seconds: so long may a call wait for its vehicle at most

var game: Dispatch

var _night := 0.0
var _done := false
var _taken := {}
var _answered := {}              ## call -> seconds when a vehicle was picked by hand
var _worst := 0.0
var _live_since := 0.0
var _perf_frames: Array[float] = []
var _awake := 0                  ## frames the big views have been awake (pictures)

func _init(p_game: Dispatch) -> void:
	game = p_game
	name = "DispatchSmoke"

func _process(delta: float) -> void:
	if Game.smoke_args.has("perf") and game.state == Explore.State.PLAYING:
		_perf_frames.append(delta)

func _physics_process(delta: float) -> void:
	if _done:
		return
	_live_since = _live_since + delta if game.live else 0.0
	_pick()
	for call in game.ringing():
		_worst = maxf(_worst, call.waited)
	if Game.smoke_args.has("shots"):
		_pictures()
	if game.state == Explore.State.NIGHT:
		_night += delta
	var enough := game.done >= int(Game.smoke_args.get("until", "99"))
	if _night > 1.0 or enough or game.play_time > float(Game.smoke_args.get("seconds", "600")):
		_report(enough)

func _pick() -> void:
	var picks := str(Game.smoke_args.get("picks", "none"))
	if picks == "none":
		return
	for call in game.ringing():
		var right := game.unit_for(call)
		if picks == "wrong" and call.waited > 1.5 and not _answered.has(call):
			_answered[call] = true
			game._choose(game.units[(game.units.find(right) + 1) % game.units.size()])
		if call.waited > 3.0 and right.free_to_go():
			game._choose(right)

## Which pictures are due, and in how many seconds.
func _pictures() -> void:
	var due := {"00_town": 0.9 - game.play_time}
	for call in game.calls:
		var tag := "%d_%s_" % [game.calls.find(call) + 1, call.def.id]
		if call.step == Dispatch.Step.RINGING:
			due[tag + "1_ring"] = 2.4 - call.waited
		if call.step == Dispatch.Step.ON_THE_WAY and call.unit.trip == Dispatch.Trip.OUT and not game.live:
			due[tag + "2_way"] = 4.0 - call.unit.since
		if call == game.live:
			for at: float in [2.5, 9.0]:
				due[tag + "3_live%d" % int(at)] = at - _live_since
	if game.state == Explore.State.ENDING and game._sleepy:
		due["99_evening"] = 1.8 - game._ending
	var awake := false
	for title: String in due:
		if _taken.has(title):
			continue
		awake = awake or due[title] < RaceSmoke.WAKE
		if due[title] <= 0.0 and _awake > 2:
			_taken[title] = true
			get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [Game.smoke_args["shots"], _taken.size(), title])
	# Without a graphics card a picture takes seconds: the big views sleep in between.
	_awake = _awake + 1 if awake else 0
	game.stage.sleep(not awake)
	game._desk.sleep(not awake)

func _report(enough: bool) -> void:
	_done = true
	var ok := true
	print("SMOKE mode=Leitstelle speed=%s time=%.1fs calls=%d/%d sent=%d alone=%d resets=%d longest_wait=%.1fs" % [Game.SPEED_NAMES[Game.speed_class],
		game.play_time, game.done, game.calls.size(), game.sent, game.sent_alone, game.resets, _worst])
	print("SMOKE   calls: %s" % ", ".join(game.calls.map(func(c: Dispatch.Call) -> String: return "%s (%s)" % [c.def.id, c.def.vehicle])))
	if game.calls.size() != int(Game.smoke_args.get("calls", Dispatch.CALLS)):
		print("SMOKE   not enough calls fit into this evening")
		ok = false
	if Game.speed_class == Game.SpeedClass.KID and game.resets > 0:
		print("SMOKE   a vehicle needed the helicopter at Kid speed")
		ok = false
	if _worst > LONGEST:
		print("SMOKE   somebody waited too long for help")
		ok = false
	if not enough and game.state != Explore.State.NIGHT:
		print("SMOKE   the evening did not end")
		ok = false
	RaceSmoke.print_perf(_perf_frames, get_window().size, Game.players.size())
	print("SMOKE RESULT: %s" % ("PASS" if ok else "FAIL"))
	set_physics_process(false)
	game.set_physics_process(false)
	Game.quit_clean(0 if ok else 1)
