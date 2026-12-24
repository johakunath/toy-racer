class_name SearchJob extends RescueJob
## The police car's job: a teddy is lost, and only his paw prints are left. They lead to barrels,
## boxes and bushes. Each player slides a big magnifying glass left and right; what lies under it
## gets bigger, shakes, and somebody peeps out: a frog, a hedgehog, a duckling. The teddy is always
## in the last one, fast asleep. Without a key the glass goes to the next hiding place by itself.

enum Part { SEARCH, WAKE, HUG, DONE }

## Where the lost one sleeps in there: in the open barrel, trunk and box his paws lie over the rim.
const SLEEPS := {"hide_bucket": Vector3(0, 0.1, 0.3), "hide_barrel": Vector3(0, 1.75, 0.1), "hide_log": Vector3(0, 1.45, 0.1), "hide_box": Vector3(0, 1.0, -0.1)}
const KINDS_OF := ["hide_barrel", "hide_bush", "hide_box", "hide_log", "hide_bucket", "hide_bush", "hide_barrel"]
const GUESTS := [["frog", 1.5, "boing", 1.5], ["hedgehog", 1.4, "giggle", 1.4], ["duckling", 1.5, "quack", 1.35], ["pig", 2.0, "oink", 1.2],
	["hen", 1.9, "cluck", 1.1], ["sheep", 2.1, "baa", 1.2]]
const REACH := 11.5              ## the glass goes this far to each side
const SPEED := 9.0
const LOOK := 1.35               ## seconds of looking until somebody comes out
const NEAR := 1.5
const GLASS_Z := 3.6
const GLASS_Y := 3.1

class Hide:
	var node: Node3D
	var lid: Node3D
	var at := Vector3.ZERO
	var yaw := 0.0
	var seen := 0.0
	var open := -1.0             ## seconds since it opened, below 0 = still shut
	var guest: RescueActor

class Glass:
	var node: Node3D
	var x := 0.0
	var speed := 0.0
	var dry := 0.0

var part := Part.SEARCH
var found := 0

var _time := 0.0
var _part_time := 0.0
var _hides: Array[Hide] = []
var _glasses: Array[Glass] = []
var _child: RescueActor
var _teddy: RescueActor
var _last: Hide
var _guests: Array[RescueActor] = []
var _prints: Array[MeshInstance3D] = []
var _tick := 0.0

func build() -> void:
	super()
	_child = actor(mission.caller, mission.caller_height, Vector3(-10.4, 0, 5.4), 0.6)
	_place_hides(5)
	_paw_prints()

func _place_hides(count: int) -> void:
	for hide in _hides:
		hide.node.queue_free()
	_hides.clear()
	for k in count:
		var hide := Hide.new()
		var u := float(k) / (count - 1) * 2.0 - 1.0
		hide.at = Vector3(u * (8.8 if count == 5 else 10.2), 0, -0.6 - (1.0 - u * u) * 1.6 + (0.9 if k % 2 else 0.0))
		hide.yaw = -u * 0.35
		hide.node = model(KINDS_OF[k], 1.15, hide.at)
		hide.node.rotation.y = hide.yaw
		hide.lid = hide.node.find_child("lid", true, false) as Node3D
		_hides.append(hide)

## Dark paw prints from the street to the hiding places and all about between them.
func _paw_prints() -> void:
	var paw := ToyParts.new(0.9)
	var dark := Color("6b4a2c")
	paw.ball(Vector3(0, 0.03, 0), Vector3(0.24, 0.03, 0.2), dark)
	for k in 4:
		var a := (k - 1.5) * 0.52
		paw.ball(Vector3(sin(a) * 0.36, 0.03, cos(a) * 0.36), Vector3(0.095, 0.03, 0.115), dark)
	var mesh := paw.build().mesh
	var curve := Curve3D.new()
	for p: Vector3 in [Vector3(-9.0, 0, 8.6), Vector3(-6.4, 0, 3.0), Vector3(-2.6, 0, 1.6), Vector3(0.4, 0, 3.4), Vector3(4.4, 0, 1.4), Vector3(8.8, 0, 3.0)]:
		curve.add_point(p, Vector3(-1.4, 0, 0.3), Vector3(1.4, 0, -0.3))
	var long := curve.get_baked_length()
	var n := int(long / 0.85)
	for k in n:
		var at := curve.sample_baked(k * 0.85)
		var way := (curve.sample_baked(minf(k * 0.85 + 0.2, long)) - at).normalized()
		var side := way.cross(Vector3.UP) * (0.3 if k % 2 else -0.3)
		var mark := MeshInstance3D.new()
		mark.mesh = mesh
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at + side + Vector3(0, 0.05, 0))
		add_child(mark)
		_prints.append(mark)

func picture() -> Array[Vector3]:
	return [Vector3(-9.0, 4.6, 14.0), Vector3(-6.4, 1.7, 1.6)]

