class_name OpenWeather extends Node3D
## Rain and night in the open worlds (Entdecken, Verstecken, Sandkasten): what comes on top of the
## light and the sky (Atmosphere). At night paper lanterns stand along the walls and hedges, a
## bigger one beside every friend, the karts have headlights, and what else glows in the evening is
## lit from the start (group "bedtime", evening_falls). Only for the eye and the ear, no colliders.
## The Kinderzimmer has its own light switch (WorldDef.own_night): there the lamp is just off.

const GAP := 15.0              ## metres between two lanterns
const MOST := 40               ## and the town's street lamps
const CLEAR := 7.0             ## metres kept free round things, friends, starts and parking places
const HEADROOM := 1.7          ## metres free above the stick
const DUSK := 0.42             ## bedtime at night: what is left of the moonlight (day: Explore)

var lanterns := 0              ## for the checks

var _game: Explore
var _world: Node3D
var _night := false
var _headlights: Headlights
var _glows := {}               ## Explorer -> OmniLight3D

func _init(game: Explore) -> void:
	name = "OpenWeather"
	_game = game
	_world = game.world

func _ready() -> void:
	add_to_group(&"bedtime")
	set_process(false)
	set_physics_process(false)
	var air := _world.get_node_or_null("Atmosphere") as Atmosphere
	if air == null:
		return
	if Atmosphere.weather == Atmosphere.Weather.RAIN and air.falls() == WeatherFall.Kind.RAIN:
		RaceWeather.loop_sound(self, "rain", -13.0)
	_night = Atmosphere.weather == Atmosphere.Weather.NIGHT
	if not _night:
		return
	if air.outdoors():
		RaceWeather.loop_sound(self, "crickets", -21.0)
	_headlights = Headlights.new()
	add_child(_headlights)
	get_tree().call_group(&"bedtime", &"evening_falls")
	for title: String in ["LampLight", "BulbLight"]:
		var lamp := _world.find_child(title, true, false) as OmniLight3D
		if lamp:
			lamp.light_energy = 2.0
	set_process(true)
	set_physics_process(true)

## Headlights, and the player's colour under his kart.
func _process(_delta: float) -> void:
	var karts: Array[Kart] = []
	for e in _game.explorers:
		karts.append(e.kart)
		if not _glows.has(e):
			var glow := OmniLight3D.new()
			glow.light_energy = 0.9
			glow.omni_range = 2.8
			glow.light_specular = 0.2
			add_child(glow)
			_glows[e] = glow
		var under := _glows[e] as OmniLight3D
		under.light_color = e.color
		under.visible = e.kart.visual.visible
		under.global_position = e.kart.ground_position() + Vector3(0, 0.7, 0) - e.kart.forward() * 0.9
	_headlights.follow(karts)

## Once the map is known: the lanterns.
func _physics_process(_delta: float) -> void:
	if _game.map.is_ready():
		set_physics_process(false)
		_hang(_game.map, _game.no_lantern_spots())

## Lanterns beside every friend, and where something stands beside free ground.
func _hang(map: OpenMap, keep_free: Array[Vector3]) -> void:
	var space := get_world_3d().direct_space_state
	var spots: Array[Array] = []
	for k in 6:
		spots.append([])
	var taken: Array[Vector3] = []
	for lamp in get_tree().get_nodes_in_group(&"street_lamp"):
		taken.append((lamp as Node3D).global_position * Vector3(1, 0, 1))
	var most := taken.size() + MOST
	for friend: ToyFriend in _game.friends.values():   # so he is seen from far away
		if not friend.visible:
			continue
		var at := friend.global_transform
		for side: float in [1.0, -1.0]:
			var spot := _stand(space, at.origin + at.basis.x.normalized() * side * 3.2 + at.basis.z.normalized() * 0.6)
			if spot != Vector3.INF:
				_put(spots, taken, spot, at.basis.z)
				break
	var cells := range(map.blocked.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var other: int = cells[i]
		cells[i] = cells[j]
		cells[j] = other
	for i: int in cells:
		if taken.size() >= most:
			break
		if not map.is_free(i):
			continue
		var here := map.center(i)
		if taken.any(func(p: Vector3) -> bool: return p.distance_to(here) < GAP) or keep_free.any(func(p: Vector3) -> bool: return p.distance_to(here) < CLEAR):
			continue
		for way: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
			var beside := map.cell_at(here + way * OpenMap.CELL + Vector3(0, 0.5, 0))
			if beside < 0 or map.is_free(beside) or not map.is_free(map.cell_at(here - way * OpenMap.CELL + Vector3(0, 0.5, 0))):
				continue
			var spot := _stand(space, here + way * OpenMap.CELL * 0.85)
			if spot != Vector3.INF and absf(spot.y - here.y) < 0.6:
				_put(spots, taken, spot, -way)
				break
	lanterns = RaceWeather.hang_up(self, spots)

func _put(spots: Array[Array], taken: Array[Vector3], at: Vector3, face: Vector3) -> void:
	var kind := taken.size() % 6
	taken.append(at)
	spots[kind].append(Transform3D(Basis.looking_at(-Vector3(face.x, 0, face.z).normalized(), Vector3.UP), at))
	RaceWeather.lantern_light(self, at + Vector3(face.x, 0, face.z).normalized() * 0.9 + Vector3(0, RaceWeather.STICK + 0.4, 0), kind)

## A lantern can stand here: solid ground, nothing in its place and nothing over it. INF if not.
func _stand(space: PhysicsDirectSpaceState3D, at: Vector3) -> Vector3:
	var down := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at - Vector3(0, 1.0, 0), 1)
	var ground := space.intersect_ray(down)
	if ground.is_empty() or (ground["normal"] as Vector3).y < 0.85 or (ground["collider"] as Node).is_in_group(OpenMap.NO_DRIVE):
		return Vector3.INF
	var foot: Vector3 = ground["position"]
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = ball
	room.collision_mask = 1
	for high: float in [0.6, RaceWeather.STICK * 0.6, RaceWeather.STICK + 0.55]:
		room.transform = Transform3D(Basis.IDENTITY, foot + Vector3(0, high, 0))
		if not space.intersect_shape(room, 1).is_empty():
			return Vector3.INF
	var up := PhysicsRayQueryParameters3D.create(foot + Vector3(0, 0.5, 0), foot + Vector3(0, RaceWeather.STICK + HEADROOM, 0), 1)
	return foot if space.intersect_ray(up).is_empty() else Vector3.INF

## For the checks: are there lanterns at night? True when it is not night here.
static func lit(game: Explore) -> bool:
	var weather := game.world.get_node_or_null("OpenWeather") as OpenWeather
	if weather == null or not weather._night:
		return true
	print("SMOKE   lanterns=%d" % weather.lanterns)
	return weather.lanterns >= 8

## Bedtime: the headlights go out, the lanterns stay.
func go_to_bed() -> void:
	if _headlights:
		create_tween().tween_property(_headlights, "strength", 0.0, 2.0)
