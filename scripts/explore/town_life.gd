class_name TownLife extends Node3D
## What moves in Spielzeugstadt (the still town comes from tools/build_town.gd): the fountain on
## the roundabout; the car wash: its brushes spin, and a kart driving through gets a cloud of
## soap bubbles and comes out sparkling with a happy "pling"; the paint shop: a kart driving
## through gets the next colour (the Kart; toy vehicles get a sparkle). Nothing here has collision.

@export var fountain := Vector3.INF            ## foot of the fountain (INF: none)
@export var car_wash := Transform3D.IDENTITY   ## centre of the car wash, +z along the way through
@export var paint_shop := Transform3D.IDENTITY ## centre of the paint shop, +z along the way through

const DROPS := 90
const FOUNTAIN_RATE := 40.0      ## drops per second
const WASH_HALF := Vector2(6.0, 8.0)  ## half width and half length inside the car wash
const BRUSH_SPIN := 6.0          ## radians per second
const C_WATER := Color(0.55, 0.8, 1.0, 0.75)
const C_SOAP := Color(1.0, 1.0, 1.0, 0.7)
const BRUSH_COLORS: Array[Color] = [Color("e3241b"), Color("2f7fe8"), Color("ffc81e")]
## The paint shop's colours, one after the other: the player colours and a few extra.
const PAINTS: Array[Color] = [Color("e8483f"), Color("3b8beb"), Color("3fbf5f"), Color("f2b90f"), Color("a55de0"),
	Color("f08a24"), Color("ff6fb5"), Color("22c7c7"), Color("1c1d24"), Color("f4f6fb")]
const SHOP_HALF := Vector2(6.0, 8.0)

var _drops: Array[MeshInstance3D] = []
var _vel: Array[Vector3] = []
var _age := PackedFloat32Array()
var _next := 0
var _emit := 0.0
var _water: StandardMaterial3D
var _soap: StandardMaterial3D
var _brushes: Array[Node3D] = []
var _karts: Array[Node3D] = []
var _scan_wait := 0.0
var _inside := {}                ## kart -> it was in the car wash last frame
var _pling: AudioStreamPlayer3D
var _in_shop := {}               ## kart -> it was in the paint shop last frame
var _next_paint := 0
var _paint_mats := {}            ## Color -> material for paint drops

func _ready() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 4
	_water = _mat(C_WATER, 0.3)
	_soap = _mat(C_SOAP, 0.15)
	for k in DROPS:
		var drop := MeshInstance3D.new()
		drop.mesh = mesh
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.top_level = true
		drop.visible = false
		add_child(drop)
		_drops.append(drop)
		_vel.append(Vector3.ZERO)
	_age.resize(DROPS)
	_age.fill(99.0)
	_build_brushes()
	_pling = AudioStreamPlayer3D.new()
	_pling.stream = load("res://assets/sfx/found.wav")
	_pling.bus = &"Effects"
	_pling.volume_db = -6.0
	_pling.max_distance = 50.0
	add_child(_pling)

