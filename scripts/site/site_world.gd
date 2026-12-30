class_name SiteWorld extends Node3D
## The Große Baustelle, built when it starts: the earth in the middle with a fence round it, lawn,
## trees and the toy town's houses behind, the lake's water, the workers. What the projects have put
## up already stands from the beginning (restore).

const TOWN := ["baeckerei", "kindergarten", "pizzeria", "bahnhof", "eisdiele", "polizei", "spielzeugladen", "blumenladen", "feuerwehr", "arzt", "parkhaus", "waschanlage"]
const SWIM := SitePlan.WATER - 0.2   ## the water carries every vehicle at this height

var earth := Earth.new()
var zones := {}
var builds := {}                     ## id -> SiteBuild
var boss: RescueActor
var mole: RescueActor
var guests: Array[RescueActor] = []
var water_full := 0.0                ## 0 .. 1

var _water: MeshInstance3D
var _swim: StaticBody3D
var _swim_shape: CollisionShape3D

func _init() -> void:
	name = "World"
	set_meta("floor_y", 0.0)
	set_meta("room_lo", Vector2(-48, -48))
	set_meta("room_hi", Vector2(48, 48))
	TrackKit.add_atmosphere(self, Atmosphere.Look.SUNNY_DAY, Vector3.ZERO, Vector3(150, 0, 150))
	earth.name = "Earth"
	SitePlan.lay_out(earth)
	zones = SitePlan.zones(earth)
	add_child(earth)
	_add_rim()
	_add_water()
	for id: String in ["lamps", "house", "tower", "bridge", "playground"]:
		var build := SiteBuild.make(id)
		builds[id] = build
		add_child(build)
	var spots := Node3D.new()
	spots.name = "Spots"
	add_child(spots)
	for k in 2:
		var start := Marker3D.new()
		start.name = "Start%d" % k
		start.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-2.2 + k * 4.4, 0.3, 43.0))
		spots.add_child(start)
	boss = _worker("bauarbeiterin", 3.2, Vector3(5.6, 0, 41))
	mole = _worker("mole", 2.7, Vector3(8.4, 0, 40))

func _ready() -> void:
	if not Surf.unseen():
		_add_country()

func _worker(id: String, tall: float, at: Vector3) -> RescueActor:
	var toy := RescueActor.new()
	toy.setup(id, tall)
	toy.position = at
	toy.rotation.y = PI
	add_child(toy)
	return toy

## Walls nobody sees, and the fence everybody sees.
func _add_rim() -> void:
	var body := StaticBody3D.new()
	body.name = "Rim"
	for k in 4:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(98, 14, 2)
		shape.shape = box
		shape.transform = Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3(0, 5, 47.6).rotated(Vector3.UP, k * PI * 0.5))
		body.add_child(shape)
	add_child(body)
	if Surf.unseen():
		return
	var model := (load("res://assets/models/rescue/fence.glb") as PackedScene).instantiate() as Node3D
	ToyLook.apply(model, ToyLook.Kind.KART)
	var part := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = part.mesh
	var each := 24
	many.instance_count = each * 4
	for k in each * 4:
		@warning_ignore("integer_division")
		var side := Basis(Vector3.UP, (k / each) * PI * 0.5)
		many.set_instance_transform(k, Transform3D(side.scaled(Vector3(1.62, 1.5, 1.5)), side * Vector3(-46.0 + (k % each) * 4.0, 0, 47.4)))
	var fence := MultiMeshInstance3D.new()
	fence.name = "Fence"
	fence.multimesh = many
	add_child(fence)
	for k in part.mesh.get_surface_count():
		part.mesh.surface_set_material(k, part.get_active_material(k))
	if part.material_override:
		fence.material_override = part.material_override
	model.free()

