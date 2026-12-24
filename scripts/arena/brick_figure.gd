class_name BrickFigure extends Node3D
## What the family builds from its bricks at the end of a round: a small, a middle or a big figure
## out of little blocks with studs. The blocks fly out of the jar and stack up from the ground; then
## the figure comes to life (each in its own way).

const BLOCK := 0.62              ## metres per block
const FLY := 0.9                 ## seconds a block is in the air
const KINDS := {                 ## level -> the figures to pick from
	0: ["ente", "pilz"],
	1: ["dino", "elefant"],
	2: ["rakete", "feuerwehr"],
}
const RED := Color("e8483f")
const BLUE := Color("3b8beb")
const YELLOW := Color("ffc928")
const GREEN := Color("3fbf5f")
const ORANGE := Color("ff8a24")
const WHITE := Color("fbf7ec")
const BLACK := Color("2b2f3a")
const GREY := Color("93a4bd")
const GLASS := Color("8fd6ff")

var kind := ""
var seconds := 6.0               ## how long the building takes
var finished := false

var _cells: Array[Vector3i] = []
var _colors: Array[Color] = []
var _low := 0
var _multi := MultiMesh.new()
var _from := Vector3.ZERO
var _time := -1.0
var _done := 0
var _party := 0.0
var _ticks := 0.0

func _init(p_kind: String) -> void:
	kind = p_kind
	name = "Figure"
	_fill()

func block_count() -> int:
	return _cells.size()

func height() -> float:
	return (_cells[_cells.size() - 1].y - _low + 1) * BLOCK

func _ready() -> void:
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_colors = true
	_multi.mesh = _block_mesh()
	_multi.instance_count = _cells.size()
	for k in _cells.size():
		_multi.set_instance_color(k, _colors[k])
		_multi.set_instance_transform(k, _seat(k))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _multi
	node.custom_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 40, 24))
	add_child(node)

func _seat(k: int) -> Transform3D:
	var c := _cells[k]
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * BLOCK), Vector3(c.x, c.y - _low + 0.5, c.z) * BLOCK)

## Starts with nothing; the blocks come from `from` (global).
func build_from(from: Vector3) -> void:
	_from = to_local(from)
	_time = 0.0
	_done = 0
	for k in _cells.size():
		_multi.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), _from))

## 0..1: how much stands.
func progress() -> float:
	return clampf(_time / seconds, 0.0, 1.0)

func _process(delta: float) -> void:
	if finished:
		_celebrate(delta)
		return
	if _time < 0.0:
		return
	_time += delta
	var n := _cells.size()
	var span := (seconds - FLY) / n
	for k in range(_done, n):
		var t := (_time - k * span) / FLY
		if t <= 0.0:
			break
		var seat := _seat(k)
		if t >= 1.0:
			_multi.set_instance_transform(k, seat)
			_done = k + 1
			_ticks += 1.0
			if _ticks >= n / 26.0:
				_ticks = 0.0
				_click(float(k) / n)
			continue
		var at := _from.lerp(seat.origin, t) + Vector3(0, 16.0 * t * (1.0 - t), 0)
		_multi.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(1.0 - t, 1.0 - t, 0) * 7.0).scaled(seat.basis.get_scale()), at))
	if _done >= n:
		finished = true

## A brick snaps on; the notes climb as the figure grows.
func _click(part: float) -> void:
	var sound := AudioStreamPlayer.new()
	sound.stream = load("res://assets/sfx/pop.wav")
	sound.pitch_scale = 0.8 + 0.9 * part
	sound.volume_db = -5.0
	sound.bus = &"Effects"
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)

# --- Coming to life ------------------------------------------------------------------------

