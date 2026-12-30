class_name RescueSmoke extends Node
## The headless checks and pictures of the Kiez-Einsatz ("-- --smoke --mode=rescue ...").
##   --seconds=N   stop after N seconds (default 200)
##   --finish=1    all missions must be done and "Gute Nacht" reached
##   --shot=<png> --shot_at=<moment>[+s]   picture s seconds into a moment of SHOTS; or a plain time in seconds
##   --shots=<folder>   the pictures of SHOTS for the mission picked with --mission=, from one run; --from=N skips the first N, --to=N stops there
##   --mission=<id>     (Game) only this mission
##   --lazy=1           nobody touches a key for a while at every job: it must not get done by itself (JobBot)

const VIEW_FREE := 4.0       ## metres before the big stage's camera without a wall

const SHOTS := {
	"hose": [["call", 1.0], ["tell", 1.2], ["garage", 2.5], ["drive", 2.0], ["drive", 7.0], ["fire", 0.6], ["fire", 3.4], ["fire", 6.5],
		["rainbow", 3.0], ["bricks", 4.5], ["party", 2.2], ["home", 3.0], ["park", 2.6], ["evening", 3.4], ["night", 2.5]],
	"plaster": [["tell", 1.2], ["garage", 7.6], ["drive", 5.0], ["boarding", 1.0], ["boarding", 3.4], ["way2", 3.0], ["way2", 12.0], ["plasters", 1.6],
		["plasters", 4.0], ["jump", 2.2], ["jump", 4.2], ["home", 3.0]],
	"follow": [["tell", 1.2], ["garage", 7.6], ["drive", 5.0], ["lure", 0.8], ["lure", 4.2], ["way2", 3.0], ["way2", 12.0], ["reunion", 1.4],
		["reunion", 4.5], ["dance", 1.5], ["dance", 4.0], ["home", 3.0]],
	"ladder": [["tell", 1.2], ["drive", 6.0], ["tree", 2.0], ["tree", 4.6], ["slide", 0.5], ["slide", 1.8], ["slide", 3.2], ["party", 2.4], ["home", 3.0]],
	"ducks": [["tell", 1.2], ["drive", 6.0], ["waiting", 1.8], ["waiting", 5.2], ["crossing", 2.6], ["crossing", 6.6], ["ballet", 1.0], ["ballet", 3.0], ["ballet", 6.0], ["home", 3.0]],
	"dig": [["tell", 1.2], ["garage", 7.6], ["drive", 6.0], ["dig", 2.4], ["dig", 5.0], ["dig", 12.0], ["dig", 24.0], ["egg", 1.6], ["hatch", 1.6], ["hatch", 4.4], ["home", 3.0]],
	"pull": [["tell", 1.2], ["garage", 7.6], ["drive", 6.0], ["pull", 1.4], ["pull", 5.0], ["pull", 9.0], ["pop", 0.5], ["pop", 1.5], ["shake", 1.2], ["party", 2.0], ["home", 3.0]],
	"catch": [["tell", 1.2], ["garage", 7.6], ["drive", 6.0], ["catch", 3.0], ["catch", 6.0], ["catch", 12.0], ["surprise", 1.2], ["surprise", 2.6], ["burp", 0.7], ["burp", 3.0], ["home", 3.0]],
	"rocket": [["tell", 1.2], ["drive", 6.0], ["fuel", 3.4], ["fuel", 8.0], ["board", 0.7], ["count", 1.2], ["count", 9.0], ["fly", 0.9], ["fly", 5.0], ["fly", 11.0], ["fly", 17.0],
		["moon", 1.8], ["moon", 3.6], ["down", 2.6], ["down", 7.6], ["party", 2.4], ["home", 3.0]],
	"scarf": [["tell", 1.2], ["drive", 6.0], ["wrap", 3.0], ["wrap", 10.0], ["wrap", 20.0], ["tickle", 3.9], ["sneeze", 0.55], ["sneeze", 1.2], ["sneeze", 3.4], ["kiss", 2.9], ["kiss", 5.0], ["home", 3.0]],
	"search": [["tell", 1.2], ["drive", 6.0], ["search", 2.0], ["search", 4.0], ["search", 8.0], ["search", 13.0], ["wake", 1.6], ["hug", 0.6], ["hug", 2.6], ["home", 3.0]],
	"heli": [["tell", 1.2], ["hop", 1.5], ["start", 2.4], ["chase", 4.5], ["chase", 10.0], ["chase", 16.0], ["chase", 22.0], ["chase", 28.5], ["nest", 2.2], ["nest", 4.0],
		["gift", 1.2], ["gift", 3.4], ["castle", 1.6], ["party", 1.6], ["party", 4.5]],
	"lights": [["tell", 1.2], ["jam", 1.8], ["direct", 1.6], ["direct", 5.5], ["direct", 10.5], ["plug", 0.9], ["plug", 3.2], ["song", 2.5], ["song", 9.5]],
	"foam": [["tell", 1.2], ["foam", 1.0], ["foam", 5.0], ["foam", 11.0], ["float", 1.8], ["pop", 2.0], ["pop", 5.0], ["party", 0.9], ["party", 3.5]],
	"pit": [["tell", 1.2], ["dig", 1.5], ["dig", 7.0], ["dig", 14.0], ["egg", 2.6], ["egg", 4.6], ["hatch", 1.0], ["hatch", 3.4]],
	"mixer": [["tell", 1.2], ["pour", 2.6], ["pour", 7.0], ["wait", 1.0], ["prints", 1.2], ["prints", 4.0], ["prints", 8.6], ["party", 1.4], ["party", 4.6]],
	"crane": [["tell", 1.2], ["build", 4.5], ["build", 12.0], ["build", 20.0], ["build", 28.0], ["wake", 1.0], ["wake", 3.2], ["party", 1.2], ["party", 4.6]],
	"egg": [["tell", 1.2], ["wait", 1.0], ["ride", 3.0], ["ride", 9.0], ["ride", 13.0], ["ride", 22.0], ["hatch", 0.7], ["hatch", 2.6], ["party", 2.4]],
	"flowers": [["tell", 1.2], ["pick", 1.8], ["pick", 6.0], ["pick", 14.0], ["pick", 26.0], ["up", 1.9], ["train", 2.0], ["train", 5.0]],
	"neck": [["tell", 1.2], ["fill", 2.4], ["slide", 2.2], ["slide", 6.0], ["slide", 12.0], ["king", 1.6], ["king", 5.0], ["splash", 0.5], ["party", 2.4]],
	"pump": [["tell", 1.2], ["pump", 1.6], ["pump", 7.0], ["pump", 14.0], ["hush", 1.6], ["hush", 3.2], ["splash", 0.25], ["splash", 1.1], ["splash", 3.2], ["party", 2.5]],
	"tow": [["tell", 1.2], ["lift", 2.8], ["fit", 1.6], ["ride", 1.2], ["eat", 1.1], ["fit2", 1.8], ["ride2", 0.9], ["roll", 1.4], ["roll", 2.8], ["ice", 3.0], ["ice", 8.0], ["party", 2.0]],
	"tree": [["tell", 1.2], ["hoist", 1.5], ["hoist", 4.2], ["hoist", 6.8], ["wrong", 1.6], ["pull", 1.2], ["flip", 0.55], ["wake", 0.9], ["sneeze", 0.35], ["sneeze", 1.9], ["bloom", 3.4], ["party", 2.0]],
	"crash": [["tell", 1.2], ["drive", 6.0], ["cones", 2.0], ["cones", 4.2], ["water", 2.2], ["water", 4.5], ["pull", 1.6], ["pop", 0.5], ["plasters", 2.4], ["plasters", 5.0], ["party", 1.5], ["party", 4.5], ["home", 3.0]],
	"brush": [["tell", 1.2], ["drive", 6.0], ["brushing", 1.6], ["brushing", 4.6], ["brushing", 8.0], ["rinse", 1.4], ["rinse", 3.6], ["roar", 1.0], ["roar", 4.0], ["home", 3.0]],
}

