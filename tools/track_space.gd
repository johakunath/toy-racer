class_name TrackSpace extends TrackPlay
## The still things of the Sternenbahn, called by tools/build_round_track.gd when a track's config
## has "space": the space station along the start, the rocket's landing pad, the glowing gates and the
## little islands (<id>_station.res). Planets, aliens, rocket, saucers and stars are a SpaceLife node.
## No collision anywhere: the karts stay between the track's own walls.

static var C_HULL := Surf.of(Color("e9ecf6"), Surf.PAINTED)
static var C_PANEL := Surf.of(Color("c3cbe2"), Surf.PAINTED)
static var C_DARK := Surf.of(Color("39406a"), Surf.METAL)
static var C_CYAN := Surf.of(Color("38d8ff"), Surf.GLOW)
static var C_MAGENTA := Surf.of(Color("ff4fa8"), Surf.GLOW)
static var C_GOLD := Surf.of(Color("ffc21e"), Surf.GLOW)
static var C_GREEN_LIGHT := Surf.of(Color("4dff7a"), Surf.GLOW)
static var C_MOONROCK := Surf.of(Color("8f88b8"), Surf.ROCK)
static var C_MOONROCK_TOP := Surf.of(Color("b8b0dc"), Surf.ROCK)
const HOOPS: Array[Color] = [Color("ff3b4a"), Color("ff9a1e"), Color("ffe03a"), Color("3fe06a"), Color("38b8ff"), Color("b060ff")]

var _space: SpaceLife

static func add(root: Node3D, builder: Object, cfg: Dictionary) -> void:
	var space := TrackSpace.new()
	space._setup(builder)
	space._build(root, cfg)

func _build(root: Node3D, cfg: Dictionary) -> void:
	var c: Dictionary = cfg["space"]
	_length = _count * _step
	_parts = ToyParts.new(0.4, 0.5)
	_parts.thrifty = true
	_space = SpaceLife.new()
	_space.name = "SpaceLife"
	_space.moon = c["moon"]
	_space.mars = c["mars"]
	_space.saturn = c["saturn"]
	for ball: Array in [[_space.moon, 17.0], [_space.mars, 15.0], [_space.saturn, 14.0]]:
		_need_clear(Vector2(ball[0].x, ball[0].z), ball[1] * ball[0].w, "A planet")
	_station(float(c["station"][0]), float(c["station"][1]))
	_pad(c["rocket"])
	for gate: Array in c["gates"]:
		if int(gate[1]) == 9:
			_star_gate(float(gate[0]))
		else:
			_hoop(float(gate[0]), int(gate[1]))
	for island: Array in c["islands"]:
		_island(float(island[0]), float(island[1]), float(island[2]), island[3])
	_floating_stars()
	root.add_child(_space)
	_space.owner = root
	var path := "res://scenes/tracks/%s_station.res" % cfg["id"]
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "Station"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	print("space: %d islands, %d stars" % [_space.islands.size(), _space.stars.size()])

func _frame(i: int) -> Basis:
	var f := _forward(i)
	f.y = 0.0
	f = f.normalized()
	return Basis(_right[posmod(i, _count)], Vector3.UP, -f)

