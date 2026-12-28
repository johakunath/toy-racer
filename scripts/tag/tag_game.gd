class_name TagGame extends Explore
## "Fangen": tag in the open worlds. One has the big foam hand and catches, the other drives away and
## leaves soap bubbles behind him. Caught: a hug with confetti, the hand changes over. After six times
## it is bedtime, as in Entdecken. Alone he plays with one of his toys, which has a kart of its own.
##
## Nobody loses and nothing runs out: the one who drives away gets tired after a while, and for the
## one who catches the pull grows until his kart gets there even with one key held.
## World, karts, split screen, floor map and the ending come from Explore. Checks: TagSmoke.

enum Part { READY, CHASE, CAUGHT }

const ROUNDS := 6
const HEAD_START := 3            ## seconds, counted aloud; only the one with the hand waits
const CATCH_RADIUS := 3.7        ## metres, flat: early, a hug and no crash
const REACH_OVER := 1.0          ## metres: what is lower than this does not stop the hand
const CAUGHT_SECONDS := 3.4
const NOT_BEFORE := 1.5          ## seconds: who drives right back into the hand gets a moment
## Seconds of a chase after which he who drives away gets slower, and how slow in the end.
const TIRED := Vector2(10.0, 36.0)
const TIRED_SPEED := 0.55
const INSIST := Vector2(18.0, 38.0)   ## the pull wins over a held stick
const PULL := 0.42
## A toy lets a kid catch it, and does not catch him at once.
const TOY_AWAY := 0.84
const TOY_AFTER := 0.9
## Papa gives a kid some room first: this slow at the start, full speed after so many seconds.
const KIND_START := 0.62
const KIND_UNTIL := Vector2(5.0, 16.0)
const STRAIGHT := 20.0           ## this near and nothing between them: straight at him
const POSTS := 20                ## places to drive to while fleeing
const POST_GAP := 15.0
const RETHINK := 0.8

var part := Part.READY
var part_time := 0.0
var round_nr := 0
var runner: Explorer
var catcher: Explorer
var buddy: Explorer              ## the toy that plays along (one player)
var hud: TagHud
var hand: FoamHand
var trail: BubbleTrail
var chases: Array[float] = []    ## seconds each chase took

var _posts: Array[PackedInt32Array] = []
var _post := -1
var _think := 0.0
var _live: LiveField
var _counted := 0
var _giggle := 4.0
var _rng := RandomNumberGenerator.new()
var _headlights: Headlights

func _ready() -> void:
	super()
	_rng.seed = Game.smoke_seed if Game.smoke else randi()
	for id: String in friends:
		(friends[id] as ToyFriend).quiet()
	hud = TagHud.new(self)
	var overlay := CanvasLayer.new()
	overlay.layer = 9
	add_child(overlay)
	overlay.add_child(hud)

func _add_smoke() -> void:
	add_child(TagSmoke.new(self))

## Only the friends are there, nobody has lost anything.
func _spawn_things() -> void:
	super()
	for thing in things:
		thing.queue_free()
	things.clear()

func _build_overlay() -> void:
	super()
	_box.hide()

func _with_doors() -> bool:
	return false

func _spawn_explorers() -> void:
	super()
	if explorers.size() > 1:
		return
	# The toy: one he does not sit in himself, in its own vehicle if it has one.
	var mine := Game.players[0]
	var toys := Game.drivers.filter(func(d: DriverDef) -> bool: return d != mine.driver)
	var toy: DriverDef = toys[(Game.smoke_seed if Game.smoke else randi()) % toys.size()] if not toys.is_empty() else mine.driver
	var kart := Game.favourite_kart(toy)
	buddy = Explorer.new()
	buddy.source = ExploreBot.new(7)
	buddy.control_mode = Game.ControlMode.FULL
	buddy.player_index = 1
	buddy.color = Game.PLAYER_COLORS[(mine.color_index + 1) % Game.PLAYER_COLORS.size()]
	buddy.display_name = toy.display_name if toy else "Spielzeug"
	var start := world.get_node_or_null("Spots/Start1") as Marker3D
	var beside := explorers[0].kart.global_transform.translated(Vector3(5, 0, 0))
	_seat(buddy, kart if kart else mine.kart, toy, start.global_transform if start else beside)

func everybody() -> Array[Explorer]:
	var all := explorers.duplicate()
	if buddy:
		all.append(buddy)
	return all

# --- Places to flee to -------------------------------------------------------------------------

