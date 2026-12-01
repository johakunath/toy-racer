class_name MagicRope extends Node3D
## The glowing "magic rope" from dad's kart to the kid's kart: a candy-striped tube in strong
## colours with a soft halo and sparkles that flow from dad to the kid. Seen from every camera
## (a real tube, no billboards), so it works in both halves of the split screen.
## It shoots out from dad's end when it connects and pulls back when it lets go.

const SEGMENTS := 28
const SIDES := 8
const CORE_RADIUS := 0.16
const HALO_RADIUS := 0.42
const SAG := 0.35              ## metres the middle of the rope hangs down
const BEADS := 14              ## sparkles riding along the rope
const BEAD_COLORS: Array[Color] = [
	Color(1.0, 0.95, 0.6), Color(1.0, 0.4, 0.8), Color(0.4, 0.9, 1.0), Color(1.0, 0.8, 0.2),
]

var _core := MeshInstance3D.new()
var _halo := MeshInstance3D.new()
var _core_mesh := ArrayMesh.new()
var _halo_mesh := ArrayMesh.new()
# Both tubes are rebuilt every frame the rope shows: one ring of points per segment, written
# into arrays that are kept (drawing vertex by vertex cost 2.2 ms a frame, measured 1 Dec 2026).
var _ring_cos := PackedFloat32Array()
var _ring_sin := PackedFloat32Array()
var _indices := PackedInt32Array()
var _core_points := PackedVector3Array()
var _halo_points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _uv2s := PackedVector2Array()
var _core_mat := ShaderMaterial.new()
var _halo_mat := ShaderMaterial.new()
var _beads: Array[MeshInstance3D] = []
var _time := 0.0

func _init() -> void:
	name = "MagicRope"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_core_mat.shader = load("res://scripts/race/magic_rope_core.gdshader") as Shader
	_halo_mat.shader = load("res://scripts/race/magic_rope_halo.gdshader") as Shader
	for part: MeshInstance3D in [_core, _halo]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	_core.mesh = _core_mesh
	_halo.mesh = _halo_mesh
	_core.material_override = _core_mat
	_halo.material_override = _halo_mat
	var sparkle := load("res://assets/fx/sparkle.png") as Texture2D
	for i in BEADS:
		var bead := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.55, 0.55)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.albedo_texture = sparkle
		mat.albedo_color = BEAD_COLORS[i % BEAD_COLORS.size()] * 2.2
		mat.no_depth_test = false
		quad.material = mat
		bead.mesh = quad
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bead)
		_beads.append(bead)
	for j in SIDES + 1:
		_ring_cos.append(cos(TAU * float(j) / SIDES))
		_ring_sin.append(sin(TAU * float(j) / SIDES))
	var ring := SIDES + 1
	for k in SEGMENTS:
		for j in SIDES:
			var a := k * ring + j
			var b := (k + 1) * ring + j
			_indices.append_array(PackedInt32Array([a, b, b + 1, a, b + 1, a + 1]))
	var count := (SEGMENTS + 1) * ring
	_core_points.resize(count)
	_halo_points.resize(count)
	_normals.resize(count)
	_uvs.resize(count)
	_uv2s.resize(count)
	visible = false

## Draws the rope from `from` (dad's tail) toward `to` (the kid's nose). strength 0..1:
## 0 = gone, rising = shooting out from dad, 1 = tight and glowing.
func draw_rope(from: Vector3, to: Vector3, strength: float, delta: float) -> void:
	_time += delta
	visible = strength > 0.01
	if not visible:
		return
	var reach := clampf(strength * 1.6, 0.0, 1.0)  # the rope shoots out from dad's end
	var fade := clampf(strength * 2.0, 0.0, 1.0)
	var thick := lerpf(0.4, 1.0, clampf(strength * 1.4, 0.0, 1.0))
	_core_mat.set_shader_parameter("fade", fade)
	_halo_mat.set_shader_parameter("fade", fade)
	var length := from.distance_to(to)
	_build_tubes(from, to, reach, thick, length)
	for i in _beads.size():
		var bead := _beads[i]
		var t := fposmod(float(i) / BEADS + _time * 0.5, 1.0)
		bead.visible = t < reach
		if not bead.visible:
			continue
		var p := _point(from, to, t)
		var side := _side(from, to)
		var spin := _time * 6.0 + float(i) * 1.7
		p += side * cos(spin) * 0.2 + Vector3.UP * sin(spin) * 0.2
		bead.global_position = p
		var twinkle := 0.6 + 0.5 * absf(sin(_time * 7.0 + float(i) * 2.3))
		bead.scale = Vector3.ONE * twinkle * fade

## A point on the rope (t = 0 at dad, 1 at the kid): a gentle hanging curve with a small wave.
func _point(from: Vector3, to: Vector3, t: float) -> Vector3:
	var p := from.lerp(to, t)
	var hang := sin(t * PI)
	p.y -= SAG * hang
	p += _side(from, to) * sin(_time * 4.0 + t * 7.0) * 0.12 * hang
	return p

func _side(from: Vector3, to: Vector3) -> Vector3:
	var d := to - from
	d.y = 0.0
	if d.length_squared() < 0.0001:
		return Vector3.RIGHT
	return Vector3.UP.cross(d.normalized())

## The core and its halo: the same rings of points, two radii.
func _build_tubes(from: Vector3, to: Vector3, reach: float, thick: float, length: float) -> void:
	var i := 0
	for k in SEGMENTS + 1:
		var t := reach * float(k) / SEGMENTS
		var p := _point(from, to, t)
		var ahead := _point(from, to, minf(t + 0.01, 1.0))
		var behind := _point(from, to, maxf(t - 0.01, 0.0))
		var tangent := (ahead - behind).normalized()
		var right := tangent.cross(Vector3.UP)
		if right.length_squared() < 0.0001:
			right = Vector3.RIGHT
		right = right.normalized()
		var up := right.cross(tangent).normalized()
		# Thinner at both ends, so the rope looks tied on instead of cut off.
		var taper := clampf(minf(t, reach - t) * length / 0.6, 0.35, 1.0) * thick
		# UV2.x fades the free end while the rope is still shooting out.
		var end_fade := 1.0 if reach >= 1.0 else clampf((reach - t) * 6.0, 0.0, 1.0)
		for j in SIDES + 1:
			var n := right * _ring_cos[j] + up * _ring_sin[j]
			_normals[i] = n
			_core_points[i] = p + n * (CORE_RADIUS * taper)
			_halo_points[i] = p + n * (HALO_RADIUS * taper)
			_uvs[i] = Vector2(t * length, float(j) / SIDES)
			_uv2s[i] = Vector2(end_fade, 0.0)
			i += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2s
	arrays[Mesh.ARRAY_INDEX] = _indices
	arrays[Mesh.ARRAY_VERTEX] = _core_points
	_core_mesh.clear_surfaces()
	_core_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	arrays[Mesh.ARRAY_VERTEX] = _halo_points
	_halo_mesh.clear_surfaces()
	_halo_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
