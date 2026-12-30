class_name Earth extends Node3D
## Earth that changes its shape: a square field of heights that the vehicles of the "Baustelle" dig
## into, tip onto, push, roll flat and fill with concrete. One picture for both halves of the split
## screen (the graphics card lifts one flat mesh, assets/shaders/earth.gdshader), one height field for
## the physics. Nothing gets steeper than SLOPE: the earth slides until a kart can drive out of every hole.
##
## Digging and tipping hand over cubic metres, so what somebody takes out of the pit is what lies on
## the hill afterwards.

const N := 129                   ## points along a side
const CELL := 0.75               ## metres between two of them
const SIDE := (N - 1) * CELL     ## 96 m
const AREA := CELL * CELL
const SLOPE := 0.56              ## metres down per metre: earth lies still up to here
const STEP := SLOPE * CELL
const STEP_ACROSS := STEP * 1.41421356
const BODY_EVERY := 4            ## physics ticks between two new collision shapes (30 a second)
const SLIDES := 260              ## cells at most that one tick may look at while earth slides
## What lies on top (one channel each of the paint map). Concrete is asphalt and sand together.
enum Top { ASPHALT, GRASS, SAND, FRESH }

var h := PackedFloat32Array()    ## heights, row by row (z, then x)
var hard := PackedByteArray()    ## 1 = nobody digs or tips here (a street, a finished house)
var low := PackedFloat32Array()  ## never dug deeper than this
var paint := PackedByteArray()   ## RGBA for every point: Top
var moved := 0.0                 ## cubic metres dug so far (for the checks)
var body: StaticBody3D

var _shape := HeightMapShape3D.new()
var _mesh: MeshInstance3D
var _material: ShaderMaterial
var _height_tex: ImageTexture
var _paint_tex: ImageTexture
var _dirty_body := false
var _dirty_heights := false
var _dirty_paint := false
var _sliding := Rect2i()         ## the part that may still slide
var _row := 0                    ## ... and how far the current pass has come in it
var _slid := Rect2i()
var _ticks := 0

func _init() -> void:
	h.resize(N * N)
	hard.resize(N * N)
	low.resize(N * N)
	low.fill(-3.0)
	paint.resize(N * N * 4)

func _ready() -> void:
	body = StaticBody3D.new()
	body.name = "Ground"         # Kart: rolling onto it is no bump
	body.add_to_group(OpenMap.DRIVE)
	var holder := CollisionShape3D.new()
	_shape.map_width = N
	_shape.map_depth = N
	holder.shape = _shape
	holder.scale = Vector3.ONE * CELL
	body.add_child(holder)
	add_child(body)
	_flush_body()
	if Surf.unseen():
		return
	_height_tex = ImageTexture.create_from_image(_height_image())
	_paint_tex = ImageTexture.create_from_image(_paint_image())
	_mesh = MeshInstance3D.new()
	_mesh.name = "Relief"
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIDE, SIDE)
	plane.subdivide_width = (N - 1) * 2 - 1
	plane.subdivide_depth = (N - 1) * 2 - 1
	_mesh.mesh = plane
	_mesh.custom_aabb = AABB(Vector3(-SIDE * 0.5, -4.0, -SIDE * 0.5), Vector3(SIDE, 16.0, SIDE))
	_material = ShaderMaterial.new()
	_material.shader = load("res://assets/shaders/earth.gdshader")
	_material.set_shader_parameter("heights", _height_tex)
	_material.set_shader_parameter("paint", _paint_tex)
	_material.set_shader_parameter("side", SIDE)
	_material.set_shader_parameter("points", float(N))
	for what: String in ["soil", "asphalt", "grass"]:
		_material.set_shader_parameter(what + "_detail", SurfaceLook.texture(what + "_detail"))
		_material.set_shader_parameter(what + "_normal", SurfaceLook.texture(what + "_normal"))
	_material.set_shader_parameter("noise_tex", SurfaceLook.texture("noise"))
	_mesh.material_override = _material
	add_child(_mesh)

