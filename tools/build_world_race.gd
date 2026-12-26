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
		Vector2(128.2, -37), Vector2(128.6, -54), Vector2(128.8, -68), Vector2(127.4, -78.6), Vector2(120.4, -85.4), Vector2(110, -86.2), Vector2(98, -85.6),
		Vector2(76, -85.3), Vector2(50, -86.4), Vector2(24, -95), Vector2(-14, -99), Vector2(-36, -101.2), Vector2(-47.5, -99),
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
		"flags": [5.0, 58.0, 90.0, 138.0, 268.0, 312.0, 384.0, 420.0, 478.0, 524.0, 784.0],
		"crowd": [
			[24.0, -1.0, 6.4, "penguin", 1.9], [40.0, 1.0, 6.6, "elephant", 3.0], [47.0, -1.0, 6.4, "pig", 1.7], [72.0, -1.0, 6.6, "giraffe", 4.6],
			[76.0, 1.0, 6.4, "monkey", 2.2], [118.0, 1.0, 6.8, "cow", 2.4], [122.0, 1.0, 6.4, "sheep", 1.8], [148.0, -1.0, 7.4, "zebra", 2.6],
			[172.0, -1.0, 7.0, "baby_green", 2.4], [205.0, 1.0, 6.4, "sheep", 1.8], [262.0, -1.0, 6.4, "astronaut", 2.4], [288.0, -1.0, 6.6, "alien_green", 2.2],
			[318.0, -1.0, 6.4, "baby_pink", 2.3], [326.0, -1.0, 6.4, "baby_blue", 2.3], [372.0, 1.0, 7.0, "tricera", 3.2], [398.0, -1.0, 6.4, "hen", 1.8],
			[410.0, 1.0, 6.6, "horse", 2.7], [432.0, -1.0, 6.6, "flamingo", 2.8], [462.0, 1.0, 6.4, "penguin", 2.0], [466.0, 1.0, 6.4, "penguin", 1.6],
			[482.0, -1.0, 6.4, "crocodile", 2.0], [516.0, 1.0, 6.4, "gnome_wave", 2.2], [530.0, -1.0, 6.4, "frog", 1.9], [546.0, 1.0, 6.4, "hedgehog", 1.7],
			[768.0, 1.0, 6.4, "alien_purple", 2.2], [776.0, -1.0, 6.6, "monkey", 2.2], [794.0, 1.0, 6.4, "elephant", 2.8], [802.0, 1.0, 6.4, "penguin", 1.9]],
		"banners": [[64.0, 1.0, 6.4], [126.0, -1.0, 6.6], [205.0, -1.0, 6.4], [352.0, -1.0, 6.4], [495.0, -1.0, 6.4], [560.0, 1.0, 6.4], [770.0, 1.0, 6.4]],
	}]

var _world: Node3D
var _waited := 0

func _process(_delta: float) -> bool:
	if _world == null:
		_world = (load(TOWN) as PackedScene).instantiate() as Node3D
		root.add_child(_world)
		load("res://scripts/explore/town_landmarks.gd").call("build", _world)
		return false
	return false

func _physics_process(_delta: float) -> bool:
	if _world == null:
		return false
	_waited += 1
	if _waited < 4:
		return false
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--track="):
			only = arg.substr(8)
	var err := OK
	for cfg in _races():
		if only == "" or only == cfg["id"]:
			err = WorldRace.new().build(cfg, _world)
	quit(0 if err == OK else 1)
	return true
