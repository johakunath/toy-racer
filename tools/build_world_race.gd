extends SceneTree
## Builds the races through the open worlds:
##
##   godot --headless --path . --script res://tools/build_world_race.gd   (-- --track=<id>)
##
## Writes scenes/tracks/<id>.tscn and data/tracks/<id>.tres. The world stands in the scene as an
## instance: after tools/build_town.gd run this only if streets, bridges or ramps have moved.
## "points" (x, z) are the line; "point_heights" only say on which floor (the exact height is
## measured on the world). "slide": metres from and to, the climb over a railing before it, how
## much higher, how many waves, seconds, and where the cameras are beside it. The build prints
## where the points are along the lap and what stands in the way.

const TOWN := "res://scenes/worlds/spielzeugstadt.tscn"

static func _races() -> Array[Dictionary]:
	var points: Array = [Vector2(10, 30), Vector2(40, 23), Vector2(85, 6), Vector2(111, -5.3), Vector2(122, -12.5), Vector2(127.2, -23),
		Vector2(128.2, -37), Vector2(128.6, -54), Vector2(128.8, -68), Vector2(127.4, -78.6), Vector2(120.2, -84.8), Vector2(110, -85.5), Vector2(98, -85.1),
		Vector2(76, -84.9), Vector2(50, -86.0), Vector2(24, -95), Vector2(-14, -99), Vector2(-36, -101.2), Vector2(-47.5, -99),
		Vector2(-54, -91), Vector2(-55, -79), Vector2(-50, -50), Vector2(-42, -25), Vector2(-34, 0), Vector2(-30.7, 12), Vector2(-30.6, 21), Vector2(-34, 26.6),
		Vector2(-41, 27.9), Vector2(-54, 22.6), Vector2(-68, 16), Vector2(-77.6, 10.9), Vector2(-83.6, 9.3), Vector2(-88.7, 12.2), Vector2(-90.75, 18), Vector2(-90.75, 27)]
	var heights: Array = []
	for p in points:
		heights.append(0.0)
	# Up the spiral tower: 1 3/4 turns round its core.
	for k in range(0, 22):
		var a := TAU * k / 12.0
		points.append(Vector2(-100, 38) + Vector2(cos(a), sin(a)) * 9.25)
		heights.append(10.0 * a / (TAU * 1.75))
	points.append_array([Vector2(-91, 28.75), Vector2(-80, 28.8), Vector2(-69, 29.2), Vector2(-59, 31.6), Vector2(-51, 36.6), Vector2(-43, 41.4),
		Vector2(-34, 43.8), Vector2(-25, 43.5), Vector2(-17, 39.4), Vector2(-9.6, 33.6), Vector2(-1, 30.7)])
	heights.append_array([10.0, 10.0, 10.0, 10.0, 4.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	return [{
		"id": "stadtrennen", "name": "Stadtrennen", "sort": 25, "laps": 4, "world": TOWN,
		"points": points, "point_heights": heights, "print_points": true,
		"zones": [[0.0, "strasse"], [713.0, "seilbahn"], [750.0, "strasse"]],
		"slide": {"from": 713.0, "to": 750.0, "climb": 6.0, "flat": 3.5, "rise": 1.95, "waves": 3.0, "seconds": 3.8, "view": Vector3(6.0, 4.5, 13.0)},
		"jump": 157.0, "jump_height": 1.2,
		"stars": [[29.0, [-1.8, 0.0, 1.8]], [98.0, [-1.8, 0.0, 1.8]], [164.0, [0.0]], [240.0, [-1.8, 0.0, 1.8]], [340.0, [-1.4, 1.4]],
			[448.0, [-1.8, 0.0, 1.8]], [536.0, [0.0]], [640.0, [-1.8, 0.0, 1.8]], [762.0, [-1.4, 1.4]]],
		"pads": [[9.0, [-1.4, 1.4]], [70.0, [0.0]], [220.0, [0.0]], [300.0, [-1.4, 1.4]], [404.0, [0.0]], [592.0, [0.0]], [650.0, [0.0]]],
		"railed": [[15.0, 45.0], [430.0, 466.0]],
		"flags": [5.0, 58.0, 90.0, 138.0, 268.0, 312.0, 384.0, 420.0, 478.0, 524.0, 784.0],
		"crowd": [
			[24.0, -1.0, 6.4, "penguin", 1.9], [40.0, 1.0, 6.6, "elephant", 3.0], [47.0, -1.0, 6.4, "pig", 1.7], [72.0, -1.0, 6.6, "giraffe", 4.6],
			[76.0, 1.0, 6.4, "monkey", 2.2], [118.0, 1.0, 6.8, "cow", 2.4], [122.0, 1.0, 6.4, "sheep", 1.8], [148.0, -1.0, 7.4, "zebra", 2.6],
			[172.0, -1.0, 7.0, "baby_green", 2.4], [205.0, 1.0, 6.4, "sheep", 1.8], [262.0, -1.0, 6.4, "astronaut", 2.4], [288.0, -1.0, 6.6, "alien_green", 2.2],
			[318.0, -1.0, 6.4, "baby_pink", 2.3], [326.0, -1.0, 6.4, "baby_blue", 2.3], [372.0, 1.0, 7.0, "tricera", 3.2], [398.0, -1.0, 6.4, "hen", 1.8],
			[410.0, 1.0, 6.6, "horse", 2.7], [432.0, -1.0, 6.6, "flamingo", 2.8], [462.0, 1.0, 6.4, "penguin", 2.0], [466.0, 1.0, 6.4, "penguin", 1.6],
			[482.0, -1.0, 7.4, "crocodile", 2.0], [516.0, 1.0, 6.4, "gnome_wave", 2.2], [530.0, -1.0, 6.4, "frog", 1.9], [546.0, 1.0, 6.4, "hedgehog", 1.7],
			[768.0, 1.0, 6.4, "alien_purple", 2.2], [776.0, -1.0, 6.6, "monkey", 2.2], [794.0, 1.0, 6.4, "elephant", 2.8], [802.0, 1.0, 6.4, "penguin", 1.9]],
		"banners": [[64.0, 1.0, 6.4], [126.0, -1.0, 6.6], [205.0, -1.0, 6.4], [352.0, -1.0, 6.4], [495.0, -1.0, 6.4], [560.0, 1.0, 6.4], [770.0, 1.0, 6.4]],
	}, {
		# Through the real living room: past the armchair, round the puzzle mats, through the blanket tent,
		# round the veranda, up the board onto the sofa and off it with a leap.
		"id": "sofasprung", "name": "Sofasprung", "sort": 26, "laps": 6, "world": "res://scenes/worlds/wohnzimmer_offen.tscn",
		"least_gap": 9.0, "fence": 1, "still": ["RobotVacuum"],
		"points": [Vector2(-12.2, 38), Vector2(-11.8, 30), Vector2(-8.0, 22), Vector2(-6.4, 16), Vector2(-9.4, 10.3), Vector2(-17, 8), Vector2(-28, 7.4), Vector2(-35.5, 3),
			Vector2(-38.4, -4.5), Vector2(-35.4, -11.4), Vector2(-28, -13.2), Vector2(-20, -8.4), Vector2(-13, -1.9), Vector2(-5, -0.6), Vector2(0.6, -5.2), Vector2(3, -11.4),
			Vector2(8.6, -15.6), Vector2(12.8, -20.6), Vector2(12.2, -27.6), Vector2(6.2, -32.3), Vector2(-3, -34), Vector2(-14, -35), Vector2(-26, -35.6), Vector2(-35, -38.4),
			Vector2(-39, -45.4), Vector2(-35.4, -52.8), Vector2(-27, -55.6), Vector2(-20, -52.6), Vector2(-12.6, -49.9), Vector2(-3, -49.9), Vector2(8, -50), Vector2(17.6, -50),
			Vector2(24.8, -47.4), Vector2(27.2, -41), Vector2(25.4, -34.6), Vector2(23.3, -28.4), Vector2(23.3, -20), Vector2(23.3, -12), Vector2(23.3, -4), Vector2(22.8, 4.4),
			Vector2(19.8, 12.4), Vector2(16.2, 19.6), Vector2(10.5, 29.5), Vector2(5.4, 41), Vector2(3.5, 51), Vector2(3.4, 59.3), Vector2(1, 65.2), Vector2(-4.9, 67.6),
			Vector2(-10.9, 65.4), Vector2(-13.5, 59.3), Vector2(-13.2, 49)],
		"point_heights": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 3.1, 6.15, 9.2, 12.4, 12.65, 12.65, 8.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "print_points": true,
		"zones": [[0.0, "strasse"], [346.0, "seilbahn"], [376.0, "strasse"]],
		"tape": [[0.0, 292.5], [378.0, 9999.0]],
		"flight": {"from": 346.0, "to": 376.0, "up": 4.5, "seconds": 2.7, "view": Vector3(-7.0, 1.3, 1.6)},
		"jump": 157.0, "jump_height": 1.0,
		"stars": [[14.0, [-1.8, 0.0, 1.8]], [54.0, [-1.4, 1.4]], [96.0, [0.0]], [130.0, [-1.8, 0.0, 1.8]], [164.0, [0.0]], [198.0, [-1.4, 1.4]], [244.0, [-1.8, 0.0, 1.8]],
			[274.0, [-1.4, 1.4]], [312.0, [-1.4, 1.4]], [340.5, [-1.8, 0.0, 1.8]], [392.0, [-1.8, 0.0, 1.8]]],
		"pads": [[6.0, [-1.4, 1.4]], [62.0, [0.0]], [148.0, [0.0]], [236.0, [0.0]], [285.0, [-1.5, 1.5]], [322.0, [0.0]], [384.0, [0.0]]],
		"flags": [10.0, 64.0, 150.0, 180.0, 278.0, 388.0, 430.0],
		"crowd": [
			[22.0, 1.0, 7.0, "penguin", 2.4], [40.0, -1.0, 6.6, "elephant", 3.6], [58.0, 1.0, 6.6, "sheep", 2.2], [88.0, 1.0, 6.4, "monkey", 2.4],
			[112.0, -1.0, 6.4, "zebra", 3.0], [128.0, -1.0, 6.4, "frog", 2.0], [170.0, 1.0, 6.4, "giraffe", 5.2],
			[176.0, -1.0, 6.4, "gnome_wave", 2.6], [208.0, 1.0, 6.4, "flamingo", 3.2], [222.0, 1.0, 6.4, "alien_green", 2.4], [258.0, 1.0, 8.2, "crocodile", 1.9], [240.0, -1.0, 6.4, "baby_pink", 2.6],
			[246.0, -1.0, 6.4, "baby_blue", 2.6], [250.0, 1.0, 6.4, "baby_green", 2.6], [264.0, -1.0, 6.4, "gnome_can", 2.6], [381.0, 1.0, 7.0, "hedgehog", 2.0],
			[396.0, 1.0, 6.4, "cow", 2.8], [409.0, -1.0, 6.4, "pig", 2.0], [423.0, -1.0, 6.4, "hen", 2.0]],
		"banners": [[34.0, -1.0, 7.0], [140.0, -1.0, 6.4], [266.0, -1.0, 6.4], [399.0, 1.0, 7.0]],
	}]

var _world: Node3D
var _waited := 0

var _todo: Array[Dictionary] = []
var _failed := false
var _begun := false

func _process(_delta: float) -> bool:
	if not _begun:
		_begun = true
		var only := ""
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--track="):
				only = arg.substr(8)
		_todo.assign(_races().filter(func(cfg: Dictionary) -> bool: return only == "" or only == cfg["id"]))
	if _world == null and not _todo.is_empty():
		_world = (load(_todo[0]["world"]) as PackedScene).instantiate() as Node3D
		root.add_child(_world)
		if _todo[0]["world"] == TOWN:
			load("res://scripts/explore/town_landmarks.gd").call("build", _world)
		_waited = 0
	return false

## The world has to stand for a few ticks before its floors can be measured.
func _physics_process(_delta: float) -> bool:
	if _world == null:
		return false
	_waited += 1
	if _waited < 4:
		return false
	var err := WorldRace.new().build(_todo.pop_front(), _world)
	_failed = _failed or err != OK
	_world.free()
	_world = null
	if not _todo.is_empty():
		return false
	quit(1 if _failed else 0)
	return true