func _celebrate(delta: float) -> void:
	var before := _party
	_party += delta
	var t := _party
	if before == 0.0:
		_first_sound()
	match kind:
		"rakete":
			# Shakes, then goes up and away.
			position.x = sin(t * 60.0) * 0.06 if t < 1.6 else 0.0
			if t >= 1.6:
				position.y += delta * minf((t - 1.6) * 7.0, 26.0)
		"feuerwehr":
			rotation.z = sin(t * 9.0) * 0.025
			position.y = absf(sin(t * 9.0)) * 0.12
		"elefant":
			rotation.x = -0.14 * maxf(sin(t * 2.4), 0.0)
			position.y = absf(sin(t * 2.4)) * 0.5
		"pilz":
			scale = Vector3(1.0 - 0.09 * sin(t * 6.0), 1.0 + 0.13 * sin(t * 6.0), 1.0 - 0.09 * sin(t * 6.0))
		"dino":
			rotation.x = 0.12 * sin(t * 3.0)
			position.y = absf(sin(t * 4.5)) * 0.7
		_:
			rotation.z = 0.13 * sin(t * 5.0)
			position.y = absf(sin(t * 5.0)) * 0.6

func _first_sound() -> void:
	match kind:
		"ente":
			UiKit.play(self, "quack", 2.0)
		"dino":
			UiKit.play(self, "dino")
		"elefant":
			UiKit.play(self, "train_whistle", -6.0)
			_spray(Vector3(0, 3.4, 6.2), Color("8fd6ff"))
		"rakete":
			UiKit.play(self, "rumble", 2.0)
			_smoke()
		"feuerwehr":
			UiKit.play(self, "siren", -6.0)
			_spray(Vector3(0, 7.4, 4.0), Color("8fd6ff"))
		_:
			UiKit.play(self, "boing")

func _spray(from: Vector3, color: Color) -> void:
	var p := _particles(color, 90, 1.3)
	p.position = from
	p.direction = Vector3(0, 1.4, 1.0)
	p.spread = 9.0
	p.initial_velocity_min = 9.0
	p.initial_velocity_max = 11.0
	p.gravity = Vector3(0, -13.0, 0)

func _smoke() -> void:
	var p := _particles(Color("fff1d8"), 70, 1.6)
	p.position = Vector3(0, 0.4, 0)
	p.direction = Vector3.DOWN
	p.spread = 80.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, 1.0, 0)
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.6