func _build_map() -> void:
	super()
	_fields.clear()
	_live = LiveField.new(map)
	var home := map.field_to(explorers[0].kart.ground_position())
	var open: Array[Vector3] = []
	for i in map.blocked.size():
		if home[i] >= 0 and map._neighbours(i).size() == 8:
			open.append(map.center(i))
	var chosen: Array[Vector3] = []
	for tries in 600:
		if chosen.size() >= POSTS or open.is_empty():
			break
		var at := open[_rng.randi_range(0, open.size() - 1)]
		if chosen.all(func(other: Vector3) -> bool: return other.distance_to(at) > POST_GAP):
			chosen.append(at)
			_posts.append(map.field_to(at))
	trail = BubbleTrail.new()
	world.add_child(trail)
	hand = FoamHand.new(Color("e8483f"))
	world.add_child(hand)
	if Atmosphere.weather == Atmosphere.Weather.NIGHT and buddy:
		_headlights = Headlights.new()   # OpenWeather only knows the players
		world.add_child(_headlights)
	_begin_round()

# --- Rounds ------------------------------------------------------------------------------------

func _go(next: Part) -> void:
	part = next
	part_time = 0.0

## Papa drives away first (or the second player, or the toy), then they take turns.
func _begin_round() -> void:
	_go(Part.READY)
	_counted = 0
	_post = -1
	_think = 0.0
	_giggle = 3.0
	_live.field = PackedInt32Array()
	var both := everybody()
	var big := 1
	for e in both:
		if e.control_mode == Game.ControlMode.FULL:
			big = both.find(e)
	runner = both[(big + round_nr) % 2]
	catcher = both[1 - both.find(runner)]
	for e in both:
		e.kart.intent.clear()
		e.kart.frozen = e == catcher
		e.kart.class_factor = Game.SPEED_FACTOR[Game.speed_class]
		e.assist.clear()
		e.assist.insist = 0.0
		e.assist.pull_hand = PULL if e == runner else OpenAssist.PULL_HAND
		e.reset_tracking()
	trail.pop()
	hand.appear()
	hud.new_round()

func _physics_process(delta: float) -> void:
	if not map.is_ready():
		_build_map()
	play_time += delta
	if state != State.PLAYING:
		_tick_ending(delta)
		return
	part_time += delta
	if _headlights:
		_headlights.follow([buddy.kart])
	for e in everybody():
		if part == Part.CAUGHT or (part == Part.READY and e == catcher):
			var raw := e.source.read(e.control_mode)
			e.kart.intent.clear()
			e.kart.intent.horn = raw.horn
			continue
		var guide := _guide(e)
		e.assist.guide = guide
		if part == Part.READY:
			e.assist.insist = _push_off(e)
		elif e == runner:
			e.assist.insist = 0.0
		var bot := e.source as ExploreBot
		if bot:
			bot.guide = guide
		e.tick(delta)
		if e.assist.wants_reset:
			_rescue(e)
	_soft_bumps()
	if buddy:
		SplitScreen.soft_bump(explorers[0].kart, buddy.kart, explorers[0].assist.kid, false)
	match part:
		Part.READY:
			_count_down()
		Part.CHASE:
			_chase(delta)
		Part.CAUGHT:
			if part_time > CAUGHT_SECONDS:
				_next_round()
	if part != Part.CAUGHT:
		trail.follow(runner.kart.ground_position() - runner.kart.forward() * 1.6)

func _process(delta: float) -> void:
	if hand and catcher and is_instance_valid(catcher.kart):
		hand.ride(catcher.kart, delta)

## Who keeps one key held would drive a circle, right back into the hand: at first he is led away.
func _push_off(e: Explorer) -> float:
	return 0.8 * clampf(1.6 - e.kart.ground_position().distance_to(catcher.kart.ground_position()) / 18.0, 0.0, 1.0)

func _count_down() -> void:
	if part_time >= HEAD_START:
		_go(Part.CHASE)
		catcher.kart.frozen = false
		catcher.assist.clear()
		catcher.reset_tracking()
		hud.off_you_go()
		UiKit.play(self, "beep_high", -4.0)
	elif int(part_time) + 1 > _counted:
		_counted = int(part_time) + 1
		hud.count(HEAD_START + 1 - _counted)
		UiKit.play(self, "beep_low", -6.0)

# --- The chase ---------------------------------------------------------------------------------

func _chase(delta: float) -> void:
	var base := Game.SPEED_FACTOR[Game.speed_class]
	runner.kart.class_factor = base * _strength(runner, lerpf(1.0, TIRED_SPEED, smoothstep(TIRED.x, TIRED.y, part_time)) * (TOY_AWAY if runner == buddy else 1.0))
	var kind := lerpf(KIND_START, 1.0, smoothstep(KIND_UNTIL.x, KIND_UNTIL.y, part_time)) if runner.assist.kid and not catcher.assist.kid else 1.0
	catcher.kart.class_factor = base * _strength(catcher, kind * (TOY_AFTER if catcher == buddy else 1.0))
	catcher.assist.pull_hand = lerpf(OpenAssist.PULL_HAND, PULL, smoothstep(10.0, 20.0, part_time))
	catcher.assist.insist = smoothstep(INSIST.x, INSIST.y, part_time)
	_giggle -= delta
	if _giggle < 0.0:
		_giggle = 5.5
		HidePlace.say(runner.kart, "giggle", -3.0, 1.0 + 0.3 * _rng.randf())
	var gap := runner.kart.ground_position() - catcher.kart.ground_position()
	if part_time > NOT_BEFORE and Vector2(gap.x, gap.z).length() < CATCH_RADIUS and absf(gap.y) < SAME_FLOOR and _in_reach():
		_caught()

