class_name DrawGame extends Explore
## "Strecke malen": the family paints a race track. The kid drives over a giant sheet of paper with a
## wax crayon on the back of the kart; the line it leaves is the track. The second player's kart
## stamps pictures onto the sheet (trees, houses, dinosaurs). When the kid is back at the start flag,
## the road rises out of the paper, the pictures stand up, and the race on that track begins.
##
## There is nothing to do wrong: every line becomes a good track (PaintedLine), a kid who does nothing
## or holds one key gets one too, and he is led home when the sheet is full.
## Shares karts, split screen, floor map and steering help with Entdecken (Explore). The track is
## built by DrawnTrack; the race on it is an ordinary one. Checks and pictures: DrawSmoke.

enum Step { PAINT, HOLD, TIDY, RISE, STAND, LEAVE }

const SHEET := PaintedMap.SHEET
const CORNER := 16.0             ## radius of the sheet's corners, in metres
const START := Vector2(0.0, 27.0)
const START_WAY := Vector2(1.0, 0.0)
const HOME := 6.5                ## metres from the flag: back at the start
const ENOUGH := 130.0            ## metres of line: now the flag calls
const TIRED := 240.0             ## ... and now the gentle pull leads home
const FULL := Vector2(280.0, 350.0)  ## the way home wins over a held stick, slowly
const LAST := 430.0              ## the sheet is full: the line closes by itself
const PULL := 0.3
const ROUND_WAY := 8             ## spots of the way a kid is led who does not steer
const STAMP_WAIT := 0.45         ## seconds between two pictures
const STAMP_SELF := 5.0          ## seconds without one: the stamp comes down by itself
const STAMP_AHEAD := 7.5
const STAMPS := 36
const FLAT := 0.72               ## size of a picture lying on the sheet, of its size on the track
## The show, seconds in each step.
const HOLD_SECONDS := 1.5
const TIDY_SECONDS := 1.5
const RISE_SECONDS := 2.4
const STAND_SECONDS := 3.4

var step := Step.PAINT
var step_time := 0.0
var _thinking := -1                    ## the helper thread that works out the road
var _thought: Array[PaintedLine] = []
var drawing := Drawing.new()
var line: CrayonStroke
var painter: Explorer            ## who draws the line ...
var stampers: Array[Explorer] = []   ## ... and who stamps the pictures (alone he does both)
var model: Track                 ## the finished track, as small as the drawing, for the show
var def: TrackDef

var kept_pictures := 0          ## how many of theirs found a place on the track

var _hud: DrawHud
var _stage: RescueStage
var _way: Array[Vector2] = []
var _stamp := {}                 ## Explorer -> {"wait", "self", "preview", "last"}
var _next_kind := 0
var _kinds: Array = []
var _flat: Array[Node3D] = []
var _later: Array[Node3D] = []   ## parts of the small track that come after its road
var _crooked: PackedVector2Array # his line as he painted it, and the road's line on the paper
var _smooth: PackedVector2Array
var _edge := Node3D.new()
var _ring: CrayonStroke
var _flag := Node3D.new()
var _rng := RandomNumberGenerator.new()
var _time := 0.0

func _ready() -> void:
	_rng.seed = Game.smoke_seed if Game.smoke else int(Time.get_unix_time_from_system())
	super()
	Game.mode = Game.Mode.DRAW
	_stage = RescueStage.new(get_node("Screens") as Control)
	add_child(_stage)
	# The big picture lies over the halves, but under the map and the pause menu.
	move_child(_stage, get_node("Screens").get_index() + 1)
	Music.play_world("malen")

func _weather() -> Atmosphere.Weather:
	return Atmosphere.Weather.OWN  # the race on the painted track has it

func _exit_tree() -> void:
	super()
	_have_thought()
	_stand_cards(1.0)

func _add_smoke() -> void:
	add_child(DrawSmoke.new(self))

func _world_def() -> WorldDef:
	return null

# --- The sheet -----------------------------------------------------------------------------

