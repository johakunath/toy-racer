class_name DispatchDesk extends Control
## The desk of the "Leitstelle": the map of the town on the left (DispatchMap), the live screen on
## the right (the job's stage), and the vehicles in a row below. A frame in a player's colour shows
## what his keys move right now: a vehicle's place, or the job on the screen.

const EDGE := 22.0
const SHELF := 316.0             ## height of the row of vehicles
const SLOT := 3.9                ## metres between two vehicles in their little stage
const SIZE := 0.8                ## of the vehicles, as a share of their size in the garage
const TURN := -0.62

class Slot:
	var unit: Dispatch.Unit
	var visual: KartVisual
	var card: Panel
	var where: Panel             ## in the empty place: a picture of where the vehicle is
	var size := 1.0
	var shake := 0.0
	var blink := 0.0
	var gone := 0.0              ## 1 = it is out, only its shadow stands there
	var asleep := false

var map: DispatchMap
var pointed: Array[int] = []     ## per player: the vehicle his frame is on

var _game: Dispatch
var _screen := Control.new()     ## the live screen's place
var _flash := ColorRect.new()
var _dot: Panel
var _slots: Array[Slot] = []
var _shelf := Control.new()
var _stage := SubViewport.new()
var _camera := Camera3D.new()
var _sun: DirectionalLight3D
var _env: Environment
var _frames: Array[Control] = []
var _keys: Array[Array] = []     ## per player: [his keys to pick, his keys to help]
var _time := 0.0
var _night := -1.0

func _init(game: Dispatch) -> void:
	_game = game
	name = "Desk"
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.background(Color("41589c"), Color("1b2551")))
	map = DispatchMap.new(game)
	add_child(map)
	add_child(_screen)
	var mask := round_mask()
	_screen.add_child(mask)
	mask.add_child(game.stage)
	game.stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(UiKit.INK, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(_flash)
	_screen.add_child(rim())
	_dot = Panel.new()
	_dot.add_theme_stylebox_override("panel", UiKit.box(Color("ff3b30"), 20, Color.WHITE, 5))
	UiKit.pin(_dot, Control.PRESET_TOP_LEFT, Vector2(30, 28), Vector2(40, 40))
	_screen.add_child(_dot)
	_build_shelf()
	for i in Game.players.size():
		pointed.append(mini(1 + i * 2, _slots.size() - 1))
		_build_frame(i)
	resized.connect(_arrange)
	_arrange.call_deferred()

## What is put into it has round corners.
static func round_mask() -> Panel:
	var mask := Panel.new()
	mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	mask.add_theme_stylebox_override("panel", UiKit.box(Color("8cc56b"), 34))
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mask

## A white edge round a picture.
static func rim() -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = UiKit.PAPER
	style.set_border_width_all(12)
	style.set_corner_radius_all(34)
	style.corner_detail = 12
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

func _arrange() -> void:
	var high := size.y - SHELF - EDGE * 3.0
	var wide := high * DispatchMap.SHAPE
	map.position = Vector2(EDGE, EDGE)
	map.size = Vector2(wide, high)
	_screen.position = Vector2(EDGE * 2.0 + wide, EDGE)
	_screen.size = Vector2(size.x - wide - EDGE * 3.0, high)
	_shelf.position = Vector2(EDGE, high + EDGE * 2.0)
	_shelf.size = Vector2(size.x - EDGE * 2.0, SHELF)
	for k in _slots.size():
		var card := _slots[k].card
		card.position = Vector2(_slot_width() * k + 8.0, 0)
		card.size = Vector2(_slot_width() - 16.0, SHELF)
	# The little stage is as wide as the row, SLOT metres for each of five vehicles; fewer have more room.
	_camera.size = SLOT * 5.0 * SHELF / maxf(_shelf.size.x, 1.0)

func _slot_width() -> float:
	return _shelf.size.x / _slots.size()

# --- The row of vehicles -------------------------------------------------------------------

func _build_shelf() -> void:
	_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shelf)
	for unit in _game.units:
		var slot := Slot.new()
		slot.unit = unit
		slot.card = Panel.new()
		slot.card.add_theme_stylebox_override("panel", MenuStyle.card(Color("cfe6ff"), 34, UiKit.PAPER, 8, 10))
		slot.card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shelf.add_child(slot.card)
		_slots.append(slot)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf.add_child(container)
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_4X
	container.add_child(_stage)
	var light := RescueGarage.studio(_stage, Environment.BG_CLEAR_COLOR)
	_env = light[0]
	_sun = light[1]
	_sun.directional_shadow_max_distance = 60.0
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_stage.add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 6.0, 20.0), Vector3(0, 0.82, 0), Vector3.UP)
	_camera.current = true
	for slot in _slots:
		slot.where = RescueGarage.framed(null, 26)
		slot.where.set_anchors_preset(Control.PRESET_CENTER)
		slot.where.visible = false
		slot.card.add_child(slot.where)
	for k in _slots.size():
		var slot := _slots[k]
		slot.visual = KartVisual.new()
		_stage.add_child(slot.visual)
		slot.visual.build(slot.unit.seat[0], slot.unit.seat[1])
		slot.size = SIZE * float(RescueGarage.SCALE.get(slot.unit.vehicle, RescueGarage.SCALE_KART))
		slot.visual.position = Vector3(((k + 0.5) / _slots.size() - 0.5) * SLOT * 5.0, 0, 0)
		slot.visual.rotation.y = TURN
		slot.visual.scale = Vector3.ONE * slot.size

