class_name RoomEvening extends Node3D
## Bedtime in the open living room: the river outside turns to dusk, and the fairy lights in the
## tent light it up. Explore calls go_to_bed() on the group "bedtime". Nothing here in headless runs.

@export var view_texture: Texture2D
@export var size := Vector2.ONE              ## the window wall; this node stands at its middle
@export var picture := Vector2(0.2, 0.75)    ## bottom and height of the picture, as parts of the wall
@export var tent := Vector3.ZERO             ## where the tent's light hangs (in the parent's space)

var _night: ShaderMaterial
var _lamp: OmniLight3D

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	add_to_group(&"bedtime")
	_night = ShaderMaterial.new()
	_night.shader = preload("res://assets/shaders/river_evening.gdshader")
	_night.set_shader_parameter("view", view_texture)
	_night.set_shader_parameter("picture", picture)
	_night.set_shader_parameter("aspect", size.x / size.y)
	var quad := QuadMesh.new()
	quad.size = size
	var pane := MeshInstance3D.new()
	pane.name = "Evening"
	pane.mesh = quad
	pane.material_override = _night
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.sorting_offset = -200.0    # behind the glass doors, which are see-through too
	pane.visible = false
	add_child(pane)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.74, 0.42)
	_lamp.light_energy = 0.0
	_lamp.omni_range = 26.0
	_lamp.light_specular = 0.2
	_lamp.position = tent - position
	add_child(_lamp)

## "Nacht" in the menu: dusk from the start.
func evening_falls() -> void:
	get_child(0).set("visible", true)
	_night.set_shader_parameter("night", 1.0)
	_lamp.light_energy = 3.0

func go_to_bed() -> void:
	if _lamp.light_energy > 1.0:
		return
	get_child(0).set("visible", true)
	var tween := create_tween().set_parallel(true)
	tween.tween_method(func(v: float) -> void: _night.set_shader_parameter("night", v), 0.0, 1.0, 3.0)
	tween.tween_property(_lamp, "light_energy", 3.0, 2.5)