func _make_world(_def: WorldDef) -> Node3D:
	var root := Node3D.new()
	root.name = "World"
	root.set_meta("floor_y", 0.0)
	root.set_meta("room_lo", -SHEET * 0.5)
	root.set_meta("room_hi", SHEET * 0.5)
	TrackKit.add_atmosphere(root, Atmosphere.Look.PAPER, Vector3.ZERO, Vector3(SHEET.x, 0, SHEET.y))
	TrackKit.add_ground_collider(root)
	PaperWorld.add_sheet(root, 0.0, 0.0)
	_edge.name = "Edge"
	root.add_child(_edge)
	_lay_crayons()
	_lay_things()
	var life := PaperLife.new()
	life.name = "PaperLife"
	life.reach = SHEET.x * 0.5
	root.add_child(life)
	_add_flag(root)
	return root

## Wax crayons lie end to end round the sheet, so nobody drives off it.
func _lay_crayons() -> void:
	var rim := PackedVector2Array()
	var half := SHEET * 0.5 + Vector2(1.6, 1.6)
	for corner in 4:
		var middle: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][corner] * (half - Vector2.ONE * CORNER)
		for k in 9:
			rim.append(middle + Vector2.from_angle(PI * 0.5 * (corner + k / 8.0)) * CORNER)
	var line_round := CrayonStroke.new(Color.WHITE)
	var long := 0.0
	for k in rim.size():
		long += rim[k].distance_to(rim[(k + 1) % rim.size()])
	line_round.free()
	var count := int(long / 9.6)
	var parts := ToyParts.new(0.5, 0.35)
	parts.thrifty = true
	var body := StaticBody3D.new()
	body.name = "Rim"
	for k in count:
		var a := _along(rim, long * k / count)
		var b := _along(rim, long * (k + 1) / count)
		var way := (b - a).normalized()
		var to := Vector3(way.x, 0, way.y)
		var xform := Transform3D(Basis(Vector3.UP.cross(to), to, Vector3.UP), Vector3(a.x, 0.95, a.y))
		PaperWorld._crayon(parts, xform, PaperWorld.WAX[(k * 3) % PaperWorld.WAX.size()], a.distance_to(b) - 0.15, 0.95)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.9, 5.0, a.distance_to(b) + 0.6)
		shape.shape = box
		var middle := (a + b) * 0.5
		shape.transform = Transform3D(Basis.looking_at(-to, Vector3.UP), Vector3(middle.x, 1.6, middle.y))
		body.add_child(shape)
	_edge.add_child(parts.build())
	_edge.add_child(body)

static func _along(rim: PackedVector2Array, s: float) -> Vector2:
	for k in rim.size():
		var a := rim[k]
		var b := rim[(k + 1) % rim.size()]
		var d := a.distance_to(b)
		if s <= d:
			return a.lerp(b, s / maxf(d, 0.001))
		s -= d
	return rim[0]

## Things from the pencil case round the sheet, as big as houses.
func _lay_things() -> void:
	var kinds: Array[String] = ["mug", "pencil", "rubber", "glue", "ruler", "sharpener", "boat", "pencil", "mug", "clip", "crayon", "boat", "sharpener", "rubber"]
	for k in kinds.size():
		var room: float = PaperWorld.ROOM[kinds[k]]
		var out := Vector2.from_angle(TAU * (k + 0.3) / kinds.size())
		var at := out * SHEET * 0.5
		at = at / maxf(maxf(absf(at.x) / (SHEET.x * 0.5), absf(at.y) / (SHEET.y * 0.5)), 0.01) + out * (room + 5.0)
		var node := PaperWorld.thing(kinds[k], _rng)
		node.position = Vector3(at.x, 0, at.y)
		node.rotation.y = _rng.randf() * TAU
		_edge.add_child(node)

