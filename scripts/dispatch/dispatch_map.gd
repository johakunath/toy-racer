class_name DispatchMap extends Control
## The map on the desk of the "Leitstelle": the real town from above, taken once when the game
## starts. A call is a bubble with a picture of who needs help, standing where it happened; a
## vehicle on its way is its sticker, with a dotted line to where it goes.

const LO := Vector2(-126.0, -108.0)   ## the part of the town it shows (x, z)
const HI := Vector2(126.0, 108.0)
const SHAPE := (126.0 * 2.0) / (108.0 * 2.0)
const BIG := Vector2(236, 170)        ## a call that rings
const SMALL := Vector2(118, 85)       ## one that is being helped
const STICKER := 104.0
const STEP := 5.0                     ## metres between two dots of a way
const PICTURE_AT: Array[float] = [0.15, 1.6]     ## seconds after the ring: its picture is taken

class Pin extends Control:
	var call: Dispatch.Call
	var spot := Vector2.ZERO            ## where its tip points, on the map
	var eyes := SubViewport.new()
	var camera := Camera3D.new()
	var age := 0.0
	var pop := 0.0
	var small := 0.0
	var happy := false
	var ring := 0.0

	func _draw() -> void:
		var half := size * 0.5
		var color := Color("ff3b30") if call.step == Dispatch.Step.RINGING else Color("35c25a") if happy else UiKit.PAPER
		if call.step == Dispatch.Step.RINGING:
			for k in 2:
				var t := fposmod(age * 0.9 + k * 0.5, 1.0)
				draw_arc(Vector2(half.x, size.y + 24.0), 20.0 + 60.0 * t, 0, TAU, 40, Color(color, (1.0 - t) * 0.9), 8.0, true)
		var tail := PackedVector2Array([Vector2(half.x - 22, size.y - 6), Vector2(half.x + 22, size.y - 6), Vector2(half.x, size.y + 26)])
		draw_colored_polygon(tail, color)
		draw_style_box(UiKit.box(color, 30), Rect2(Vector2(-9, -9), size + Vector2(18, 18)))

var _game: Dispatch
var _town := SubViewport.new()
var _picture := TextureRect.new()
var _ways := Control.new()
var _pins: Array[Pin] = []
var _stickers := {}                   ## Dispatch.Unit -> TextureRect
var _lines := {}                      ## Dispatch.Unit -> PackedVector2Array (town, x and z)
var _wait := 0.0
var _age := 0.0
var _warm := 0

func _init(game: Dispatch) -> void:
	_game = game
	name = "Map"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_town.size = Vector2i(1008, 864)
	_town.msaa_3d = Viewport.MSAA_4X
	_town.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_town)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = HI.y - LO.y
	camera.near = 1.0
	camera.far = 120.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3((LO.x + HI.x) * 0.5, 70.0, (LO.y + HI.y) * 0.5))
	_town.add_child(camera)
	camera.current = true
	_picture.texture = _town.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.modulate.a = 0.0
	var mask := DispatchDesk.round_mask()
	mask.add_child(_picture)
	add_child(mask)
	_ways.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ways.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ways.draw.connect(_draw_ways)
	add_child(_ways)
	for unit in game.units:
		var sticker := TextureRect.new()
		sticker.texture = Album.picture(("toy_" if unit.vehicle.begins_with("paper_") else "kart_") + unit.vehicle)
		sticker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sticker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sticker.size = Vector2.ONE * STICKER
		sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sticker.visible = false
		add_child(sticker)
		_stickers[unit] = sticker
	add_child(DispatchDesk.rim())

func on_map(at: Vector2) -> Vector2:
	return (at - LO) / (HI - LO) * size

func ring(call: Dispatch.Call) -> void:
	var pin := Pin.new()
	pin.call = call
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.eyes.size = Vector2i(472, 340)
	pin.eyes.msaa_3d = Viewport.MSAA_4X
	pin.eyes.render_target_update_mode = SubViewport.UPDATE_DISABLED
	pin.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pin.camera.fov = 42.0
	pin.camera.far = 1200.0
	pin.eyes.add_child(pin.camera)
	pin.add_child(pin.eyes)
	var view := call.job.picture()
	var scene := call.def.scene_transform(call.job.picture_stop())
	pin.camera.look_at_from_position(scene * view[0], scene * view[1], Vector3.UP)
	var picture := RescueGarage.framed(pin.eyes.get_texture(), 24)
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	pin.add_child(picture)
	_pins.append(pin)
	add_child(pin)
	move_child(pin, get_child_count() - 2)      # under the map's edge

func sent(call: Dispatch.Call) -> void:
	_wait = 0.0
	_pin(call).age = 0.0

func on_air(call: Dispatch.Call) -> void:
	_pin(call).ring = 1.0

