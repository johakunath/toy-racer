class_name TubeRide extends LoopRide
## A tube slide (Spielplatz-Runde): a kart that steers to the tube's side of the road at its mouth
## is swallowed, slides down the tube by itself (round its looping too) and pops out onto the
## road again further on with a turbo. Like LoopRide nobody can fall out or get stuck.
##
## The rail is a list of evenly spaced points with the kart's "up" at each one, made by the track
## builder (Track.tubes). While riding, the kart's place on the racing line moves on with it.

const GRAB := 0.1            ## share of the ride in which the kart slides over into the mouth
const VIEW_SPAN := 0.13      ## the cameras follow a rail smoothed over this share of the ride

var tube: Dictionary
var _points := PackedVector3Array()
var _ups := PackedVector3Array()
var _lane := 0.0                 ## metres right of the rail

## `p_lateral`: where the kart was across the road. On a slide with "lanes" (metres to each side) it
## stays on its side, so several karts slide beside each other.
static func from_tube(p_tube: Dictionary, p_lateral := 0.0) -> TubeRide:
	var ride_down := TubeRide.new()
	ride_down.tube = p_tube
	ride_down._points = p_tube["points"]
	ride_down._ups = p_tube["ups"]
	ride_down.seconds = p_tube["seconds"]
	var room := float(p_tube.get("lanes", 0.0))
	ride_down._lane = clampf(p_lateral, -room, room)
	return ride_down

## Does a kart at `lateral` metres right of the line go into this tube?
static func takes(p_tube: Dictionary, p_lateral: float) -> bool:
	return p_lateral * float(p_tube["side"]) > float(p_tube["grab"])

## Where on the racing line (metres from the start) the kart counts as being.
func line_s() -> float:
	return lerpf(tube["from"], tube["to"], clampf(time, 0.0, 1.0))

func lead_share() -> float:
	return 0.0

func cheer_at() -> float:
	return float(tube.get("top", 0.5))

func _point(u: float) -> Vector3:
	var f := clampf(u, 0.0, 1.0) * (_points.size() - 1)
	var i := mini(int(f), _points.size() - 2)
	return _points[i].lerp(_points[i + 1], f - i)

func _rail(u: float) -> Transform3D:
	var step := 0.6 / _points.size()
	var way := _point(minf(u + step, 1.0)) - _point(maxf(u - step, 0.0))
	way.y *= float(tube.get("nose", 1.0))   # a flying kart keeps its nose up
	var ahead := way.normalized()
	var f := clampf(u, 0.0, 1.0) * (_ups.size() - 1)
	var i := mini(int(f), _ups.size() - 2)
	var up := _ups[i].lerp(_ups[i + 1], f - i)
	up = (up - ahead * up.dot(ahead)).normalized()
	var left := up.cross(ahead).normalized()
	return Transform3D(Basis(left, up, ahead), _point(u) - left * _lane)

func pose(u: float) -> Transform3D:
	var rail := _rail(u)
	if tube.has("flip"):
		# A somersault round the kart's middle, over well before it lands.
		var turn := Basis(rail.basis.x, -TAU * smoothstep(0.12, 0.72, u) * float(tube["flip"]))
		var middle := rail.origin + rail.basis.y * 0.6
		rail = Transform3D(turn * rail.basis, middle + turn * (rail.origin - middle))
	if has_from and u < GRAB:
		var w := smoothstep(0.0, 1.0, u / GRAB)
		var q := from.basis.get_rotation_quaternion().slerp(rail.basis.get_rotation_quaternion(), w)
		return Transform3D(Basis(q), from.origin.lerp(rail.origin, w))
	return rail

## The cameras glide along beside the tube, on the road's side, and look across at the kart.
func view(u: float) -> Array[Vector3]:
	var calm := Vector3.ZERO
	for k in 9:
		calm += _point(u + VIEW_SPAN * (k - 4) / 4.0)
	calm /= 9.0
	var off: Vector3 = tube["view"]
	var at := pose(u).origin
	return [calm + off, calm.lerp(at, 0.75) + Vector3(0, 0.8, 0)]

func exit_transform() -> Transform3D:
	var rail := _rail(1.0)
	var fwd := Vector3(rail.basis.z.x, 0.0, rail.basis.z.z).normalized()
	return Transform3D(Basis(Vector3.UP.cross(fwd).normalized(), Vector3.UP, fwd), rail.origin)
