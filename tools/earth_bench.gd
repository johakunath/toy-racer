extends Node
## The first question of the Baustelle: does earth that changes shape hold up while two players drive
## on it in split screen? Two karts mash keys on a bumpy field while a scoop is dug and a heap tipped
## near each of them ten times a second.
##
##   godot [--headless] --path . --fixed-fps 60 res://tools/earth_bench.tscn -- --smoke --seconds=30
##   windowed: --disable-vsync and -- --smoke --windowed --perf=1 --seconds=20 [--shot=<png>] [--still=1]

const KART := preload("res://scenes/kart.tscn")

var earth := Earth.new()
var world := Node3D.new()
var karts: Array[Kart] = []
var assists: Array[OpenAssist] = []
var sources: Array[InputSource] = []
var time := 0.0
var wait := 0.0
var resets := 0
var worst_sink := 0.0
var flights := 0
var frames: Array[float] = []
var shot := false

func _ready() -> void:
	add_child(world)
	world.set_meta("floor_y", 0.0)
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.03
	for iz in Earth.N:
		for ix in Earth.N:
			var i := earth.index(ix, iz)
			earth.h[i] = noise.get_noise_2d(ix, iz) * 1.6
			earth.set_top(i, Earth.Top.GRASS, 1.0 if noise.get_noise_2d(ix + 500, iz) > 0.1 else 0.0)
	world.add_child(earth)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-42, 35, 0)
	world.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8fd0ff")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("cfe4ff")
	env.environment.ambient_light_energy = 0.6
	world.add_child(env)
	for k in 4:
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(96, 12, 2)
		shape.shape = box
		wall.add_child(shape)
		wall.position = Vector3(0, 0, 47).rotated(Vector3.UP, k * PI / 2)
		wall.rotation.y = k * PI / 2
		world.add_child(wall)
	var row := SplitScreen.make_row(self)
	for i in 2:
		var kart := KART.instantiate() as Kart
		world.add_child(kart)
		kart.setup(Game.karts[0], Game.drivers[i * 2], Game.PLAYER_COLORS[i])
		kart.class_factor = Game.SPEED_FACTOR[Game.speed_class] * Game.OPEN_SPEED
		kart.stand_in(world)
		kart.place(Transform3D(Basis(Vector3.UP, i * PI), earth.on_ground(Vector3(i * 10 - 5, 0, 0))))
		kart.frozen = false
		karts.append(kart)
		var assist := OpenAssist.new()
		assist.kid = true
		assists.append(assist)
		sources.append(TestSource.new("random", i))
		SplitScreen.add_screen(row, kart, i, true, true, world)
	SplitScreen.cheaper_shadows(world)

func _physics_process(delta: float) -> void:
	time += delta
	wait -= delta
	for i in 2:
		karts[i].intent.copy_from(assists[i].apply(sources[i].read(0), karts[i], delta))
		if assists[i].wants_reset:
			resets += 1
			assists[i].clear()
			karts[i].place(Transform3D(Basis.IDENTITY, earth.on_ground(Vector3.ZERO)))
		earth.carry(karts[i])
		var gap := karts[i].sphere.global_position.y - 0.5 - earth.height_at(karts[i].sphere.global_position)
		worst_sink = minf(worst_sink, gap)
		if gap > 1.5:
			flights += 1
	if wait <= 0.0 and not Game.smoke_args.has("still"):
		wait = 0.1
		for i in 2:
			var a := randf() * TAU
			var to := karts[i].ground_position() + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, 9.0)
			if randf() < 0.55:
				earth.dig(to, 2.1, 0.8)
			else:
				earth.heap(to, 2.4, 5.0)
	if time > float(Game.smoke_args.get("seconds", "30")):
		set_physics_process(false)
		_report()

func _process(delta: float) -> void:
	frames.append(delta)
	if Game.smoke_args.has("shot") and not shot and time > 12.0:
		shot = true
		get_viewport().get_texture().get_image().save_png(str(Game.smoke_args["shot"]))

func _report() -> void:
	print("BENCH moved=%.0f m3 resets=%d deepest_sink=%.2f high_flights=%d backups=%d escapes=%d" % [earth.moved, resets, worst_sink, flights, assists[0].backups + assists[1].backups, assists[0].escapes + assists[1].escapes])
	# What each part costs.
	var t := Time.get_ticks_usec()
	for k in 50:
		earth._flush_body()
	print("BENCH new collision shape: %.2f ms" % ((Time.get_ticks_usec() - t) / 50000.0))
	t = Time.get_ticks_usec()
	for k in 200:
		earth.dig(Vector3(randf_range(-30, 30), 0, randf_range(-30, 30)), 2.1, 0.8)
	print("BENCH one scoop: %.3f ms" % ((Time.get_ticks_usec() - t) / 200000.0))
	earth._sliding = Rect2i(1, 1, Earth.N - 2, Earth.N - 2)
	t = Time.get_ticks_usec()
	for k in 60:
		earth._slide()
	print("BENCH sliding, one tick: %.3f ms" % ((Time.get_ticks_usec() - t) / 60000.0))
	RaceSmoke.print_perf(frames, get_window().size, 2)
	Game.quit_clean(0)