## The start: a ring of wax with a drawn flag beside it.
func _add_flag(root: Node3D) -> void:
	_flag.name = "Flag"
	_flag.position = Vector3(START.x, 0, START.y)
	root.add_child(_flag)
	_ring = CrayonStroke.new(UiKit.SUN, 0.55, 0.02)
	var circle := PackedVector2Array()
	for k in 65:
		circle.append(Vector2.from_angle(TAU * k / 64.0) * HOME)
	_ring.draw(circle)
	_flag.add_child(_ring)
	PaperWorld.add_cards(_flag, [["flagge", Transform3D(Basis.from_scale(Vector3.ONE * 7.0), Vector3(-2.0, 0, -HOME - 1.5))]])

# --- Players -------------------------------------------------------------------------------

func _spawn_things() -> void:
	_kinds = Drawing.kinds()

func _spawn_explorers() -> void:
	super()
	painter = explorers[0]
	for e in explorers:
		if e.assist.kid:
			painter = e
			break
	drawing.color = painter.color
	line = CrayonStroke.new(painter.color)
	world.add_child(line)
	for e in explorers:
		var mine := e == painter
		var at := START if mine else START + Vector2(-9.0, -11.0)
		var facing := Vector3(START_WAY.x, 0, START_WAY.y) if mine else Vector3(0.3, 0, -1).normalized()
		e.kart.place(Transform3D(Basis.looking_at(-facing, Vector3.UP), Vector3(at.x, 0.0, at.y)))
		if mine:
			e.assist.pull_hand = PULL
			e.kart.visual.add_child(_crayon_on_kart(e.color))
		if not mine or explorers.size() == 1:
			stampers.append(e)
			_stamp[e] = {"wait": 1.0, "self": 0.0, "last": at, "preview": null}
			if not mine:
				_stamp[e]["preview"] = _preview_on_kart(e)
	_plan_way()
	_show_next()

## The crayon that paints: its tip on the paper behind the kart. It leans to the side like in a
## writing hand, so the driver stays in view.
func _crayon_on_kart(color: Color) -> Node3D:
	var parts := ToyParts.new(0.45, 0.4)
	var down := Vector3(0.95, -1.0, -0.2).normalized()
	var side := Vector3.BACK.cross(down).normalized()
	PaperWorld._crayon(parts, Transform3D(Basis(side, down, side.cross(down)), Vector3(0, 0.06, -1.75) - down * 3.1), color, 3.1, 0.3)
	return parts.build()

