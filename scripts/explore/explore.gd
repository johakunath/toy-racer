class_name Explore extends Node
## The "Entdecken" mode: drive freely through our living room at toy scale and find 8 lost
## things. Calm and finite: no timer, no score, no racing line. Toy friends ask for their
## things with picture bubbles; carry those to them. When all 8 are in the Fundkiste the room
## gets dark, the toys fall asleep, the karts park in a row, "Gute Nacht", back to the menu.
##
## The world is the one picked in the menu (Game.world, data/worlds): the open living room
## (tools/build_open_room.gd) or the toy town (tools/build_town.gd). The input
## chain is the same as in a race: InputSource -> Intent -> OpenAssist -> Kart.
## The headless checks live in ExploreSmoke, what a race shares in SplitScreen.

enum State { PLAYING, ENDING, NIGHT }

const DOOR_WAIT := 3.0           ## seconds after a pick-up in which no door takes him along
const WORLD := "res://scenes/worlds/wohnzimmer_offen.tscn"  ## without a picked world
const KART_SCENE := preload("res://scenes/kart.tscn")
const PICK_RADIUS := 3.4         ## metres from a thing (flat) to pick it up
const GIVE_RADIUS := 5.0         ## metres from a friend's edge to hand over its thing
const SAME_FLOOR := 4.0         ## metres up or down: nothing is picked up through a bed or a bridge
const EXCITED_RADIUS := 30.0     ## a friend's bubble bounces when its thing comes this close
## Bedtime, seconds after the last find: lights dim, toys sleep, karts park, "Gute Nacht".
const DIM_AT := 1.6
const PARK_AT := 3.2
const NIGHT_AT := 6.0

var world: Node3D
var map := OpenMap.new()
var explorers: Array[Explorer] = []
var things: Array[LostThing] = []
var friends := {}                ## id -> ToyFriend
var state := State.PLAYING
var found := 0
var views: Array[ChaseCamera] = []
var doors: Array[PictureDoor] = []
var aim: PictureDoor             ## for the checks: everybody is led to this door
var resets := 0                  ## helicopter rescues so far (the checks want none at Kid speed)
var play_time := 0.0
var end_time := -1.0             ## seconds since the last find (bedtime), -1 before

var _karts: Node3D
var _box: FindBox
var _night: GoodNight
var _pause: PauseMenu
var _fields := {}                ## LostThing, ToyFriend or PictureDoor -> PackedInt32Array
var _came_from := ""             ## the world they left through a door ("" = a start from the menu)
var _leaving := false            ## the picture of the next world is closing over the screen

func _ready() -> void:
	Game.mode = Game.Mode.EXPLORE
	if Game.players.is_empty():
		_use_default_setup()
	var def := _world_def()
	_came_from = PictureDoor.arrive()
	var weather := _weather()
	var dark_room := def != null and def.own_night and weather == Atmosphere.Weather.NIGHT
	Atmosphere.weather = Atmosphere.Weather.OWN if dark_room else weather
	world = _make_world(def)
	add_child(world)
	if dark_room:
		get_tree().call_group(&"bedtime", &"lamp_off")
	if weather != Atmosphere.Weather.OWN:
		world.add_child(OpenWeather.new(self))
	if def and def.id == TownLandmarks.TOWN:
		TownLandmarks.build(world)
	_spawn_things()
	if def and _with_doors():
		_spawn_doors(def)
	_spawn_explorers()
	_build_views()
	_build_overlay()
	_remember_found()
	if explorers.size() > 1:
		SplitScreen.cheaper_shadows(world)
		var karts: Array[Kart] = []
		for e in explorers:
			karts.append(e.kart)
		SplitScreen.own_engines(karts)
	Music.play_world(def.id if def else "wohnzimmer")
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	if Game.smoke:
		_add_smoke()

## The world to drive in (Kiez-Einsatz always takes the town).
func _world_def() -> WorldDef:
	return Game.world

## The weather picked in the menu. (Kiez-Einsatz and Malen keep their own light.)
func _weather() -> Atmosphere.Weather:
	return Game.weather

