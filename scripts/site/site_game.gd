class_name SiteGame extends Explore
## "Große Baustelle": the family builds a district of the toy town, project by project: a road, a house,
## a tower, a lake, a ski jump for cars, a bridge. Diggers, lorries, bulldozers, rollers, mixers and
## cranes work in earth that really changes its shape (Earth): what comes out of the pits becomes the
## hill they jump from in the end.
##
## No timer, no score, nothing to spoil: the machines aim by themselves, but nothing gets done without
## a key. Where they stop, they go on the next evening (Game.site.keep). Shares karts, split screen,
## floor map and steering help with Entdecken. What is built: SitePlan. The kinds of work:
## scripts/site/works. Checks and pictures: SiteSmoke.

enum Step { HELLO, WORK, SETTLE, PARTY, CHOOSE }

const HELLO_SECONDS := 3.6
const SETTLE_SECONDS := 1.0
const PARTY_SECONDS := 5.0
const PULL := 0.42               ## the way pulls harder than in Entdecken: there is somewhere to go
const INSIST := Vector2(8.0, 22.0)  ## seconds without anything done: the way wins over a held key
const ONE_WAY := Vector2(2.5, 6.0)   ## ... the same for seconds with one key held: he goes round in circles
const SLOW := {"bagger": 0.3, "kipper": 0.35, "betonmischer": 0.35, "kran": 0.3, "feuerwehr": 0.35}
const NEW_WAY := 0.5             ## seconds between two new ways for a player

var site: SiteWorld
var step := Step.HELLO
var step_time := 0.0
var project := 0
var phase := 0
var work: SiteWork
var rigs: Array[SiteRig] = []
var ticks := 0
var all_built := false                ## everything is built
var built := 0                   ## projects finished in this evening

var _stage: RescueStage
var _hud: SiteHud
var _hints: Array[SiteHint] = []
var _end: SiteEnd
var _trails: Array[WayTrail] = []
var _ways := {}                  ## rig -> {"to": Vector3, "field": PackedInt32Array, "wait": float}
var _state := {}
var _fireworks := 0.0

func _ready() -> void:
	map = SiteMap.new()
	if Game.players.is_empty():
		_use_default_setup()
	for cfg in Game.players:
		if cfg.source is ExploreBot:
			cfg.source = SiteBot.new(Game.players.find(cfg))
	_state = Game.site.state()
	if _state.is_empty() and Game.smoke:
		_state = SiteSmoke.start_state()
	_find_place()
	super()
	Game.mode = Game.Mode.SITE
	_stage = RescueStage.new(get_node("Screens") as Control)
	_stage.line_top = 0.155         # under the plank with the pictures
	add_child(_stage)
	move_child(_stage, get_node("Screens").get_index() + 1)
	for k in explorers.size():
		var view := get_node("Screens").find_child("View%d" % (k + 1), true, false) as Control
		var hint := SiteHint.new()
		view.add_child(hint)
		_hints.append(hint)
		var trail := WayTrail.new(explorers[k].player_index, explorers[k].color)
		site.add_child(trail)
		_trails.append(trail)
		views[k].distance += 3.4
		views[k].height += 1.5
	Music.play_world("spielzeugstadt")
	if project >= SitePlan.PROJECTS.size():
		_go_free()
	else:
		_say_hello()

## Where they stopped. Whatever the saved state says about a plan or a ground of other days is dropped.
func _find_place() -> void:
	var place := SitePlan.place_of(_state)
	project = place["project"]
	phase = place["phase"]
	if not place["same"]:
		_state.erase("whole")
		_state.erase("count")
	if _state.has("h") and (_state["h"] as PackedFloat32Array).size() != Earth.N * Earth.N:
		for part: String in ["h", "paint", "whole", "count"]:
			_state.erase(part)     # built up again as the plan has it (_make_world)

func _weather() -> Atmosphere.Weather:
	return Atmosphere.Weather.OWN

func _world_def() -> WorldDef:
	return null

func _with_doors() -> bool:
	return false

func _spawn_things() -> void:
	pass

func _remember_found() -> void:
	pass

func _add_smoke() -> void:
	add_child(SiteSmoke.new(self))