## White plates on both sides of the start, where the fans stand and the shops park.
func _station(s0: float, s1: float) -> void:
	var from := int(round(s0 / _step))
	var to := int(round(s1 / _step))
	var top := _ground
	for side: float in [-1.0, 1.0]:
		var inner := _edge + 0.25
		var wide := 9.4
		for i in range(from, to, 3):
			var k := posmod(i + 1, _count)
			var frame := _frame(k)
			var at := Vector3(_pos[k].x, top, _pos[k].z)
			var mid := side * (inner + wide * 0.5)
			var row := (i - from) / 3
			_parts.box(at + frame.x * mid + Vector3(0, -0.22, 0), Vector3(wide, 0.44, 3 * _step * 1.16), C_HULL if row % 2 == 0 else C_PANEL, frame)
			_parts.box(at + frame.x * side * (inner + wide + 0.1) + Vector3(0, -0.2, 0), Vector3(0.3, 0.6, 3 * _step * 1.18), C_DARK, frame)
			_parts.box(at + frame.x * side * (inner + wide + 0.14) + Vector3(0, 0.12, 0), Vector3(0.16, 0.12, 3 * _step * 1.14), C_CYAN, frame)
			if row % 3 == 1:   # beams below
				_parts.box(at + frame.x * mid + Vector3(0, -0.85, 0), Vector3(wide * 0.96, 0.8, 0.5), C_DARK, frame)
		# Rounded ends with a light, and tanks hanging under the plates.
		for end: int in [from, to]:
			var k := posmod(end, _count)
			var frame := _frame(k)
			var at := Vector3(_pos[k].x, top, _pos[k].z) + frame.x * side * (inner + wide * 0.5)
			_parts.cylinder(at + Vector3(0, -0.24, 0), wide * 0.5, wide * 0.5, 0.42, C_PANEL, Basis.IDENTITY, 40)
			_parts.cylinder(at + Vector3(0, -0.5, 0), wide * 0.5 + 0.12, wide * 0.42, 0.3, C_DARK, Basis.IDENTITY, 40)
			for q in 7:
				var a := TAU * q / 7.0
				_parts.ball(at + Vector3(cos(a), 0, sin(a)) * (wide * 0.5 - 0.35) + Vector3(0, 0.06, 0), Vector3(0.2, 0.12, 0.2), C_GOLD)
		for s: float in [s0 + 8.0, s1 - 8.0]:
			var k := _slice(fposmod(s, _length))
			var frame := _frame(k)
			var at := Vector3(_pos[k].x, top, _pos[k].z) + frame.x * side * (inner + wide * 0.5)
			_parts.ball(at + Vector3(0, -2.6, 0), Vector3(2.6, 1.9, 2.6), C_HULL)
			_parts.cylinder(at + Vector3(0, -2.6, 0), 2.7, 2.7, 0.35, C_MAGENTA if side > 0.0 else C_CYAN, Basis.IDENTITY, 32)
			_parts.cylinder(at + Vector3(0, -5.0, 0), 0.5, 0.15, 1.6, C_DARK)
			_parts.ball(at + Vector3(0, -5.9, 0), Vector3.ONE * 0.32, C_GOLD)
	# Lamp posts and flags of light beside the grid.
	for s: float in [s0 + 3.0, -9.0, 9.0]:
		for side: float in [-1.0, 1.0]:
			var k := _slice(fposmod(s, _length))
			var foot := Vector3(_pos[k].x, top, _pos[k].z) + _right[k] * side * (_edge + 0.9)
			_pole(foot, foot + Vector3(0, 5.0, 0), 0.13, C_HULL)
			_parts.ball(foot + Vector3(0, 5.35, 0), Vector3.ONE * 0.48, C_GOLD)
			_parts.cylinder(foot + Vector3(0, 0.12, 0), 0.32, 0.45, 0.24, C_DARK)
			for q in 3:
				_parts.cylinder(foot + Vector3(0, 1.5 + q * 1.1, 0), 0.24, 0.24, 0.14, [C_MAGENTA, C_CYAN, C_GREEN_LIGHT][q], Basis.IDENTITY, 16)

