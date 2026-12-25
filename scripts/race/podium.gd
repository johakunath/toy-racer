class_name Podium extends Node3D
## The winners' podium after a race: a row of toy steps on the road in front of the finish arch,
## seen by one camera for everybody. All racers stand on it, the last ones too: they drop in one
## after the other, cheer and hop, with confetti and a small firework. A player's key press makes
## his own kart hop. Only for the eye: the real karts are put away meanwhile.
## Local space: the origin is on the road, +Z points at the camera.

const BEFORE_LINE := 7.5       ## metres of road between the podium and the finish line
const WIDE := 2.15             ## metres one racer has on the steps
const DEEP := 2.3
const HEIGHTS: Array[float] = [2.15, 1.72, 1.42, 1.2, 1.05]   ## the lowest ones still show over the kerb
const COLORS: Array[Color] = [Color("ffc21c"), Color("c9d5e2"), Color("e08a48"), Color("35b558"), Color("2f86ea")]
const LOWEST := 0.9            ## how deep the blocks reach into the road (it may slope)
const FIRST_DROP := 0.25       ## seconds until the first one lands on his step
const DROP_EVERY := 0.32
const DROP_HEIGHT := 5.0
const GRAVITY := 26.0
const HOP := 4.6               ## m/s
const ROCKET_EVERY := 1.5
const FRIENDS := 0.9           ## metres the outer steps come forward, like a half circle

class Guest:
	var racer: Racer
	var visual: KartVisual
	var spot := Vector3.ZERO   ## on top of his step
	var turn := 0.0            ## he looks at the camera from there
	var y := DROP_HEIGHT       ## above the step
	var speed := 0.0
	var waits := 0.0           ## seconds until he drops in
	var landed := false
	var tall := 1.5
	var phase := 0.0
	var held := true           ## a key was down the last time we looked
	var honks_at := 0.0

var guests: Array[Guest] = []  ## first place first
var eye := Vector3.ZERO        ## where the camera ends up, and what it looks at
var aim := Vector3.ZERO
var fov := 36.0

var _time := 0.0
var _party := false
var _rocket := 0.6
var _trick := 2.0

## `order`: best first. `team_place`: 0, or the place of the players' team, who share one step.
func setup(track: Track, order: Array[Racer], team_place := 0, trophies := false) -> void:
	name = "Podium"
	var s := (track.finish_s if track.finish_s > 0.0 else track.length) - BEFORE_LINE
	var at := track.transform_at(s)
	transform = Transform3D(at.basis * Basis(Vector3.UP, PI), at.origin)
	var row := _line_up(order, team_place)
	var parts := ToyParts.new(0.32, 0.7)
	for k in row.size():
		var racer := row[k]
		var together := team_place > 0 and racer.is_human
		var rank := (team_place - 1) if together else order.find(racer)
		var x := (k - (row.size() - 1) * 0.5) * WIDE
		var out := clampf((absf(x) - WIDE * 1.2) / WIDE, 0.0, 1.0)
		var guest := Guest.new()
		guest.racer = racer
		guest.turn = -signf(x) * (0.1 * absf(x) / WIDE + 0.22 * out)
		guest.spot = Vector3(x - signf(x) * out * 0.1, HEIGHTS[mini(rank, HEIGHTS.size() - 1)], out * FRIENDS)
		guest.phase = k * 1.7
		_build_step(parts, guest, rank, order.size() > 1)
		_seat(guest)
		if trophies and (rank < 3 or racer.is_human):
			_give_trophy(guest, COLORS[rank] if rank < 3 else racer.color)
		guests.append(guest)
	add_child(parts.build())
	guests.sort_custom(func(a: Guest, b: Guest) -> bool: return order.find(a.racer) < order.find(b.racer))
	for k in guests.size():
		guests[k].waits = FIRST_DROP + DROP_EVERY * (guests.size() - 1 - k)
	var half := maxf(row.size() * WIDE * 0.5 + 1.3, 4.2)
	aim = to_global(Vector3(0, 2.15, 0))
	eye = to_global(Vector3(0, 3.3, half / (tan(deg_to_rad(fov * 0.5)) * 16.0 / 9.0) + 1.9))
	_light()

## Left to right: the best in the middle, the others beside him by turns.
static func _line_up(order: Array[Racer], team_place: int) -> Array[Racer]:
	var row: Array[Racer] = []
	var rest: Array[Racer] = []
	for racer in order:
		if team_place > 0 and racer.is_human:
			row.append(racer)
		else:
			rest.append(racer)
	for k in rest.size():
		if row.is_empty() or k % 2 == (1 if team_place == 0 else 0):
			row.push_front(rest[k])
		else:
			row.append(rest[k])
	return row