func _build_frame(i: int) -> void:
	var color := Game.players[i].color()
	var frame := Panel.new()
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(14)
	style.set_corner_radius_all(40)
	style.shadow_color = Color(color, 0.5)
	style.shadow_size = 16
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_frames.append(frame)
	var source := Game.players[i].source
	var sides := KeyHints.left_right(source)
	var ok := KeyHints.accept_key(source)
	var pick: Array[String] = []
	var help: Array[String] = []
	if sides.size() == 2:
		pick = [sides[0], ok, sides[1]]
		help = [sides[0], sides[1]]
	elif ok != "":
		pick = ["pad_stick", ok]
		help = ["pad_stick"]
	var rows := []
	for icons: Array[String] in [pick, help]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		row.offset_top = -82
		row.offset_bottom = -20
		for icon in icons:
			row.add_child(KeyHints.key(icon, 58))
		frame.add_child(row)
		rows.append(row)
	_keys.append(rows)

# --- What the game tells the desk ----------------------------------------------------------

func ring(call: Dispatch.Call) -> void:
	map.ring(call)
	UiKit.play(self, "phone_ring", -9.0)

## A player's frame moves on by one vehicle.
func point(i: int, move: int) -> void:
	pointed[i] = clampi(pointed[i] + signi(move), 0, _slots.size() - 1)
	UiKit.play(self, "click")

func sent(unit: Dispatch.Unit, call: Dispatch.Call) -> void:
	var slot := _slot(unit)
	slot.blink = 0.0
	slot.visual.play_trick()
	(slot.where.get_node("Picture") as TextureRect).texture = map.picture_of(call)
	UiKit.play(self, "star")
	UiKit.play(self, "horn", -5.0)
	map.sent(call)

## Wrong, or not back yet: a friendly honk.
func honk(unit: Dispatch.Unit) -> void:
	var slot := _slot(unit)
	slot.shake = 0.8
	slot.visual.play_trick()
	UiKit.play(self, "horn", -5.0)

func blink(unit: Dispatch.Unit) -> void:
	_slot(unit).blink = 2.2

func home(unit: Dispatch.Unit) -> void:
	_slot(unit).visual.play_trick()
	UiKit.play(self, "garage_door", -10.0)

func live(call: Dispatch.Call) -> void:
	map.on_air(call)