## The rocket's landing pad with a gangway from the station.
func _pad(p: Vector2) -> void:
	var at := Vector3(p.x, _ground, p.y)
	_need_clear(p, 9.0, "The rocket pad")
	_parts.cylinder(at + Vector3(0, -0.4, 0), 8.6, 8.6, 0.8, C_HULL, Basis.IDENTITY, 56)
	_parts.cylinder(at + Vector3(0, -1.2, 0), 8.0, 5.0, 0.9, C_DARK, Basis.IDENTITY, 48)
	_parts.cylinder(at + Vector3(0, -2.6, 0), 4.4, 1.2, 2.2, C_PANEL, Basis.IDENTITY, 40)
	_parts.ball(at + Vector3(0, -4.0, 0), Vector3.ONE * 0.7, C_GOLD)
	_parts.cylinder(at + Vector3(0, 0.02, 0), 6.4, 6.4, 0.06, C_DARK, Basis.IDENTITY, 48)
	_parts.cylinder(at + Vector3(0, 0.05, 0), 5.8, 5.8, 0.06, C_PANEL, Basis.IDENTITY, 48)
	_parts.cylinder(at + Vector3(0, 0.08, 0), 3.0, 3.0, 0.06, C_DARK, Basis.IDENTITY, 40)
	for q in 16:
		var a := TAU * q / 16.0
		_parts.ball(at + Vector3(cos(a) * 7.6, 0.1, sin(a) * 7.6), Vector3(0.3, 0.2, 0.3), C_MAGENTA if q % 2 == 0 else C_CYAN)
	# Gangway to the plates beside the start.
	var k := 0
	var goal := Vector3(_pos[k].x, _ground, _pos[k].z) - _right[k] * (_edge + 9.0)
	var way := goal - at
	way.y = 0.0
	var dir := way.normalized()
	var frame := Basis(dir.cross(Vector3.UP), Vector3.UP, -dir)
	var from := at + dir * 8.2
	var long := from.distance_to(goal)
	_parts.box((from + goal) * 0.5 + Vector3(0, -0.2, 0), Vector3(3.0, 0.36, long + 0.8), C_PANEL, frame)
	for e: float in [-1.0, 1.0]:
		_rope(from + frame.x * e * 1.4 + Vector3(0, 0.9, 0), goal + frame.x * e * 1.4 + Vector3(0, 0.9, 0), 0.07, C_CYAN)
		for u: float in [0.05, 0.5, 0.95]:
			var foot := from.lerp(goal, u) + frame.x * e * 1.4
			_pole(foot, foot + Vector3(0, 0.95, 0), 0.07, C_HULL)
	_space.rocket = at + Vector3(0, 0.1, 0)

## A ring of light the road runs through.
func _hoop(s: float, number: int) -> void:
	var i := _slice(s)
	var frame := Transform3D(_frame(i), _at(i, 0.0, 1.2))
	var r := 6.0
	for k in 40:
		var a := TAU * (k - 0.03) / 40.0
		var b := TAU * (k + 1.03) / 40.0
		_rope(frame * Vector3(cos(a) * r, sin(a) * r, 0), frame * Vector3(cos(b) * r, sin(b) * r, 0), 0.22, Surf.of(HOOPS[(number * 2 + k / 7) % 6], Surf.GLOW))
	for k in 10:
		var a := TAU * k / 10.0
		_parts.ball(frame * Vector3(cos(a) * (r + 0.1), sin(a) * (r + 0.1), 0), Vector3.ONE * 0.42, C_HULL)

## The star gate: a heavy ring with stars on it; SpaceLife hangs a whirl of light into it.
func _star_gate(s: float) -> void:
	var i := _slice(s)
	var frame := Transform3D(_frame(i), _at(i, 0.0, 1.6))
	var r := 7.0
	for k in 48:
		var a := TAU * (k - 0.06) / 48.0
		var b := TAU * (k + 1.06) / 48.0
		for ring: Array in [[r, 0.55, C_DARK, 0.0], [r + 0.75, 0.3, C_PANEL, 0.0], [r - 0.55, 0.13, C_CYAN, 0.32], [r - 0.55, 0.13, C_MAGENTA, -0.32]]:
			_rope(frame * Vector3(cos(a) * ring[0], sin(a) * ring[0], ring[3]), frame * Vector3(cos(b) * ring[0], sin(b) * ring[0], ring[3]), ring[1], ring[2])
	for k in 9:
		var a := TAU * k / 9.0 + PI * 0.5
		var at := Vector3(cos(a) * (r + 0.2), sin(a) * (r + 0.2), 0)
		_parts.box(frame * at, Vector3(1.5, 1.9, 1.5), C_HULL, frame.basis * Basis(Vector3.BACK, a - PI * 0.5))
		for e: float in [-1.0, 1.0]:
			_star(frame * (at + Vector3(0, 0, e * 0.78)), frame.basis * Basis(Vector3.UP, 0.0 if e > 0.0 else PI), 0.62, C_GOLD)
	_space.gate = Transform3D(frame.basis, frame.origin)