func parking(index: int, count: int) -> Transform3D:
	var side := -1.0 if index == 0 else 1.0
	return Transform3D(Basis(Vector3.UP, PI - side * 0.7), Vector3(side * 12.6, 0, 8.4) if count > 1 else Vector3(12.0, 0, 8.6))

func start() -> void:
	super()
	_part_time = 0.0
	if explorers.size() > 1:
		_place_hides(7)
	for i in explorers.size():
		explorers[i].kart.visual.scale = Vector3.ONE * 2.2
		var glass := Glass.new()
		glass.node = model("magnifier", 1.0)
		var disc := MeshInstance3D.new()
		var pane := SphereMesh.new()
		pane.radius = 1.52
		pane.height = 0.5
		var look := StandardMaterial3D.new()
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.albedo_color = Color(0.75, 0.93, 1.0, 0.16)
		look.roughness = 0.04
		look.metallic_specular = 0.9
		pane.material = look
		disc.mesh = pane
		disc.rotation.x = PI * 0.5
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.node.add_child(disc)
		# A band in the player's colour round the handle.
		var band := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.36
		tube.bottom_radius = 0.33
		tube.height = 0.9
		var paint := StandardMaterial3D.new()
		paint.albedo_color = explorers[i].color
		paint.roughness = 0.3
		tube.material = paint
		band.mesh = tube
		var d := Vector3(0.62, -0.78, 0).normalized()
		band.transform = Transform3D(Basis(Vector3.BACK, Vector3.DOWN.signed_angle_to(d, Vector3.BACK)), d * 3.3)
		glass.node.add_child(band)
		glass.x = 0.0 if explorers.size() == 1 else (-5.0 if i == 0 else 5.0)
		_glasses.append(glass)
	stage.open(to_scene(Vector3(0, 8.4, 23)), to_scene(Vector3(0, 2.0, 0)), 42.0)
	stage.move(to_scene(Vector3(0, 6.6, 18.6 if explorers.size() == 1 else 20.5)), to_scene(Vector3(0, 1.9, 0.4)), 42.0, 1.6)

func tick(delta: float) -> void:
	_part_time += delta
	match part:
		Part.SEARCH:
			if _part_time > 0.8:
				for i in _glasses.size():
					_search(i, delta)
		Part.WAKE:
			if _part_time > 3.4:
				_go(Part.HUG)
				_teddy.breath = 1.0
				_teddy.body.rotation = Vector3.ZERO
				say("boing", -4.0, 1.2)
				_child.position = Vector3(_last.at.x - 3.4, 0, 3.8)
				_child.rotation.y = 0.9
				_teddy.hop_to(Vector3(_last.at.x - 1.0, 0, 4.0), 2.2, 0.9, false)
				_teddy.rotation.y = -0.9
		Part.HUG:
			if _part_time > 1.0 and not _child.dancing:
				_child.dancing = true
				_teddy.dancing = true
				say("giggle", 0.0)
				UiKit.play(self, "fanfare", -4.0)
				rain_confetti(self)
				for guest in _guests:
					guest.dancing = true
				for e in explorers:
					e.kart.honk()
			if _part_time > 5.6:
				_go(Part.DONE)
				finished = true

func _go(next: Part) -> void:
	part = next
	_part_time = 0.0

func _search(i: int, delta: float) -> void:
	var glass := _glasses[i]
	glass.dry += delta
	var best: Hide = null
	var near := INF
	for hide in _hides:
		if hide.open >= 0.0:
			continue
		var far := absf(hide.at.x - glass.x)
		# Not two glasses at the same place.
		for other in _glasses:
			if other != glass and absf(other.x - hide.at.x) < absf(glass.x - hide.at.x):
				far += 8.0
		if far < near:
			near = far
			best = hide
	if best == null:
		return
	var off := best.at.x - glass.x
	var over := absf(off) < NEAR
	# Over a hiding place it holds on softly, so he can see who comes.
	var want := helped(i, off * (0.9 if over else 0.45), maxf(glass.dry - 1.0, 0.0), delta)
	if over and best.seen > 0.15:
		want = clampf(off * 1.6, -1.0, 1.0) + want * 0.25
	glass.speed = lerpf(glass.speed, clampf(want, -1.0, 1.0) * SPEED, 1.0 - exp(-7.0 * delta))
	glass.x = clampf(glass.x + glass.speed * delta, -REACH, REACH)
	if absf(glass.x) >= REACH:
		glass.speed = 0.0
	if over:
		best.seen += delta
		_tick -= delta
		if _tick < 0.0:
			_tick = 0.28
			say("click", -10.0, 0.8 + best.seen * 0.4)
		if best.seen > LOOK:
			glass.dry = 0.0
			_reveal(best)