# --- Where things are ------------------------------------------------------------------------

func index(ix: int, iz: int) -> int:
	return iz * N + ix

## The point of the field nearest to a place (may lie outside: see inside()).
func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi((p.x - position.x + SIDE * 0.5) / CELL), roundi((p.z - position.z + SIDE * 0.5) / CELL))

func place_of(ix: int, iz: int) -> Vector3:
	return Vector3(ix * CELL - SIDE * 0.5 + position.x, h[index(ix, iz)], iz * CELL - SIDE * 0.5 + position.z)

func inside(p: Vector3) -> bool:
	return absf(p.x - position.x) < SIDE * 0.5 and absf(p.z - position.z) < SIDE * 0.5

## Height of the ground at a place, between the points.
func height_at(p: Vector3) -> float:
	var fx := clampf((p.x - position.x + SIDE * 0.5) / CELL, 0.0, N - 1.001)
	var fz := clampf((p.z - position.z + SIDE * 0.5) / CELL, 0.0, N - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix
	fz -= iz
	var i := index(ix, iz)
	return lerpf(lerpf(h[i], h[i + 1], fx), lerpf(h[i + N], h[i + N + 1], fx), fz)

func on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, height_at(p), p.z)

## The points within `radius` of a place, as a rectangle inside the field.
func around(p: Vector3, radius: float) -> Rect2i:
	var c := cell_of(p)
	var r := ceili(radius / CELL)
	return Rect2i(c.x - r, c.y - r, r * 2 + 1, r * 2 + 1).intersection(Rect2i(1, 1, N - 2, N - 2))

func is_soft(p: Vector3) -> bool:
	var c := cell_of(p)
	return c.x > 0 and c.y > 0 and c.x < N - 1 and c.y < N - 1 and hard[index(c.x, c.y)] == 0

# --- Digging, tipping, pushing, rolling --------------------------------------------------------

## Takes a round scoop out of the ground. Never below `floor_y`. Returns the cubic metres.
func dig(at: Vector3, radius: float, depth: float, floor_y := -100.0) -> float:
	var out := 0.0
	var rect := around(at, radius)
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var i := index(ix, iz)
			if hard[i]:
				continue
			var d := _far(ix, iz, at) / radius
			if d >= 1.0:
				continue
			var want := maxf(h[i] - depth * (1.0 - d * d), maxf(low[i], floor_y))
			if want >= h[i]:
				continue
			out += h[i] - want
			h[i] = want
			_mark(i, Top.FRESH, 1.0 - d * 0.6)
			_rub(i, 0.75)
	if out > 0.0:
		_touched(rect)
	moved += out * AREA
	return out * AREA

## Lays `volume` cubic metres down as a round heap, nowhere higher than `top_y`. Returns what found room.
func heap(at: Vector3, radius: float, volume: float, top_y := 100.0) -> float:
	var rect := around(at, radius)
	var weights := PackedFloat32Array()
	var all := 0.0
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var i := index(ix, iz)
			var d := _far(ix, iz, at) / radius
			var w := 0.0 if hard[i] or d >= 1.0 or h[i] >= top_y else pow(1.0 - d * d, 2.0)
			weights.append(w)
			all += w
	if all <= 0.0:
		return 0.0
	var laid := 0.0
	var k := 0
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var w := weights[k]
			k += 1
			if w <= 0.0:
				continue
			var i := index(ix, iz)
			var up := minf(volume / AREA * w / all, top_y - h[i])
			h[i] += up
			laid += up
			_mark(i, Top.FRESH, minf(1.0, up * 4.0))
			_rub(i, up * 2.0)
	_touched(rect)
	return laid * AREA