func helped(call: Dispatch.Call) -> void:
	map.helped(call)
	UiKit.play(self, "found", -3.0)

## A cut between two pictures of the live screen: dark for a moment.
func cut() -> void:
	_flash.color.a = 1.0

func turn_to_evening(u: float) -> void:
	map.turn_to_evening(u)

func rest() -> void:
	for frame in _frames:
		frame.visible = false

func good_night() -> void:
	_night = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_env, "ambient_light_energy", 0.12, 3.4)
	tween.tween_property(_sun, "light_energy", 0.1, 3.4)

func _slot(unit: Dispatch.Unit) -> Slot:
	return _slots[_game.units.find(unit)]

## The checks' pictures: nothing is drawn while no picture is due.
func sleep(on: bool) -> void:
	_stage.disable_3d = on

# --- Every frame ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 3.2)
	_dot.modulate.a = 1.0 if fposmod(_time, 1.2) < 0.75 else 0.25
	if _night >= 0.0:
		_night += delta
	for k in _slots.size():
		_move_slot(k, delta)
	for i in _frames.size():
		_move_frame(i, delta)

func _move_slot(k: int, delta: float) -> void:
	var slot := _slots[k]
	var out := slot.unit.trip == Dispatch.Trip.OUT or slot.unit.trip == Dispatch.Trip.THERE
	slot.gone = move_toward(slot.gone, 1.0 if out else 0.5 if slot.unit.trip == Dispatch.Trip.BACK else 0.0, delta * 2.4)
	slot.shake = maxf(0.0, slot.shake - delta)
	slot.blink = maxf(0.0, slot.blink - delta)
	var chosen := pointed.has(k) and _night < 0.0
	var wobble := sin(slot.shake * 40.0) * 0.07 * minf(1.0, slot.shake * 2.0)
	var lift := 0.12 + 0.1 * absf(sin(_time * 5.0)) if chosen else 0.0
	# Out in the town: it rolls out of its place to the left and leaves it empty.
	var ease_out := smoothstep(0.5, 1.0, slot.gone)
	slot.visual.position = Vector3(((k + 0.5) / _slots.size() - 0.5) * SLOT * 5.0, lift + absf(wobble), 0)
	slot.visual.rotation = Vector3(0, TURN + (sin(_time * 1.6) * 0.22 if chosen else 0.0), wobble)
	slot.visual.scale = Vector3.ONE * slot.size * lerpf(1.0, 0.001, ease_out)
	slot.visual.visible = ease_out < 0.99
	slot.where.visible = slot.gone > 0.7
	var wide := 232.0 * smoothstep(0.7, 1.0, slot.gone)
	slot.where.size = Vector2(wide, wide * 0.72)
	slot.where.position = (slot.card.size - slot.where.size) * 0.5 - Vector2(0, 26)
	slot.visual.animate_trick(delta)
	if slot.visual.driver:
		slot.visual.driver.animate(delta, 0.0, 0.0, 0.0)
	var flashing := slot.blink > 0.0 and fposmod(slot.blink, 0.36) < 0.22
	var dark := clampf((_night - 0.5 - k * 0.5) * 2.0, 0.0, 1.0) if _night >= 0.0 else 0.0
	slot.card.self_modulate = Color(1.35, 1.2, 0.45) if flashing else Color.WHITE.lerp(Color(0.35, 0.38, 0.6), maxf(dark, slot.gone * 0.45))

func _move_frame(i: int, delta: float) -> void:
	var helping := _game.helps(i)
	var target := _slots[pointed[i]].card.get_global_rect()
	if helping:
		target = _screen.get_global_rect()
	target = target.grow(4.0 - 12.0 * i)       # two frames on one place: one inside the other
	var frame := _frames[i]
	var quick := 1.0 - exp(-14.0 * delta)
	frame.global_position = frame.global_position.lerp(target.position, quick)
	frame.size = frame.size.lerp(target.size, quick)
	_keys[i][0].visible = not helping
	_keys[i][1].visible = helping
