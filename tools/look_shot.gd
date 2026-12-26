extends Node
## Pictures of a track or an Entdecken world without driving there: the world is loaded, a few
## karts are set on the road and the camera stands where the chase camera would be. Made for
## judging graphics, also on a PC without a graphics card (a race run renders every frame).
##
##   godot --path . --resolution 1280x720 res://tools/look_shot.tscn -- --track=<id> --at=8,60,140 --out=<folder>
##   ... --world=<id> --cams="x,y,z>x,y,z;..." --out=<folder>      (eye > look at, also for tracks)
##   ... --drawing=0..3    a track painted by nobody (Drawing.sample), instead of --track
##   --fx=2         the first kart is a giant, the second one paints a rainbow
##   --fx=1         the karts show their effects (boost, drift sparks, shield), with bricks on the road
##   --ride=0.2,0.5  the first kart in the track's tube slide, at these shares of the ride
##   --bedtime=1  an Entdecken world after the last find: evening light (the checks' own way takes minutes)
##   --vehicles=zug,kart   the vehicles of the first karts
##   --podium=5     the podium after a race with so many racers (--team=N: the players share place N, --cup=1: trophies)
##   --load=10      no pictures: what the graphics card gets at 10 spots round the track (or at the --cams)
##   --weather=1|2  rain or night (a race's own: needs a track; lanterns and headlights come too)
##   --karts=0      without karts      --frames=N   frames drawn before each picture (default 6)

var _track: Track
var _camera: Camera3D
var _karts: Array[Kart] = []

func _ready() -> void:
	Game.save_enabled = false
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	var out: String = args.get("out", "user://")
	var scene := ""
	var id: String = args.get("track", args.get("world", "kurvenkurs"))
	if args.has("world"):
		scene = (load("res://data/worlds/%s.tres" % id) as WorldDef).scene_path
	else:
		scene = "res://scenes/tracks/%s.tscn" % id
	Atmosphere.weather = int(args.get("weather", "0")) as Atmosphere.Weather
	var world: Node3D
	if args.has("drawing"):
		world = DrawnTrack.build(Drawing.sample(int(args["drawing"])))
	else:
		world = (load(scene) as PackedScene).instantiate() as Node3D
	add_child(world)
	_track = world as Track
	_camera = Camera3D.new()
	_camera.fov = 62.0
	_camera.near = 0.2
	_camera.far = 1500.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.current = true
	var atmosphere := Atmosphere.of(world)
	if atmosphere:
		_camera.add_child(atmosphere.make_camera_weather())
	get_viewport().msaa_3d = Viewport.MSAA_4X
	if _track and args.get("karts", "1") == "1":
		_spawn_karts(args.get("vehicles", ""))
		if args.get("fx", "0") == "1":
			_show_effects()
		add_child(Roadside.new(_track, []))
		if Atmosphere.weather != Atmosphere.Weather.OWN:
			add_child(RaceWeather.new(_track, _karts, {_karts[0]: Game.PLAYER_COLORS[0], _karts[1]: Game.PLAYER_COLORS[1]}))
	if args.get("bedtime", "0") == "1":
		get_tree().call_group(&"bedtime", &"go_to_bed")
		for light: DirectionalLight3D in world.find_children("*", "DirectionalLight3D", true, false):
			light.light_energy *= 0.12
		var env := (world.find_child("Environment", true, false) as WorldEnvironment).environment
		env.ambient_light_energy *= 0.3
		env.background_energy_multiplier *= 0.25
		for light_name in ["LampLight", "BulbLight"]:
			var lamp := world.find_child(light_name, true, false) as OmniLight3D
			if lamp:
				lamp.light_energy = 2.4
		Engine.time_scale = 12.0  # without a graphics card a frame takes seconds
		await get_tree().create_timer(3.5).timeout
		Engine.time_scale = 1.0
	var frames := int(args.get("frames", "6"))
	var shots: Array = []
	if args.has("at") and _track:
		for s in str(args["at"]).split(","):
			shots.append(float(s))
	for cam in str(args.get("cams", "")).split(";", false):
		var ends := cam.split(">")
		shots.append([_vec(ends[0]), _vec(ends[1])])
	for u in str(args.get("ride", "")).split(",", false):
		shots.append("ride" + u)
	if args.has("podium") and _track:
		shots.append(int(args["podium"]))
		_open_podium(int(args["podium"]), int(args.get("team", "0")), args.get("cup", "0") == "1")
	var measure := args.has("load")
	if measure and _track and shots.is_empty():
		for k in int(args["load"]):
			shots.append(_track.length * k / float(args["load"]))
	var most := [0, 0, 0, 0]
	for shot: Variant in shots:
		var label := ""
		if shot is float:
			label = "s%03d" % int(shot)
			_place_karts(shot)
			_chase(shot)
			if args.get("fx", "0") == "2":
				_show_big_items(shot)
		elif shot is int:
			label = "podium"
		elif shot is String:
			label = "ride%02d" % int(float((shot as String).substr(4)) * 100.0)
			_ride(float((shot as String).substr(4)))
		else:
			label = "cam%d" % shots.find(shot)
			_camera.look_at_from_position(shot[0], shot[1], Vector3.UP)
		for i in frames:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if measure:
			var rid := get_viewport().get_viewport_rid()
			for k in 4:
				var type := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE if k < 2 else RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
				var info := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME if k % 2 == 0 else RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
				most[k] = maxi(most[k], RenderingServer.viewport_get_render_info(rid, type, info))
			continue
		var path := "%s/%s_%s.png" % [out, id, label]
		get_viewport().get_texture().get_image().save_png(path)
		print("LOOK SHOT ", path)
	if measure:
		print("LOOK SHOT load %s: worst view %.1f M triangles in %d draw calls, shadows %.1f M in %d" % [id, most[0] / 1e6, most[1], most[2] / 1e6, most[3]])
	Game.quit_clean()

