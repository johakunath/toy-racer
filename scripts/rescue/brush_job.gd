class_name BrushJob extends RescueJob
## The ambulance's second job: the T-Rex ate too many sweets, now cheeky crumbs sit on his teeth and
## his tooth aches. Each player moves a toothbrush as long as a car left and right; it foams, and the
## crumbs fly off giggling. Then he gargles, spits a fountain, his teeth sparkle and he roars for joy.
## A brush left alone goes on brushing by itself.

enum Part { ACHE, BRUSHING, RINSE, ROAR, DONE }

## Where the crumbs sit on the T-Rex as modelled (tools/make_dinos.py, metres): [place, on the jaw]
const CRUMBS := [
	[Vector3(-1.2, 7.98, 5.75), false], [Vector3(0.05, 8.1, 6.3), false], [Vector3(1.2, 7.98, 5.75), false],
	[Vector3(-0.72, 7.86, 5.85), true], [Vector3(0.78, 7.86, 5.8), true],
]
const HEAD := Vector3(0, 7.6, 1.6)       ## the head's hinge as modelled
const JAW := Vector3(0, 7.75, 2.4)
const OPEN := 0.52                       ## radians the mouth opens
const BOW := 0.2                         ## the head comes down to the brush
const REACH := 2.7
const TURN := 4.4
const NEAR := 0.62                       ## the brush is on a crumb
const SCRUB_SECONDS := 1.15              ## of brushing until a crumb lets go
const BRUSH := 0.72                      ## size of the model
const GARGLE := 2.2
const SPIT := 2.4

class Crumb:
	var node: Node3D
	var left := SCRUB_SECONDS
	var gone := false
	var speed: Vector3

var part := Part.ACHE

var _time := 0.0
var _part_time := 0.0
var _dry := 0.0
var _rex: RescueActor
var _head: Node3D
var _jaw: Node3D
var _arms: Array[Node3D] = []
var _rest := {}                          ## node -> its transform in the model
var _open := 0.12
var _nod := 0.0
var _bandage: Node3D
var _crumbs: Array[Crumb] = []
var _brushes: Array[Node3D] = []
var _aim: Array[Vector3] = []
var _scrub_sound: AudioStreamPlayer
var _foam: Array[MeshInstance3D] = []
var _foam_size: Array[float] = []
var _foam_wait := 0.0
var _babies: Array[RescueActor] = []
var _water := GPUParticles3D.new()
var _bubbles := GPUParticles3D.new()
var _twinkles: Array[Sprite3D] = []

func build() -> void:
	super()
	_rex = actor("trex", mission.caller_height, Vector3.ZERO)
	_rex.breath = 0.5
	_head = _rex.find_child("head", true, false) as Node3D
	_jaw = _rex.find_child("jaw", true, false) as Node3D
	for id: String in ["arm_l", "arm_r"]:
		_arms.append(_rex.find_child(id, true, false) as Node3D)
	for node: Node3D in [_head, _jaw] + _arms:
		_rest[node] = node.transform
	var foot := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 5.0, 8.0)
	foot.shape = box
	foot.position = Vector3(0, 2.5, -1.0)
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	solid.add_child(foot)
	add_child(solid)
	for spec: Array in CRUMBS:
		var crumb := Crumb.new()
		var hinge: Node3D = _jaw if spec[1] else _head
		crumb.node = model("crumb", 0.95, (spec[0] as Vector3) - (JAW if spec[1] else HEAD), hinge)
		_crumbs.append(crumb)
	_bandage = _tie()
	# What he ate, and who worries about him.
	for spec: Array in [["lolly", 1.25, Vector3(7.6, 0, 1.0), -0.3, 0.12], ["lolly", 1.0, Vector3(9.4, 0, 2.2), 0.2, -0.1], ["cupcake", 2.3, Vector3(6.6, 1.05, 4.2), 0.0, 0.0],
			["cupcake", 1.7, Vector3(9.0, 0.78, 4.9), 0.5, 0.0], ["croissant", 2.0, Vector3(11.0, 0.7, 3.2), 0.6, 0.0]]:
		var sweet := model(spec[0], spec[1], spec[2])
		sweet.rotation = Vector3(0, spec[3], spec[4])
	var paste := model("paste", 1.35, Vector3(-7.4, 0, 2.4))
	paste.rotation.y = 0.35
	_babies.append(actor("baby_pink", 2.6, Vector3(-10.4, 0, 4.4), 0.7))
	_babies.append(actor("baby_blue", 2.2, Vector3(-5.6, 0, 5.6), 0.3))
	if not Surf.unseen():
		_build_water()
		_build_twinkles()
	else:
		add_child(_water)
		add_child(_bubbles)