## Pours something that runs level by itself (concrete, or earth into a hole): the lowest places
## within `radius` fill first, up to `top_y`. Returns what found room.
func fill(at: Vector3, radius: float, volume: float, top_y: float) -> float:
	var rect := around(at, radius)
	var cells := PackedInt32Array()
	var lowest := top_y
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var i := index(ix, iz)
			if hard[i] == 0 and h[i] < top_y - 0.002 and _far(ix, iz, at) < radius:
				cells.append(i)
				lowest = minf(lowest, h[i])
	if cells.is_empty():
		return 0.0
	var from := lowest
	var to := top_y
	var want := volume / AREA
	for step in 14:
		var mid := (from + to) * 0.5
		var room := 0.0
		for i in cells:
			room += maxf(0.0, mid - h[i])
		if room > want:
			to = mid
		else:
			from = mid
	var laid := 0.0
	for i in cells:
		if h[i] < from:
			laid += from - h[i]
			h[i] = from
	_touched(rect)
	return laid * AREA

## Presses the ground toward `target` (a height, or INF: toward its own mean) and calms its bumps.
func flatten(at: Vector3, radius: float, strength: float, target := INF) -> void:
	var rect := around(at, radius)
	if target == INF:
		var sum := 0.0
		var n := 0
		for iz in range(rect.position.y, rect.end.y):
			for ix in range(rect.position.x, rect.end.x):
				sum += h[index(ix, iz)]
				n += 1
		target = sum / maxi(n, 1)
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var i := index(ix, iz)
			var d := _far(ix, iz, at) / radius
			if hard[i] == 0 and d < 1.0:
				h[i] = lerpf(h[i], target, strength * (1.0 - d * d))
	_touched(rect)

## A blade as wide as `wide`, its middle at `at`, moving along `way`: everything above `blade_y` goes
## into the blade; `load` is what it holds already. The rest goes down in front of it. Returns the load.
func push(at: Vector3, way: Vector3, wide: float, blade_y: float, load: float, most: float) -> float:
	var side := Vector3(-way.z, 0.0, way.x)
	var rect := around(at, wide * 0.5 + 1.0)
	var cut := false
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var i := index(ix, iz)
			if hard[i] or h[i] <= blade_y:
				continue
			var to := Vector3(ix * CELL - SIDE * 0.5 + position.x - at.x, 0.0, iz * CELL - SIDE * 0.5 + position.z - at.z)
			if absf(to.dot(side)) > wide * 0.5 or absf(to.dot(way)) > 0.8:
				continue
			var off := minf(h[i] - blade_y, 0.5)
			h[i] -= off
			load += off * AREA
			moved += off * AREA
			_mark(i, Top.FRESH, 0.8)
			_rub(i, 0.4)
			cut = true
	if cut:
		_touched(rect)
	if load > most:
		load -= heap(at + way * 1.9, wide * 0.62, load - most * 0.92)
	return maxf(load, 0.0)

## Paints what lies on top, 0..1, softly to the edge of `radius`. It only ever grows (see wipe()).
func cover(at: Vector3, radius: float, top: Top, amount := 1.0) -> void:
	var rect := around(at, radius)
	for iz in range(rect.position.y, rect.end.y):
		for ix in range(rect.position.x, rect.end.x):
			var d := _far(ix, iz, at) / radius
			if d < 1.0:
				_mark(index(ix, iz), top, amount * smoothstep(1.0, 0.6, d))

func top_at(i: int, top: Top) -> float:
	return paint[i * 4 + top] / 255.0

func set_top(i: int, top: Top, amount: float) -> void:
	paint[i * 4 + top] = int(clampf(amount, 0.0, 1.0) * 255.0)
	_dirty_paint = true

func _mark(i: int, top: Top, amount: float) -> void:
	var k := i * 4 + top
	var v := int(clampf(amount, 0.0, 1.0) * 255.0)
	if v > paint[k]:
		paint[k] = v
		_dirty_paint = true

## Grass, asphalt and sand go where somebody digs.
func _rub(i: int, share: float) -> void:
	var keep := 1.0 - clampf(share, 0.0, 1.0)
	for k in 3:
		paint[i * 4 + k] = int(paint[i * 4 + k] * keep)
	_dirty_paint = true