func helped(call: Dispatch.Call) -> void:
	var pin := _pin(call)
	pin.happy = true
	pin.pop = 0.4
	var star := UiKit.icon_rect("star", 54, Color.WHITE)
	star.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	star.offset_left = -40
	star.offset_top = -40
	star.offset_right = 14
	star.offset_bottom = 14
	pin.add_child(star)

func picture_of(call: Dispatch.Call) -> Texture2D:
	return _pin(call).eyes.get_texture()

func turn_to_evening(u: float) -> void:
	_picture.self_modulate = Color.WHITE.lerp(Color(0.55, 0.58, 0.92), u)

func _pin(call: Dispatch.Call) -> Pin:
	for pin in _pins:
		if pin.call == call:
			return pin
	return null

func _process(delta: float) -> void:
	_age += delta
	if _warm < 12:                    # the town's picture, once everything stands
		_warm += 1
		if _warm == 12:
			_clear_the_air()
			_town.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_picture.modulate.a = move_toward(_picture.modulate.a, 1.0, delta * 2.0)
	for pin in _pins:
		_move_pin(pin, delta)
	_wait -= delta
	if _wait <= 0.0 and _game.map.is_ready():
		_wait = 0.5
		for unit in _game.units:
			_lines[unit] = _way_of(unit)
	for unit: Dispatch.Unit in _stickers:
		var sticker: TextureRect = _stickers[unit]
		sticker.visible = unit.explorer != null
		if unit.explorer:
			var at := unit.explorer.kart.ground_position()
			sticker.position = on_map(Vector2(at.x, at.z)) - sticker.size * Vector2(0.5, 0.72)
			sticker.rotation = sin(_age * 9.0) * 0.06 if unit.trip != Dispatch.Trip.THERE else 0.0
			sticker.pivot_offset = sticker.size * 0.5
	_ways.queue_redraw()

## The town's own light, but without its haze: from up here it would lie over everything.
func _clear_the_air() -> void:
	var air := _game.world.find_child("Environment", true, false) as WorldEnvironment
	if air and air.environment:
		var clear := air.environment.duplicate() as Environment
		clear.fog_enabled = false
		clear.volumetric_fog_enabled = false
		_town.get_camera_3d().environment = clear

func _move_pin(pin: Pin, delta: float) -> void:
	var before := pin.age
	pin.age += delta
	for at in PICTURE_AT:
		if before < at and pin.age >= at:
			pin.eyes.render_target_update_mode = SubViewport.UPDATE_ONCE
	pin.pop = move_toward(pin.pop, 1.0, delta * 3.0)
	pin.small = move_toward(pin.small, 0.0 if pin.call.step == Dispatch.Step.RINGING else 1.0, delta * 2.5)
	pin.size = BIG.lerp(SMALL, smoothstep(0.0, 1.0, pin.small))
	pin.pivot_offset = Vector2(pin.size.x * 0.5, pin.size.y)
	var bounce := 1.0 + 0.35 * sin(pin.pop * PI) if pin.pop < 1.0 else 1.0
	if pin.call.step == Dispatch.Step.RINGING:
		bounce += 0.04 * sin(pin.age * 7.0)
	pin.scale = Vector2.ONE * smoothstep(0.0, 0.7, pin.pop) * bounce
	var place := pin.call.def.scene_transform(pin.call.job.stop).origin
	pin.spot = on_map(Vector2(place.x, place.z))
	var corner := pin.spot - Vector2(pin.size.x * 0.5, pin.size.y + 26.0)
	pin.position = corner.clamp(Vector2(24, 24), size - pin.size - Vector2(24, 44))
	pin.queue_redraw()

## The way a vehicle still has to go, as points on the ground.
func _way_of(unit: Dispatch.Unit) -> PackedVector2Array:
	var out := PackedVector2Array()
	if unit.explorer == null or unit.trip != Dispatch.Trip.OUT or unit.field.is_empty():
		return out
	var at := unit.explorer.kart.ground_position()
	for k in 60:
		var way := _game.map.direction(unit.field, at, 2)
		if way == Vector3.ZERO:
			break
		at += way * STEP
		var cell := _game.map.cell_at(at)
		if cell >= 0:
			at.y = _game.map.center(cell).y
		out.append(Vector2(at.x, at.z))
	return out

func _draw_ways() -> void:
	for unit: Dispatch.Unit in _lines:
		var line: PackedVector2Array = _lines[unit]
		for k in line.size():
			var glow := 0.55 + 0.45 * sin(_age * 8.0 - k * 0.9)
			_ways.draw_circle(on_map(line[k]), 9.0, Color(UiKit.INK, 0.75), true, -1.0, true)
			_ways.draw_circle(on_map(line[k]), 6.0, UiKit.SUN.lerp(Color.WHITE, glow), true, -1.0, true)