## A white bandage round his cheeks with a bow on top: toothache, as in the picture books.
func _tie() -> Node3D:
	var holder := Node3D.new()
	_head.add_child(holder)
	holder.position = Vector3(0, 8.75, 2.55) - HEAD
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("fff8ee")
	cloth.roughness = 0.9
	var band := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.12
	ring.rings = 40
	ring.ring_segments = 12
	band.mesh = ring
	band.material_override = cloth
	band.rotation.x = PI * 0.5
	band.scale = Vector3(2.02, 2.6, 2.3)
	holder.add_child(band)
	for side: float in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var egg := SphereMesh.new()
		egg.radius = 0.5
		egg.height = 1.0
		ear.mesh = egg
		ear.material_override = cloth
		ear.position = Vector3(side * 0.62, 2.75, 0.0)
		ear.scale = Vector3(1.35, 0.7, 0.5)
		ear.rotation.z = side * 0.55
		holder.add_child(ear)
	return holder

func _build_water() -> void:
	for spec: Array in [[_water, 420, 1.5, 0.22, Color("a8dcff")], [_bubbles, 46, 1.6, 0.3, Color("ffffff")]]:
		var p: GPUParticles3D = spec[0]
		p.amount = spec[1]
		p.lifetime = spec[2]
		p.emitting = false
		var how := ParticleProcessMaterial.new()
		if p == _water:
			how.direction = Vector3(0, 0.55, 1.0)
			how.spread = 9.0
			how.initial_velocity_min = 9.0
			how.initial_velocity_max = 11.5
			how.gravity = Vector3(0, -12.0, 0)
			how.scale_min = 0.5
		else:
			how.direction = Vector3(0, 1, 0.3)
			how.spread = 40.0
			how.initial_velocity_min = 1.5
			how.initial_velocity_max = 3.2
			how.gravity = Vector3(0, 0.6, 0)
			how.scale_min = 0.3
		how.scale_max = 1.3
		how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		how.emission_sphere_radius = 0.5
		p.process_material = how
		var ball := SphereMesh.new()
		ball.radius = spec[3]
		ball.height = float(spec[3]) * 2.0
		ball.radial_segments = 10
		ball.rings = 5
		var look := StandardMaterial3D.new()
		look.albedo_color = Color(spec[4], 0.75 if p == _water else 0.5)
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.roughness = 0.05
		look.rim_enabled = true
		ball.material = look
		p.draw_pass_1 = ball
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 30, 40))
		_head.add_child(p)
		p.position = Vector3(0, 7.7, 5.6) - HEAD

func _build_twinkles() -> void:
	for at: Vector3 in [Vector3(-1.1, 7.9, 6.2), Vector3(0.3, 8.0, 6.9), Vector3(1.2, 7.9, 6.1)]:
		var star := Sprite3D.new()
		star.texture = load("res://assets/fx/sparkle.png")
		star.pixel_size = 2.2 / star.texture.get_width()
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.shaded = false
		star.no_depth_test = true
		star.modulate = Color(1.6, 1.6, 1.5)
		star.position = at - HEAD
		star.visible = false
		_head.add_child(star)
		_twinkles.append(star)

func picture() -> Array[Vector3]:
	return [Vector3(-4.6, 7.4, 17.5), Vector3(-0.6, 6.4, 0.0)]

func parking(index: int, count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, side * 0.8 + PI), Vector3(side * (6.4 if count == 1 else 6.8), 0, 9.6))

func start() -> void:
	super()
	part = Part.BRUSHING
	_part_time = 0.0
	for i in explorers.size():
		explorers[i].kart.visual.scale = Vector3.ONE * 1.6
		var side := 1.0 if i == 0 else -1.0
		var node := model("toothbrush", BRUSH, Vector3.ZERO)
		if i > 0:
			tint_handle(node, explorers[i].color)
		_brushes.append(node)
		_aim.append(Vector3(side * 2.6, 9.0, 9.0))
		node.position = Vector3(side * 6.0, 2.0, 12.0)
	_scrub_sound = AudioStreamPlayer.new()
	var stream := load("res://assets/sfx/brush.wav") as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_scrub_sound.stream = stream
	_scrub_sound.bus = &"Effects"
	_scrub_sound.volume_db = -60.0
	add_child(_scrub_sound)
	_scrub_sound.play()
	stage.open(to_scene(Vector3(0, 7.0, 31)), to_scene(Vector3(0, 5.6, 0)), 40.0)
	stage.move(to_scene(Vector3(0, 6.4, 19.0)), to_scene(Vector3(0, 6.35, 2)), 40.0, 1.8)

## The second player's brush has a handle in his colour (only the handle is red).
func tint_handle(node: Node3D, color: Color) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var look := mi.get_active_material(i) as BaseMaterial3D
			if look and look.albedo_color.r > 0.6 and look.albedo_color.g < 0.3:
				var own := look.duplicate() as BaseMaterial3D
				own.albedo_color = color
				mi.set_surface_override_material(i, own)

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.BRUSHING:
			_tick_brushing(delta)
		Part.RINSE:
			_tick_rinse()
		Part.ROAR:
			if _part_time > 7.0:
				part = Part.DONE
				finished = true