## Doors into the other worlds (not while somebody hides, or on a rescue).
func _with_doors() -> bool:
	return true

func _exit_tree() -> void:
	for e in explorers:
		e.source.last_key_wins = false
	Atmosphere.weather = Atmosphere.Weather.OWN  # the menu and the next world have their own light

func _make_world(def: WorldDef) -> Node3D:
	return (load(def.scene_path if def else WORLD) as PackedScene).instantiate() as Node3D

func _add_smoke() -> void:
	add_child(ExploreSmoke.new(self))  # watches, prints the result, quits

# --- Setup ---------------------------------------------------------------------------------

## Started directly (editor F6 or the headless checks): players from the command line.
##   --players=1|2  --control=kid|full|mixed  --input=none|left|right|gas|random|skilled
func _use_default_setup() -> void:
	var args := Game.smoke_args
	var count := int(args.get("players", "2"))
	Game.speed_class = clampi(int(args.get("speed", "0")), 0, 2) as Game.SpeedClass
	var control: String = args.get("control", "kid")
	for i in count:
		var is_full := control == "full" or (control == "mixed" and i == 1)
		var source: InputSource
		if (is_full and args.get("input", "none") != "keys") or args.get("input", "none") == "skilled":
			source = ExploreBot.new(i)
		elif args.get("input", "") == "keys":  # a real keyboard, for pictures with its keys on them
			source = KeyboardSource.new(i)
		elif Game.smoke or args.has("input"):
			source = TestSource.new(args.get("input", "none"), i)
		else:
			source = KeyboardSource.new(i)
		var driver_index := int(args.get("driver", "0")) + i * 2 if args.has("driver") else i * 2
		Game.players.append(Game.make_player(source, Game.ControlMode.FULL if is_full else Game.ControlMode.KID, i, driver_index, i))

func _spawn_things() -> void:
	var holder := Node3D.new()
	holder.name = "Things"
	world.add_child(holder)
	for marker in world.get_node("Finds").get_children():
		var m := marker as Marker3D
		var thing := LostThing.new()
		thing.setup(m.name, str(m.get_meta("for", "")))
		thing.position = m.position
		holder.add_child(thing)
		things.append(thing)
	for marker in world.get_node("Friends").get_children():
		var m := marker as Marker3D
		var wants := ""
		for thing in things:
			if thing.for_friend == String(m.name):
				wants = thing.id
		var friend := ToyFriend.new()
		friend.setup(m.name, str(m.get_meta("model")), float(m.get_meta("height")), wants)
		friend.transform = m.transform
		holder.add_child(friend)
		friends[String(m.name)] = friend
	for thing in things:
		if thing.for_friend != "" and not friends.has(thing.for_friend):
			# Nobody to bring it to: it counts as found on pickup, or bedtime would never come.
			push_warning("Entdecken: %s is for %s, who is not in the room." % [thing.id, thing.for_friend])
			thing.for_friend = ""

func _spawn_doors(def: WorldDef) -> void:
	for id: String in def.doors:
		var other := Game.world_by_id(id)
		if other == null or other.id != id:
			push_warning("Entdecken: a door leads to %s, which is not there." % id)
			continue
		var door := PictureDoor.new(other)
		var at := def.doors[id]
		door.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(at.w)), Vector3(at.x, at.y, at.z))
		world.add_child(door)
		doors.append(door)

## Back in a world of this trip: what they found here is still in the box.
func _remember_found() -> void:
	for id: String in PictureDoor.found.get(Game.world.id if Game.world else "", []):
		for thing in things:
			if thing.id != id:
				continue
			thing.found = true
			found += 1
			_box.fill(id, false)
			var friend: ToyFriend = friends.get(thing.for_friend)
			if friend:
				friend.has_it_already()
				thing.lie_at(friend.hand_spot())
			else:
				thing.hide()

	# What somebody had on his kart when the other one drove through the door is still there.
	var on_karts: Dictionary = PictureDoor.carried.get(Game.world.id if Game.world else "", {})
	for thing in things:
		var number: int = on_karts.get(thing.id, -1)
		if number >= 0 and number < explorers.size() and not thing.found and explorers[number].carrying == null:
			_pick_up(explorers[number], thing)