func _make_world(_def: WorldDef) -> Node3D:
	site = SiteWorld.new()
	# What they built on other evenings.
	if _state.has("h"):
		site.earth.h = _state["h"]
		site.earth.paint = _state["paint"]
	var past: Array[Dictionary] = []
	for p in SitePlan.PROJECTS.size():
		var phases: Array = SitePlan.PROJECTS[p]["phases"]
		for q in phases.size():
			if p < project or (p == project and q < phase):
				if not _state.has("h"):
					site.build_up(phases[q])
				past.append(phases[q])
	site.ready.connect(func() -> void:
		for spec in past:
			site.after_phase(spec), CONNECT_ONE_SHOT)
	return site

func _build_overlay() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	_hud = SiteHud.new()
	overlay.add_child(_hud)
	_end = SiteEnd.new()
	overlay.add_child(_end)
	_night = GoodNight.new()
	overlay.add_child(_night)
	_pause = PauseMenu.new()
	overlay.add_child(_pause)

func _exit_tree() -> void:
	super()
	_keep()

# --- From phase to phase -------------------------------------------------------------------------------

func plan() -> Dictionary:
	return SitePlan.PROJECTS[mini(project, SitePlan.PROJECTS.size() - 1)]

func the_phase() -> Dictionary:
	return plan()["phases"][phase]

func kept_count() -> int:
	return int(_state.get("count", 0))

func _enter(next: Step) -> void:
	step = next
	step_time = 0.0

## The boss shows what comes next: the place, and the finished thing as a glowing picture.
func _say_hello() -> void:
	_enter(Step.HELLO)
	var p := plan()
	_hud.show_project(project, 0.0)
	_dream(true)
	var at: Vector3 = p["at"]
	var eye: Vector3 = p["eye"]
	_stage.open(at + (eye - at) * 1.25 + Vector3.UP * 3.0, at, 46.0)
	_stage.move(eye, at, 42.0, HELLO_SECONDS)
	_stage.show_line(p["hello"])
	UiKit.play(self, "chime", -4.0)
	for e in explorers:
		e.kart.intent.clear()

func _dream(on: bool) -> void:
	for spec: Dictionary in plan()["phases"]:
		if spec.has("build"):
			(site.builds[spec["build"]] as SiteBuild).dream(on)

func _begin_phase() -> void:
	_enter(Step.WORK)
	_stage.close()
	_dream(false)
	var spec := the_phase()
	work = ({"push": PushWork, "roll": RollWork, "earth": EarthWork, "pour": PourWork, "crane": CraneWork, "spread": SpreadWork, "water": WaterWork, "gates": GatesWork, "jump": JumpWork, "fetch": FetchWork}[spec["work"]] as GDScript).new() as SiteWork
	work.setup(self, spec)
	_take_seats(spec["cars"])
	work.whole = float(_state["whole"]) if _state.has("whole") else work.measure()
	_state["whole"] = work.whole
	work.begin()
	if Game.smoke:
		print("SMOKE   %s.%d begins: whole=%.0f progress=%.2f" % [plan()["id"], phase, work.whole, work.progress()])
	_state.erase("count")
	_state["count"] = work.count()
	_build_map()
	_free_karts()
	_hud.show_project(project, work.progress())
	for hint in _hints:
		hint.tell(spec["line"])
	_people_go_to(spec)
	_keep()

## Who drives what: the child gets the first vehicle. Alone, the digger comes before the lorry.
func _take_seats(cars: Array) -> void:
	var order: Array[Explorer] = explorers.duplicate()
	order.sort_custom(func(a: Explorer, b: Explorer) -> bool: return a.assist.kid and not b.assist.kid if a.assist.kid != b.assist.kid else a.player_index < b.player_index)
	var kinds: Array = cars.duplicate()
	if order.size() == 1 and kinds.has("bagger"):
		kinds = ["bagger"]
	for k in order.size():
		var old := _rig_of(order[k])
		if old == null or old.kind != kinds[k]:
			_change(order[k], kinds[k])
		else:
			old.cargo = 0.0
			old.bringing = false
			old.piece = null
			old.stream(Vector3.INF)
			if old.kind == "kipper":
				(old._heap.material_override as StandardMaterial3D).albedo_color = SiteRig.EARTH

