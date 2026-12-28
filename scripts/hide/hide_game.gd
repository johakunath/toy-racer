class_name HideGame extends Explore
## "Verstecken": hide-and-seek in the open worlds. One drives off and slips into a box, a barrel or a
## bush while the other one's half of the screen counts to ten with its eyes shut (they share one
## projector: he really has to close his). Then he looks: many hiding places stand about, every one
## holds somebody or something; from the right one two eyes look out and giggle. Found: confetti, and
## the two swap. After four rounds it is bedtime, as in Entdecken. Alone he looks for four of his toys.
##
## Nobody loses and nothing runs out: the longer it takes, the more the hiding place gives away.
## World, karts, split screen, floor map and the ending come from Explore. Checks: HideSmoke.

enum Part { HIDE, SEEK, FOUND }

const ROUNDS := 4
const COUNT_TO := 10
const COUNT_SECONDS := 1.75      ## per number, while the other one looks for a place
const COUNT_FAST := 0.34         ## ... once he sits in it
const COUNT_ALONE := 0.95        ## a toy hides quicker
## Metres from a hiding place (flat) to open it: early, so it happens in front of him, and he rolls
## on slowly while somebody jumps out.
const OPEN_RADIUS := 7.0
const FIND_RADIUS := 5.0
const LOOK_SECONDS := 1.7
const TOO_NEAR := 18.0           ## who has not hidden by himself is not put closer to the seeker than this
const LOOK_SPEED := 0.3
const FOUND_SECONDS := 4.6
const SLOTS := 14                ## hiding places about the world
const SLOT_GAP := 13.0
## Seconds of seeking after which: the pull leads to the right one; its giggles come twice as often
## and a heart floats over it; the pull wins over a held stick.
const HINT_AT := 24.0
const HEART_AT := 36.0
const INSIST := Vector2(42.0, 66.0)
const PULL := 0.42
const KINDS_IN := {
	"garten": ["hide_bush", "hide_barrel", "hide_log", "hide_basket", "hide_bucket", "hide_bush"],
	"spielzeugstadt": ["hide_box", "hide_barrel", "hide_bush", "hide_gift", "hide_basket", "hide_bucket"],
}
const KINDS_ROOM := ["hide_box", "hide_gift", "hide_basket", "hide_bucket", "hide_barrel"]
## The toys that hide when he plays alone: [model, height].
const TOYS := [["baer", 2.3], ["maehnenloewe", 2.3], ["hase", 2.4], ["schnecke", 2.0], ["elch", 2.5], ["robbe", 1.9], ["katze", 2.2], ["loewenjunges", 2.1]]

var part := Part.HIDE
var part_time := 0.0
var round_nr := 0
var number := 0                  ## the number counted last
var places: Array[HidePlace] = []
var hider: Explorer              ## null: a toy hides (one player)
var seeker: Explorer
var spot: HidePlace              ## where the hider sits, null before
var hud: HideHud
var seek_times: Array[float] = []
var opened := 0                  ## surprises let out so far

var _near := Vector2.ZERO        ## how the cameras stand while driving: distance, height
var _look_left := 0.0            ## the seeker rolls slowly: something jumps out in front of him
var _count_wait := 0.0
var _giggle := 0.0
var _toys: Array = []
var _toy: RescueActor
var _dream: HidePlace            ## the kid who hides is led there while his stick rests
var _place_fields := {}          ## HidePlace -> field
var _rng := RandomNumberGenerator.new()
var _heart: Node3D

func _ready() -> void:
	super()
	_rng.seed = Game.smoke_seed if Game.smoke else randi()
	_toys = TOYS.duplicate()
	for k in range(_toys.size() - 1, 0, -1):
		var j := _rng.randi_range(0, k)
		var swap: Array = _toys[k]
		_toys[k] = _toys[j]
		_toys[j] = swap
	for id: String in friends:
		(friends[id] as ToyFriend).quiet()
	get_tree().call_group(&"cinema", &"only_cartoon")  # a live film would give them away
	_near = Vector2(views[0].distance, views[0].height)
	hud = HideHud.new(self)
	var overlay := CanvasLayer.new()
	overlay.layer = 9
	add_child(overlay)
	overlay.add_child(hud)

