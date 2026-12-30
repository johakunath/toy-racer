class_name SiteSmoke extends Node
## The headless checks and pictures of the Große Baustelle ("-- --smoke --mode=site"). It plays from
## project to project and says how long each phase took.
##
##   --from=<project>[.<phase>]  start there, everything before is built   --upto=<project>  stop after it
##   --lazy=1   nobody touches anything for LAZY seconds: then nothing may have got done
##   --resume=1  after 25 s of work they leave and come back: the ground must be as they left it
##   --shots=<folder>  pictures on the way   --free=1  everything is built: dig about

const LAZY := 40.0
const TEST_FILE := "user://site_test.dat"

static var _left_with := {}      ## what was kept when they left (--resume)

var game: SiteGame

var _shots := ""
var _at := ""
var _since := 0.0
var _times: Array[String] = []
var _done := false
var _limit := 0.0
var _taken := {}
var _perf_frames: Array[float] = []
var _start_moved := 0.0
var _upto := ""

func _init(p_game: SiteGame) -> void:
	game = p_game
	name = "SiteSmoke"

## The state the game begins with (SiteGame asks while a check runs).
static func start_state() -> Dictionary:
	if Game.smoke_args.has("free"):
		return {"project": SitePlan.PROJECTS.size(), "phase": 0, "fast": true}
	var from := str(Game.smoke_args.get("from", "road"))
	return {"project": maxi(0, SitePlan.project(from.get_slice(".", 0))), "phase": int(from.get_slice(".", 1)) if from.contains(".") else 0, "fast": true}

func _ready() -> void:
	_shots = str(Game.smoke_args.get("shots", ""))
	_upto = str(Game.smoke_args.get("upto", ""))
	_limit = float(Game.smoke_args.get("seconds", "600"))
	if Game.smoke_args.has("sharp"):
		for node in game.find_children("*", "SubViewport", true, false):
			(node as SubViewport).scaling_3d_scale = float(Game.smoke_args["sharp"])
	if _lazy():
		for e in game.explorers:
			if e.source is SiteBot:
				(e.source as SiteBot).lazy = true

## They leave in the middle, the file is written, and a new evening reads it.
func _resume() -> void:
	if not _left_with.is_empty():
		var same: bool = game.site.earth.h == _left_with["h"] and game.site.earth.paint == _left_with["paint"]
		var at: bool = game.project == _left_with["project"] and game.phase == _left_with["phase"]
		if game.step == SiteGame.Step.WORK and game.play_time > 1.0:
			var got: float = game.work.progress()
			var whole := absf(got - float(_left_with["progress"]))
			DirAccess.remove_absolute(TEST_FILE)
			Game.site = SiteSave.new()
			Game.site.enabled = false
			_report(at and _first_same and whole < 0.08, "came back to %s.%d, the ground is the same: %s, progress %.2f then, %.2f now" % [game.plan()["id"], game.phase, _first_same, _left_with["progress"], got])
		elif game.ticks == 1:
			_first_same = same
		return
	if game.step == SiteGame.Step.WORK and game.play_time > 25.0:
		Game.site = SiteSave.new(TEST_FILE)
		game._keep()
		_left_with = {"h": game.site.earth.h.duplicate(), "paint": game.site.earth.paint.duplicate(), "project": game.project, "phase": game.phase, "progress": game.work.progress()}
		game.set_physics_process(false)
		Game.site.pretend({})        # so that it has to come from the file
		_done = true
		get_tree().reload_current_scene.call_deferred()

var _first_same := false

func _lazy() -> bool:
	return str(Game.smoke_args.get("lazy", "0")) == "1"

func _process(delta: float) -> void:
	if Game.smoke_args.has("perf") and game.play_time > 5.0:
		_perf_frames.append(delta)

