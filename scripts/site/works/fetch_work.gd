class_name FetchWork extends SiteWork
## The playground is ready: the toy animals wait all over the site. Drive up, one hops on; drive to the
## playground, it hops off and plays.

const WHO := [["elephant", 2.6, Vector3(-14, 0, 8)], ["penguin", 1.9, Vector3(7, 0, -13)], ["giraffe", 3.0, Vector3(-38, 0, 18)], ["monkey", 2.0, Vector3(15, 0, -8)],
	["fox", 1.8, Vector3(-30, 0, -14)], ["zebra", 2.5, Vector3(6, 0, 27)], ["pig", 1.8, Vector3(40, 0, 8)], ["squirrel", 1.9, Vector3(-9, 0, 34)]]
const NEAR := 4.2

var _toys: Array[RescueActor] = []
var _rides := {}                 ## rig -> toy
var _home := 0

func begin() -> void:
	for spec: Array in WHO:
		var toy := RescueActor.new()
		toy.setup(spec[0], spec[1])
		toy.position = earth.on_ground(spec[2])
		world.add_child(toy)
		toy.dancing = true       # it waves: here!
		_toys.append(toy)
	# Who is there already from the last evening.
	for k in game.kept_count():
		var toy: RescueActor = _toys.pop_front()
		toy.position = _seat(k)
		_home += 1

func count() -> int:
	return _home

func _seat(k: int) -> Vector3:
	return earth.on_ground(SitePlan.SEATS[k])

func while_driving() -> bool:
	return true

func line(rig: SiteRig) -> String:
	return "Jetzt ab zum Spielplatz!" if _rides.has(rig) else phase["line"]

func target(rig: SiteRig) -> Vector3:
	if _rides.has(rig):
		return SitePlan.PLAY
	var from := rig.kart.ground_position()
	var best := Vector3.INF
	var most := INF
	for toy in _toys:
		# Two players look for two different ones.
		var d := toy.position.distance_to(from) + (30.0 if toy.position.distance_to(other(rig)) < toy.position.distance_to(from) else 0.0)
		if d < most:
			most = d
			best = toy.position
	return best

func work(rig: SiteRig, _delta: float) -> void:
	var from := rig.kart.ground_position()
	if _rides.has(rig):
		var toy: RescueActor = _rides[rig]
		toy.global_position = rig.tray_top() + Vector3.DOWN * 0.3
		toy.global_rotation.y = rig.global_rotation.y + PI
		if from.distance_to(SitePlan.PLAY) < SitePlan.PLAY_NEAR and rig.at_it():
			_rides.erase(rig)
			toy.rotation = Vector3(0, toy.rotation.y, 0)
			var tween := toy.hop_to(_seat(_home), 3.5, 1.0)
			tween.tween_callback(func() -> void: toy.dancing = true)
			_home += 1
			rig.did_something()
			rig.say("friend_happy", 0.0)
			world.burst(from + Vector3.UP * 2.0, Color("ffc21e"), 20, 0.2, 7.0)
		return
	if not rig.at_it():
		return
	for toy in _toys:
		if toy.position.distance_to(from) < NEAR:
			_toys.erase(toy)
			toy.stop_dancing()
			_rides[rig] = toy
			rig.did_something()
			rig.say("boing", -2.0)
			return

func progress() -> float:
	return float(_home) / WHO.size()

func is_done() -> bool:
	return _home >= WHO.size()
