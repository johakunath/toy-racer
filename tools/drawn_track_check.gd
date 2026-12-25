extends SceneTree
## Scribbles many lines like a small child would and checks that every one becomes a road
## ("Strecke malen"): wide enough corners, ramps not too steep, room between the bits of road.
##
##   godot --headless --path . --script res://tools/drawn_track_check.gd [-- --n=60 --first=0]
##
## Exit code 0 = every line works. Used by tools/check.ps1.

const SLOW := 4000   ## ms a line may take here

class Quiet extends RoadBuilder:
	var why := ""
	func _say(_text: String) -> void:
		pass
	func _fault(text: String) -> void:
		why += text + " "

## Five ways to scribble: wandering, donuts, zigzag, eights, straights with a curl. Then back home.
func _scribble(rng: RandomNumberGenerator, kind: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var p := Vector2(-20, 20)
	var a := 0.0
	var turn := 0.0
	var long := rng.randf_range(130, 380)
	out.append(p)
	var gone := 0.0
	while gone < long:
		match kind % 5:
			0: turn = clampf(turn + rng.randf_range(-0.12, 0.12), -0.25, 0.25)      # wandering
			1: turn = 0.22 if rng.randf() < 0.98 else -0.2                          # donuts
			2: turn = sin(gone * 0.11) * 0.24                                       # zigzag
			3: turn = 0.2 * signf(sin(gone * 0.045))                                # eights
			4: turn = 0.04 if int(gone / 60.0) % 2 == 0 else 0.23
		var ahead := p + Vector2.from_angle(a) * 8.0
		if absf(ahead.x) > 44 or absf(ahead.y) > 30:
			turn = 0.24 * signf((-p).angle_to(Vector2.from_angle(a)) * -1.0)
		a += turn
		p += Vector2.from_angle(a)
		out.append(p)
		gone += 1.0
	# home
	var guard := 0
	while p.distance_to(out[0]) > 1.6 and guard < 400:
		var want := (out[0] - p).angle()
		a += clampf(angle_difference(a, want), -0.2, 0.2)
		p += Vector2.from_angle(a)
		out.append(p)
		guard += 1
	return out

func _process(_delta: float) -> bool:
	var n := 60
	var first := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--n="):
			n = int(arg.substr(4))
		if arg.begins_with("--first="):
			first = int(arg.substr(8))
	var bad := 0
	var slowest := 0
	for k in range(first, first + n):
		var rng := RandomNumberGenerator.new()
		rng.seed = k
		var before := Time.get_ticks_msec()
		var line := PaintedLine.from(_scribble(rng, k))
		var road := Quiet.new()
		var plan := {"id": "check", "points": Array(line.points), "point_heights": Array(line.heights), "zones": [[0.0, "tanne"]]}
		if line.jump_s > 0.0:
			plan["jump"] = line.jump_s
		var error := road.lay_out(plan)
		slowest = maxi(slowest, Time.get_ticks_msec() - before)
		if error != OK or not road.why.is_empty():
			bad += 1
			print("  FAIL  line %d (%.0f m, %d bridges): %s" % [k, line.length(), line.bridges, road.why])
	if slowest > SLOW:
		print("  note: the slowest line took %d ms" % slowest)
	print("DRAWN TRACK CHECK: %s (%d scribbled lines, %d bad, slowest %d ms)" % ["PASS" if bad == 0 else "FAIL", n, bad, slowest])
	quit(0 if bad == 0 else 1)
	return true