func _pick_up(e: Explorer, thing: LostThing) -> void:
	e.carrying = thing
	thing.ride_on(e.kart)
	_box.carrying(thing.id, e.color)

func _spawn_explorers() -> void:
	_karts = Node3D.new()
	_karts.name = "Karts"
	_karts.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON  # the world around them has it off
	world.add_child(_karts)
	for i in Game.players.size():
		var cfg := Game.players[i]
		var e := Explorer.new()
		e.source = cfg.source
		if _find_the_way():
			e.source.last_key_wins = true
		else:
			e.assist.corner_gas = 1.0
		e.control_mode = cfg.control_mode
		e.player_index = i
		e.color = cfg.color()
		e.display_name = cfg.driver.display_name if cfg.driver else "Spieler %d" % (i + 1)
		var start := world.get_node_or_null("Spots/Start%d" % i) as Marker3D
		var xform := start.global_transform if start else Transform3D(Basis(Vector3.UP, PI), Vector3(i * 6.0, 0, 40.0))
		for door in doors:
			if door.target.id == _came_from:
				xform = door.way_out(i, Game.players.size())
				door.sleep()
		_seat(e, cfg.kart, cfg.driver, xform)
		cfg.source.swallow_held()
		explorers.append(e)

## Puts a player into a vehicle at a place (a new kart; the one he had is gone).
func _seat(e: Explorer, kart_def: KartDef, driver_def: DriverDef, xform: Transform3D) -> void:
	if e.kart:
		e.kart.queue_free()
	var kart := KART_SCENE.instantiate() as Kart
	_karts.add_child(kart)
	kart.setup(kart_def, driver_def, e.color)
	kart.class_factor = _drive_speed()
	kart.stand_in(world)
	kart.place(xform)
	kart.frozen = false  # no countdown: he never has to wait
	e.kart = kart
	e.assist = OpenAssist.new()
	e.assist.kid = e.control_mode == Game.ControlMode.KID
	e.assist.map = map
	e.reset_tracking()
	if e.assist.kid:
		kart.max_spark_tier = 2
		kart.auto_trick = true
	var bot := e.source as ExploreBot
	if bot:
		bot.kart = kart
	SplitScreen.dress_kart(kart, e.player_index, e.color)  # XRay: he sees his kart under the sofa
	SplitScreen.wire_rumble(kart, e.source, e.assist.kid, func() -> bool: return state == State.PLAYING)

## How fast everybody drives in this world.
func _drive_speed() -> float:
	return Game.SPEED_FACTOR[Game.speed_class] * (Game.OPEN_SPEED if _find_the_way() else 1.0)

## He has to steer to places by himself here: slower, tighter corners, the last key wins.
func _find_the_way() -> bool:
	return true

func _build_views() -> void:
	var row := SplitScreen.make_row(self)
	for e in explorers:
		views.append(SplitScreen.add_screen(row, e.kart, e.player_index, e.assist.kid, explorers.size() > 1, world).camera)

func _build_overlay() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	var ids: Array[String] = []
	for thing in things:
		ids.append(thing.id)
	_box = FindBox.new(ids)
	overlay.add_child(_box)
	if _came_from != "" and _world_def():
		var wipe := DoorWipe.new(_world_def().picture)
		overlay.add_child(wipe)
		wipe.open()
	_night = GoodNight.new()
	overlay.add_child(_night)
	_pause = PauseMenu.new()
	overlay.add_child(_pause)

# --- Main loop -----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not map.is_ready():
		_build_map()
	play_time += delta
	if _leaving:
		return
	if state == State.PLAYING:
		for e in explorers:
			e.assist.door = _door_ahead(e)
			_drive_one(e, _guide(e), delta)
		_check_pickups()
		_check_gifts()
		_soft_bumps()
		_check_doors()
	else:
		_tick_ending(delta)

