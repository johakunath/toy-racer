class_name CraneWork extends SiteWork
## The cranes: hook a piece on in the yard, drive it to its place, set it down.

const HOOK_REACH := 5.5
const SET := 1.5                 ## seconds a piece takes from the hook to its place

var build: SiteBuild
var _flying := 0
var _claimed := 0

func begin() -> void:
	build = world.builds[phase["build"]] as SiteBuild
	build.open(game.kept_count(), earth)
	_claimed = build.placed
	if build.kind in ["house", "tower"]:
		build.harden()

func count() -> int:
	return build.placed

func progress() -> float:
	return float(build.placed) / build.pieces.size()

func _set_reach() -> float:
	return {"house": 13.0, "tower": 11.5, "bridge": 13.0, "playground": 9.0}.get(build.kind, 7.5)

func target(rig: SiteRig) -> Vector3:
	if rig.piece:
		var home := build.home_of(rig.piece).origin
		return Vector3(home.x, 0, home.z)
	var next := build.next_piece(rig.kart.ground_position())
	return next.yard.origin if next else Vector3.INF

func line(rig: SiteRig) -> String:
	return "Bringt es dorthin, wo es leuchtet!" if rig.piece else phase["line"]

func work(rig: SiteRig, delta: float) -> void:
	var from := rig.kart.ground_position()
	if rig.piece == null:
		var next := build.next_piece(from)
		rig.busy = next != null and Vector2(next.yard.origin.x - from.x, next.yard.origin.z - from.z).length() < HOOK_REACH
		if rig.busy and rig.strikes(0.7):
			next.holder = rig
			rig.piece = next
			rig.did_something()
			rig.say("select", -4.0, 0.7)
		return
	if rig.piece.holder != rig:
		return                   # it is on its way down
	_carry(rig, delta)
	var home := build.home_of(rig.piece)
	rig.busy = Vector2(home.origin.x - from.x, home.origin.z - from.z).length() < _set_reach()
	build.ghost(rig.piece, true)
	if rig.busy and rig.strikes(1.0):
		_set_down(rig)

## The piece hangs on the cable and swings a little.
func _carry(rig: SiteRig, delta: float) -> void:
	rig.rest_crane()
	var piece := rig.piece
	var swing := Basis(Vector3.RIGHT, 0.1 * sin(game.play_time * 2.6)) * Basis(Vector3.BACK, 0.07 * sin(game.play_time * 1.9))
	var hang := rig.hook_place() + Vector3.UP * (1.5 - piece.tall * piece.small * 0.5)
	var goal := Transform3D((Basis(Vector3.UP, rig.global_rotation.y) * swing).scaled(Vector3.ONE * piece.small), hang)
	var ease := 1.0 - exp(-delta * 9.0)
	piece.node.global_transform = Transform3D(goal.basis, piece.node.global_position.lerp(goal.origin, ease))

func _set_down(rig: SiteRig) -> void:
	var piece := rig.piece
	piece.holder = self
	rig.did_something()
	build.ghost(piece, false)
	if build.stack:
		piece.home = Transform3D(Basis.IDENTITY, SitePlan.TOWER + Vector3.UP * (SitePlan.GROUND + SiteBuild.STOREY * _claimed))
	_claimed += 1
	_flying += 1
	var from := piece.node.global_transform
	var home := piece.home
	rig.say("beep_high", -10.0)
	var tween := game.create_tween()
	tween.tween_method(func(u: float) -> void:
		var up := sin(minf(u, 1.0) * PI) * (3.5 if build.kind != "lamps" else 1.5)
		var s := smoothstep(0.0, 0.75, u)
		var at := from.origin.lerp(home.origin + Vector3.UP * lerpf(1.6, 0.0, smoothstep(0.7, 1.0, u)), s) + Vector3.UP * up * (1.0 - s * 0.5)
		piece.node.global_transform = Transform3D(from.basis.orthonormalized().slerp(home.basis.orthonormalized(), s).scaled(from.basis.get_scale().lerp(home.basis.get_scale(), s)), at)
		if is_instance_valid(rig):
			rig.point_crane(at + Vector3.UP * (piece.tall + 1.6)), 0.0, 1.0, SET)
	tween.tween_callback(func() -> void:
		_flying -= 1
		build.sit(piece)
		if is_instance_valid(rig) and rig.piece == piece:
			rig.piece = null
			rig.rest_crane()
			rig.say("plop", 0.0, 0.8)
		world.burst(home.origin + Vector3.UP * 0.4, Color("fff6e4"), 16, 0.2, 5.0))

func is_done() -> bool:
	return build.all_there() and _flying == 0

func finish() -> void:
	build.harden()