func _particles(color: Color, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.7
	var quad := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = load("res://assets/fx/dot.png")
	mat.albedo_color = color
	quad.material = mat
	p.mesh = quad
	add_child(p)
	return p

# --- The figures ---------------------------------------------------------------------------

## Shapes in blocks, later ones win: ["e", centre, radii, colour] or ["b", low, high, colour]
## (high included). +z looks at the camera.
static func _shapes(id: String) -> Array:
	match id:
		"ente":
			return [
				["e", Vector3(0, 3.4, -0.5), Vector3(3.6, 3.3, 4.6), YELLOW],
				["e", Vector3(0, 5.2, -4.6), Vector3(1.7, 1.9, 1.7), YELLOW],
				["e", Vector3(0, 8.0, 2.2), Vector3(2.7, 2.7, 2.6), YELLOW],
				["b", Vector3(-1, 7, 5), Vector3(1, 7, 6), ORANGE],
				["b", Vector3(-2, 9, 4), Vector3(-1, 9, 4), BLACK], ["b", Vector3(1, 9, 4), Vector3(2, 9, 4), BLACK],
				["b", Vector3(-4, 3, -2), Vector3(-4, 4, 1), ORANGE], ["b", Vector3(4, 3, -2), Vector3(4, 4, 1), ORANGE],
			]
		"pilz":
			return [
				["e", Vector3(0, 2.0, 0), Vector3(2.3, 4.0, 2.3), WHITE],
				["e", Vector3(0, 6.0, 0), Vector3(5.3, 4.2, 5.3), RED],
				["b", Vector3(-6, 0, -6), Vector3(6, 4, 6), Color.TRANSPARENT],
				["e", Vector3(0, 2.0, 0), Vector3(2.3, 5.0, 2.3), WHITE],
				["e", Vector3(0, 7.0, 4.6), Vector3(1.4, 1.4, 1.4), WHITE], ["e", Vector3(3.6, 8.2, 1.6), Vector3(1.3, 1.3, 1.3), WHITE],
				["e", Vector3(-3.4, 8.4, 1.0), Vector3(1.3, 1.3, 1.3), WHITE], ["e", Vector3(-3.8, 5.8, 3.6), Vector3(1.1, 1.1, 1.1), WHITE],
				["e", Vector3(4.2, 5.6, 3.0), Vector3(1.1, 1.1, 1.1), WHITE], ["e", Vector3(0, 9.9, 0), Vector3(1.4, 1.2, 1.4), WHITE],
				["b", Vector3(-1, 3, 2), Vector3(-1, 3, 2), BLACK], ["b", Vector3(1, 3, 2), Vector3(1, 3, 2), BLACK],
			]
		"dino":
			return [
				["b", Vector3(-3, 0, -1), Vector3(-2, 3, 1), GREEN], ["b", Vector3(2, 0, -1), Vector3(3, 3, 1), GREEN],
				["b", Vector3(-3, 0, 2), Vector3(-2, 0, 2), WHITE], ["b", Vector3(2, 0, 2), Vector3(3, 0, 2), WHITE],
				["e", Vector3(0, 5.4, -0.6), Vector3(3.4, 3.7, 3.6), GREEN],
				["e", Vector3(0, 5.0, 1.0), Vector3(2.2, 3.0, 2.8), YELLOW],
				["e", Vector3(0, 3.6, -4.6), Vector3(1.8, 1.7, 2.6), GREEN], ["e", Vector3(0, 2.6, -7.4), Vector3(1.0, 1.0, 2.0), GREEN],
				["b", Vector3(-1, 8, 0), Vector3(1, 10, 2), GREEN],
				["b", Vector3(-2, 10, -1), Vector3(2, 14, 4), GREEN], ["b", Vector3(-2, 11, 5), Vector3(2, 12, 6), GREEN],
				["b", Vector3(-2, 10, 2), Vector3(2, 10, 6), GREEN], ["b", Vector3(-1, 11, 5), Vector3(1, 11, 7), WHITE], ["b", Vector3(-1, 12, 4), Vector3(1, 12, 6), GREEN],
				["b", Vector3(-2, 13, 4), Vector3(-1, 14, 4), WHITE], ["b", Vector3(1, 13, 4), Vector3(2, 14, 4), WHITE],
				["b", Vector3(-1, 13, 5), Vector3(-1, 13, 5), BLACK], ["b", Vector3(1, 13, 5), Vector3(1, 13, 5), BLACK],
				["b", Vector3(-4, 6, 2), Vector3(-3, 6, 4), GREEN], ["b", Vector3(3, 6, 2), Vector3(4, 6, 4), GREEN],
				["b", Vector3(0, 15, 0), Vector3(0, 15, 1), RED], ["b", Vector3(0, 9, -3), Vector3(0, 11, -2), RED],
				["b", Vector3(0, 6, -5), Vector3(0, 7, -4), RED], ["b", Vector3(0, 4, -7), Vector3(0, 5, -7), RED],
			]
		"elefant":
			return [
				["b", Vector3(-4, 0, -4), Vector3(-2, 3, -2), GREY], ["b", Vector3(2, 0, -4), Vector3(4, 3, -2), GREY],
				["b", Vector3(-4, 0, 1), Vector3(-2, 3, 3), GREY], ["b", Vector3(2, 0, 1), Vector3(4, 3, 3), GREY],
				["e", Vector3(0, 6.2, -1), Vector3(4.6, 3.9, 5.4), GREY],
				["e", Vector3(0, 9.0, 4.4), Vector3(3.2, 3.2, 2.8), GREY],
				["e", Vector3(-4.4, 9.4, 3.4), Vector3(2.4, 3.2, 0.9), GREY], ["e", Vector3(4.4, 9.4, 3.4), Vector3(2.4, 3.2, 0.9), GREY],
				["e", Vector3(-4.4, 9.2, 4.0), Vector3(1.4, 2.2, 0.7), Color("ff9fb0")], ["e", Vector3(4.4, 9.2, 4.0), Vector3(1.4, 2.2, 0.7), Color("ff9fb0")],
				["b", Vector3(-1, 4, 7), Vector3(0, 9, 8), GREY], ["b", Vector3(-1, 4, 9), Vector3(0, 5, 10), GREY],
				["b", Vector3(-3, 6, 7), Vector3(-3, 7, 8), WHITE], ["b", Vector3(2, 6, 7), Vector3(2, 7, 8), WHITE],
				["b", Vector3(-2, 10, 7), Vector3(-2, 10, 7), BLACK], ["b", Vector3(1, 10, 7), Vector3(1, 10, 7), BLACK],
				["b", Vector3(-3, 10, -3), Vector3(3, 10, 1), RED], ["b", Vector3(-5, 6, -3), Vector3(-5, 9, 1), RED], ["b", Vector3(5, 6, -3), Vector3(5, 9, 1), RED],
			]
		"rakete":
			return [
				["b", Vector3(-1, 0, -1), Vector3(1, 1, 1), ORANGE],
				["e", Vector3(0, 9.0, 0), Vector3(3.6, 10.5, 3.6), WHITE],
				["b", Vector3(-4, 0, -4), Vector3(4, 1, 4), Color.TRANSPARENT], ["b", Vector3(-1, 0, -1), Vector3(1, 1, 1), ORANGE],
				["e", Vector3(0, 17.0, 0), Vector3(2.6, 4.2, 2.6), RED],
				["b", Vector3(-4, 5, -4), Vector3(4, 5, 4), Color(0, 0, 0, 0.1)], ["b", Vector3(-4, 13, -4), Vector3(4, 13, 4), Color(0, 0, 0, 0.1)],
				["e", Vector3(0, 10.2, 3.6), Vector3(2.0, 2.0, 1.3), YELLOW], ["e", Vector3(0, 10.2, 4.0), Vector3(1.2, 1.2, 1.3), GLASS],
				["b", Vector3(-6, 1, 0), Vector3(-6, 4, 0), RED], ["b", Vector3(-5, 2, 0), Vector3(-5, 6, 0), RED], ["b", Vector3(-4, 3, 0), Vector3(-4, 7, 0), RED],
				["b", Vector3(6, 1, 0), Vector3(6, 4, 0), RED], ["b", Vector3(5, 2, 0), Vector3(5, 6, 0), RED], ["b", Vector3(4, 3, 0), Vector3(4, 7, 0), RED],
				["b", Vector3(0, 1, 6), Vector3(0, 4, 6), RED], ["b", Vector3(0, 2, 5), Vector3(0, 5, 5), RED], ["b", Vector3(0, 3, 4), Vector3(0, 6, 4), RED],
				["b", Vector3(0, 1, -6), Vector3(0, 4, -6), RED], ["b", Vector3(0, 2, -5), Vector3(0, 5, -5), RED], ["b", Vector3(0, 3, -4), Vector3(0, 6, -4), RED],
			]
		"feuerwehr":
			return [
				["b", Vector3(-10, 2, -3), Vector3(9, 8, 3), RED],
				["b", Vector3(-10, 4, -3), Vector3(9, 4, 3), WHITE],
				["b", Vector3(4, 9, -3), Vector3(9, 9, 3), RED],
				["b", Vector3(5, 6, 3), Vector3(8, 8, 3), GLASS], ["b", Vector3(5, 6, -3), Vector3(8, 8, -3), GLASS], ["b", Vector3(9, 6, -2), Vector3(9, 8, 2), GLASS],
				["b", Vector3(6, 10, -2), Vector3(7, 10, -2), BLUE], ["b", Vector3(6, 10, 2), Vector3(7, 10, 2), BLUE],
				["b", Vector3(-8, 5, 3), Vector3(-5, 7, 3), GREY], ["b", Vector3(-3, 5, 3), Vector3(0, 7, 3), GREY],
				["b", Vector3(-10, 10, -1), Vector3(4, 10, -1), YELLOW], ["b", Vector3(-10, 10, 1), Vector3(4, 10, 1), YELLOW],
				["b", Vector3(-9, 10, 0), Vector3(-9, 10, 0), YELLOW], ["b", Vector3(-6, 10, 0), Vector3(-6, 10, 0), YELLOW], ["b", Vector3(-3, 10, 0), Vector3(-3, 10, 0), YELLOW],
				["b", Vector3(0, 10, 0), Vector3(0, 10, 0), YELLOW], ["b", Vector3(3, 10, 0), Vector3(3, 10, 0), YELLOW],
				["b", Vector3(-9, 9, -1), Vector3(-9, 9, 1), GREY], ["b", Vector3(2, 9, -1), Vector3(2, 9, 1), GREY],
				["w", Vector3(-6, 2.0, 3.5), Vector3(2.6, 2.6, 0.9), BLACK], ["w", Vector3(5, 2.0, 3.5), Vector3(2.6, 2.6, 0.9), BLACK],
				["w", Vector3(-6, 2.0, -3.5), Vector3(2.6, 2.6, 0.9), BLACK], ["w", Vector3(5, 2.0, -3.5), Vector3(2.6, 2.6, 0.9), BLACK],
				["b", Vector3(-7, 2, 4), Vector3(-6, 2, 4), WHITE], ["b", Vector3(5, 2, 4), Vector3(5, 2, 4), WHITE],
				["b", Vector3(10, 3, -2), Vector3(10, 3, -2), YELLOW], ["b", Vector3(10, 3, 2), Vector3(10, 3, 2), YELLOW],
			]
	return []

## Turns the shapes into blocks: only those that can be seen, from the ground up.
func _fill() -> void:
	var grid := {}
	for shape: Array in _shapes(kind):
		var color: Color = shape[3]
		var lo: Vector3 = shape[1]
		var hi: Vector3 = shape[2]
		if shape[0] != "b":
			lo = (shape[1] as Vector3) - shape[2]
			hi = (shape[1] as Vector3) + shape[2]
		for y in range(maxi(floori(lo.y), 0), ceili(hi.y) + 1):
			for x in range(floori(lo.x), ceili(hi.x) + 1):
				for z in range(floori(lo.z), ceili(hi.z) + 1):
					var p := Vector3(x, y, z)
					if shape[0] == "b":
						if x > hi.x or y > hi.y or z > hi.z:
							continue
					else:
						var q := (p - (shape[1] as Vector3)) / (shape[2] as Vector3)
						if shape[0] == "w":
							if Vector2(q.x, q.y).length() > 1.0 or absf(q.z) > 1.0:
								continue
						elif q.length() > 1.0:
							continue
					var at := Vector3i(x, y, z)
					if color.a == 0.0:
						grid.erase(at)
					elif color.a < 0.5:
						if grid.has(at):  # a coloured band round what is there
							grid[at] = BLUE
					else:
						grid[at] = color
	var sides: Array[Vector3i] = [Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]
	for at: Vector3i in grid:
		for side in sides:
			if not grid.has(at + side):
				_cells.append(at)
				break
	_cells.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y < b.y if a.y != b.y else (a.z < b.z if a.z != b.z else a.x < b.x))
	_low = _cells[0].y
	for at in _cells:
		_colors.append(grid[at])

## A block with a stud, one metre wide.
static func _block_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(BevelBox.mesh(Vector3.ONE * 0.985, 0.05), 0, Transform3D.IDENTITY)
	st.append_from(BevelBox.cylinder(0.3, 0.3, 0.2, 14), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.58, 0)))
	var mesh := st.commit()
	mesh.surface_set_material(0, BrickJar.tinted())
	return mesh
