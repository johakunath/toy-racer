class_name FoamHand extends Node3D
## The big yellow foam hand over the kart of the one who catches ("Fangen"). It waves, and it claps
## down when he has got somebody.

const HIGH := 3.2         ## metres over the ground
const SIZE := 0.8

var _hand: Node3D
var _time := 0.0
var _tween: Tween

func _init(color: Color) -> void:
	name = "FoamHand"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hand = Node3D.new()
	add_child(_hand)
	if Surf.unseen():
		return
	var foam := Surf.of(Color("ffc21e"), Surf.FOAM)
	var parts := ToyParts.new(0.7, 0.1)
	parts.ball(Vector3(0, 0.62, 0), Vector3(0.62, 0.6, 0.26), foam, Basis.IDENTITY, 2)
	for k in 4:
		var lean := (1.5 - k) * 0.17
		var tall: float = [0.52, 0.64, 0.62, 0.48][k]
		parts.ball(Vector3((k - 1.5) * 0.31 - lean * 0.35, 1.32 + tall * 0.4, 0), Vector3(0.17, tall, 0.2), foam, Basis(Vector3.BACK, lean), 2)
	parts.ball(Vector3(0.72, 0.78, 0), Vector3(0.18, 0.5, 0.2), foam, Basis(Vector3.BACK, -0.85), 2)
	parts.cylinder(Vector3(0, 0.02, 0), 0.42, 0.46, 0.42, Surf.of(color, Surf.PLASTIC), Basis.IDENTITY, 24)
	_hand.add_child(parts.build())
	SurfaceLook.dress_things(_hand)

## Over this kart, facing the way it drives.
func ride(kart: Kart, delta: float) -> void:
	_time += delta
	global_position = kart.ground_position() + Vector3(0, HIGH + 0.12 * sin(_time * 3.1), 0)
	var forward := kart.forward()
	rotation.y = atan2(forward.x, forward.z)
	if _tween == null or not _tween.is_running():
		_hand.rotation.z = 0.22 * sin(_time * 4.4)

func clap() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_hand, "rotation:x", 1.5, 0.12).set_ease(Tween.EASE_IN)
	_tween.tween_property(_hand, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func appear() -> void:
	show()
	scale = Vector3.ONE * 0.05
	create_tween().tween_property(self, "scale", Vector3.ONE * SIZE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