func _add_smoke() -> void:
	add_child(HideSmoke.new(self))

## Only the friends are there, nobody has lost anything.
func _spawn_things() -> void:
	super()
	for thing in things:
		thing.queue_free()
	things.clear()

func _build_overlay() -> void:
	super()
	_box.hide()

# --- Hiding places ---------------------------------------------------------------------------

func _build_map() -> void:
	super()
	_fields.clear()
	var spots := _good_spots()
	var kinds: Array = KINDS_IN.get(Game.world.id if Game.world else "", KINDS_ROOM)
	var first := _rng.randi_range(0, HidePlace.GUESTS.size() - 1)
	for k in spots.size():
		var place := _new_place(kinds[(k + first) % kinds.size()], spots[k], first + k * 5)
		places.append(place)
	_begin_round()

func _new_place(kind: String, at: Vector3, guest: int) -> HidePlace:
	var place := HidePlace.new()
	place.setup(kind, guest)
	world.add_child(place)
	place.global_position = at
	# It opens toward the middle of the free floor, so nobody jumps out into a wall.
	var open_way := _open_way(at)
	place.rotation.y = atan2(open_way.x, open_way.z)
	_place_fields[place] = map.field_to(at)
	return place

func _with_doors() -> bool:
	return false

func no_lantern_spots() -> Array[Vector3]:
	var out := super()
	for place in places:
		out.append(place.global_position)
	return out

## Places on the floor a kart can reach, close to furniture or a hedge, well apart.
func _good_spots() -> Array[Vector3]:
	var home := map.field_to(explorers[0].kart.ground_position())
	var cosy: Array[Vector3] = []
	var open: Array[Vector3] = []
	for i in map.blocked.size():
		if home[i] < 0 or home[i] < 5:
			continue
		var at := map.center(i)
		var walls := 0
		var close := false
		for ring in [1, 2, 3]:
			for k in 12:
				var a := k * TAU / 12.0
				var j := map.cell_at(at + Vector3(cos(a), 0, sin(a)) * ring * OpenMap.CELL + Vector3(0, 0.2, 0))
				var free := j >= 0 and map.is_free(j) and absf(map.height[j] - at.y) < 0.5
				if not free:
					walls += 1
					close = close or ring == 1
		if close:
			continue
		if walls >= 2 and walls <= 8:   # something behind it, but room for the karts and their cameras
			cosy.append(at)
		elif walls < 2:
			open.append(at)
	var out: Array[Vector3] = []
	for list: Array[Vector3] in [cosy, open]:
		for tries in 500:
			if out.size() >= SLOTS or list.is_empty():
				break
			var at: Vector3 = list[_rng.randi_range(0, list.size() - 1)]
			if out.all(func(other: Vector3) -> bool: return other.distance_to(at) > SLOT_GAP):
				out.append(at)
	return out

func _open_way(at: Vector3) -> Vector3:
	var sum := Vector3.ZERO
	for k in 12:
		var way := Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0))
		for far in [4.0, 6.0, 8.0]:
			if map.is_free(map.cell_at(at + way * far + Vector3(0, 0.2, 0))):
				sum += way
	if sum.length() < 0.5:
		return Vector3.BACK
	return sum.normalized()

# --- Rounds ----------------------------------------------------------------------------------

func _go(next: Part) -> void:
	part = next
	part_time = 0.0

## Papa hides first (or the second player), then they take turns.
func _begin_round() -> void:
	_go(Part.HIDE)
	number = 0
	_count_wait = 1.1
	spot = null
	if _toy:   # it goes home behind the curtain
		_toy.create_tween().tween_callback(_toy.queue_free).set_delay(0.8)
		_toy = null
	for place in places:
		if not place.is_shut():
			place.shut()
			place.guest += 1
	if explorers.size() > 1:
		var papa := 1
		for e in explorers:
			if e.control_mode == Game.ControlMode.FULL:
				papa = e.player_index
				break
		hider = explorers[(papa + round_nr) % 2]
		seeker = explorers[1 - hider.player_index]
		hider.kart.frozen = false
		hider.assist.clear()
		hider.reset_tracking()
		_dream = _pick_place(hider.kart.ground_position(), 18.0, 60.0)
	else:
		seeker = explorers[0]
	seeker.kart.frozen = true
	seeker.kart.intent.clear()
	for e in explorers:
		e.assist.insist = 0.0
		e.assist.pull_hand = OpenAssist.PULL_HAND if e == seeker else PULL
	if round_nr > 0:
		hud.new_round()