func _rig_of(e: Explorer) -> SiteRig:
	for rig in rigs:
		if rig.e == e:
			return rig
	return null

func change_car(rig: SiteRig, kind: String) -> void:
	_change(rig.e, kind)

## A puff, and he sits in another vehicle at the same place.
func _change(e: Explorer, kind: String) -> void:
	var here := e.kart.container.global_transform if e.kart else Transform3D.IDENTITY
	var old := _rig_of(e)
	rigs.erase(old)
	_ways.erase(old)
	var at := here.origin
	at.y = maxf(at.y, site.earth.height_at(at)) + 0.15
	var way := here.basis.z
	way.y = 0.0
	_seat(e, Game.kart_by_id(kind), e.kart.visual.driver_def, Transform3D(Basis.looking_at(-way.normalized() if way.length() > 0.1 else Vector3.BACK, Vector3.UP), at))
	views[explorers.find(e)].attach(e.kart)
	var rig := SiteRig.new(e, site, kind)
	e.kart.container.add_child(rig)
	rigs.append(rig)
	rigs.sort_custom(func(a: SiteRig, b: SiteRig) -> bool: return a.e.player_index < b.e.player_index)
	e.assist.pull_hand = PULL
	site.burst(at + Vector3.UP, Color("fff6e4"), 26, 0.34, 6.0, 0.7, -3.0)
	UiKit.play(self, "pop", -6.0)
	if explorers.size() > 1:
		e.kart.engine_db_offset = -2.0
		e.kart.use_own_engine(SplitScreen.player_bus(explorers.find(e), explorers.size()))

## Nobody stands inside a wall that was not there before.
func _free_karts() -> void:
	for e in explorers:
		if not map.is_free(map.cell_at(e.kart.ground_position())):
			var spot := map.open_spot(e.kart.ground_position())
			spot.y = maxf(spot.y, site.earth.height_at(spot)) + 0.1
			e.kart.place(Transform3D(e.kart.container.global_basis, spot))
			e.assist.clear()
			e.reset_tracking()

## The boss and the mole walk along to where the work is.
func _people_go_to(spec: Dictionary) -> void:
	var at: Vector3 = plan()["at"]
	if spec["work"] == "earth" and spec.has("heap") and not spec.has("pit"):
		at = (site.zones[spec["heap"]] as SiteZone).middle
	var near := map.open_spot(at + (Vector3(0, 0, 4) - at).normalized() * 11.0)
	for k in 2:
		var toy: RescueActor = [site.boss, site.mole][k]
		var to := near + Vector3(k * 2.8 - 1.4, 0, 0)
		to.y = site.earth.height_at(to)
		toy.hop_to(to, 5.0, 1.1)
		toy.dancing = false

func _phase_done() -> void:
	work.finish()
	_enter(Step.SETTLE)
	UiKit.play(self, "found")
	_hud.show_project(project, 1.0)
	for rig in rigs:
		rig.stream(Vector3.INF)
		if rig.e.kart.visual.driver:
			rig.e.kart.visual.driver.hop(1.4)
	for trail in _trails:
		trail.stop()

func _next_phase() -> void:
	var zone := work.settling()
	if zone:
		zone.settle(1.0)
	site.after_phase(the_phase())
	_state.erase("whole")
	_state.erase("count")
	phase += 1
	if phase < (plan()["phases"] as Array).size():
		_begin_phase()
		return
	_party()

func _party() -> void:
	_enter(Step.PARTY)
	built += 1
	var p := plan()
	StickerPop.show_new(self, Game.family.earn(["site_" + str(p["id"])] as Array[String]), 1.2)
	_stage.open(p["eye"], p["at"], 44.0)
	_stage.show_line(p["done"])
	_hud.show_project(project + 1, 1.0)
	UiKit.play(self, "fanfare", -3.0)
	UiKit.play(self, "applause", -8.0)
	for toy: RescueActor in [site.boss, site.mole]:
		toy.dancing = true
	for e in explorers:
		e.kart.intent.clear()
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	project += 1
	phase = 0
	_keep()

func _choose() -> void:
	_enter(Step.CHOOSE)
	if not _end.picked.is_connected(_picked):
		_end.picked.connect(_picked)
	_end.open(project >= SitePlan.PROJECTS.size())

