class_name RescueStage extends SubViewportContainer
## The big stage of a job: one camera in the town, one picture for everybody, over the split screen.
## The halves underneath stop drawing meanwhile.

var camera := Camera3D.new()

var _viewport := SubViewport.new()
var _under: Control
var _eye := Vector3.ZERO
var _at := Vector3.FORWARD
var _tween: Tween
var _time := 0.0

func _init(under: Control) -> void:
	_under = under
	name = "Stage"
	stretch = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	_viewport.audio_listener_enable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.near = 0.2
	camera.far = 1500.0
	for i in XRay.MAX_PLAYERS:
		camera.cull_mask &= ~XRay.layer(i)  # nothing hides the vehicles here
	_viewport.add_child(camera)

func open(eye: Vector3, at: Vector3, fov: float) -> void:
	visible = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	draw_halves(false)
	_eye = eye
	_at = at
	camera.fov = fov
	camera.current = true
	_aim()

func close() -> void:
	visible = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	draw_halves(true)

## Glides to another view.
func move(eye: Vector3, at: Vector3, fov: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_eye", eye, seconds)
	_tween.tween_property(self, "_at", at, seconds)
	_tween.tween_property(camera, "fov", fov, seconds)

func _process(delta: float) -> void:
	if visible:
		_time += delta
		_aim()

## A slow breath, so the picture is never quite still.
func _aim() -> void:
	var sway := Vector3(sin(_time * 0.35) * 0.35, sin(_time * 0.5) * 0.12, 0.0)
	camera.look_at_from_position(_eye + sway, _at, Vector3.UP)

func draw_halves(on: bool) -> void:
	for node in _under.find_children("*", "SubViewport", true, false):
		(node as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

## Follows something that moves: call every frame instead of move().
func look(eye: Vector3, at: Vector3, fov: float) -> void:
	if _tween:
		_tween.kill()
	_eye = eye
	_at = at
	camera.fov = fov