## The hand reaches over a brick on the floor, but not through the side of the tent.
func _in_reach() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(catcher.kart.ground_position() + Vector3.UP * REACH_OVER,
		runner.kart.ground_position() + Vector3.UP * REACH_OVER)
	for e in everybody():
		ray.exclude += [e.kart.sphere.get_rid()]
	return world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## Slowed down on the flat, but never uphill: a tired kart stood still on the castle hill.
func _strength(e: Explorer, share: float) -> float:
	return lerpf(share, 1.0, smoothstep(0.03, 0.12, e.kart.container.global_basis.z.y))

func _guide(e: Explorer) -> Vector3:
	return _way_to_him(e) if e == catcher else _way_out(e)

func _way_to_him(e: Explorer) -> Vector3:
	var pos := e.kart.ground_position()
	var goal := runner.kart.ground_position()
	_live.work(goal, pos)
	var to := goal + runner.kart.sphere.linear_velocity * 0.25 - pos
	to.y = 0.0
	if to.length() < STRAIGHT and _clear(pos, goal):
		return to.normalized()
	return _live.way(pos)

## Nothing to drive round between two spots, and no step up or down.
func _clear(from: Vector3, to: Vector3) -> bool:
	var far := from.distance_to(to)
	var here := from
	for k in range(1, ceili(far / OpenMap.CELL)):
		var next := from.lerp(to, k * OpenMap.CELL / far)
		var cell := map.cell_at(next + Vector3(0, 0.3, 0))
		if not map.is_free(cell) or absf(map.height[cell] - here.y) > 1.2:
			return false
		here = Vector3(next.x, map.height[cell], next.z)
	return true

## Away from the hand: on to the place he reaches well before the other one does.
func _way_out(e: Explorer) -> Vector3:
	var pos := e.kart.ground_position()
	if _posts.is_empty():
		return Vector3.ZERO
	_think -= get_physics_process_delta_time()
	if _think <= 0.0:
		_think = RETHINK
		_post = _best_post(pos, catcher.kart.ground_position(), e.kart.forward())
	return map.direction(_posts[_post], pos)

func _best_post(mine: Vector3, his: Vector3, forward: Vector3) -> int:
	var my_cell := map.nearest_free_cell(mine, 2)
	var his_cell := map.nearest_free_cell(his, 2)
	var best := maxi(_post, 0)
	if my_cell < 0 or his_cell < 0:
		return best
	var away := mine - his
	away.y = 0.0
	var close := clampf(1.0 - away.length() / 26.0, 0.0, 1.0)
	away = away.normalized()
	var most := -INF
	for k in _posts.size():
		var steps := _posts[k][my_cell]
		if steps < 5 or _posts[k][his_cell] < 0:
			continue
		var way := map.direction(_posts[k], mine)
		var score := minf(_posts[k][his_cell] - steps, 12.0) - absf(steps - 20.0) * 0.12
		score += way.dot(away) * 14.0 * close + way.dot(forward) * 4.0
		if k == _post:
			score += 3.0     # no dithering
		if score > most:
			most = score
			best = k
	return best

func _caught() -> void:
	chases.append(part_time)
	_go(Part.CAUGHT)
	catcher.found += 1
	var middle := (runner.kart.ground_position() + catcher.kart.ground_position()) * 0.5
	HidePlace.confetti(world, middle + Vector3(0, 2.0, 0))
	hand.clap()
	trail.pop()
	UiKit.play(self, "applause", -8.0)
	UiKit.play(self, "friend_happy", -3.0)
	for e in everybody():
		e.kart.class_factor = Game.SPEED_FACTOR[Game.speed_class]
		e.kart.intent.clear()
		var other := catcher if e == runner else runner
		_face(e, other.kart.ground_position())
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	runner.kart.rumble_requested.emit(0.4, 0.2, 0.25)
	catcher.kart.rumble_requested.emit(0.4, 0.2, 0.25)
	hud.caught(round_nr)

## A jump round, so they look at each other.
func _face(e: Explorer, at: Vector3) -> void:
	var here := e.kart.ground_position()
	var way := at - here
	way.y = 0.0
	if way.length() > 0.5:
		e.kart.place(Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), here))
	e.kart.frozen = true
	e.kart.drop_in(1.5, 0.45)

func _next_round() -> void:
	for e in everybody():
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(false)
	round_nr += 1
	if round_nr < ROUNDS:
		_begin_round()
		return
	hand.hide()
	for e in explorers:
		e.kart.frozen = false
	_begin_ending()