func _picked(what: String) -> void:
	if what == "on":
		_on_with_it()
	elif what == "new":
		Game.site.forget()
		_state = {}
		project = -1              # nothing to keep on the way out
		Game.start_race()
	else:
		Game.go_to_menu()

func _on_with_it() -> void:
	_end.visible = false
	for e in explorers:
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(false)
	for toy: RescueActor in [site.boss, site.mole]:
		toy.stop_dancing()
	if project >= SitePlan.PROJECTS.size():
		_stage.close()
		_go_free()
	else:
		_say_hello()

func _go_free() -> void:
	all_built = true
	_enter(Step.WORK)
	_stage.close()
	work = FreeWork.new().setup(self, {})
	_take_seats(["bagger", "kipper"])
	work.begin()
	_build_map()
	_free_karts()
	_hud.show_project(project, 1.0)
	for hint in _hints:
		hint.tell("Alles ist gebaut! Baggert, wo ihr wollt. Auf den gelben Tellern stehen andere Fahrzeuge.")

## Where they are goes into a file, so that the next evening goes on from here.
func _keep() -> void:
	if project < 0 or site == null:
		return
	_state["project"] = project
	_state["phase"] = phase
	_state.merge(SitePlan.names_of(project, phase), true)
	if work and step == Step.WORK and not all_built:
		_state["count"] = work.count()
	_state["h"] = site.earth.h
	_state["paint"] = site.earth.paint
	Game.site.keep(_state)

# --- Every tick --------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not map.is_ready():
		_build_map()
	ticks += 1
	play_time += delta
	step_time += delta
	(map as SiteMap).follow(site.earth, SiteWorld.SWIM if site.water_full >= 1.0 else -100.0)
	for e in explorers:
		site.earth.carry(e.kart)
		site.carry(e.kart)
	match step:
		Step.HELLO:
			_hold_still()
			if step_time > HELLO_SECONDS or (step_time > 0.8 and _somebody_presses()):
				_begin_phase()
		Step.WORK:
			_drive(delta, true)
			work.tick(delta)
			if not all_built:
				if ticks % 6 == 0:
					_hud.show_project(project, work.progress())
				if work.is_done():
					_phase_done()
		Step.SETTLE:
			_drive(delta, false)
			var zone := work.settling()
			if zone and ticks % 3 == 0:
				zone.settle(0.16)
			if step_time > SETTLE_SECONDS:
				_next_phase()
		Step.PARTY, Step.CHOOSE:
			_hold_still()
			_celebrate(delta)
			if step == Step.PARTY and step_time > PARTY_SECONDS:
				_choose()

func _hold_still() -> void:
	for e in explorers:
		e.source.read(e.control_mode)
		e.kart.intent.clear()
		e.kart.intent.brake = 0.4 if e.kart.linear_speed > 0.02 else 0.0

func _somebody_presses() -> bool:
	return explorers.any(func(e: Explorer) -> bool: return e.source.latest().use or e.source.latest().horn)

func _drive(delta: float, working: bool) -> void:
	for rig in rigs.duplicate() as Array[SiteRig]:
		var e := rig.e
		var way := _way_for(rig, delta) if working else Vector3.ZERO
		e.assist.guide = way
		e.assist.insist = maxf(smoothstep(INSIST.x, INSIST.y, rig.quiet), smoothstep(ONE_WAY.x, ONE_WAY.y, rig.one_way)) * 0.9 if working and way != Vector3.ZERO and rig.at_it() else 0.0
		var bot := e.source as SiteBot
		if bot:
			bot.guide = way
			bot.wants = rig.busy and working
		e.tick(delta)
		rig.listen(delta)
		rig.busy = false
		if working:
			work.work(rig, delta)
			if rig.kart != e.kart:
				continue          # he has just changed his vehicle
		if e.assist.wants_reset:
			_rescue(e)
		var slow: float = SLOW.get(rig.kind, 1.0) if rig.busy and e.assist.kid else 1.0
		e.kart.class_factor = move_toward(e.kart.class_factor, _drive_speed() * slow, delta * 2.0)
		if rig.busy:
			e.assist.clear()          # he works, he is not stuck
			e.kart.intent.horn = false
		rig.swims(site.over_water(e.kart.ground_position()))
		var hint := _hints[explorers.find(e)]
		hint.watch(rig, work, delta)
	_soft_bumps()

