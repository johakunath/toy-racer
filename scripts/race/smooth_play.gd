class_name SmoothPlay extends Node
## Keeps the picture smooth on whatever PC the game runs: watches the real time between frames
## while the game is played and, when it stays under about 55 frames a second, takes away one costly
## extra after the other (soft bounce light, reflections, some grass, edge smoothing, sharpness).
## Never puts them back while the game is open, so the picture does not flicker between two looks.
## One and two players are remembered apart. The step in use is printed by the "--perf" report.

const SLOW_MS := 18.2          ## a middle frame slower than this counts as "not smooth"
const WINDOW := 75             ## frames looked at before judging
const SETTLE_SECONDS := 4.0    ## the first seconds of a world: it still loads shaders
const STEPS := 6

static var _step_for := {}     ## number of screen halves -> step (0 = everything on)
static var step := 0           ## in use now

var _views := 1
var _times := PackedFloat32Array()
var _last := 0
var _settle := SETTLE_SECONDS

## Called for every world with the row that holds the players' halves.
static func watch(row: Node) -> void:
	step = 0                    # the last world's step may be one for another number of halves
	if DisplayServer.get_name() == "headless":
		return
	var keeper := SmoothPlay.new()
	keeper.name = "SmoothPlay"
	row.add_child(keeper, false, Node.INTERNAL_MODE_BACK)

func _ready() -> void:
	# The halves and the world are complete one frame later.
	await get_tree().process_frame
	_views = _viewports().size()
	step = int(_step_for.get(_views, 0))
	if step > 0:
		_apply()
	if Game.smoke and not Game.smoke_args.has("perf"):
		set_process(false)      # pictures and checks always show the full look

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	if _settle > 0.0:
		_settle -= minf(ms, 100.0) / 1000.0
		return
	if ms > 250.0 or not get_window().has_focus():
		return                  # a hiccup or the window in the background says nothing
	_times.append(ms)
	if _times.size() < WINDOW:
		return
	_times.sort()
	var middle := _times[WINDOW / 2]
	_times.clear()
	if middle > _slow_ms() and step < STEPS:
		step += 1
		_step_for[_views] = step
		_apply()
		_settle = 0.7

## A projector at 50 pictures a second never shows more, however fast the PC is.
func _slow_ms() -> float:
	var rate := DisplayServer.screen_get_refresh_rate()
	return maxf(SLOW_MS, 1100.0 / rate) if rate > 0.0 else SLOW_MS

func _viewports() -> Array[SubViewport]:
	var out: Array[SubViewport] = []
	for node in get_parent().find_children("*", "SubViewport", true, false):
		if (node as SubViewport).get_camera_3d() is ChaseCamera:
			out.append(node)
	return out

func _apply() -> void:
	var env := get_viewport().find_world_3d().environment
	if env:
		if step >= 1:
			env.ssil_enabled = false
		if step >= 2:
			env.ssr_enabled = false
	if step >= 2:
		_thin_turf(0.6)
	for view in _viewports():
		if step >= 3:
			view.msaa_3d = Viewport.MSAA_2X
		if step >= 5:
			view.msaa_3d = Viewport.MSAA_DISABLED
			view.scaling_3d_scale = 0.85
		if step >= 6:
			view.scaling_3d_scale = 0.7
	thin_lanterns(get_tree())
	if step >= 4:
		_thin_turf(0.3)
		if env:
			env.volumetric_fog_enabled = false
	if step >= 6 and env:
		env.ssao_enabled = false

## From step 3 on every other paper lantern glows without lighting the road. RaceWeather calls this
## too: its lanterns are hung later than a step remembered from an earlier race is applied.
static func thin_lanterns(tree: SceneTree) -> void:
	if step < 3:
		return
	var lamps := tree.get_nodes_in_group(&"lantern_light")
	for i in range(0, lamps.size(), 2):
		(lamps[i] as Light3D).visible = false

func _thin_turf(share: float) -> void:
	for field in get_tree().get_nodes_in_group(&"turf"):
		thin(field, share)

## Draws only a share of a TurfField's tufts (they are stored in mixed order).
static func thin(field: Node, share: float) -> void:
	for node in field.get_children():
		var layer := node as MultiMeshInstance3D
		if layer:
			layer.multimesh.visible_instance_count = int(layer.multimesh.instance_count * share)