## One player drives for one tick, led towards `guide` (ZERO: nowhere). Every mode's loop drives its
## players with this, so what concerns steering in the open worlds belongs in here.
func _drive_one(e: Explorer, guide: Vector3, delta: float) -> void:
	_lead(e, guide)
	e.tick(delta)
	if e.assist.wants_reset:
		_rescue(e)

## Where the steering help pulls him, and where a bot at his controls wants to go.
func _lead(e: Explorer, guide: Vector3) -> void:
	e.assist.guide = guide
	var bot := e.source as ExploreBot
	if bot:
		bot.guide = guide

## Where no lantern may stand at night (OpenWeather): things, friends, starts and parking places.
func no_lantern_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for thing in things:
		out.append(thing.global_position)
	for friend: ToyFriend in friends.values():
		out.append(friend.global_position)
	for marker in world.get_node("Spots").get_children():
		out.append((marker as Node3D).global_position)
	for door in doors:
		out.append(door.global_position)
		out.append(door.to_global(Vector3(0, 0, PictureDoor.OUT)))
	return out

func _build_map() -> void:
	var lo: Vector2 = world.get_meta("room_lo", Vector2(-50, -80))
	var hi: Vector2 = world.get_meta("room_hi", Vector2(50, 80))
	map.build(world.get_world_3d().direct_space_state, lo, hi)
	for thing in things:
		_fields[thing] = map.field_to(thing.global_position)
	for id: String in friends:
		var friend: ToyFriend = friends[id]
		_fields[friend] = map.field_to(friend.global_position + friend.global_basis.z * (friend.radius() + 2.0))
	for door in doors:
		_fields[door] = map.field_to(door.to_global(Vector3(0, 0, PictureDoor.OUT)))

## Which way to the next thing for this player: the friend while carrying, otherwise the
## nearest thing nobody has found or picked up yet (by the way round the furniture).
func _guide(e: Explorer) -> Vector3:
	if not map.is_ready():
		return Vector3.ZERO
	var pos := e.kart.ground_position()
	var target: Object = null
	if aim:
		var to := aim.global_position - pos
		to.y = 0.0
		return to.normalized() if aim.to_local(pos).length() < PictureDoor.OUT + 4.0 else map.direction(_fields[aim], pos)
	if e.carrying:
		target = friends.get(e.carrying.for_friend)
	else:
		var best := 100000
		for thing in things:
			if thing.found or thing.carrier != null:
				continue
			var steps := map.steps(_fields[thing], pos)
			if steps < best:
				best = steps
				target = thing
	if target == null:
		return Vector3.ZERO
	return map.direction(_fields[target], pos)

func _check_pickups() -> void:
	for e in explorers:
		var pos := e.kart.ground_position()
		for thing in things:
			if thing.found or thing.carrier != null:
				continue
			var d := Vector2(thing.global_position.x - pos.x, thing.global_position.z - pos.z).length()
			if d > PICK_RADIUS or absf(thing.global_position.y - pos.y) > SAME_FLOOR:
				continue
			if thing.for_friend == "":
				mark_found(thing, e)
				thing.celebrate()
			elif e.carrying == null:
				_pick_up(e, thing)
				UiKit.play(self, "gift", -2.0)
				_hop(e)

## Not right after he has fetched something: he looks at that, not at where he rolls.
func _wants_out(e: Explorer) -> bool:
	return play_time - e.fetched_at > DOOR_WAIT

func _door_ahead(e: Explorer) -> Vector3:
	if not _wants_out(e):
		return Vector3.INF
	for door in doors:
		if door.aimed_at(e.kart):
			return door.global_position
	return Vector3.INF

## Somebody drives into the picture: everybody goes along.
func _check_doors() -> void:
	if doors.is_empty() or state != State.PLAYING:
		return
	var karts: Array[Kart] = []
	for e in explorers:
		karts.append(e.kart)
	for door in doors:
		door.watch(karts)
		if explorers.any(func(e: Explorer) -> bool: return _wants_out(e) and door.takes(e.kart)):
			_go_through(door)
			return