## A shut hiding place not too near and not too far.
func _pick_place(from: Vector3, near: float, far: float) -> HidePlace:
	var good: Array[HidePlace] = []
	for place in places:
		var d := place.global_position.distance_to(from)
		if place.is_shut() and d > near and d < far:
			good.append(place)
	if good.is_empty():
		good = places
	return good[_rng.randi_range(0, good.size() - 1)]

func _physics_process(delta: float) -> void:
	if not map.is_ready():
		_build_map()
	play_time += delta
	if state != State.PLAYING:
		_tick_ending(delta)
		return
	part_time += delta
	for e in explorers:
		var hidden := e == hider and spot != null
		if part == Part.FOUND or hidden or (part == Part.HIDE and e == seeker):
			_sit(e)
			continue
		var guide := _guide(e)
		e.assist.guide = guide
		var bot := e.source as ExploreBot
		if bot:
			bot.guide = guide
		e.tick(delta)
		if e.assist.wants_reset:
			_rescue(e)
	_soft_bumps()
	match part:
		Part.HIDE:
			_count(delta)
		Part.SEEK:
			_seek(delta)
		Part.FOUND:
			if part_time > FOUND_SECONDS:
				round_nr += 1
				if round_nr >= ROUNDS:
					for e in explorers:
						e.kart.frozen = false
					_begin_ending()
				else:
					_begin_round()

## He does not drive now: his keys do small things instead (HideHud and the hiding place).
func _sit(e: Explorer) -> void:
	var raw := e.source.read(e.control_mode)
	e.kart.intent.clear()
	if part == Part.FOUND:
		return
	if e == seeker:
		hud.peek(e, raw)
	elif spot:
		spot.look_to = lerpf(spot.look_to, raw.steer, 0.2)
		if absf(raw.steer) > 0.3 or raw.brake > 0.3:
			spot.looking = 1.0
			_giggle = maxf(_giggle, 1.6)
		if raw.horn or raw.use:
			_laugh(0.45)

func _guide(e: Explorer) -> Vector3:
	if not map.is_ready():
		return Vector3.ZERO
	var pos := e.kart.ground_position()
	var goal: HidePlace = null
	if e == hider:
		goal = _dream
	elif part_time > HINT_AT:
		goal = spot
	else:
		# Until then his pull goes from one hiding place to the next: they are all worth a look.
		var best := 100000
		for place in places:
			if place.is_shut():
				var steps := map.steps(_place_fields[place], pos)
				if steps < best:
					best = steps
					goal = place
	return map.direction(_place_fields[goal], pos) if goal else Vector3.ZERO

# --- Hiding ----------------------------------------------------------------------------------

