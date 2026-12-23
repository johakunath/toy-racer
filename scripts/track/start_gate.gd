class_name StartGate extends Node3D
## The arch over the start line: a round toy arch in chequered blocks on two chunky feet, with a sign,
## a string of lights and flags. Takes the place of the plain model the track builders put there
## (SurfaceLook), so it only exists where something is drawn; it touches nobody.

const STEPS := 40
const C_WHITE := Color("f4f5f9")
const C_BLACK := Color("23242c")
const C_YELLOW := Color("ffc81e")
const C_RED := Color("e3241b")
const C_BLUE := Color("1d6fe0")

## `half` = middle of the road to the middle of a foot.
var _half := 4.4
var _phase := 0.0
var _bulbs: Array[StandardMaterial3D] = []

func _init(half := 4.4) -> void:
	_half = half
	name = "StartGate"

func _ready() -> void:
	var rise := 1.6                      # straight part above the foot
	var parts := ToyParts.new(0.3, 0.6)
	for side: float in [-1.0, 1.0]:
		parts.box(Vector3(side * _half, 0.35, 0), Vector3(1.25, 0.8, 1.5), C_BLUE)
		parts.box(Vector3(side * _half, 0.86, 0), Vector3(1.0, 0.26, 1.24), C_YELLOW)
		for x: float in [-0.35, 0.35]:
			for z: float in [-0.45, 0.45]:
				parts.cylinder(Vector3(side * _half + x * 0.8, 1.03, z * 0.8), 0.13, 0.13, 0.1, C_YELLOW, Basis.IDENTITY, 14)
	add_child(parts.build())

	# The arch: a rounded bar bent over the road, white and black blocks with a yellow lining.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := _profile(0.36, 0.5, 0.1)
	var path: Array[Vector3] = []       # x, y, angle of the outward direction
	for k in 4:
		path.append(Vector3(_half, 0.95 + (rise - 0.95) * k / 4.0, 0.0))
	for k in STEPS + 1:
		var a := PI * k / STEPS
		path.append(Vector3(cos(a) * _half, rise + sin(a) * (_half * 0.98), a))
	for k in 4:
		path.append(Vector3(-_half, rise - (rise - 0.95) * (k + 1) / 4.0, PI))
	for k in path.size() - 1:
		var block := k / 2 % 2 == 0
		for j in profile.size():
			var p := profile[j]
			var q := profile[(j + 1) % profile.size()]
			var lining := (p.x + q.x) * 0.5 < -0.3
			var color := C_YELLOW if lining else (C_WHITE if block else C_BLACK)
			var corners: Array = [[path[k], p], [path[k], q], [path[k + 1], q], [path[k + 1], p]]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				var at: Vector3 = corners[idx][0]
				var c: Vector4 = corners[idx][1]
				var out := Vector3(cos(at.z), sin(at.z), 0)
				st.set_color(color)
				st.set_normal((out * c.z + Vector3.BACK * c.w).normalized())
				st.add_vertex(Vector3(at.x, at.y, 0) + out * c.x + Vector3.BACK * c.y)
	var arch := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.35
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.6
	st.set_material(paint)
	arch.mesh = st.commit()
	add_child(arch)

	# The sign on top, readable from both sides.
	var top := rise + _half * 0.98
	var sign_parts := ToyParts.new(0.3, 0.6)
	sign_parts.box(Vector3(0, top - 0.05, 0), Vector3(3.6, 1.15, 1.16), C_RED)
	sign_parts.box(Vector3(0, top - 0.05, 0), Vector3(3.3, 0.86, 1.26), C_BLUE)
	add_child(sign_parts.build())
	for face: float in [0.0, PI]:
		var text := TextMesh.new()
		text.text = "START" if face > 0.0 else "ZIEL"
		text.font_size = 64
		text.pixel_size = 0.0088
		text.depth = 0.1
		var ink := StandardMaterial3D.new()
		ink.albedo_color = C_WHITE
		ink.roughness = 0.4
		text.material = ink
		var letters := MeshInstance3D.new()
		letters.mesh = text
		letters.basis = Basis(Vector3.UP, face)
		letters.position = Vector3(0, top - 0.05, 0) + letters.basis.z * 0.66
		add_child(letters)

	# Lights along both edges of the arch: two groups that blink in turns.
	var ball := SphereMesh.new()
	ball.radius = 0.085
	ball.height = 0.17
	ball.radial_segments = 12
	ball.rings = 6
	for group in 2:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.85, 0.5)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.72, 0.3)
		_bulbs.append(glow)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = ball
		var spots: Array[Vector3] = []
		for k in 23:
			var a := PI * (k + 0.5) / 23.0
			if k % 2 != group or absf(a - PI * 0.5) < 0.44:
				continue
			for z: float in [-0.53, 0.53]:
				spots.append(Vector3(cos(a) * _half, rise + sin(a) * _half * 0.98, z))
		multi.instance_count = spots.size()
		for k in spots.size():
			multi.set_instance_transform(k, Transform3D(Basis.IDENTITY, spots[k]))
		var string := MultiMeshInstance3D.new()
		string.multimesh = multi
		string.material_override = glow
		string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(string)

func _process(delta: float) -> void:
	_phase += delta
	for group in 2:
		_bulbs[group].emission_energy_multiplier = 0.5 + 2.6 * smoothstep(-0.25, 0.25, sin(_phase * 2.6 + group * PI))

## Cross-section of the arch (outward, along the road, and the normal there): a rounded rectangle.
static func _profile(half_out: float, half_along: float, r: float) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for corner in 4:
		var mid := Vector2(half_out - r, half_along - r) * Vector2([1, -1, -1, 1][corner], [1, 1, -1, -1][corner])
		for k in 5:
			var n := Vector2.from_angle(PI * 0.5 * corner + PI * 0.5 * k / 4.0)
			out.append(Vector4(mid.x + n.x * r, mid.y + n.y * r, n.x, n.y))
	return out
