class_name Horizon extends Node3D
## The country round an outdoor track, so the lawn does not end in nothing: rolling hills with
## meadows, woods and single trees, and blue mountains with snow far behind. Only to look at:
## no collision, no shadows, built when the track loads (Atmosphere).

const RINGS := 58
const SPOKES := 300
const FAR := 1150.0              ## metres from the middle to the last mountains
const TREES := 620

var _middle := Vector3.ZERO
var _half := Vector2.ZERO        ## half size of the flat area that must stay free
var _hills := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _palette := "summer"
var _height := 1.0

func _init(middle: Vector3, size: Vector3, ground_y: float, palette: String, height := 1.0) -> void:
	name = "Horizon"
	_middle = Vector3(middle.x, ground_y, middle.z)
	_half = Vector2(size.x * 0.5 + 52.0, size.z * 0.5 + 52.0)
	_palette = palette
	_height = height
	_hills.seed = 12
	_hills.frequency = 0.0075
	_hills.fractal_octaves = 3
	_ridge.seed = 5
	_ridge.frequency = 0.0029
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.fractal_octaves = 5
	_ridge.domain_warp_enabled = true
	_ridge.domain_warp_amplitude = 40.0
	_ridge.domain_warp_frequency = 0.006

func _ready() -> void:
	_build_ground()
	_build_trees()

## Distance outside the free area (0 at its rounded edge).
func _outside(x: float, z: float) -> float:
	var q := Vector2(absf(x), absf(z)) - _half + Vector2(30, 30)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 30.0

## x = height over the lawn, y = how much of it is mountain.
func _land(x: float, z: float) -> Vector2:
	var land := _hill_at(x, z)
	if _palette != "beach":
		return land
	# By the sea: gentle country that slopes down under the water.
	var wx := x + _middle.x
	var wz := z + _middle.z
	var inland := Shore.z_at(wx) - wz
	land.x *= smoothstep(8.0, 150.0, inland)
	land.x = minf(land.x, Shore.bed(wx, wz) - _middle.y)
	return Vector2(land.x, land.y * smoothstep(60.0, 220.0, inland))

## How sandy the land is there (0..1).
func _sand(x: float, z: float) -> float:
	if _palette != "beach":
		return 0.0
	var inland := Shore.z_at(x + _middle.x) - (z + _middle.z) + 14.0 * _hills.get_noise_2d(x * 3.0, z * 3.0)
	return maxf(1.0 - smoothstep(22.0, 70.0, _outside(x, z) + 30.0 * _hills.get_noise_2d(x * 2.0, z * 2.0)), 1.0 - smoothstep(16.0, 46.0, inland))

func _hill_at(x: float, z: float) -> Vector2:
	var out := _outside(x, z)
	if out <= 0.0:
		return Vector2(-0.6, 0.0)
	var n := _hills.get_noise_2d(x, z) * 0.5 + 0.5
	var hill := smoothstep(0.0, 130.0, out) * (4.0 + 30.0 * n * n + 10.0 * smoothstep(100.0, 400.0, out))
	var share := smoothstep(300.0, 520.0, out)
	var peak := (_ridge.get_noise_2d(x, z) * 0.5 + 0.5)
	var massif := 0.45 + 0.9 * smoothstep(-0.35, 0.4, _hills.get_noise_2d(x * 0.33 + 900.0, z * 0.33))
	var mountain := share * (16.0 + 128.0 * massif * pow(peak, 1.45))
	mountain *= 1.0 - 0.75 * smoothstep(700.0, 1000.0, out)
	return Vector2((hill * (1.0 - share * 0.5) + mountain) * _height - 0.6 * (1.0 - smoothstep(0.0, 12.0, out)), share)

func _build_ground() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for r in RINGS:
		var f := float(r) / (RINGS - 1)
		for s in SPOKES + 1:
			var a := TAU * s / SPOKES
			var dir := Vector2(cos(a), sin(a))
			# From just inside the free area's edge outward, tighter near it.
			var edge := minf(_half.x / maxf(absf(dir.x), 0.001), _half.y / maxf(absf(dir.y), 0.001))
			var d := lerpf(edge * 0.93, maxf(FAR, edge * 1.5), pow(f, 1.7))
			var p := dir * d
			var land := _land(p.x, p.y)
			verts.append(Vector3(p.x, land.x, p.y))
			var e := 3.0 + d * 0.012
			var dx := _land(p.x + e, p.y).x - _land(p.x - e, p.y).x
			var dz := _land(p.x, p.y + e).x - _land(p.x, p.y - e).x
			normals.append(Vector3(-dx, 2.0 * e, -dz).normalized())
			colors.append(Color(land.y, _sand(p.x, p.y), 0))
	for r in RINGS - 1:
		for s in SPOKES:
			var i := r * (SPOKES + 1) + s
			var j := i + SPOKES + 1
			indices.append_array([i, j, i + 1, i + 1, j, j + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = "Hills"
	node.mesh = mesh
	node.material_override = SurfaceLook.hills(_palette)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = _middle
	add_child(node)

func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var places: Array[Transform3D] = []
	for attempt in TREES * 6:
		if places.size() >= TREES:
			break
		var a := rng.randf() * TAU
		var dir := Vector2(cos(a), sin(a))
		var edge := minf(_half.x / maxf(absf(dir.x), 0.001), _half.y / maxf(absf(dir.y), 0.001))
		var p := dir * (edge + 6.0 + 210.0 * pow(rng.randf(), 1.5))
		# In groves, with open meadows between.
		if _hills.get_noise_2d(p.x * 3.0 + 500.0, p.y * 3.0) < 0.05 and rng.randf() < 0.85:
			continue
		if _palette == "beach" and _sand(p.x, p.y) > 0.35:
			continue
		var tall := rng.randf_range(7.0, 11.5)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(tall, tall, tall))
		places.append(Transform3D(basis, _middle + Vector3(p.x, _land(p.x, p.y).x - 0.15, p.y)))
	Foliage.plant(self, places, [Foliage.Kind.OAK, Foliage.Kind.LINDEN, Foliage.Kind.FIR, Foliage.Kind.SPRUCE, Foliage.Kind.OAK], _palette, true)