func _count(delta: float) -> void:
	_count_wait -= delta
	if hider and spot == null and part_time > 1.5:
		var raw := hider.source.latest()  # not the kart's intent: the assist keeps the item key from it
		var there := _flat(_dream.global_position, hider.kart.ground_position()) < 4.5 and hider.source is ExploreBot
		if raw.use or raw.horn or there:
			_slip_in()
	if _count_wait > 0.0:
		return
	number += 1
	if number > COUNT_TO:
		if spot == null:
			_slip_in(true)
		_go(Part.SEEK)
		_giggle = 3.0
		seeker.kart.frozen = false
		seeker.assist.clear()
		seeker.reset_tracking()
		hud.eyes_open()
		UiKit.play(self, "whistle", -4.0)
		return
	hud.count(number)
	_count_wait = COUNT_ALONE if hider == null else COUNT_FAST if spot else COUNT_SECONDS

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## The hider's kart shrinks into a hiding place: the one next to him, or a new one right here.
## `late`: he has not chosen one, the counting is over.
func _slip_in(late := false) -> void:
	if hider == null:
		spot = _pick_place(seeker.kart.ground_position(), 16.0, 75.0)
		spot.taken = true
		spot.shake(0.4)
		return
	var here := hider.kart.ground_position()
	if late and _flat(here, seeker.kart.ground_position()) < TOO_NEAR:
		# He only drove round the other one: a hiding place a little further off takes him in.
		spot = _pick_place(seeker.kart.ground_position(), TOO_NEAR, 45.0)
		here = spot.global_position
	for place in places:
		if place.is_shut() and _flat(place.global_position, here) < 5.0 and absf(place.global_position.y - here.y) < SAME_FLOOR:
			spot = place
			break
	if spot == null:
		# In a nook the map knows no way into, nobody would ever be led to him: it stands before the nook.
		var ways: PackedInt32Array = _place_fields[places[0]]
		var cell := map.nearest_free_cell(here, 8, ways)
		if cell >= 0 and map.steps(ways, here) >= OpenMap.NO_WAY:
			here = map.center(cell)
		var kinds: Array = KINDS_IN.get(Game.world.id if Game.world else "", KINDS_ROOM)
		spot = _new_place(kinds[_rng.randi_range(0, kinds.size() - 1)], here, _rng.randi_range(0, 11))
		places.append(spot)
		spot.scale = Vector3.ONE * 0.01
		spot.create_tween().tween_property(spot, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spot.taken = true
	# He sits with his back to the way out: so his camera stands in front and he sees his own eyes blink.
	hider.kart.place(Transform3D(Basis(Vector3.UP, spot.rotation.y + PI), spot.global_position))
	hider.kart.sphere.freeze = true         # or it would roll out of there on a slope
	_step_back(hider, true)
	hider.kart.frozen = true
	hider.kart.intent.clear()
	_shrink(hider, true)
	spot.hop(0.9)
	UiKit.play(self, "plop", -2.0)
	hud.hidden_now(hider)

## The hidden one's camera stands a little further off, or the box would fill his half.
func _step_back(e: Explorer, away: bool) -> void:
	var view := views[explorers.find(e)]
	var tween := create_tween().set_parallel()
	tween.tween_property(view, "distance", _near.x + (2.6 if away else 0.0), 0.6)
	tween.tween_property(view, "height", _near.y + (0.9 if away else 0.0), 0.6)

func _shrink(e: Explorer, small: bool) -> void:
	var visual := e.kart.visual
	var tween := visual.create_tween()
	e.kart.marker.visible = not small       # (his lights go out with him: Headlights, OpenWeather)
	if small:
		tween.tween_property(visual, "scale", Vector3.ONE * 0.05, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tween.tween_callback(visual.hide)
	else:
		visual.show()
		tween.tween_property(visual, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# --- Seeking ---------------------------------------------------------------------------------

func _seek(delta: float) -> void:
	seeker.assist.pull_hand = lerpf(OpenAssist.PULL_HAND, PULL, smoothstep(HINT_AT, HINT_AT + 6.0, part_time))
	seeker.assist.insist = smoothstep(INSIST.x, INSIST.y, part_time)
	# The hiding place gives itself away: two eyes, a giggle, a hop; more often as time goes by.
	_giggle -= delta
	if _giggle < 0.0:
		_giggle = 7.0 if part_time < HINT_AT else 3.6
		if spot.looking > 0.0:
			spot.looking = 0.0
			_giggle *= 0.5
		else:
			_laugh(1.0)
			_giggle = 1.8
	if part_time > HEART_AT and _heart == null:
		_heart = _make_heart()
	if _heart:
		_heart.position = spot.global_position + Vector3(0, 7.0 + sin(play_time * 3.0) * 0.5, 0)
		_heart.rotation.y += delta * 1.6
	var pos := seeker.kart.ground_position()
	_look_left -= delta
	seeker.kart.class_factor = Game.SPEED_FACTOR[Game.speed_class] * lerpf(1.0, LOOK_SPEED, smoothstep(0.0, 0.5, _look_left))
	for place in places:
		if not place.is_shut():
			place.make_way(pos, delta)
			continue
		if _flat(place.global_position, pos) < (FIND_RADIUS if place == spot else OPEN_RADIUS) and absf(place.global_position.y - pos.y) < SAME_FLOOR:
			if place == spot:
				_find()
				return
			if _look_left > 0.5:
				continue  # one after the other
			opened += 1
			place.reveal()
			_look_left = LOOK_SECONDS
			_hop(seeker)
			seeker.kart.rumble_requested.emit(0.3, 0.15, 0.15)

var _last_laugh := -10.0

func _laugh(loud: float) -> void:
	if play_time - _last_laugh < 0.9:
		return
	_last_laugh = play_time
	spot.looking = 1.0
	spot.look_to = 0.0
	spot.hop(0.55)
	spot.giggle(linear_to_db(loud), 1.0 + 0.25 * _rng.randf())

func _find() -> void:
	_go(Part.FOUND)
	seek_times.append(play_time)
	seeker.found += 1
	if _heart:
		_heart.queue_free()
		_heart = null
	_look_left = 0.0
	seeker.kart.class_factor = Game.SPEED_FACTOR[Game.speed_class]
	seeker.kart.frozen = true
	seeker.kart.intent.clear()
	spot.reveal()
	HidePlace.confetti(world, spot.mouth() + Vector3(0, 1.0, 0))
	UiKit.play(self, "fanfare", -4.0)
	UiKit.play(self, "applause", -8.0)
	_turn_to(seeker, spot.global_position)
	var out := _landing()
	if hider:
		_shrink(hider, false)
		_step_back(hider, false)
		var turn := Basis(Vector3.UP, spot.rotation.y)
		hider.kart.sphere.freeze = false
		hider.kart.place(Transform3D(turn, out))
		hider.kart.drop_in(2.6, 0.55)
		hider.kart.frozen = true
	else:
		var toy: Array = _toys[round_nr % _toys.size()]
		_toy = RescueActor.new()
		_toy.setup(toy[0], toy[1])
		world.add_child(_toy)
		_toy.global_position = spot.mouth() - Vector3(0, 0.8, 0)
		_toy.rotation.y = spot.rotation.y
		var jump := _toy.hop_to(out, 3.2, 0.8, false)
		var one := _toy
		jump.tween_callback(func() -> void: one.dancing = true)
	for e in explorers:
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	get_tree().create_timer(FOUND_SECONDS - 0.4, false).timeout.connect(func() -> void:
		if state == State.PLAYING:
			for e in explorers:
				if is_instance_valid(e.kart) and e.kart.visual.driver:
					e.kart.visual.driver.set_cheering(false))
	hud.found(round_nr)

## Where the found one jumps to: beside the hiding place on its open side, not onto the seeker.
func _landing() -> Vector3:
	var from := seeker.kart.ground_position()
	var best := map.open_spot(spot.global_position)
	var most := -INF
	for k in 9:
		var at := spot.global_position + spot.global_basis.z.rotated(Vector3.UP, (k - 4) * 0.35) * 4.4
		var cell := map.cell_at(at + Vector3(0, 0.2, 0))
		if not map.is_free(cell) or absf(map.height[cell] - spot.global_position.y) > 0.5:
			continue
		var room := minf(_flat(at, from), 4.2) - absf(k - 4) * 0.12
		if room > most:
			most = room
			best = at
	return best

## A jump round to see who it was.
func _turn_to(e: Explorer, at: Vector3) -> void:
	var here := e.kart.ground_position()
	var way := at - here
	way.y = 0.0
	if way.length() < 0.5:
		return
	e.kart.place(Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), here))
	e.kart.frozen = true
	e.kart.drop_in(1.3, 0.45)

## Bedtime for the toy that was found last, too.
func _dim_lights() -> void:
	super()
	if _toy:
		_toy.stop_dancing()
		_toy.body.rotation.z = 0.25

## A soft red heart over the hiding place, seen above the furniture.
func _make_heart() -> Node3D:
	var parts := ToyParts.new(0.3, 0.5)
	var red := Surf.of(Color("ff4f7a"), Surf.GLOW)
	for side: float in [-1.0, 1.0]:
		parts.ball(Vector3(side * 0.52, 0.42, 0), Vector3(0.72, 0.72, 0.5), red)
		parts.ball(Vector3(side * 0.3, -0.18, 0), Vector3(0.68, 0.74, 0.46), red, Basis(Vector3.BACK, side * 0.6))
	parts.ball(Vector3(0, -0.72, 0), Vector3(0.36, 0.52, 0.36), red)
	var node := parts.build(false)
	world.add_child(node)
	SurfaceLook.dress_things(node)
	return node