func _go_through(door: PictureDoor) -> void:
	_leaving = true
	for e in explorers:
		e.kart.intent.clear()
		e.kart.frozen = true
	Input.joy_connection_changed.disconnect(_on_joy_connection_changed)
	UiKit.play(self, "chime", -3.0)
	Music.stop(0.6)
	var wipe := DoorWipe.new(door.target.picture)
	_night.get_parent().add_child(wipe)
	wipe.close(func() -> void:
		while not door.is_loaded():
			await get_tree().process_frame
		var ids: Array[String] = []
		for thing in things:
			if thing.found:
				ids.append(thing.id)
		var on_karts := {}
		for e in explorers:
			if e.carrying:
				on_karts[e.carrying.id] = explorers.find(e)
		door.go_through(_world_def(), ids, on_karts))

func _check_gifts() -> void:
	for id: String in friends:
		(friends[id] as ToyFriend).excited = false
	for e in explorers:
		if e.carrying == null:
			continue
		var friend: ToyFriend = friends.get(e.carrying.for_friend)
		if friend == null:
			continue
		var pos := e.kart.ground_position()
		var d := Vector2(friend.global_position.x - pos.x, friend.global_position.z - pos.z).length() - friend.radius()
		friend.excited = d < EXCITED_RADIUS
		if d <= GIVE_RADIUS and absf(friend.global_position.y - pos.y) < SAME_FLOOR:
			var thing := e.carrying
			e.carrying = null
			thing.fly_to(friend.hand_spot())
			friend.be_happy()
			UiKit.play(self, "friend_happy", -2.0)
			mark_found(thing, e)

func mark_found(thing: LostThing, e: Explorer) -> void:
	thing.found = true
	found += 1
	e.found += 1
	_box.fill(thing.id)
	UiKit.play(self, "found")
	StickerPop.show_new(self, Game.family.earn(["find_" + thing.id]), 1.0)
	_hop(e)
	e.kart.rumble_requested.emit(0.4, 0.2, 0.2)
	if found >= things.size():
		_begin_ending()

## The album: this world, and what the players drove in it.
func earn_world_stickers() -> void:
	var ids: Array[String] = ["world_" + Game.world.id]
	for e in explorers:
		ids.append_array(Album.seat_stickers(e.kart.visual.kart_def, e.kart.visual.driver_def))
	StickerPop.show_new(self, Game.family.earn(ids), 1.5)

func _hop(e: Explorer) -> void:
	e.fetched_at = play_time
	if e.kart.visual.driver:
		e.kart.visual.driver.hop(1.5)

## Stuck for a long time: the toy helicopter puts the kart on free floor nearby.
func _rescue(e: Explorer) -> void:
	if Game.smoke:
		print("SMOKE   rescue %s at %s after %.1fs" % [e.display_name, e.kart.ground_position().snapped(Vector3.ONE * 0.1), play_time])
		var probe := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 2.5
		probe.shape = ball
		probe.transform = Transform3D(Basis.IDENTITY, e.kart.sphere.global_position)
		probe.exclude = [e.kart.sphere.get_rid()]
		for hit in e.kart.get_world_3d().direct_space_state.intersect_shape(probe, 8):
			var body := hit["collider"] as Node
			var shape_node := (body as CollisionObject3D).shape_owner_get_owner((body as CollisionObject3D).shape_find_owner(hit["shape"])) as Node3D if body is CollisionObject3D else null
			print("SMOKE     touching %s shape %s at %s" % [body.name, shape_node.name if shape_node else "?", (shape_node.global_position if shape_node else Vector3.ZERO).snapped(Vector3.ONE * 0.1)])
		print("SMOKE     sphere %s vel %s" % [e.kart.sphere.global_position.snapped(Vector3.ONE * 0.1), e.kart.sphere.linear_velocity.snapped(Vector3.ONE * 0.1)])
	var at := map.open_spot(e.kart.ground_position()) if map.is_ready() else Vector3(0, 0, 40)
	var facing := e.assist.guide if e.assist.guide != Vector3.ZERO else (Vector3(0, 0, 0) - at).normalized()
	facing.y = 0.0
	if facing.length() < 0.1:
		facing = Vector3.FORWARD
	e.kart.place(Transform3D(Basis.looking_at(-facing.normalized(), Vector3.UP), at))
	var heli := RescueHeli.new()
	heli.name = "RescueHeli"
	world.add_child(heli)
	heli.carry(e.kart)
	e.assist.clear()
	e.reset_tracking()
	resets += 1