func _add_water() -> void:
	_swim = StaticBody3D.new()
	_swim.name = "Ground"
	_swim.add_to_group(OpenMap.DRIVE)
	_swim_shape = CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = SitePlan.LAKE_R - 0.6
	disc.height = 1.0
	_swim_shape.shape = disc
	_swim_shape.disabled = true
	_swim.add_child(_swim_shape)
	_swim.position = SitePlan.LAKE + Vector3.UP * (SWIM - 0.5)
	add_child(_swim)
	if Surf.unseen():
		return
	_water = MeshInstance3D.new()
	_water.name = "Water"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var sides := 64
	for r in rings + 1:
		for s in sides + 1:
			var a := TAU * s / sides
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(1.0 - float(r) / rings, float(s) / sides))
			st.add_vertex(Vector3(cos(a), 0, sin(a)) * SitePlan.LAKE_R * r / rings)
	for r in rings:
		for s in sides:
			var i := r * (sides + 1) + s
			for q: int in [i, i + sides + 1, i + sides + 2, i, i + sides + 2, i + 1]:
				st.add_index(q)
	_water.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/toon_water.gdshader")
	_water.material_override = mat
	_water.position = SitePlan.LAKE
	_water.visible = false
	add_child(_water)

## The lake fills up; when it is full it carries the vehicles.
func set_water(full: float) -> void:
	water_full = clampf(full, 0.0, 1.0)
	if _water:
		_water.visible = water_full > 0.01
		_water.position.y = lerpf(-SitePlan.LAKE_DEEP + 0.05, SitePlan.WATER, water_full)
	_swim_shape.set_deferred("disabled", water_full < 1.0)
	_swim.position.y = lerpf(-SitePlan.LAKE_DEEP - 0.2, SWIM, water_full) - 0.5

## While the water rises, and when it is full, it lifts whoever stands in it.
func carry(kart: Kart) -> void:
	if water_full <= 0.0 or kart.ride:
		return
	var ball := kart.sphere
	var p := ball.global_position
	if Vector2(p.x - SitePlan.LAKE.x, p.z - SitePlan.LAKE.z).length() > SitePlan.LAKE_R - 0.6 or p.y > SitePlan.BRIDGE_HIGH - 0.6:
		return
	var least := _swim.position.y + 0.5 + Kart.BALL * 0.92
	if p.y < least:
		ball.global_position.y = minf(least, p.y + 0.08)
		ball.linear_velocity.y = maxf(0.0, ball.linear_velocity.y)

func over_water(p: Vector3) -> bool:
	return water_full >= 1.0 and Vector2(p.x - SitePlan.LAKE.x, p.z - SitePlan.LAKE.z).length() < SitePlan.LAKE_R - 0.5 and p.y < 0.4

## Lawn, trees and houses outside the fence. Only to look at.
func _add_country() -> void:
	for k in 4:
		var lawn := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(320, 112)
		lawn.mesh = plane
		lawn.material_override = SurfaceLook.lawn()
		lawn.transform = Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3(0, -0.03 - 0.004 * (k % 2), 104).rotated(Vector3.UP, k * PI * 0.5))
		add_child(lawn)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var free: Array[Vector3] = []
	for k in TOWN.size():
		var a := TAU * (k + 0.5) / TOWN.size()
		var out := Vector3(sin(a), 0, cos(a))
		var at := out * (66.0 / maxf(absf(out.x), absf(out.z)))
		var house := (load("res://assets/models/town/%s.glb" % TOWN[k]) as PackedScene).instantiate() as Node3D
		ToyLook.apply(house, ToyLook.Kind.KART)
		house.position = at
		house.rotation.y = atan2(-at.x, -at.z)
		add_child(house)
		free.append(at)
	var trees: Array[Transform3D] = []
	while trees.size() < 130:
		var p := Vector3(rng.randf_range(-105, 105), -0.05, rng.randf_range(-105, 105))
		if maxf(absf(p.x), absf(p.z)) < 53.0 or free.any(func(q: Vector3) -> bool: return q.distance_to(p) < 17.0):
			continue
		trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(7.0, 12.5)), p))
	Foliage.plant(self, trees, [Foliage.Kind.OAK, Foliage.Kind.LINDEN, Foliage.Kind.BIRCH, Foliage.Kind.BLOSSOM], "summer")
	for spec: Array in [["loo", Vector3(-44, 0, 43.5), 2.4, 1.3], ["sitesign", Vector3(-8, 0, 44.5), PI, 1.5], ["container", Vector3(42, 0, 43), PI, 1.2], ["bags", Vector3(-39, 0, 44.5), 0.3, 1.4]]:
		var path := "res://assets/models/rescue/%s.glb" % spec[0]
		var prop := (load(path) as PackedScene).instantiate() as Node3D
		ToyLook.apply(prop, ToyLook.Kind.KART)
		prop.transform = Transform3D(Basis(Vector3.UP, spec[2]).scaled(Vector3.ONE * float(spec[3])), spec[1])
		add_child(prop)