func _build_step(parts: ToyParts, guest: Guest, rank: int, numbered: bool) -> void:
	var color := COLORS[mini(rank, COLORS.size() - 1)]
	var turn := Basis(Vector3.UP, guest.turn)
	var at := Vector3(guest.spot.x, 0, guest.spot.z)
	var high := guest.spot.y
	parts.box(at + Vector3(0, (high - 0.16 - LOWEST) * 0.5, 0), Vector3(WIDE - 0.05, high - 0.16 + LOWEST, DEEP), color, turn)
	parts.box(at + Vector3(0, high - 0.09, 0), Vector3(WIDE + 0.06, 0.18, DEEP + 0.14), Color("f6f7fb"), turn)
	# Two rows of studs along the front edge: these are toy blocks.
	var front := at + turn * Vector3(0, 0, DEEP * 0.5)
	for side: float in [-1.0, 1.0]:
		parts.cylinder(front + turn * Vector3(side * (WIDE * 0.5 - 0.22), 0.16, 0.03), 0.09, 0.09, 0.1, Color("f6f7fb"), turn * Basis(Vector3.RIGHT, PI * 0.5), 16)
	var text := TextMesh.new()
	text.text = str(rank + 1) if numbered else "★"
	text.font_size = 96
	var tall := clampf(high * 0.5, 0.52, 1.0)
	text.pixel_size = tall / 70.0
	text.depth = 0.12
	var ink := StandardMaterial3D.new()
	ink.albedo_color = UiKit.INK if rank < 3 else Color.WHITE
	ink.roughness = 0.35
	text.material = ink
	var number := MeshInstance3D.new()
	number.mesh = text
	number.transform = Transform3D(turn, front + turn * Vector3(0, high - 0.27 - tall * 0.5, 0.03))
	add_child(number)

## A double of the racer's kart and driver.
func _seat(guest: Guest) -> void:
	var racer := guest.racer
	guest.visual = KartVisual.new()
	add_child(guest.visual)
	guest.visual.build(racer.kart_def, racer.driver, racer.paint)
	if racer.is_human:
		guest.visual.add_stickers(Game.sticker_ids())
	if guest.visual.driver:
		guest.visual.driver.set_cheering(true)
	var box := _whole(guest.visual)
	var fit := 1.0
	if box.size.x > 0.1:
		fit = clampf(minf((WIDE + 0.1) / box.size.x, (DEEP + 0.5) / box.size.z), 0.6, 1.4)
	guest.visual.scale = Vector3.ONE * fit
	guest.tall = maxf(box.end.y * fit, 0.8)
	guest.visual.position = guest.spot + Vector3.UP * DROP_HEIGHT
	guest.visual.rotation.y = guest.turn
	guest.visual.visible = false

static func _whole(visual: KartVisual) -> AABB:
	var box := AABB()
	var first := true
	for node in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if String(mesh.name) == "ContactShadow":
			continue
		var b := visual._chain(mesh) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

## A cup with two handles, standing on the step's front corner.
func _give_trophy(guest: Guest, color: Color) -> void:
	var cup := ToyParts.new(0.2, 0.9)
	cup.cylinder(Vector3(0, 0.06, 0), 0.17, 0.2, 0.12, Color("5a3a26"), Basis.IDENTITY, 24)
	cup.cylinder(Vector3(0, 0.2, 0), 0.05, 0.12, 0.2, color, Basis.IDENTITY, 20)
	cup.cylinder(Vector3(0, 0.47, 0), 0.25, 0.1, 0.36, color, Basis.IDENTITY, 28)
	cup.cylinder(Vector3(0, 0.655, 0), 0.265, 0.265, 0.05, color, Basis.IDENTITY, 28)
	for side: float in [-1.0, 1.0]:
		for part: Array in [[0.28, 0.58, 0.0], [0.34, 0.5, 0.0], [0.33, 0.41, 0.0], [0.25, 0.34, 0.0]]:
			cup.ball(Vector3(side * float(part[0]), part[1], 0), Vector3.ONE * 0.055, color)
	var node := cup.build()
	add_child(node)
	var turn := Basis(Vector3.UP, guest.turn)
	node.transform = Transform3D(turn, guest.spot + turn * Vector3(WIDE * 0.33, 0, DEEP * 0.4))

