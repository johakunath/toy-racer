class_name GatesWork extends SiteWork
## The first drive: gates with flags to drive through, each once.

const NEAR := 3.4

var _gates: Array[Node3D] = []
var _open := 0

func begin() -> void:
	var spots: Array[Vector3] = []
	if phase["gates"] == "bridge":
		for z: float in [-3.5, -12.0, -20.0, -30.0, -38.0, -45.0]:
			spots.append(Vector3(SitePlan.BRIDGE_X, 0, z))
	else:
		for p: Vector2 in [Vector2(0.5, 37), Vector2(-1.5, 26), Vector2(-1.2, 14), Vector2(-14, -0.5), Vector2(-28, 0), Vector2(-40, 1), Vector2(14, -0.5), Vector2(28, 0), Vector2(40, 1)]:
			spots.append(Vector3(p.x, 0, p.y))
	for k in spots.size():
		var gate := _make(k)
		var at := spots[k]
		at.y = maxf(earth.height_at(at), SitePlan.BRIDGE_HIGH if phase["gates"] == "bridge" and absf(at.z - SitePlan.LAKE.z) < 12.0 else -10.0)
		gate.position = at
		if phase["gates"] != "bridge" and absf(at.x) > 5.0:
			gate.rotation.y = PI * 0.5
		world.add_child(gate)
		_gates.append(gate)

func _make(k: int) -> Node3D:
	var gate := Node3D.new()
	var parts := ToyParts.new(0.35, 0.5)
	var color: Color = Game.PLAYER_COLORS[k % Game.PLAYER_COLORS.size()]
	for side: float in [-1.0, 1.0]:
		parts.cylinder(Vector3(side * 2.5, 1.7, 0), 0.13, 0.13, 3.4, Color("fff6e4"))
		parts.ball(Vector3(side * 2.5, 3.5, 0), Vector3.ONE * 0.28, Color("ffc21e"))
	for q in 7:
		var u := (q + 0.5) / 7.0
		parts.box(Vector3(lerpf(-2.4, 2.4, u), 3.1 - sin(u * PI) * 0.35, 0), Vector3(0.6, 0.62, 0.05), color if q % 2 else Color("fff6e4"))
	gate.add_child(parts.build())
	return gate

func target(rig: SiteRig) -> Vector3:
	var from := rig.kart.ground_position()
	var best := Vector3.INF
	for gate in _gates:
		if gate.visible and (best == Vector3.INF or gate.position.distance_to(from) < best.distance_to(from)):
			best = gate.position
	return best

func while_driving() -> bool:
	return true

func work(rig: SiteRig, _delta: float) -> void:
	if not rig.at_it():
		return
	for gate in _gates:
		if gate.visible and gate.position.distance_to(rig.kart.ground_position()) < NEAR:
			gate.visible = false
			_open += 1
			rig.did_something()
			rig.say("star", 0.0, 0.8 + 0.06 * _open)
			world.burst(gate.position + Vector3.UP * 2.6, Color("ffc21e"), 18, 0.18, 7.0)

func progress() -> float:
	return float(_open) / maxi(_gates.size(), 1)

func finish() -> void:
	for gate in _gates:
		gate.queue_free()