## Karts push each other apart gently instead of colliding hard (as in a race).
func _soft_bumps() -> void:
	for i in explorers.size():
		for j in range(i + 1, explorers.size()):
			SplitScreen.soft_bump(explorers[i].kart, explorers[j].kart, explorers[i].assist.kid, explorers[j].assist.kid)

# --- Bedtime -------------------------------------------------------------------------------

func _begin_ending() -> void:
	state = State.ENDING
	end_time = 0.0
	earn_world_stickers()
	UiKit.play(self, "fanfare", -4.0)
	for e in explorers:
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)

func _tick_ending(delta: float) -> void:
	var before := end_time
	end_time += delta
	# The karts roll out gently.
	for e in explorers:
		if not e.kart.frozen:
			e.kart.intent.clear()
			# Brake only while rolling: a held brake means reverse once the kart stands.
			e.kart.intent.brake = 0.3 if e.kart.linear_speed > 0.02 else 0.0
	if before < DIM_AT and end_time >= DIM_AT:
		_dim_lights()
		for id: String in friends:
			(friends[id] as ToyFriend).fall_asleep()
		for node in world.find_children("*", "ToyMotion", true, false):
			if node.name != "RobotVacuum":
				node.set_process(false)
		get_tree().call_group(&"bedtime", &"go_to_bed")
		Music.stop(2.0)
		UiKit.play(self, "sleepy", -3.0)
	if before < PARK_AT and end_time >= PARK_AT:
		for e in explorers:
			var spot := world.get_node_or_null("Spots/Park%d" % e.player_index) as Marker3D
			if spot:
				e.kart.place(spot.global_transform)
				e.kart.frozen = true
				e.kart.intent.clear()
				e.kart.drop_in(3.0, 0.6)
				if e.kart.visual.driver:
					e.kart.visual.driver.set_cheering(false)
			if e.carrying:
				e.carrying.hide()
				e.carrying = null
	if before < NIGHT_AT and end_time >= NIGHT_AT:
		state = State.NIGHT
		_night.open()
		Music.play("lullaby", 1.5)

## Evening in the room: the window light fades, the floor lamp and the bulb come on.
func _dim_lights() -> void:
	var tween := create_tween().set_parallel(true)
	var dark := Atmosphere.weather == Atmosphere.Weather.NIGHT  # it is night already: only a little darker
	for node in world.find_children("*", "DirectionalLight3D", true, false):
		var light := node as DirectionalLight3D
		tween.tween_property(light, "light_energy", light.light_energy * (OpenWeather.DUSK if dark else 0.12), 3.0)
	var env_node := world.find_child("Environment", true, false) as WorldEnvironment
	if env_node and env_node.environment:
		var env := env_node.environment
		tween.tween_property(env, "ambient_light_energy", env.ambient_light_energy * (0.6 if dark else 0.3), 3.0)
		tween.tween_property(env, "background_energy_multiplier", env.background_energy_multiplier * (0.7 if dark else 0.25), 3.0)
	for light_name in ["LampLight", "BulbLight"]:
		var lamp := world.find_child(light_name, true, false) as OmniLight3D
		if lamp:
			tween.tween_property(lamp, "light_energy", 2.4, 2.5)

# --- Pause ---------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if SplitScreen.is_pause_press(event) and state == State.PLAYING and not _leaving and not _pause.visible:
		_pause.open()
		get_viewport().set_input_as_handled()

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected or state != State.PLAYING or _pause.visible:
		return
	var sources: Array[InputSource] = []
	for e in explorers:
		sources.append(e.source)
	if SplitScreen.is_players_pad(sources, device):
		_pause.open()