## A flat five-pointed star looking along the frame's z.
func _star(at: Vector3, frame: Basis, r: float, color: Color) -> void:
	for k in 5:
		var a := PI * 0.5 + TAU * k / 5.0
		var tip := at + frame * Vector3(cos(a), sin(a), 0) * r
		var l := at + frame * Vector3(cos(a + TAU / 10.0), sin(a + TAU / 10.0), 0) * r * 0.45
		var q := at + frame * Vector3(cos(a - TAU / 10.0), sin(a - TAU / 10.0), 0) * r * 0.45
		var mid := at + frame.z * 0.12
		_tri(mid, l, tip, frame.z, color)
		_tri(mid, tip, q, frame.z, color)

## A lump of moon rock with a flat top: somebody stands on it and waves.
func _island(s: float, side: float, out: float, who: String) -> void:
	var i := _slice(s)
	var at := _at(i, side * out, 0.1)
	if not _b.call("_is_clear", at, 1.2):
		push_error("The island at s=%.0f touches the road; move it." % s)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s)
	_parts.ball(at + Vector3(0, -1.25, 0), Vector3(2.3, 1.3, 2.3), C_MOONROCK)
	_parts.cylinder(at + Vector3(0, -0.3, 0), 1.9, 2.25, 0.62, C_MOONROCK_TOP, Basis.IDENTITY, 24)
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf()
		_parts.ball(at + Vector3(cos(a) * 1.5, -1.7 - rng.randf() * 0.7, sin(a) * 1.5), Vector3(0.9, 0.9, 0.9) * rng.randf_range(0.7, 1.2), C_MOONROCK)
	_parts.ball(at + Vector3(0, -3.0, 0), Vector3(0.9, 1.3, 0.9), C_MOONROCK)
	for k in 3:   # crystals
		var a := TAU * k / 3.0 + rng.randf() * 1.5
		var foot := at + Vector3(cos(a) * 1.75, -0.1, sin(a) * 1.75)
		_parts.cylinder(foot + Vector3(0, 0.45, 0), 0.0, 0.24, 1.0 + rng.randf() * 0.5, [C_CYAN, C_MAGENTA, C_GREEN_LIGHT][k], Basis(Vector3(cos(a), 0, sin(a)), 0.0) * Basis(Vector3(-sin(a), 0, cos(a)), -0.35), 6)
	_space.islands.append(Transform3D(Basis(Vector3.UP, atan2(_pos[i].x - _forward(i).x * 7.0 - at.x, _pos[i].z - _forward(i).z * 7.0 - at.z)), at))
	_space.who.append(who)

## Smiling stars hang beside and above the road.
func _floating_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var s := 30.0
	while s < _length - 40.0:
		var i := _slice(s)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var at := _at(i, side * rng.randf_range(8.0, 12.0), rng.randf_range(3.6, 7.0))
		var flat := Vector2(at.x, at.z)
		var ok: bool = _b.call("_is_clear", at, 1.0)
		for ball: Array in [[_space.moon, 17.0], [_space.mars, 15.0], [_space.saturn, 28.0]]:
			ok = ok and flat.distance_to(Vector2(ball[0].x, ball[0].z)) > ball[1] + 2.5
		for island in _space.islands:
			ok = ok and island.origin.distance_to(at) > 4.0
		if ok:
			_space.stars.append(Vector4(at.x, at.y, at.z, rng.randf_range(1.0, 1.5)))
			s += 24.0
		else:
			s += 3.0