func _light() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var dark := Atmosphere.weather == Atmosphere.Weather.NIGHT
	for side: float in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.light_color = Color(1.0, 0.93, 0.8)
		spot.light_energy = 7.0 if dark else 2.2
		spot.spot_range = 17.0
		spot.spot_angle = 38.0
		spot.spot_angle_attenuation = 1.4
		spot.shadow_enabled = false
		spot.light_specular = 0.4
		add_child(spot)
		spot.look_at_from_position(to_global(Vector3(side * 5.5, 6.0, 8.0)), to_global(Vector3(side * 0.6, 1.4, 0)), Vector3.UP)

## The point above a guest's head, for his name.
func head(k: int) -> Vector3:
	var guest := guests[k]
	return to_global(guest.spot + Vector3.UP * (guest.tall + 0.32))

func landed(k: int) -> bool:
	return guests[k].landed

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	for guest in guests:
		_move(guest, delta)
	if not _party and guests[0].landed:
		_party = true
		UiKit.play(self, "fanfare", -4.0)
		var wide := guests.size() * WIDE * 0.5 + 0.5
		for side: float in [-1.0, 1.0]:
			HidePlace.confetti(self, to_global(Vector3(side * wide, 0.4, 1.2)), 130, 0.5)
	if _party:
		_rocket -= delta
		if _rocket <= 0.0:
			_rocket = ROCKET_EVERY * randf_range(0.8, 1.3)
			_firework(Vector3(randf_range(-6.0, 6.0), randf_range(6.2, 8.2), randf_range(-16.0, -10.0)))
		_trick -= delta
		if _trick <= 0.0:
			_trick = randf_range(1.6, 2.6)
			var one: Guest = guests.pick_random()
			if one.y <= 0.0:
				one.visual.play_trick()

func _move(guest: Guest, delta: float) -> void:
	guest.waits -= delta
	if guest.waits > 0.0:
		return
	guest.visual.visible = true
	guest.speed -= GRAVITY * delta
	guest.y += guest.speed * delta
	if guest.y <= 0.0 and guest.speed < 0.0:
		guest.y = 0.0
		if not guest.landed:
			guest.landed = true
			UiKit.play(self, "pop", -3.0)
			HidePlace.puff(self, guest.spot + Vector3(0, 0.1, DEEP * 0.4), Color("ffffff"), 8, 0.42)
			guest.speed = 2.6
		else:
			guest.speed = 0.0
	if guest.landed:
		_hear(guest)
	var visual := guest.visual
	visual.position = guest.spot + Vector3.UP * guest.y
	visual.rotation.y = guest.turn + sin(_time * 0.9 + guest.phase) * 0.34
	if visual.driver:
		visual.driver.animate(delta, sin(_time * 1.6 + guest.phase) * 0.6, 0.6, 0.0)
	visual.animate_trick(delta)
	visual.animate_roof(delta, 0.0)

## Any key of his: his own kart hops. (The buttons on the screen listen on their own.)
func _hear(guest: Guest) -> void:
	var racer := guest.racer
	if not racer.is_human or racer.source is AiSource:
		return
	var intent := racer.source.read(racer.control_mode)
	var down := intent.accelerate > 0.5 or absf(intent.steer) > 0.5 or intent.drift or intent.use or intent.horn
	if down and not guest.held and guest.y <= 0.0:
		guest.speed = HOP
		if _time > guest.honks_at:
			guest.honks_at = _time + 0.45
			UiKit.play(self, "boing", -9.0)
	guest.held = down

## Round sparks in one colour, high behind the arch.
func _firework(at: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.emitting = false
	bits.amount = 64
	bits.lifetime = 1.5
	bits.explosiveness = 1.0
	bits.direction = Vector3.UP
	bits.spread = 180.0
	bits.initial_velocity_min = 4.6
	bits.initial_velocity_max = 6.0
	bits.gravity = Vector3(0, -2.6, 0)
	bits.damping_min = 2.2
	bits.damping_max = 3.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(0.6, 0.8))
	shrink.add_point(Vector2(1, 0.0))
	bits.scale_amount_curve = shrink
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.22
	ball.radial_segments = 8
	ball.rings = 4
	var glow := StandardMaterial3D.new()
	var color: Color = [Color("ff4a3d"), Color("ffc21c"), Color("45d86a"), Color("4aa2ff"), Color("ff6fc0")].pick_random()
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = 3.2 if Atmosphere.weather == Atmosphere.Weather.NIGHT else 1.6
	ball.material = glow
	bits.mesh = ball
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bits)
	bits.position = at
	bits.emitting = true
	get_tree().create_timer(2.0).timeout.connect(bits.queue_free)
