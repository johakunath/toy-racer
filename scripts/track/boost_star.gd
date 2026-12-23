class_name BoostStar extends Area3D
## A spinning star on the track. Drive through it to get an item, with a sound and a sparkle.
## Every kart has its own star: one kart taking it pops it for a moment, but it stays there for
## the others, so the karts at the back get items too (Mario Kart item boxes).

const PICKUP_RADIUS := 0.7       ## metres (plus the kart ball's 0.5): drive through it, not past it
const KART_COOLDOWN := 6.0       ## seconds before the same kart can take this star again
const REGROW_SECONDS := 0.5      ## the popped star grows back this fast for the others

@onready var mesh_instance: MeshInstance3D = $Star
@onready var burst: GPUParticles3D = $Burst
@onready var sound: AudioStreamPlayer3D = $Sound

var _time := 0.0
var _hidden_for := 0.0
var _taken_at := {}              ## kart instance id -> time it took this star
static var _shared_mesh: ArrayMesh
static var _gold: StandardMaterial3D
static var _halo: QuadMesh

func _ready() -> void:
	if _shared_mesh == null:
		_shared_mesh = _build_star_mesh(0.6, 0.31, 0.2)
	mesh_instance.mesh = _shared_mesh
	_time = randf() * TAU
	if DisplayServer.get_name() != "headless":
		_dress()
	var shape := ($Shape as CollisionShape3D).shape as SphereShape3D
	if shape and shape.radius != PICKUP_RADIUS:
		var small := shape.duplicate() as SphereShape3D
		small.radius = PICKUP_RADIUS
		($Shape as CollisionShape3D).shape = small
	body_entered.connect(_on_body_entered)

## Shiny gold and a soft halo that always faces the camera.
func _dress() -> void:
	if _gold == null:
		_gold = StandardMaterial3D.new()
		_gold.albedo_color = Color(1.0, 0.72, 0.06)
		_gold.metallic = 0.35
		_gold.roughness = 0.22
		_gold.clearcoat_enabled = true
		_gold.clearcoat = 1.0
		_gold.clearcoat_roughness = 0.08
		_gold.rim_enabled = true
		_gold.rim = 0.6
		_gold.rim_tint = 0.4
		_gold.emission_enabled = true
		_gold.emission = Color(1.0, 0.5, 0.02)
		_gold.emission_energy_multiplier = 0.55
		_halo = QuadMesh.new()
		_halo.size = Vector2(2.3, 2.3)
		var shine := StandardMaterial3D.new()
		shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		shine.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		shine.albedo_texture = load("res://assets/fx/dot.png")
		shine.albedo_color = Color(1.0, 0.62, 0.12, 0.3)
		shine.disable_fog = true
		_halo.material = shine
	mesh_instance.material_override = _gold
	var halo := MeshInstance3D.new()
	halo.mesh = _halo
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_instance.add_child(halo)

func _process(delta: float) -> void:
	_time += delta
	mesh_instance.rotation.y = _time * 2.2
	mesh_instance.position.y = 0.95 + sin(_time * 2.5) * 0.1
	if _hidden_for > 0.0:
		_hidden_for -= delta
		if _hidden_for <= 0.0:
			mesh_instance.visible = true
			mesh_instance.scale = Vector3.ONE * 0.01
	elif mesh_instance.scale.x < 1.0:
		mesh_instance.scale = mesh_instance.scale.lerp(Vector3.ONE, minf(1.0, delta * 8.0))

func _on_body_entered(body: Node) -> void:
	var kart := body.get_parent() as Kart
	if kart == null:
		return
	var now := _time  # game time: headless checks run faster than real time
	var id := kart.get_instance_id()
	if _taken_at.has(id) and now - float(_taken_at[id]) < KART_COOLDOWN:
		return
	if not kart.give_item():
		return  # hands full: the star stays for later
	_taken_at[id] = now
	mesh_instance.visible = false
	_hidden_for = REGROW_SECONDS
	burst.restart()
	burst.emitting = true
	sound.pitch_scale = randf_range(0.95, 1.08)
	sound.play()

## A puffy five-point star with round tips, pointing up, facing +Z.
static func _build_star_mesh(outer: float, inner: float, depth: float) -> ArrayMesh:
	var around := 80
	var rings := 9
	var rim := PackedVector2Array()
	for i in around:
		var a := TAU * i / around
		# Straight-sided star, then softened toward a circle at the tips and in the notches.
		var u := fposmod(a, TAU / 5.0) / (TAU / 5.0)
		var half := absf(u - 0.5) * 2.0          # 1 at a tip, 0 in a notch
		var tip := Vector2(outer, 0.0)
		var notch := Vector2.from_angle(PI / 5.0) * inner
		var ray := Vector2.from_angle((1.0 - half) * PI / 5.0)
		var side := notch - tip
		var r := tip.cross(side) / ray.cross(side)
		r -= (outer - inner) * 0.17 * exp(-pow((1.0 - half) * 5.0, 2.0))
		r += (outer - inner) * 0.1 * exp(-pow(half * 4.5, 2.0))
		rim.append(Vector2.from_angle(a + PI / 2.0) * r)
	var spot := func(ring: int, i: int, side: float) -> Vector3:
		var f := sin(PI * 0.5 * ring / rings)
		var p := rim[posmod(i, around)] * f
		return Vector3(p.x, p.y, side * depth * pow(maxf(1.0 - f * f, 0.0), 0.5))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		for ring in rings:
			for i in around:
				var corners: Array[Vector2i] = [Vector2i(ring, i), Vector2i(ring + 1, i), Vector2i(ring + 1, i + 1), Vector2i(ring, i + 1)]
				var order := [0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]
				for k: int in order:
					var c := corners[k]
					var across: Vector3 = spot.call(mini(c.x + 1, rings), c.y, side) - spot.call(maxi(c.x - 1, 0), c.y, side)
					var along: Vector3 = spot.call(maxi(c.x, 1), c.y + 1, side) - spot.call(maxi(c.x, 1), c.y - 1, side)
					var n := across.cross(along).normalized() * side
					if c.x == 0:
						n = Vector3(0, 0, side)
					elif c.x == rings:
						n = Vector3(rim[posmod(c.y, around)].x, rim[posmod(c.y, around)].y, 0.0).normalized()
					st.set_normal(n)
					st.add_vertex(spot.call(c.x, c.y, side))
	st.index()
	return st.commit()