func _mat(color: Color, glow: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = glow
	return mat

## Two tall brushes on the sides and one lying across the top.
func _build_brushes() -> void:
	for k in 3:
		var holder := Node3D.new()
		holder.top_level = true
		add_child(holder)
		var basis := car_wash.basis
		if k < 2:
			holder.global_transform = Transform3D(basis, car_wash * Vector3((-1.0 if k == 0 else 1.0) * (WASH_HALF.x - 1.6), 2.8, -2.5))
		else:
			holder.global_transform = Transform3D(basis * Basis(Vector3.BACK, PI * 0.5), car_wash * Vector3(0, 5.6, 2.5))
		for b in 10:
			var bristle := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.18
			cyl.bottom_radius = 0.18
			cyl.height = 5.0 if k < 2 else 9.0
			bristle.mesh = cyl
			bristle.material_override = ToyParts.material(BRUSH_COLORS[(b + k) % BRUSH_COLORS.size()], 0.9)
			var a := TAU * b / 10.0
			bristle.position = Vector3(cos(a) * 0.75, 0, sin(a) * 0.75)
			holder.add_child(bristle)
		_brushes.append(holder)

func _process(delta: float) -> void:
	_scan(delta)
	for k in _brushes.size():
		_brushes[k].rotate_object_local(Vector3.UP, BRUSH_SPIN * delta * (1.0 if k != 1 else -1.0))
	if fountain != Vector3.INF:
		_emit += delta * FOUNTAIN_RATE
		while _emit >= 1.0:
			_emit -= 1.0
			var a := randf() * TAU
			var v := Vector3(cos(a) * randf_range(0.6, 1.3), randf_range(5.0, 6.5), sin(a) * randf_range(0.6, 1.3))
			_spawn(fountain + Vector3(0, 3.6, 0), v, randf_range(0.14, 0.24), _water)
	for kart in _karts:
		if is_instance_valid(kart):
			_wash(kart)
			_paint(kart)
	for k in DROPS:
		if _age[k] > 50.0:
			continue
		_age[k] += delta
		_vel[k].y -= 9.8 * delta
		var drop := _drops[k]
		drop.global_position += _vel[k] * delta
		if drop.global_position.y < 0.0 or _age[k] > 2.5:
			_age[k] = 99.0
			drop.visible = false

func _scan(delta: float) -> void:
	_scan_wait -= delta
	if _scan_wait > 0.0:
		return
	_scan_wait = 1.0
	_karts.clear()
	for node in get_tree().root.find_children("*", "Kart", true, false):
		_karts.append(node as Node3D)

## Soap bubbles round a kart inside the car wash; a sparkle and a "pling" when it comes out.
func _wash(kart: Node3D) -> void:
	var at: Vector3 = kart.call("ground_position")
	var local := car_wash.affine_inverse() * at
	var inside := absf(local.x) < WASH_HALF.x and absf(local.z) < WASH_HALF.y and at.y < 3.0
	if inside and randf() < 0.5:
		var v := Vector3(randf_range(-1.5, 1.5), randf_range(1.0, 2.5), randf_range(-1.5, 1.5))
		_spawn(at + Vector3(randf_range(-1, 1), 1.5, randf_range(-1, 1)), v * 0.6, randf_range(0.3, 0.6), _soap)
	if _inside.get(kart, false) and not inside:
		for k in 12:
			var a := TAU * k / 12.0
			_spawn(at + Vector3(0, 1.2, 0), Vector3(cos(a) * 2.5, 3.5, sin(a) * 2.5), 0.2, _water)
		_pling.global_position = at
		_pling.play()
	_inside[kart] = inside

## Into the paint shop: the next colour, and a splash of drops in it.
func _paint(kart: Node3D) -> void:
	if paint_shop == Transform3D.IDENTITY:
		return
	var at: Vector3 = kart.call("ground_position")
	var local := paint_shop.affine_inverse() * at
	var inside := absf(local.x) < SHOP_HALF.x and absf(local.z) < SHOP_HALF.y * 0.5 and at.y < 3.0
	if inside and not _in_shop.get(kart, false):
		var visual := kart.get("visual") as Node
		var had: Color = visual.get("paint_color") if visual else Color.BLACK
		var color := PAINTS[_next_paint % PAINTS.size()]
		_next_paint += 1
		if color.is_equal_approx(had):  # never the colour it already has
			color = PAINTS[_next_paint % PAINTS.size()]
			_next_paint += 1
		var painted: bool = visual.call("repaint", color) if visual else false
		if not _paint_mats.has(color):
			_paint_mats[color] = _mat(color, 0.4)
		for k in 16:
			var a := TAU * k / 16.0
			var v := Vector3(cos(a) * 2.5, randf_range(2.5, 4.5), sin(a) * 2.5)
			_spawn(at + Vector3(0, 1.0, 0), v, 0.25, _paint_mats[color] if painted else _water)
		_pling.global_position = at
		_pling.play()
	_in_shop[kart] = inside

func _spawn(at: Vector3, v: Vector3, size: float, mat: Material) -> void:
	var k := _next
	_next = (_next + 1) % DROPS
	_age[k] = 0.0
	_vel[k] = v
	var drop := _drops[k]
	drop.material_override = mat
	drop.visible = true
	drop.global_position = at
	drop.scale = Vector3.ONE * size