func _reveal(hide: Hide) -> void:
	hide.open = 0.0
	found += 1
	say("pop", 0.0)
	burst(hide.at + Vector3(0, 2.6, 0.6), Color("ffe37a"), 14, 0.18, 6.0, 0.8, -8.0)
	if found == _hides.size():
		_last = hide
		_teddy = actor(mission.guest, mission.guest_height, hide.at + SLEEPS.get(KINDS_OF[_hides.find(hide)], Vector3(0, 1.0, 0)), 0.0)
		_teddy.body.rotation = Vector3(-0.25, 0, 0.35)
		_teddy.breath = 3.4
		hide.guest = _teddy
		_go(Part.WAKE)
		say("sleepy", 0.0)
		var x := clampf(hide.at.x, -7.5, 7.5)
		stage.move(to_scene(Vector3(x - 1.0, 5.0, 13.8)), to_scene(Vector3(x - 0.5, 1.8, 1.8)), 42.0, 1.3)
		for k in 3:
			_snore(hide.at + Vector3(0.7, 3.4, 0.4), 0.5 + k * 0.8)
		get_tree().create_timer(2.5, false).timeout.connect(func() -> void:
			_teddy.wiggle(0.8)
			say("giggle", -3.0, 1.2))
		return
	var guest: Array = GUESTS[(found - 1) % GUESTS.size()]
	var one := actor(guest[0], guest[1], hide.at + Vector3(0, 0.6, 0), hide.yaw * -1.0)
	hide.guest = one
	_guests.append(one)
	say(guest[2], -1.0, guest[3])
	var up := one.hop_to(hide.at + Vector3(0, 1.5 if KINDS_OF[_hides.find(hide)] != "hide_bucket" else 0.1, 0.1), 1.8, 0.7, false)
	up.tween_interval(1.0)
	up.tween_callback(func() -> void:
		one.hop_to(Vector3(hide.at.x * 1.02 + 0.4, 0, 1.9), 2.0, 0.75, false)
		say("boing", -9.0, 1.5))

## A "Z" goes up from who is asleep.
func _snore(at: Vector3, late: float) -> void:
	var z := Label3D.new()
	z.text = "Z"
	z.font_size = 200
	z.outline_size = 40
	z.pixel_size = 0.006
	z.modulate = Color("5a7cff")
	z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	z.position = at
	z.scale = Vector3.ONE * 0.01
	add_child(z)
	var tween := create_tween()
	tween.tween_interval(late)
	tween.tween_method(func(s: float) -> void:
		z.position = at + Vector3(sin(s * 5.0) * 0.4 + s * 1.0, s * 2.4, 0)
		z.scale = Vector3.ONE * maxf(0.01, minf(1.0, s * 3.0) * (0.5 + s * 0.7))
		z.modulate.a = 1.0 - smoothstep(0.7, 1.0, s)
		z.outline_modulate.a = z.modulate.a, 0.0, 1.0, 1.7)
	tween.tween_callback(z.queue_free)

func _process(delta: float) -> void:
	_time += delta
	flutter(delta)
	for i in _glasses.size():
		var glass := _glasses[i]
		var gone := smoothstep(0.0, 0.8, _part_time) if part == Part.WAKE else (1.0 if part > Part.WAKE else 0.0)
		glass.node.position = Vector3(glass.x, GLASS_Y + sin(_time * 1.7 + i) * 0.12 - gone * 12.0, GLASS_Z)
		glass.node.rotation = Vector3(-0.2, 0, -glass.speed * 0.02)
		glass.node.visible = gone < 1.0
	for hide in _hides:
		var under := 0.0
		if part == Part.SEARCH:
			for glass in _glasses:
				under = maxf(under, 1.0 - smoothstep(0.8, 2.6, absf(glass.x - hide.at.x)))
		var big := 1.15 * (1.0 + 0.2 * under)
		var s := hide.node.scale.x + (big - hide.node.scale.x) * (1.0 - exp(-9.0 * delta))
		var shake := 0.0
		if hide.open < 0.0 and hide.seen > 0.0:
			shake = sin(_time * 34.0) * 0.07 * minf(hide.seen, 1.0) * under
		hide.node.transform = Transform3D(Basis(Vector3.UP, hide.yaw).rotated(Vector3.BACK, shake).scaled(Vector3.ONE * s), hide.at)
		if hide.open >= 0.0:
			hide.open += delta
			var t := minf(hide.open / 0.6, 1.0)
			hide.lid.rotation.x = -1.75 * (1.0 - pow(1.0 - t, 3.0)) - 0.12 * sin(minf(hide.open, 1.4) * 14.0) * maxf(0.0, 1.0 - hide.open)
	for k in _prints.size():
		var mark := _prints[k]
		var under := 0.0
		if part == Part.SEARCH:
			for glass in _glasses:
				under = maxf(under, 1.0 - smoothstep(0.6, 2.0, absf(glass.x - mark.position.x)))
		mark.scale = Vector3.ONE * (1.0 + 0.5 * under)

func leave() -> void:
	super()
	sweep_confetti()
	for glass in _glasses:
		glass.node.queue_free()
	_glasses.clear()

func moment() -> String:
	return String(Part.keys()[part]).to_lower()