## The way to his next bit of work: straight when it is near, round the houses when it is far.
func _way_for(rig: SiteRig, delta: float) -> Vector3:
	var pos := rig.kart.ground_position()
	if not _ways.has(rig):
		_ways[rig] = {"to": Vector3.INF, "field": PackedInt32Array(), "wait": 0.0}
	var way: Dictionary = _ways[rig]
	way["wait"] = float(way["wait"]) - delta
	var trail := _trails[explorers.find(rig.e)]
	if work.straight(rig):
		way["wait"] = 0.0
		trail.stop()
		var on := work.target(rig) - pos
		way["to"] = Vector3.INF
		return Vector3(on.x, 0, on.z).normalized()
	if float(way["wait"]) <= 0.0:
		way["wait"] = NEW_WAY
		var to := work.target(rig)
		if to == Vector3.INF:
			trail.stop()
			way["to"] = to
			way["field"] = PackedInt32Array()
		elif way["to"] == Vector3.INF or (way["to"] as Vector3).distance_to(to) > 2.5:
			way["to"] = to
			way["field"] = map.field_to(to)
			trail.follow(rig.kart, map, way["field"])
	if way["to"] == Vector3.INF:
		return Vector3.ZERO
	var off := (way["to"] as Vector3) - pos
	off.y = 0.0
	if off.length() < 7.0:
		return off.normalized() if off.length() > 0.8 else Vector3.ZERO
	return map.direction(way["field"], pos)

func _celebrate(delta: float) -> void:
	_fireworks -= delta
	if _fireworks > 0.0 or step_time > 14.0:
		return
	_fireworks = 0.45
	var at: Vector3 = SitePlan.PROJECTS[maxi(project - 1, 0)]["at"]
	var p := at + Vector3(randf_range(-9, 9), randf_range(8, 15), randf_range(-6, 6))
	site.burst(p, Game.PLAYER_COLORS[randi() % Game.PLAYER_COLORS.size()], 46, 0.24, 11.0, 1.4, -5.0)
	UiKit.play(self, "pop", -9.0)

# --- For the works ---------------------------------------------------------------------------------------------

## Something a moment later. If it needs a vehicle, name it as `rig`: he may change into another one before
## then, which frees this one and everything a lambda holds of it. `without` is called instead in that case.
func later(seconds: float, what: Callable, rig: SiteRig = null, without := Callable()) -> void:
	var id := rig.get_instance_id() if rig else 0
	get_tree().create_timer(seconds, false, true).timeout.connect(func() -> void:
		if not is_inside_tree() or not is_instance_valid(site):
			return
		if id == 0 or _is_there(id):
			what.call()
		elif without.is_valid():
			without.call())

func _is_there(id: int) -> bool:
	return rigs.any(func(r: SiteRig) -> bool: return r.get_instance_id() == id)

## Some lumps fly from a place to another that may move; then `landed` (`rig` and `without`: see later()).
func throw(from: Vector3, to: Callable, seconds: float, color: Color, landed: Callable, rig: SiteRig = null, without := Callable()) -> void:
	if not Surf.unseen():
		for k in 4:
			var lump := MeshInstance3D.new()
			lump.mesh = SiteWorld.lump_mesh(0.3 + 0.08 * (k % 3), color)
			site.add_child(lump)
			var off := Vector3(randf_range(-0.45, 0.45), randf_range(-0.2, 0.4), randf_range(-0.45, 0.45))
			lump.position = from + off
			var last := [from]
			var tween := lump.create_tween()
			tween.tween_method(func(u: float) -> void:
				if (to.get_object() == null or is_instance_valid(to.get_object())) and to.is_valid():
					last[0] = to.call()
				lump.position = from.lerp(last[0], u) + off + Vector3.UP * sin(u * PI) * (1.5 + from.distance_to(last[0]) * 0.18), 0.0, 1.0, seconds + k * 0.03)
			tween.tween_callback(lump.queue_free)
	later(seconds, landed, rig, without)
