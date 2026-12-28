class_name LoopRide extends RefCounted
## An auto looping as a ride (Weihnachtsrunde's candy cane, later the playground): at the entry
## the kart clicks onto a rail and goes round the loop by itself, always at the same speed, then
## drops off with a turbo. No steering, no physics while riding: nobody can fall out, nobody
## can get stuck. The track describes its loops (Track.loops); the racer starts the ride
## (Racer.tick) and the kart plays it (Kart.start_ride).

const LOCK := 0.15            ## share of the ride in which the kart slides onto the middle of the rail
const EXIT_SPEED := 12.0      ## m/s when it drops off (the turbo comes on top)
const ROAD_DROP := 0.15       ## the kart model sits this far below the racing line (Kenney karts)
const WIDTH := 1.0            ## the loop's width as a share of its height (1: a circle from the side)

var start: Transform3D        ## the entry on the road's centre line: +z along the road, +y up
var radius := 4.5             ## half the loop's height
var shift := 0.0              ## metres the exit is ahead of the entry (0: a round circle from the side)
## The rail comes in on the right half of the road and leaves on the left, so the loop passes
## beside itself (a corkscrew), never through itself: metres right of the middle at the entry.
var side_offset := 2.1
var lateral := 0.0            ## where the kart was across the road when it clicked on
var view_side := 1.0          ## the side (+1 = to the right of the road) the cameras watch from
var seconds := 2.3            ## one ride, whatever the speed: a kid kart and a fast one alike
## Metres of straight rail on the right lane before the loop. Karts click on at its start, so
## they are on the right lane before the loop's way out comes down over the left lane.
var lead := 0.0
var from := Transform3D()     ## where the kart was when it clicked on (the lead-in's start)
var has_from := false
var time := 0.0

static func from_track(track: Track, loop: Dictionary, kart_lateral: float) -> LoopRide:
	var ride := LoopRide.new()
	var s: float = loop["at"]
	var right := track.right_at(s)
	var fwd := track.tangent_at(s)
	ride.start = Transform3D(Basis(-right, Vector3.UP, fwd), track.pos_at(s) + Vector3.DOWN * ROAD_DROP)
	ride.radius = loop.get("radius", 4.5)
	ride.shift = loop.get("shift", 0.0)
	ride.view_side = loop.get("view_side", 1.0)
	ride.side_offset = loop.get("side_offset", 2.1)
	ride.seconds = loop.get("seconds", 2.3)
	ride.lead = loop.get("lead", 0.0)
	ride.lateral = kart_lateral
	return ride

## The rail at u = 0..1 round the loop: road point and the kart's basis (+y toward the loop's
## middle, so the kart is upside down at the top).
func pose(u: float) -> Transform3D:
	var fwd := start.basis.z
	var up := start.basis.y
	var right := -start.basis.x
	var share := lead_share()
	if share > 0.0:
		if u < share:
			# The lead-in: from where the kart clicked on, over to the right lane in its first half.
			var v := u / share
			var rail := Transform3D(start.basis, start.origin - fwd * lead * (1.0 - v) + right * side_offset)
			var begin := from if has_from else Transform3D(start.basis, start.origin - fwd * lead + right * side_offset)
			var w := smoothstep(0.0, 1.0, minf(v * 2.0, 1.0))
			var origin := begin.origin.lerp(rail.origin, w)
			var q := begin.basis.get_rotation_quaternion().slerp(start.basis.get_rotation_quaternion(), w)
			return Transform3D(Basis(q), origin)
		u = (u - share) / (1.0 - share)
	# Slow in, fast at the top, slow out: an ease that still always moves forward.
	var e := u - sin(TAU * u) / TAU * 0.35
	var a := TAU * e
	# Sideways: from where the kart was onto the rail's right lane, then across to the left one.
	var rail_side := side_offset * (1.0 - 2.0 * smoothstep(0.1, 0.9, e))
	var lock := 1.0 if share > 0.0 else smoothstep(0.0, LOCK, u)
	var side := lerpf(lateral, rail_side, lock)
	var rx := radius * WIDTH
	var p := start.origin + fwd * (rx * sin(a) + shift * e) + up * (radius * (1.0 - cos(a))) + right * side
	var tangent := (fwd * (rx * cos(a) + shift / TAU) + up * (radius * sin(a))).normalized()
	# The kart's up is the loop's inward normal (toward the middle of the teardrop).
	var y := (fwd * (-radius * sin(a)) + up * (rx * cos(a))).normalized()
	y = (y - tangent * y.dot(tangent)).normalized()
	if u <= 0.0 or u >= 1.0:
		y = up
		tangent = fwd
	var x := y.cross(tangent).normalized()
	return Transform3D(Basis(x, tangent.cross(x).normalized(), tangent), p)

## The share of the ride spent on the lead-in (about as long as its metres at the loop's speed).
func lead_share() -> float:
	if lead <= 0.0:
		return 0.0
	return lead / (lead + TAU * radius)

## The point the cameras look at and the place they watch from, beside the loop.
func view(u: float) -> Array[Vector3]:
	var center := start.origin + start.basis.z * (shift * u) + start.basis.y * radius
	var eye := center + (-start.basis.x) * view_side * maxf(radius * 2.6, shift * 0.9) + start.basis.y * 1.2 - start.basis.z * radius * 0.6
	return [eye, center.lerp(pose(u).origin, 0.35)]

## The share of the ride at which the driver cheers (upside down at the top).
func cheer_at() -> float:
	return lead_share() + 0.4 * (1.0 - lead_share())

func exit_transform() -> Transform3D:
	return Transform3D(start.basis, start.origin + start.basis.z * shift + start.basis.x * side_offset)