## The next picture rides above the kart of whoever stamps.
func _preview_on_kart(e: Explorer) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7, 1.7)
	node.mesh = quad
	node.position = Vector3(0, 2.75, 0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_to_group(SurfaceLook.KEEP_GROUP)
	e.kart.container.add_child(node)
	return node

static func _picture_material(kind: String, billboard := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(Drawing.PICTURE % kind)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	if billboard:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission_energy_multiplier = 0.4
	return mat

func _build_views() -> void:
	super()
	# Higher and farther back than in a race: he has to see his own line.
	for camera in views:
		camera.height = 8.6
		camera.distance = 11.5
		camera.look_ahead = 7.0

func _build_overlay() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	_hud = DrawHud.new(self)
	overlay.add_child(_hud)
	_pause = PauseMenu.new()
	overlay.add_child(_pause)

# --- Painting ------------------------------------------------------------------------------

## The way for a kid who does not steer: once round the sheet, near the rim here, near the middle there.
func _plan_way() -> void:
	for k in range(1, ROUND_WAY):
		var a := PI * 0.5 - TAU * k / ROUND_WAY
		_way.append(Vector2(cos(a), sin(a)) * (SHEET * 0.5 - Vector2(11, 11)) * _rng.randf_range(0.62, 1.0))

func _physics_process(delta: float) -> void:
	if not map.is_ready():
		_build_map()
	play_time += delta
	step_time += delta
	match step:
		Step.PAINT:
			_paint(delta)
		_:
			_roll_out()
			_tick_show()

func _paint(delta: float) -> void:
	for e in explorers:
		e.assist.guide = _guide(e)
		if e == painter and e.assist.kid:
			e.assist.insist = smoothstep(FULL.x, FULL.y, line.length)
		var bot := e.source as ExploreBot
		if bot:
			bot.guide = e.assist.guide
		e.tick(delta)
		if e.assist.wants_reset:
			_rescue(e)
	_soft_bumps()
	var at := _flat_spot(painter)
	if line.reach(at):
		drawing.line = line.points
	for e in stampers:
		_mind_stamp(e, delta)
	if calls_home() and at.distance_to(START) < HOME or line.length > LAST:
		_close()

func calls_home() -> bool:
	return step == Step.PAINT and line.length > ENOUGH

static func _flat_spot(e: Explorer) -> Vector2:
	var p := e.kart.ground_position()
	return Vector2(p.x, p.z)

## The painter: along his way round, then home. The stampers: wherever they like (bots wander).
func _guide(e: Explorer) -> Vector3:
	var at := _flat_spot(e)
	var to := START
	if e != painter:
		if not (e.source is ExploreBot):
			return Vector3.ZERO
		to = Vector2(sin(play_time * 0.31 + e.player_index), cos(play_time * 0.23)) * SHEET * 0.36
	elif line.length < TIRED and not _way.is_empty():
		var fwd := e.kart.forward()
		# A spot he has reached, or one that lies behind him, is done with.
		while not _way.is_empty():
			var off := _way[0] - at
			if off.length() > 9.0 and (off.length() > 26.0 or absf(Vector2(fwd.x, fwd.z).angle_to(off)) < 1.9):
				break
			_way.remove_at(0)
		if not _way.is_empty():
			to = _way[0]
	var away := to - at
	return Vector3(away.x, 0, away.y).normalized() if away.length() > 1.0 else Vector3.ZERO

# --- Pictures ------------------------------------------------------------------------------

func _mind_stamp(e: Explorer, delta: float) -> void:
	var mine: Dictionary = _stamp[e]
	mine["wait"] = float(mine["wait"]) - delta
	mine["self"] = float(mine["self"]) + delta
	var raw := e.source.latest()
	var pressed := raw.horn or raw.use
	# Whoever only stamps does not have to press anything: then it stamps by itself.
	var by_itself: bool = e != painter and float(mine["self"]) > STAMP_SELF and _flat_spot(e).distance_to(mine["last"]) > 6.0
	if float(mine["wait"]) > 0.0 or drawing.pictures.size() >= STAMPS or not (pressed or by_itself):
		return
	mine["wait"] = STAMP_WAIT
	mine["self"] = 0.0
	mine["last"] = _flat_spot(e)
	stamp(e)

## Puts the next picture onto the sheet: in front of the kart, or beside the line of the painter.
func stamp(e: Explorer) -> void:
	var fwd3 := e.kart.forward()
	var fwd := Vector2(fwd3.x, fwd3.z).normalized()
	var at := _flat_spot(e) + fwd * STAMP_AHEAD
	if e == painter:
		var side := 1.0 if drawing.pictures.size() % 2 == 0 else -1.0
		at = _flat_spot(e) + fwd * 4.0 + fwd.orthogonal() * 6.5 * side
	for attempt in 5:
		if not drawing.pictures.any(func(p: Dictionary) -> bool: return (p["at"] as Vector2).distance_to(at) < 5.0):
			break
		at += fwd.rotated(0.5) * 3.0
	var room := SHEET * 0.5 - Vector2(4, 4)
	at = at.clamp(-room, room)
	var kind: String = _kinds[_next_kind % _kinds.size()]
	_next_kind += 1
	lay_picture(kind, at, atan2(fwd.x, fwd.y) + PI)
	UiKit.play(self, "pop", -2.0)
	_hop(e)
	_show_next()

## A picture lies flat on the sheet, its feet towards whoever painted it. `turn`: where its front looks.
func lay_picture(kind: String, at: Vector2, turn: float) -> void:
	drawing.add_picture(kind, at, turn)
	var tall: float = Drawing.TALL[kind] * FLAT
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * tall
	quad.material = _picture_material(kind)
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_to_group(SurfaceLook.KEEP_GROUP)
	var up := Vector3.FORWARD.rotated(Vector3.UP, turn)
	node.transform = Transform3D(Basis(up.cross(Vector3.UP), up, Vector3.UP), Vector3(at.x, 0.012 + 0.001 * drawing.pictures.size(), at.y))
	world.add_child(node)
	_flat.append(node)
	var full := node.basis
	var tween := node.create_tween()
	tween.tween_method(func(f: float) -> void: node.basis = full.scaled_local(Vector3.ONE * f), 0.1, 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _show_next() -> void:
	var kind: String = _kinds[_next_kind % _kinds.size()]
	for e: Explorer in _stamp:
		var preview := _stamp[e]["preview"] as MeshInstance3D
		if preview:
			preview.material_override = _picture_material(kind, true)
	if _hud:
		_hud.show_next(kind)

func next_kind() -> String:
	return _kinds[_next_kind % _kinds.size()]

func _process(delta: float) -> void:
	_time += delta
	if step == Step.PAINT:
		var calls := 1.0 if calls_home() else 0.0
		_ring.set_look(&"glow", calls * (0.5 + 0.5 * sin(_time * 7.0)))
		_ring.scale = Vector3.ONE * (1.0 + calls * 0.07 * sin(_time * 7.0))
		for e: Explorer in _stamp:
			var preview := _stamp[e]["preview"] as MeshInstance3D
			if preview:
				preview.position.y = 2.75 + 0.12 * sin(_time * 3.0)

# --- The show ------------------------------------------------------------------------------

func _enter(next: Step) -> void:
	step = next
	step_time = 0.0

## Back at the flag: the line is closed, everybody looks at the sheet from above.
func _close() -> void:
	drawing.line = line.points
	_think()
	_enter(Step.HOLD)
	state = State.ENDING
	_hud.finish()
	UiKit.play(self, "fanfare", -4.0)
	for e in explorers:
		e.assist.insist = 0.0
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	var high := 74.0
	_stage.open(Vector3(START.x, 22.0, START.y + 24.0), Vector3(START.x, 0, START.y - 4.0), 58.0)
	_stage.move(Vector3(0, high, 48.0), Vector3(0, 0, 3.5), 50.0, HOLD_SECONDS)

func _roll_out() -> void:
	for e in explorers:
		if not e.kart.frozen:
			e.kart.intent.clear()
			e.kart.intent.brake = 0.3 if e.kart.linear_speed > 0.02 else 0.0

func _tick_show() -> void:
	match step:
		Step.HOLD:
			if step_time > HOLD_SECONDS and WorkerThreadPool.is_task_completed(_thinking):
				_have_thought()
				_make_track()
				_crooked = line.points.duplicate()
				_smooth = DrawnTrack.line_of(drawing).on_paper(_crooked.size())
				_enter(Step.TIDY)
				UiKit.play(self, "magic_rope", -3.0)
		Step.TIDY:
			# His line pulls itself smooth like a string: that is the way the road will go.
			var straight := ease(clampf(step_time / TIDY_SECONDS, 0.0, 1.0), -2.2)
			if not Surf.unseen():
				var now := PackedVector2Array()
				for k in _crooked.size():
					now.append(_crooked[k].lerp(_smooth[k], straight))
				line.bend(now)
			if step_time > TIDY_SECONDS + 0.25:
				_enter(Step.RISE)
				UiKit.play(self, "slide", -3.0)
		Step.RISE:
			# The road comes out of the paper along his line, from the start all the way round.
			var u := ease(clampf(step_time / RISE_SECONDS, 0.0, 1.0), -1.6)
			_unroll(u)
			_edge.position.y = -9.0 * u
			if step_time > RISE_SECONDS:
				line.hide()
				_edge.hide()
				_flag.hide()
				for node in _flat:
					node.hide()
				for node in _later:
					node.show()
					if node is MeshInstance3D or node.name == "StartGate":  # mugs and pencils fall from the sky
						var tween := node.create_tween()
						tween.tween_property(node, "position:y", node.position.y, _rng.randf_range(0.5, 1.1)).from(node.position.y + 70.0).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				_line_up()
				_enter(Step.STAND)
				for k in 5:
					get_tree().create_timer(0.12 * k, false).timeout.connect(UiKit.play.bind(self, "pop", -3.0 - k))
				# Down to the start line, where everybody waits.
				var slot := model.transform_at(model.length - 3.0)
				var start := slot.origin
				_stage.move(start - slot.basis.z * 13.0 + Vector3(0, 6.5, 0), start + slot.basis.z * 9.0, 60.0, STAND_SECONDS * 0.85)
		Step.STAND:
			_stand_cards(clampf(step_time / 1.5, 0.0, 1.0))
			if step_time > STAND_SECONDS:
				_enter(Step.LEAVE)
				Game.family.keep_drawing(drawing)
				_hud.turn_page()
		Step.LEAVE:
			if step_time > DrawHud.PAGE_SECONDS:
				set_physics_process(false)
				Game.race_on(def)

## Which road can his scribble be? A tangle takes a second or two: a helper thread finds out while
## everybody looks at the sheet.
func _think() -> void:
	var raw := drawing.line.duplicate()
	var out := _thought
	_thinking = WorkerThreadPool.add_task(func() -> void: out.append(PaintedLine.from(raw)), true, "painted line")

func _have_thought() -> void:
	if _thinking < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_thinking)
	_thinking = -1
	DrawnTrack.remember(drawing, _thought.pop_back())

## The real track, made as small as the drawing and laid exactly over it. Only to look at.
func _make_track() -> void:
	def = DrawnTrack.def_for(drawing)
	var painted := DrawnTrack.line_of(drawing)
	var builder := DrawnTrack.new()
	model = builder.make(drawing)
	kept_pictures = builder.bent.size()
	for title: String in ["Atmosphere", "Paper", "Stars", "PaperLife"]:
		var node := model.get_node_or_null(title)
		if node:
			model.remove_child(node)
			node.free()
	for body in model.find_children("*", "CollisionObject3D", true, false):
		if is_instance_valid(body):
			body.free()
	_stand_cards(0.0)
	model.scale = Vector3.ONE / painted.scale
	# So high that its ground lies just over the sheet. The track remembers this place (grid_transform).
	model.position = Vector3(painted.middle.x, -DrawnTrack.GROUND * model.scale.y + 0.03, painted.middle.y)
	world.add_child(model)
	SurfaceLook.dress(model)
	# First only the road; everything else comes when it lies there.
	for node in model.get_children():
		if node is Node3D and not node.name.begins_with("Road") and (node as Node3D).visible:
			_later.append(node)
			(node as Node3D).hide()
	_unroll(0.0)

func _unroll(share: float) -> void:
	if Surf.unseen():
		return
	for node in model.get_children():
		if node is GeometryInstance3D and node.name.begins_with("Road"):
			(node as GeometryInstance3D).set_instance_shader_parameter(&"unrolled", model.length * share if share < 1.0 else 100000.0)

## Everybody stands at the start of the new track.
func _line_up() -> void:
	for k in explorers.size():
		var kart := explorers[k].kart
		var slot := model.transform_at(model.length - 3.0 - 4.5 * k)   # one behind the other: this road is narrow
		kart.place(Transform3D(slot.basis.orthonormalized(), slot.origin))
		kart.frozen = true
		kart.intent.clear()
		kart.drop_in(4.0, 0.7)

func _stand_cards(up: float) -> void:
	for mat: ShaderMaterial in PaperWorld.all_card_materials():
		mat.set_shader_parameter("up", up)
	if up < 1.0:
		PaperWorld.card_material("flagge").set_shader_parameter("up", 1.0)

func _begin_ending() -> void:
	pass  # there is no bedtime here: the race begins

func _unhandled_input(event: InputEvent) -> void:
	if step == Step.PAINT:
		super(event)

## Painting goes at full speed: there is nowhere to get to.
func _find_the_way() -> bool:
	return false