var rescue: Rescue

var _night := 0.0
var _perf_frames: Array[float] = []
var _seen := {}              ## moment -> seconds since it began
var _next := 0
var _mute := 0.0
var _wordless := {}          ## steps that wait for a press and have no line in JobText
var _by_itself := {}         ## missions that got done though nobody did anything
var _blocked := {}           ## "mission moment: wall" -> seconds the camera looked at a wall

func _init(p_rescue: Rescue) -> void:
	rescue = p_rescue
	name = "RescueSmoke"
	_next = int(Game.smoke_args.get("from", "0"))

## The names of what is on screen now.
func _moments() -> Array[String]:
	var out: Array[String] = []
	out.append(String(Rescue.Phase.keys()[rescue.phase]).to_lower())
	if rescue.phase == Rescue.Phase.CALL and rescue.call_told():
		out.append("tell")
	var job := rescue.jobs[rescue.current]
	if rescue.phase == Rescue.Phase.JOB:
		out.append(job.moment())
	if rescue.phase == Rescue.Phase.DRIVE and job.stop > 0:
		out.append("way2")
	if rescue.state == Explore.State.NIGHT:
		out.append("night")
	return out

func _process(delta: float) -> void:
	if Game.smoke_args.has("perf"):
		_perf_frames.append(delta)

## A house that was moved or built anew can stand where a job has its camera.
func _look_from_the_stage(delta: float, now: Array[String]) -> void:
	var stage := rescue.jobs[rescue.current].stage
	if stage == null or not stage.visible or rescue.phase != Rescue.Phase.JOB:
		return
	var eye := stage.camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(eye, eye - stage.camera.global_basis.z * VIEW_FREE, 1)
	ray.hit_from_inside = true
	var hit := rescue.world.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit["collider"] is StaticBody3D:
		var key := "%s %s: %s at %s" % [rescue.mission().id, now[-1], (hit["collider"] as Node).name, str((hit["position"] as Vector3).round())]
		_blocked[key] = float(_blocked.get(key, 0.0)) + delta