# --- Brushing --------------------------------------------------------------------------------

func _left() -> int:
	return _crumbs.filter(func(c: Crumb) -> bool: return not c.gone).size()

func _spot(crumb: Crumb) -> Vector3:
	return global_transform.affine_inverse() * crumb.node.global_position

## The crumb brush i goes for: the nearest; with two brushes not the one the other is at.
func _goal(i: int) -> Crumb:
	var best: Crumb = null
	var best_d := INF
	for crumb in _crumbs:
		if crumb.gone:
			continue
		var d := absf(_spot(crumb).x - _aim[i].x)
		for other in _aim.size():
			if other != i and _left() > 1 and absf(_spot(crumb).x - _aim[other].x) < d:
				d += 4.0
		if d < best_d:
			best_d = d
			best = crumb
	return best

func _tick_brushing(delta: float) -> void:
	_dry += delta
	var scrubbing := false
	for i in _brushes.size():
		var crumb := _goal(i)
		var aim := _aim[i]
		var goal := _spot(crumb) if crumb else Vector3(aim.x, 6.0, 9.0)
		var moved := helped(i, (goal.x - aim.x) * 2.5, _dry, delta)
		aim.x = clampf(aim.x + moved * TURN * delta, -REACH, REACH)
		var soft := 1.0 - exp(-5.0 * delta)
		aim.y = lerpf(aim.y, goal.y, soft)
		aim.z = lerpf(aim.z, goal.z + 0.62, soft)
		_aim[i] = aim
		var on := crumb != null and absf(goal.x - aim.x) < NEAR and absf(goal.y - aim.y) < 0.5 and _part_time > 1.8
		var side := 1.0 if i == 0 else -1.0
		# On a crumb it goes to and fro by itself, small and quick.
		var rub := sin(_time * 24.0) * (0.24 if on else 0.0)
		var node := _brushes[i]
		node.position = node.position.lerp(aim + Vector3(rub, 0, 0), 1.0 - exp(-20.0 * delta))
		# The handle comes from the player's side: the second brush is turned upside down.
		var tilt := -0.42 + sin(_time * 3.0) * 0.03
		var turn := Basis.from_euler(Vector3(0.12, -0.42, tilt)) if side > 0.0 else Basis.from_euler(Vector3(0.12, 0.42, PI - tilt))
		node.basis = turn * Basis.from_scale(Vector3.ONE * BRUSH)
		if on:
			scrubbing = true
			crumb.left -= delta * (1.0 + 0.4 * absf(moved))
			crumb.node.rotation.z = sin(_time * 30.0) * 0.18
			_add_foam(node.position + Vector3(rub, 0, -0.35), delta)
			if crumb.left <= 0.0:
				_fly_off(crumb)
	_scrub_sound.volume_db = move_toward(_scrub_sound.volume_db, -9.0 if scrubbing else -60.0, delta * (400.0 if scrubbing else 160.0))
	_rex.body.rotation.z = sin(_time * 21.0) * 0.012 if scrubbing else 0.0   # it tickles
	if _left() == 0 and _dry > 0.9:
		part = Part.RINSE
		_part_time = 0.0
		_scrub_sound.stop()
		for i in _brushes.size():
			var away := create_tween()
			away.tween_property(_brushes[i], "position", Vector3(9.0 if i == 0 else -9.0, 1.0, 13.0), 0.7).set_ease(Tween.EASE_IN)
			away.tween_property(_brushes[i], "visible", false, 0.0)
		say("gargle", -3.0)
		stage.move(to_scene(Vector3(0, 7.0, 29)), to_scene(Vector3(0, 6.6, 3)), 42.0, 1.4)

func _fly_off(crumb: Crumb) -> void:
	crumb.gone = true
	_dry = 0.0
	crumb.node.reparent(self, true)
	crumb.speed = Vector3(signf(crumb.node.position.x + 0.01) * randf_range(3.0, 5.0), 9.0, 4.0)
	say("pop", 0.0)
	say("giggle", -3.0, randf_range(1.3, 1.6))

func _add_foam(at: Vector3, delta: float) -> void:
	_foam_wait -= delta
	if _foam_wait > 0.0 or Surf.unseen() or _foam.size() > 110:
		return
	_foam_wait = 0.05
	var blob := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 7
	blob.mesh = ball
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("ffffff") if _foam.size() % 4 else Color("d8f3ff")
	white.roughness = 0.35
	white.rim_enabled = true
	blob.material_override = white
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(blob)
	blob.position = _head.global_transform.affine_inverse() * (global_transform * (at + Vector3(randf_range(-0.75, 0.75), randf_range(-0.5, 0.35), randf_range(-0.35, 0.1))))
	blob.scale = Vector3.ONE * 0.01
	_foam.append(blob)
	_foam_size.append(randf_range(0.16, 0.36))