func _far(ix: int, iz: int, at: Vector3) -> float:
	var dx := ix * CELL - SIDE * 0.5 + position.x - at.x
	var dz := iz * CELL - SIDE * 0.5 + position.z - at.z
	return sqrt(dx * dx + dz * dz)

## After setting heights by hand (the world's builder, a loaded evening): everything new at once.
func renew() -> void:
	_flush_body()
	_dirty_heights = true
	_dirty_paint = true

func _touched(rect: Rect2i) -> void:
	_dirty_body = true
	_dirty_heights = true
	rect = rect.grow(1).intersection(Rect2i(1, 1, N - 2, N - 2))
	_sliding = rect if _sliding.size == Vector2i.ZERO else _sliding.merge(rect)
	_row = clampi(_row, 0, _sliding.size.y)

# --- Every tick ----------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	_ticks += 1
	if _sliding.size != Vector2i.ZERO:
		_slide()
	if _dirty_body and _ticks % BODY_EVERY == 0:
		_flush_body()

## Earth slides off everything that is too steep, some rows every tick.
func _slide() -> void:
	var seen := 0
	while seen < SLIDES:
		if _row >= _sliding.size.y:
			# One pass is over: go on only where something slid.
			_sliding = _slid.grow(1).intersection(Rect2i(1, 1, N - 2, N - 2)) if _slid.size != Vector2i.ZERO else Rect2i()
			_slid = Rect2i()
			_row = 0
			return
		var iz := _sliding.position.y + _row
		_row += 1
		seen += _sliding.size.x
		var first := -1
		var last := -1
		for ix in range(_sliding.position.x, _sliding.end.x):
			var i := iz * N + ix
			if hard[i]:
				continue
			var here := h[i]
			var was := here
			for k in 4:
				var j := i + (1 if k == 0 else N if k == 1 else N + 1 if k == 2 else N - 1)
				if hard[j]:
					continue
				var steep := STEP if k < 2 else STEP_ACROSS
				var d := here - h[j]
				if d > steep + 0.01:
					var go := (d - steep) * 0.36
					here -= go
					h[j] += go
				elif d < -steep - 0.01:
					var go := (-d - steep) * 0.36
					here += go
					h[j] -= go
			if here != was:
				h[i] = here
				if first < 0:
					first = ix
				last = ix
		if first >= 0:
			var part := Rect2i(first - 1, iz, last - first + 3, 2)
			_slid = part if _slid.size == Vector2i.ZERO else _slid.merge(part)
			_dirty_body = true
			_dirty_heights = true

func is_still() -> bool:
	return _sliding.size == Vector2i.ZERO and not _dirty_body

## The ground may have risen under a kart: it is lifted along, never buried.
func carry(kart: Kart) -> void:
	if kart.ride:
		return
	var ball := kart.sphere
	if not inside(ball.global_position):
		return
	var ground := height_at(ball.global_position)
	var least := ground + Kart.BALL * 0.92
	if ball.global_position.y < least:
		# Softly, but with its middle under the ground (a load tipped right in front of it) at once:
		# from there the physics presses it further down, and it would stay buried.
		ball.global_position.y = minf(least, maxf(ground, ball.global_position.y) + 0.06)
		if ball.linear_velocity.y < 0.0:
			ball.linear_velocity.y = 0.0

func _flush_body() -> void:
	_dirty_body = false
	var scaled := PackedFloat32Array(h)
	for i in scaled.size():
		scaled[i] /= CELL
	_shape.map_data = scaled

func _process(_delta: float) -> void:
	if _mesh == null:
		return
	if _dirty_heights:
		_dirty_heights = false
		_height_tex.update(_height_image())
	if _dirty_paint:
		_dirty_paint = false
		_paint_tex.update(_paint_image())

func _height_image() -> Image:
	return Image.create_from_data(N, N, false, Image.FORMAT_RF, h.to_byte_array())

func _paint_image() -> Image:
	return Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, paint)