func _physics_process(delta: float) -> void:
	var args := Game.smoke_args
	var now := _moments()
	for key: String in now:
		_seen[key] = float(_seen.get(key, 0.0)) + delta
	_look_from_the_stage(delta, now)
	var job := rescue.jobs[rescue.current]
	if rescue.phase == Rescue.Phase.JOB and job.asks and job.idle > RescueJob.HINT_AFTER and JobText.line(rescue.mission().job, job.moment()) == "":
		_mute += delta
		if _mute > 0.5:   # not the one frame between two steps
			_wordless["%s/%s" % [rescue.mission().job, job.moment()]] = true
	else:
		_mute = 0.0
	if JobBot.lazy() and rescue.phase == Rescue.Phase.JOB and job.finished and job.worked < JobBot.LAZY:
		_by_itself[rescue.mission().id] = true
	var shots: Array = SHOTS[rescue.mission().job]
	if args.has("shots") and _next < shots.size():
		var spec: Array = shots[_next]
		# Drawing is slow without a graphics card: the world is only drawn just before each picture.
		_draw_world(spec[0] in now and float(_seen[spec[0]]) >= float(spec[1]) - float(args.get("lead", "0.7")) \
			or rescue.phase == Rescue.Phase.CALL and rescue.phase_time > 6.0 and rescue.phase_time < 6.3)
		if spec[0] in now and float(_seen[spec[0]]) >= float(spec[1]):
			_save("%s/%02d_%s.png" % [args["shots"], _next, spec[0]])
			_next += 1
		elif _seen.has(spec[0]) and not spec[0] in now:
			_next += 1       # over before the picture's moment
		if _next >= mini(shots.size(), int(args.get("to", "99"))):
			_stop(0)
			return
	if args.has("shot"):
		var at := str(args.get("shot_at", "8")).split("+")
		var ready := rescue.play_time >= float(at[0]) if at[0].is_valid_float() \
			else at[0] in now and float(_seen[at[0]]) >= (float(at[1]) if at.size() > 1 else 1.0)
		if ready:
			_save(args["shot"])
			_stop(0)
			return
	if rescue.state == Explore.State.NIGHT:
		_night += delta
	if rescue.play_time < float(args.get("seconds", "200")) and (_night < 1.0 or args.has("shots") or args.has("shot")):
		return
	_report()

## The frames themselves go on, else everything that is sent to the graphics card piles up in memory.
func _draw_world(on: bool) -> void:
	get_viewport().disable_3d = not on
	for view: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		view.disable_3d = not on

func _save(path: String) -> void:
	var image := get_viewport().get_texture().get_image()
	if image:
		image.save_png(path)

func _stop(code: int) -> void:
	set_physics_process(false)
	rescue.set_physics_process(false)
	Game.quit_clean(code)

func _report() -> void:
	var ok := true
	print("SMOKE mode=Einsatz speed=%s time=%.1fs missions=%d/%d phase=%s driving=%.1fs resets=%d" % [Game.SPEED_NAMES[Game.speed_class],
		rescue.play_time, rescue.done, rescue.missions.size(), Rescue.Phase.keys()[rescue.phase], rescue.drive_seconds, rescue.resets])
	for e in rescue.explorers:
		print("SMOKE   %-12s kid=%s in=%s driver=%s dist=%.0fm backups=%d escapes=%d wall_hits=%d at=%s" % [e.display_name, e.assist.kid,
			e.kart.visual.kart_def.id, e.kart.visual.driver_def.id if e.kart.visual.driver_def else "-", e.distance, e.assist.backups,
			e.assist.escapes, e.kart.wall_hits, str(e.kart.ground_position().snappedf(0.1))])
		ok = ok and e.distance > 40.0
	if rescue.missions.is_empty():
		print("SMOKE   no missions in data/missions")
		ok = false
	if Game.speed_class == Game.SpeedClass.KID and rescue.resets > 0:
		print("SMOKE   a kart needed the helicopter at Kid speed")
		ok = false
	if str(Game.smoke_args.get("finish", "0")) == "1" and rescue.state != Explore.State.NIGHT:
		print("SMOKE   not all missions were done")
		ok = false
	if not _wordless.is_empty():
		print("SMOKE   waits without a word (JobText): %s" % ", ".join(_wordless.keys()))
		ok = false
	if not _by_itself.is_empty():
		print("SMOKE   done though nobody did anything: %s" % ", ".join(_by_itself.keys()))
		ok = false
	for key: String in _blocked:
		if _blocked[key] > 0.2:
			print("SMOKE   the stage's camera looked at a wall for %.1f s, %s" % [_blocked[key], key])
			ok = false
	var follow := rescue.jobs.filter(func(j: RescueJob) -> bool: return j is FollowJob)
	if not follow.is_empty():
		print("SMOKE   the baby dinosaur was left behind %d times" % (follow[0] as FollowJob).lost_count)
	ok = RaceSmoke.album_has(rescue.missions.slice(0, rescue.done).map(func(m: MissionDef) -> String: return "mission_" + m.id)) and ok
	RaceSmoke.print_perf(_perf_frames, get_window().size, rescue.explorers.size())
	print("SMOKE RESULT: %s" % ("PASS" if ok else "FAIL"))
	_stop(0 if ok else 1)