# --- Gargle, spit, roar ----------------------------------------------------------------------

func _tick_rinse() -> void:
	var spitting := _part_time > GARGLE and _part_time < GARGLE + SPIT
	if spitting and not _water.emitting:
		_water.emitting = true
		say("splash", -3.0, 0.8)
		say("hose", -8.0)
	_bubbles.emitting = _part_time > 0.5 and _part_time < GARGLE
	if _part_time > GARGLE + SPIT:
		_water.emitting = false
		_roar()

func _roar() -> void:
	part = Part.ROAR
	_part_time = 0.0
	say("dino", 2.0, 0.62)
	UiKit.play(self, "fanfare", -5.0)
	var off := create_tween().set_parallel(true)
	off.tween_property(_bandage, "position", _bandage.position + Vector3(2.0, 7.0, 0), 0.9).set_ease(Tween.EASE_OUT)
	off.tween_property(_bandage, "rotation:z", 5.0, 0.9)
	off.chain().tween_property(_bandage, "visible", false, 0.0)
	for baby in _babies:
		baby.dancing = true
	for e in explorers:
		e.kart.honk()
		if e.kart.visual.driver:
			e.kart.visual.driver.set_cheering(true)
	rain_confetti(self, 110)
	stage.move(to_scene(Vector3(0, 6.2, 25)), to_scene(Vector3(0, 6.2, 2)), 42.0, 1.4)

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	# How the head is held, and how wide the mouth is open.
	var nod := sin(_time * 1.5) * 0.04 + 0.1
	var open := 0.06 + 0.05 * absf(sin(_time * 2.1))
	var turn := sin(_time * 1.1) * 0.12
	var quick := 5.0
	match part:
		Part.BRUSHING:
			nod = BOW
			open = OPEN
			turn = 0.0
		Part.RINSE:
			turn = 0.0
			if _part_time < GARGLE:
				nod = -0.62 + sin(_time * 34.0) * 0.03
				open = 0.36
			else:
				nod = 0.02
				open = 0.3
				quick = 12.0
		Part.ROAR, Part.DONE:
			var loud := _part_time < 1.8 and part == Part.ROAR
			nod = -0.28 + sin(_time * 40.0) * 0.02 if loud else 0.02
			open = 0.66 if loud else 0.28
			turn = 0.0
			quick = 9.0
			if part == Part.ROAR and not loud:
				_rex.dancing = true
	var soft := 1.0 - exp(-quick * delta)
	_nod = lerpf(_nod, nod, soft)
	_open = lerpf(_open, open, soft)
	_pose(_head, Vector3(_nod, turn, 0))
	_pose(_jaw, Vector3(_open, 0, 0))
	for k in _arms.size():
		_pose(_arms[k], Vector3(sin(_time * (14.0 if part == Part.ROAR else 2.4) + k * PI) * (0.5 if part == Part.ROAR else 0.12), 0, 0))
	for crumb in _crumbs:
		if not crumb.gone:
			crumb.node.scale = Vector3.ONE * 0.95 * (1.0 + 0.05 * sin(_time * 5.0 + crumb.node.position.x * 3.0))
		elif crumb.node.visible:
			crumb.speed.y -= 16.0 * delta
			crumb.node.position += crumb.speed * delta
			crumb.node.rotation += Vector3(3.0, 0.0, 7.0) * delta
			crumb.node.visible = crumb.node.position.y > -1.0
	var melting := part == Part.RINSE and _part_time > GARGLE or part >= Part.ROAR
	for k in _foam.size():
		var to := 0.0 if melting else _foam_size[k]
		_foam[k].scale = Vector3.ONE * maxf(0.001, move_toward(_foam[k].scale.x, to, delta * 0.7))
	for k in _twinkles.size():
		var t := fposmod(_time * 0.9 + k * 0.37, 1.0)
		_twinkles[k].visible = part >= Part.ROAR
		_twinkles[k].scale = Vector3.ONE * sin(t * PI)
		_twinkles[k].rotation.z = t * 1.5

## Turns a part of the model about its hinge.
func _pose(node: Node3D, angles: Vector3) -> void:
	var rest: Transform3D = _rest[node]
	node.transform = Transform3D(rest.basis * Basis.from_euler(angles), rest.origin)

func leave() -> void:
	super()
	sweep_confetti()
	for blob in _foam:
		blob.queue_free()
	_foam.clear()
	_foam_size.clear()
	for brush in _brushes:
		brush.queue_free()
	_brushes.clear()
	_rex.stop_dancing()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