# --- Projects that are done ----------------------------------------------------------------------------

## Everything a finished phase has left behind that is not earth.
func after_phase(phase: Dictionary) -> void:
	match str(phase["work"]):
		"push":
			(zones["road"] as SiteZone).settle(1.0)
		"roll":
			(zones[phase["zone"]] as SiteZone).set_hard(phase["zone"] == "road")
		"pour":
			(zones[phase["zone"]] as SiteZone).set_hard(true)
		"crane":
			(builds[phase["build"]] as SiteBuild).complete()
		"water":
			set_water(1.0)
			if guests.is_empty():
				_add_ducks()

## The earth as a phase leaves it, at once (the checks begin in the middle).
func build_up(phase: Dictionary) -> void:
	match str(phase["work"]):
		"push":
			(zones["road"] as SiteZone).settle(1.0)
		"roll":
			var road := zones[phase["zone"]] as SiteZone
			road.settle(1.0)
			road.cover_all(Earth.Top.ASPHALT)
		"earth":
			var to := zones[phase["to"]] as SiteZone
			var from := zones[phase["pit"] if phase.has("pit") else phase["heap"]] as SiteZone
			var volume := from.above()
			from.settle(1.0)
			if phase.has("until_full"):
				to.settle(1.0)
			elif phase.has("pit") and phase.has("heap"):
				SitePlan._cone(earth, (zones[phase["heap"]] as SiteZone).middle, volume)
			else:
				to.raise(to.middle, 8.0, volume)
		"pour":
			(zones[phase["zone"]] as SiteZone).settle(1.0)
			(zones[phase["zone"]] as SiteZone).cover_all(Earth.Top.ASPHALT)
			(zones[phase["zone"]] as SiteZone).cover_all(Earth.Top.SAND)
		"spread":
			(zones[phase["zone"]] as SiteZone).cover_all(Earth.Top.SAND)

func _add_ducks() -> void:
	for k in 4:
		var duck := RescueActor.new()
		duck.setup("duck_mother" if k == 0 else "duckling", 1.7 if k == 0 else 1.1)
		add_child(duck)
		guests.append(duck)
	set_process(true)

var _time := 0.0

func _process(delta: float) -> void:
	_time += delta
	for k in guests.size():
		var a := _time * 0.22 - k * 0.32
		var out := Vector3(sin(a), 0, cos(a)) * 5.2
		guests[k].position = SitePlan.LAKE + out + Vector3.UP * (SitePlan.WATER - 0.12 + 0.05 * sin(_time * 2.0 + k))
		guests[k].rotation.y = a + PI * 0.5

func burst(at: Vector3, color: Color, count := 14, size := 0.3, speed := 5.0, seconds := 0.9, fall := -14.0) -> void:
	if Surf.unseen():
		return
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.emitting = false
	bits.amount = count
	bits.lifetime = seconds
	bits.explosiveness = 0.95
	bits.direction = Vector3.UP
	bits.spread = 65.0
	bits.initial_velocity_min = speed * 0.5
	bits.initial_velocity_max = speed
	bits.gravity = Vector3(0, fall, 0)
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.2
	bits.mesh = lump_mesh(size, color)
	add_child(bits)
	bits.position = at
	bits.emitting = true
	get_tree().create_timer(seconds + 0.3, false).timeout.connect(bits.queue_free)

static var _lumps := {}

static func lump_mesh(size: float, color: Color) -> SphereMesh:
	var key := "%.2f%s" % [size, color.to_html()]
	if not _lumps.has(key):
		var ball := SphereMesh.new()
		ball.radius = size
		ball.height = size * 1.7
		ball.radial_segments = 12
		ball.rings = 6
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		ball.material = mat
		_lumps[key] = ball
	return _lumps[key]