func _open_podium(count: int, team: int, cup: bool) -> void:
	for kart in _karts:
		kart.hide()
	var order: Array[Racer] = []
	for k in count:
		var racer := Racer.new()
		racer.is_human = k == 0 or k == 2 if count > 2 else true
		racer.driver = Game.drivers[(k * 5 + 1) % Game.drivers.size()]
		racer.kart_def = Game.karts[(k * 2) % Game.karts.size()]
		racer.color = Game.PLAYER_COLORS[k % Game.PLAYER_COLORS.size()]
		racer.paint = racer.color
		racer.source = AiSource.new()
		order.append(racer)
	var podium := Podium.new()
	add_child(podium)
	podium.setup(_track, order, team, cup)
	for k in 32:
		podium._process(0.1)
	_camera.fov = podium.fov
	_camera.look_at_from_position(podium.eye, podium.aim, Vector3.UP)

func _vec(text: String) -> Vector3:
	var p := text.split_floats(",")
	return Vector3(p[0], p[1], p[2])

func _spawn_karts(vehicles: String) -> void:
	var wanted: PackedStringArray = vehicles.split(",", false)
	for i in 4:
		var kart := (load("res://scenes/kart.tscn") as PackedScene).instantiate() as Kart
		add_child(kart)
		kart.setup(Game.kart_by_id(wanted[i]) if i < wanted.size() else Game.karts[i % Game.karts.size()], Game.drivers[(i * 3) % Game.drivers.size()], Game.PLAYER_COLORS[i])
		kart.frozen = true
		_karts.append(kart)

func _place_karts(s: float) -> void:
	var spots: Array[Vector2] = [Vector2(0, 0), Vector2(6, -1.7), Vector2(9, 1.4), Vector2(16, -0.4)]
	for i in _karts.size():
		_karts[i].place(_track.transform_at(s + spots[i].x, spots[i].y))

## The spot of ChaseCamera behind a kart at `s` (one player).
func _chase(s: float) -> void:
	var at := _track.transform_at(s)
	var focus := at.origin + Vector3(0, 0.9, 0)
	var ahead := at.basis.z
	_camera.look_at_from_position(focus - ahead * 6.2 + Vector3(0, 1.8, 0), focus + ahead * 2.5, Vector3.UP)

## Boost on the first and fourth kart, drift sparks on the second, the shield on the third.
func _show_effects() -> void:
	for i in 4:
		var brick := Brick.new()
		brick.name = "Brick%d" % i
		add_child(brick)
		brick.global_position = _karts[0].container.global_position + Vector3((i - 1.5) * 0.9, 0.1, 3.5)
	for i in _karts.size():
		var kart := _karts[i]
		var fx := kart.container.get_node("Fx") as KartFx
		fx.demo = ["boost", "drift", "", "boost"][i]
		if fx.demo == "boost":
			kart._flames.emitting = true
		elif fx.demo == "drift":
			kart._set_spark_tier(3)
			kart.trail_left.emitting = true
			kart.trail_right.emitting = true
		else:
			kart._shield.visible = true

## The first kart has eaten well, the one ahead of it paints a rainbow.
func _show_big_items(s: float) -> void:
	_karts[0].giant.left = Giant.SECONDS
	_karts[0].giant._tall = 1.0
	_karts[0].giant.size = Giant.SIZE
	_karts[0].visual.scale = Vector3.ONE * Giant.SIZE
	var rainbow := RainbowRoad.new(_karts[2])
	add_child(rainbow)
	rainbow.tick(1.0)
	for k in 60:
		rainbow.paint(_track.transform_at(s + 9.0 - (59 - k) * 0.75, 1.4 * smoothstep(0.0, 1.0, (k - 20) / 30.0)))
	rainbow.tick(1.5)
	var at := _track.transform_at(s)
	var focus := at.origin + Vector3(0, 1.45, 0)
	_camera.look_at_from_position(focus - at.basis.z * 8.2 + at.basis.x * 0.8 + Vector3(0, 2.7, 0), focus + at.basis.z * 2.5, Vector3.UP)

## The first kart inside the tube slide, seen from where the chase camera watches.
func _ride(u: float) -> void:
	var ride := TubeRide.from_tube(_track.tubes[0])
	_karts[0].set_physics_process(false)
	_karts[0].container.global_transform = ride.pose(u)
	_karts[0].reset_physics_interpolation()
	var view := ride.view(u)
	_camera.look_at_from_position(view[0], view[1], Vector3.UP)
