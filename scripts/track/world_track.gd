class_name WorldTrack extends Track
## A race through an open world (Stadtrennen: Spielzeugstadt). The world is the child "World", the
## very scene that Entdecken drives in; here it gets ready for a race: its own turbo arrows go, the
## fence of toy bricks is put up, and what tools/world_race.gd added is dressed like the world.

## The fence: where each brick stands and how it is turned.
@export var fence := PackedVector3Array()
@export var fence_turns := PackedFloat32Array()
@export var fence_look := 0       ## 0: red and white toy bricks, 1: wooden building blocks
## Things of the world that go in circles, and stay in the middle of them during the race.
@export var still := PackedStringArray()
## Who watches from the pavement: x, y, z and the turn; and the toy with its height ("penguin:2.4").
@export var crowd := PackedVector4Array()
@export var crowd_who := PackedStringArray()

const FENCE_COLORS: Array[Color] = [Color("e3241b"), Color("f4f6fb")]
const BLOCK_COLORS: Array[Color] = [Color("e8c48c"), Color("e8503c"), Color("e8c48c"), Color("3f8fe0"), Color("e8c48c"), Color("f5c332"), Color("e8c48c"), Color("4db35a")]
const CHUNK := 48                  ## bricks drawn together

## Before the world wakes up: what stands on its pavements where the race cuts a corner is put away.
func _enter_tree() -> void:
	for title in still:
		var thing := get_node("World").find_child(title, true, false) as ToyMotion
		if thing:
			thing.radius = 0.0
	var life := get_node_or_null("World/QuartersLife")
	if life == null or not "stand_places" in life:
		return
	var line := (get_node("RacingLine") as Path3D).curve
	var places: Array[Transform3D] = []
	var kinds := PackedByteArray()
	for k in life.stand_places.size():
		var at: Vector3 = life.stand_places[k].origin
		var near := line.get_closest_point(at)
		if absf(near.y - at.y) > 3.0 or Vector2(near.x - at.x, near.z - at.z).length() > half_width + 0.7:
			places.append(life.stand_places[k])
			kinds.append(life.stand_kinds[k])
	life.stand_places.assign(places)
	life.stand_kinds = kinds

func _ready() -> void:
	super()
	var world := get_node("World") as Node3D
	var arrows := world.get_node_or_null("BoostPads")
	if arrows:
		arrows.queue_free()   # they point any way round
	if world.scene_file_path.ends_with("spielzeugstadt.tscn"):
		TownLandmarks.build(world)
	if Surf.unseen():
		return
	SurfaceLook.dress_course(self)
	SurfaceLook.dress_things(get_node("Extras"))
	_put_up_fence()
	add_child(StreetCrowd.new(self, crowd, crowd_who))
	if Atmosphere.weather == Atmosphere.Weather.NIGHT:
		var life := world.get_node_or_null("QuartersLife")
		if life:
			life.evening_falls()
		get_tree().call_group(&"bedtime", &"evening_falls")

func _put_up_fence() -> void:
	var parts := ToyParts.new(0.3, 0.6)
	parts.box(Vector3(0, 0.31, 0), Vector3(0.5, 0.62, 1.44), Color.WHITE)
	var colors := BLOCK_COLORS if fence_look == 1 else FENCE_COLORS
	if fence_look == 0:
		for z: float in [-0.36, 0.36]:
			parts.cylinder(Vector3(0, 0.68, z), 0.19, 0.19, 0.14, Color.WHITE, Basis.IDENTITY, 14)
	var brick := parts.mesh()
	for c in colors.size():
		var mat := SurfaceLook.toy(ToyParts.material(Surf.of(colors[c], Surf.WOOD_Z), 0.6) if fence_look == 1 else ToyParts.material(colors[c], 0.3, 0.6))
		for from in range(0, fence.size(), CHUNK * 2):
			var some: Array[int] = []
			for k in range(from, mini(from + CHUNK * 2, fence.size())):
				if k % colors.size() == c:
					some.append(k)
			if some.is_empty():
				continue
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = brick
			many.instance_count = some.size()
			for k in some.size():
				many.set_instance_transform(k, Transform3D(Basis(Vector3.UP, fence_turns[some[k]]), fence[some[k]]))
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.material_override = mat
			add_child(node)