func _physics_process(delta: float) -> void:
	if _done:
		return
	var now := "free" if game.all_built else "%s.%d.%s" % [game.plan()["id"], game.phase, SiteGame.Step.keys()[game.step]]
	if game.step in [SiteGame.Step.PARTY, SiteGame.Step.CHOOSE]:
		now = "party%d" % game.project
	if now != _at:
		if _at.ends_with("WORK"):
			_times.append("%s %.0fs" % [_at.trim_suffix(".WORK"), _since])
			print("SMOKE   %-10s done after %.1f s  moved=%.0f m³" % [_at.trim_suffix(".WORK"), _since, game.site.earth.moved])
		_at = now
		_since = 0.0
	_since += delta
	if Game.smoke_args.has("trace") and game.ticks % int(60.0 * float(Game.smoke_args["trace"])) == 0:
		for rig in game.rigs:
			print("SMOKE   t=%.1f %s %s at %s y=%.1f v=%.1f to %s busy=%s cargo=%.1f quiet=%.0f done=%.2f" % [game.play_time, now, rig.kind, rig.kart.ground_position().snapped(Vector3.ONE * 0.1), game.site.earth.height_at(rig.kart.ground_position()), rig.kart.speed(), game._ways.get(rig, {}).get("to"), rig.busy, rig.cargo, rig.quiet, game.work.progress() if game.work else 0.0])
	if _shots != "":
		for when: float in ([1.6] if now.begins_with("party") or now.ends_with("HELLO") else [3.0, 10.0, 24.0] if now.ends_with("WORK") or now == "free" else []):
			if _since > when and not _taken.has("%s%.0f" % [now, when]):
				_taken["%s%.0f" % [now, when]] = true
				get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [_shots, now.replace(".", "_").to_lower(), int(when)])
	if Game.smoke_args.has("resume"):
		_resume()
		return
	if _lazy():
		if game.step == SiteGame.Step.WORK and _start_moved == 0.0:
			_start_moved = game.work.progress() + 0.0001
		if game.play_time > LAZY:
			var got: float = game.work.progress() - _start_moved
			_report(got < 0.01 and game.built == 0, "nobody pressed a key, progress %.3f" % got)
		return
	if game.step == SiteGame.Step.CHOOSE:
		var last: String = SitePlan.PROJECTS[game.project - 1]["id"]
		if last == _upto or game.project >= SitePlan.PROJECTS.size():
			_report(true, "")
			return
		game._end.picked.emit("on")
	if game.play_time > _limit:
		_report(Game.smoke_args.has("perf") or game.all_built or Game.smoke_args.has("anyway"), "not finished: %s at %.2f after %.0f s" % [now, game.work.progress() if game.work else 0.0, _since])

func _report(ok: bool, why: String) -> void:
	_done = true
	print("SMOKE mode=Baustelle speed=%s time=%.0fs projects=%d moved=%.0fm³ resets=%d" % [Game.SPEED_NAMES[Game.speed_class], game.play_time, game.built, game.site.earth.moved, game.resets])
	print("SMOKE   phases: " + ", ".join(_times))
	for rig in game.rigs:
		print("SMOKE   %-14s %-12s strokes=%d driven=%.0fm backups=%d escapes=%d" % [rig.e.display_name, rig.kind, rig.strokes, rig.e.distance, rig.e.assist.backups, rig.e.assist.escapes])
	if why != "":
		print("SMOKE   " + why)
	if Game.speed_class == Game.SpeedClass.KID and game.resets > 0:
		print("SMOKE   helicopter rescues at Kid speed")
		ok = false
	for rig in game.rigs:
		var p: Vector3 = rig.kart.ground_position()
		if absf(p.x) > 48.0 or absf(p.z) > 48.0 or p.y < game.site.earth.height_at(p) - 0.9:
			print("SMOKE   %s is outside or under the ground: %s" % [rig.e.display_name, p])
			ok = false
	var ids: Array = []
	for k in game.built:
		ids.append("site_" + str(SitePlan.PROJECTS[game.project - 1 - k]["id"]))
	ok = RaceSmoke.album_has(ids) and ok
	RaceSmoke.print_perf(_perf_frames, get_window().size, game.explorers.size())
	print("SMOKE RESULT: %s" % ("PASS" if ok else "FAIL"))
	game.set_physics_process(false)
	Game.quit_clean(0 if ok else 1)
