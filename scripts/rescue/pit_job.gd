class_name PitJob extends DigJob
## The building site's first job: the digger digs the pit for the house, heap by heap (DigJob: left
## and right swing the arm, scooping and tipping go by themselves). Under the last heap somebody lies
## and snores: a mole. Every key press honks; at the fifth he jumps up, a helmet falls on his head,
## and from now on he is the foreman of the site.

const HONKS := 5
const HONK_EVERY := 1.15         ## by itself
const BED := Vector3(0, 0.14, -0.7)
## [where, size, turn]: the heaps of earth in the pit.
const HEAPS := [[Vector3(-4.0, 0.1, 2.3), 1.0, 0.3], [Vector3(-1.35, 0.1, 2.6), 1.05, 1.4], [Vector3(1.35, 0.1, 2.55), 0.95, 2.2], [Vector3(4.0, 0.1, 2.3), 1.05, 3.1],
	[Vector3(-2.7, 0.1, -0.2), 1.1, 0.9], [Vector3(2.7, 0.1, -0.2), 1.0, 1.9], [Vector3(0, 0.1, -0.5), 1.2, 2.7]]

var _site: BuildingSite
var _woken := 0
var _wait := 0.0
var _snore: Label3D
var _helmet: Node3D

func build() -> void:
	steer.clear()
	_site = BuildingSite.of(get_parent(), mission.scene_transform())
	for k in HEAPS.size():
		var spec: Array = HEAPS[k]
		_lay(_earth(k, spec[1], spec[0]), spec[1], spec[2])
	_mother = _site.mole
	_helmet = _site.mole.find_child("helmet", true, false) as Node3D
	_snore = Label3D.new()
	_snore.text = "Z z z"
	_snore.font_size = 150
	_snore.pixel_size = 0.012
	_snore.outline_size = 26
	_snore.outline_modulate = Color("23263a")
	_snore.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_snore.hide()
	add_child(_snore)

## A heap of earth with grass on top, about as big as a rock of that size.
func _earth(k: int, size: float, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var parts := ToyParts.new(0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + k
	var soils := [Surf.of(Color("8d6237"), Surf.SOIL), Surf.of(Color("7a522d"), Surf.SOIL), Surf.of(Color("9c7044"), Surf.SOIL)]
	for q in 9:
		var a := TAU * q / 9.0
		var r := rng.randf_range(0.5, 0.72)
		parts.ball(Vector3(cos(a) * 0.72, r * 0.62, sin(a) * 0.62) * size, Vector3(r, r * 0.85, r) * size, soils[q % 3], Basis(Vector3.UP, a), 2)
	parts.ball(Vector3(0, 0.85, 0) * size, Vector3(0.95, 0.75, 0.85) * size, soils[0], Basis.IDENTITY, 2)
	parts.ball(Vector3(0.05, 1.32, 0) * size, Vector3(0.78, 0.3, 0.7) * size, Surf.of(Color("5fb234"), Surf.LEAVES), Basis.IDENTITY, 2)
	for q in 3:
		parts.ball(Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.4, 0.9), 0.75) * size, Vector3.ONE * 0.14 * size, Surf.of(Color("c9c2b4"), Surf.ROCK))
	node.add_child(parts.build())
	SurfaceLook.dress_things(node)
	return node

func alarm() -> void:
	_site.become(BuildingSite.Stage.EARTH)
	_site.mole.hide()

func picture() -> Array[Vector3]:
	return [Vector3(-6.5, 5.4, 17.0), Vector3(-1.8, 1.4, 0)]

func parking(index: int, count: int) -> Transform3D:
	var x := 0.0 if count == 1 else (-3.1 if index == 0 else 3.1)
	return Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, 8.4))

func start() -> void:
	super()
	var mole := _site.mole
	mole.position = BED
	mole.rotation.y = PI * 0.5
	mole.body.rotation.x = -PI * 0.5
	mole.breath = 2.5
	mole.hide()
	_helmet.hide()

func tick(delta: float) -> void:
	if part == Part.DIG and _rocks[HEAPS.size() - 1].taken:
		_site.mole.show()
	super(delta)

func _show_find() -> void:
	var x := -4.2 if _diggers.size() == 1 else 0.0
	stage.move(to_scene(Vector3(x, 6.4, 11.2)), to_scene(Vector3(-0.6, 0.8, -0.6)), 46.0, 1.5)
	_snore.show()

## Honk, honk: he turns over, he scratches himself, he sits up.
func _tick_egg(delta: float) -> void:
	var mole := _site.mole
	_snore.position = BED + Vector3(-2.2 + sin(_time * 1.7) * 0.25, 1.5 + fposmod(_time * 0.7, 1.4), 0)
	_snore.modulate.a = 1.0 - smoothstep(0.9, 1.4, fposmod(_time * 0.7, 1.4))
	_snore.outline_modulate.a = _snore.modulate.a
	if _part_time < 1.4:
		return
	_wait += delta
	if not press(_was) and _wait < HONK_EVERY or _wait < 0.25:
		return
	_wait = 0.0
	_woken += 1
	for e in explorers:
		e.kart.honk()
	if _woken >= HONKS:
		_hatch()
		return
	mole.wiggle(0.5)
	var roll_over := mole.create_tween()
	roll_over.tween_property(mole.body, "rotation:x", -PI * 0.5 + (0.4 if _woken % 2 else -0.25), 0.25)
	if _woken == 3:
		say("yawn" if ResourceLoader.exists("res://assets/sfx/yawn.wav") else "sleepy", -6.0, 1.2)

func _hatch() -> void:
	part = Part.HATCH
	_part_time = 0.0
	_snore.hide()
	var mole := _site.mole
	mole.breath = 1.0
	say("boing", 0.0, 1.0)
	say("giggle", -6.0, 0.7)
	burst(BED + Vector3(0, 0.6, 0), Color("8d6237"), 22, 0.22, 6.5, 0.9)
	mole.body.rotation.x = 0.0
	mole.rotation.y = -0.25 if _diggers.size() == 1 else 0.0
	mole.hop_to(Vector3(-0.4, 0.1, 0.4), 3.2, 0.8, false)
	# The helmet comes from above, and sits.
	var home := _helmet.position
	var fall := _helmet.create_tween()
	fall.tween_interval(1.35)
	fall.tween_callback(func() -> void:
		_helmet.show()
		say("whistle", -14.0, 0.6))
	fall.tween_method(func(s: float) -> void: _helmet.position = home + Vector3(0, 9.0 * (1.0 - s * s), 0), 0.0, 1.0, 0.7)
	fall.tween_callback(func() -> void:
		say("click", 2.0, 0.8)
		say("friend_happy", -4.0, 0.85)
		mole.wiggle(0.7))
	fall.tween_interval(0.7)
	fall.tween_callback(func() -> void:
		_site.cheer(true)
		UiKit.play(self, "fanfare", -4.0)
		rain_confetti(self)
		for e in explorers:
			e.kart.honk())
	for twin in _doubles:
		if twin.driver:
			twin.driver.set_cheering(true)

func leave() -> void:
	super()
	_site.cheer(false)
	_site.become(BuildingSite.Stage.PIT)
	_site.mole.position = Vector3(-8.6, 0, 2.4)
	_site.mole.rotation.y = 0.5
