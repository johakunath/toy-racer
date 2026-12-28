class_name TrackRides extends TrackFair
## More rides for the fairground of the Riesenrunde (config "fair" -> "rides", called by
## tools/track_fair.gd): drop tower, octopus, helter-skelter, bumper cars, swinging dragon ship,
## "Hau den Lukas" and a ring of market tents with strings of lamps round the whole course. Still
## things go into <id>_rides.res; what moves is a RideLife node. Nothing here has collision.

static var C_NAVY := Surf.of(Color("2b2f6e"), Surf.PAINTED)
static var C_MINT := Surf.of(Color("7fe0cc"), Surf.PAINTED)
static var C_CANDY := Surf.of(Color("ff6fae"), Surf.PAINTED)

var _ride: RideLife

static func add_rides(root: Node3D, builder: Object, id: String, rides: Dictionary, points: Array) -> void:
	var fair := TrackRides.new()
	fair._setup(builder)
	fair._build_rides(root, id, rides, points)

## Round the course, `out` metres outside the hull of its corner points: a tent every 17 m.
static func tent_spots(points: Array, rides: Dictionary) -> PackedVector2Array:
	var hull := Geometry2D.offset_polygon(Geometry2D.convex_hull(PackedVector2Array(points)), float(rides["tents"]), Geometry2D.JOIN_ROUND)[0]
	hull.append(hull[0])
	var out := PackedVector2Array()
	var walk := 0.0
	for i in hull.size() - 1:
		var long := hull[i].distance_to(hull[i + 1])
		while walk < long:
			out.append(hull[i].lerp(hull[i + 1], walk / long))
			walk += 17.0
		walk -= long
	return out

static func _gaps(rides: Dictionary) -> Array:
	return [[rides["tower"], 9.0], [rides["octopus"], 13.0], [rides["helter"], 8.5], [rides["scooter"][0], 15.0], [rides["ship"][0], 12.0], [rides["lukas"][0], 5.0]]

static func ride_spots(cfg: Dictionary) -> Array:
	var rides: Dictionary = cfg["fair"]["rides"]
	var out := _gaps(rides)
	for p in tent_spots(cfg["points"], rides):
		out.append([p, 3.5])
	return out

func _build_rides(root: Node3D, id: String, rides: Dictionary, points: Array) -> void:
	_length = _count * _step
	_parts = ToyParts.new(0.4, 0.5)
	_parts.thrifty = true
	_toys = Node3D.new()
	_toys.name = "RideGuests"
	root.add_child(_toys)
	_toys.owner = root
	_ride = RideLife.new()
	_ride.name = "RideLife"
	_drop_tower(rides["tower"])
	_octopus(rides["octopus"])
	_helter_skelter(rides["helter"])
	_bumper_cars(rides["scooter"][0], rides["scooter"][1])
	_dragon_ship(rides["ship"][0], rides["ship"][1])
	_lukas(rides["lukas"][0], rides["lukas"][1])
	_market(tent_spots(points, rides), _gaps(rides))
	root.add_child(_ride)
	_ride.owner = root
	var path := "res://scenes/tracks/%s_rides.res" % id
	ResourceSaver.save(_parts.build().mesh, path, ResourceSaver.FLAG_COMPRESS)
	var body := MeshInstance3D.new()
	body.name = "Rides"
	body.mesh = load(path)
	root.add_child(body)
	body.owner = root
	print("rides: %d triangles" % _parts.triangles)

## A round stage with steps of colour and lamps along its edge.
func _stage(at: Vector3, r: float, color: Color, high := 0.55) -> void:
	_parts.cylinder(at + Vector3(0, high * 0.5, 0), r, r + 0.15, high, color, Basis.IDENTITY, 48)
	_parts.cylinder(at + Vector3(0, high + 0.04, 0), r + 0.12, r + 0.12, 0.12, C_WHITE_PAINT, Basis.IDENTITY, 48)
	var n := int(r * 4.0)
	for k in n:
		var a := TAU * k / n
		_bulb(at + Vector3(cos(a) * (r + 0.16), high * 0.55, sin(a) * (r + 0.16)), k, 0.13)

func _drop_tower(p: Vector2) -> void:
	var at := _plate(p, 6.0, "The drop tower")
	var top := RideLife.TOWER
	_stage(at, 4.6, C_NAVY)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_pole(at + Vector3(sx * 0.8, 0.3, sz * 0.8), at + Vector3(sx * 0.8, top, sz * 0.8), 0.2, C_WHITE_PAINT)
	var levels := int(top / 1.9)
	for k in levels:
		var y := 0.6 + k * 1.9
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI * 0.5)
			var s := 1.0 if (k + side) % 2 else -1.0
			_rope(at + turn * Vector3(-0.8 * s, y, 0.8), at + turn * Vector3(0.8 * s, y + 1.9, 0.8), 0.1, C_RED_PAINT if k % 2 else C_GOLD_PAINT)
			_bulb(at + turn * Vector3(0.95, y + 0.9, 0.95), k + side, 0.17)
	_parts.cylinder(at + Vector3(0, top + 0.3, 0), 2.4, 1.5, 0.9, C_RED_PAINT, Basis.IDENTITY, 32)
	_parts.tent_roof(at + Vector3(0, top + 0.8, 0), 2.7, 2.4, [C_RED_CLOTH, C_CANVAS] as Array[Color], 12, 0.6)
	for k in 14:
		var a := TAU * k / 14.0
		_bulb(at + Vector3(cos(a) * 2.45, top + 0.6, sin(a) * 2.45), k, 0.2)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5 + PI * 0.25)
		_star_face(at + turn * Vector3(0, top - 1.6, 1.35), turn, 1.1)
	_ride.tower = at

func _octopus(p: Vector2) -> void:
	var at := _plate(p, 10.5, "The octopus ride")
	_stage(at, 9.6, C_MINT)
	_parts.cylinder(at + Vector3(0, 0.75, 0), 3.0, 3.6, 0.5, C_PLUM, Basis.IDENTITY, 36)
	for k in 6:
		var a := TAU * k / 6.0
		_parts.ball(at + Vector3(cos(a) * 3.1, 0.9, sin(a) * 3.1), Vector3.ONE * 0.5, C_CANDY)
	_ride.octopus = at + Vector3(0, 0.9, 0)

func _helter_skelter(p: Vector2) -> void:
	var at := _plate(p, 6.4, "The helter-skelter")
	_parts.turned(at, PackedVector2Array([Vector2(3.0, 0.0), Vector2(2.75, 5.0), Vector2(2.35, 12.2)]), [C_RED_PAINT, C_WHITE_PAINT] as Array[Color], 14)
	_parts.cylinder(at + Vector3(0, 12.3, 0), 3.1, 2.4, 0.5, C_GOLD_PAINT, Basis.IDENTITY, 32)
	for k in 10:
		var a := TAU * k / 10.0
		_pole(at + Vector3(cos(a) * 2.8, 12.4, sin(a) * 2.8), at + Vector3(cos(a) * 2.8, 14.6, sin(a) * 2.8), 0.1, C_WHITE_PAINT)
		_bulb(at + Vector3(cos(a) * 3.15, 12.4, sin(a) * 3.15), k, 0.18)
	_parts.tent_roof(at + Vector3(0, 14.6, 0), 3.5, 3.0, [C_BLUE_PAINT, C_WHITE_PAINT] as Array[Color], 14, 0.6)
	# The slide goes round the tower: a chute with fat rims.
	var way := RideLife.spiral()
	for k in way.size() - 1:
		var a := way[k]
		var b := way[k + 1]
		var out_a := Vector3(a.x, 0, a.z).normalized() if k < way.size() - 7 else Vector3(way[k - 1].x, 0, way[k - 1].z).normalized()
		var out_b := Vector3(b.x, 0, b.z).normalized() if k + 1 < way.size() - 7 else out_a
		for strip in 5:
			var d0 := lerpf(-0.85, 0.85, strip / 5.0)
			var d1 := lerpf(-0.85, 0.85, (strip + 1) / 5.0)
			var y0 := 0.42 * pow(absf(d0) / 0.85, 2.0)
			var y1 := 0.42 * pow(absf(d1) / 0.85, 2.0)
			var n := (Vector3.UP - out_a * (d0 + d1) * 0.5).normalized()
			_parts.patch([at + a + out_a * d0 + Vector3(0, y0, 0), at + b + out_b * d0 + Vector3(0, y0, 0), at + b + out_b * d1 + Vector3(0, y1, 0), at + a + out_a * d1 + Vector3(0, y1, 0)] as Array[Vector3],
				[n, n, n, n] as Array[Vector3], C_GOLD_PAINT, true)
		for s: float in [-0.88, 0.88]:
			_rope(at + a + out_a * s + Vector3(0, 0.45, 0), at + b + out_b * s + Vector3(0, 0.45, 0), 0.13, C_BLUE_PAINT)
		if k % 6 == 0 and a.y > 1.2:
			_rope(at + a + out_a * 0.7, at + a - out_a * 1.6 - Vector3(0, 0.9, 0), 0.1, C_WHITE_PAINT)
			_bulb(at + a + out_a * 1.05 + Vector3(0, 0.3, 0), k / 6, 0.17)
	_parts.box(at + Vector3(0, 1.3, 2.75), Vector3(1.6, 2.6, 0.6), C_NAVY)
	_star_face(at + Vector3(0, 3.6, 3.0), Basis.IDENTITY, 0.8)
	_parts.ball(at + way[way.size() - 1] + Vector3(0, -0.1, 0), Vector3(1.9, 0.35, 1.9), Surf.of(Color("ff6fae"), Surf.LINEN))
	_ride.helter = at
	_toy("schnecke", at + Vector3(-2.4, 0, 4.4), 2.2, 0.4)
	_toy("elch", at + Vector3(-4.4, 0, 3.4), 2.4, 0.7, ToyMotion.Kind.HOP, 0.3, 0.8)

func _bumper_cars(p: Vector2, yaw: float) -> void:
	_need_clear(p, 9.0, "The bumper cars")
	var x := Transform3D(Basis(Vector3.UP, yaw), _garden_v3(p))
	var h := RideLife.FLOOR
	_parts.box(x * Vector3(0, 0.25, 0), Vector3(h.x * 2.0 + 2.2, 0.5, h.y * 2.0 + 2.2), C_NAVY, x.basis)
	_parts.box(x * Vector3(0, 0.52, 0), Vector3(h.x * 2.0, 0.08, h.y * 2.0), Surf.of(Color("59616e"), Surf.METAL), x.basis)
	for s: float in [-1.0, 1.0]:
		_tube(_parts, x * Vector3(-h.x, 0.8, s * h.y), x * Vector3(h.x, 0.8, s * h.y), 0.3, C_RED)
		_tube(_parts, x * Vector3(s * h.x, 0.8, -h.y), x * Vector3(s * h.x, 0.8, h.y), 0.3, C_YELLOW)
		for k in 5:
			var foot := x * Vector3(lerpf(-h.x, h.x, k / 4.0) * 1.04, 0.4, s * h.y * 1.07)
			_pole(foot, foot + Vector3(0, 4.9, 0), 0.17, C_WHITE_PAINT)
			for q in 4:
				_bulb(foot + x.basis * Vector3(0, 1.2 + q * 1.0, s * 0.22), q + k, 0.14)
	# The roof: a low hip roof, a painted board with stars and lamps all round.
	var roof := x * Vector3(0, 5.5, 0)
	_parts.box(roof, Vector3(h.x * 2.0 + 2.6, 0.3, h.y * 2.0 + 2.6), C_WHITE_PAINT, x.basis)
	for s: float in [-1.0, 1.0]:
		var front := x * Vector3(0, 6.1, s * (h.y + 1.35))
		_parts.box(front, Vector3(h.x * 2.0 + 2.9, 1.5, 0.25), C_RED_PAINT, x.basis)
		_parts.box(x * Vector3(s * (h.x + 1.4), 6.1, 0), Vector3(0.25, 1.5, h.y * 2.0 + 2.9), C_BLUE_PAINT, x.basis)
		for k in 7:
			_star_face(front + x.basis * Vector3((k - 3) * 2.9, 0, s * 0.16), x.basis * Basis(Vector3.UP, 0.0 if s > 0.0 else PI), 0.55)
		for k in 22:
			var u := lerpf(-h.x - 1.3, h.x + 1.3, k / 21.0)
			_bulb(front + x.basis * Vector3(u, 0.85, 0), k, 0.18)
			_bulb(front + x.basis * Vector3(u, -0.85, 0), k + 1, 0.18)
		for k in 14:
			_bulb(x * Vector3(s * (h.x + 1.4), 6.95, lerpf(-h.y - 1.2, h.y + 1.2, k / 13.0)), k, 0.18)
	_pyramid(roof + Vector3(0, 0.6, 0), x.basis, h.x + 0.9, h.y + 0.9, 2.3, C_GOLD_PAINT)
	_ride.scooter = x * Transform3D(Basis.IDENTITY, Vector3(0, 0.56, 0))
	_toy("katze", x * Vector3(-h.x - 2.2, 0.1, h.y * 0.2), 2.2, yaw + PI * 0.5, ToyMotion.Kind.HOP, 0.3, 0.8)

func _dragon_ship(p: Vector2, yaw: float) -> void:
	var at := _plate(p, 7.5, "The dragon ship")
	var frame := Basis(Vector3.UP, yaw)
	var axle := at + Vector3(0, RideLife.SHIP_AXLE, 0)
	for e: float in [-1.0, 1.0]:
		var hub := axle + frame * Vector3(e * 2.4, 0, 0)
		for s: float in [-1.0, 1.0]:
			var low := at + frame * Vector3(e * 3.4, 0, s * 5.2)
			_pole(low, hub, 0.36, C_GOLD_PAINT)
			_parts.cylinder(low + Vector3(0, 0.3, 0), 0.7, 0.9, 0.6, C_RED_PAINT, Basis.IDENTITY, 18)
			for q in 9:
				_bulb(low.lerp(hub, 0.1 + q * 0.1) + frame * Vector3(e * 0.4, 0, 0), q, 0.17)
		_parts.cylinder(hub, 0.95, 0.95, 0.6, C_RED_PAINT, frame * Basis(Vector3.BACK, PI * 0.5), 28)
		_star_face(hub + frame * Vector3(e * 0.34, 0, 0), frame * Basis(Vector3.UP, e * PI * 0.5), 0.8)
	_pole(axle - frame.x * 2.6, axle + frame.x * 2.6, 0.26, C_WHITE_PAINT)
	_parts.box(at + Vector3(0, 0.35, 0), Vector3(4.6, 0.5, 5.0), C_BLUE_PAINT, frame)
	_ride.ship = Transform3D(frame, axle)

func _lukas(p: Vector2, yaw: float) -> void:
	var at := _plate(p, 3.0, "Hau den Lukas")
	var frame := Basis(Vector3.UP, yaw)
	_parts.box(at + Vector3(0, 0.3, 0), Vector3(3.0, 0.5, 2.4), C_NAVY, frame)
	_parts.box(at + frame * Vector3(0, 5.2, -0.5), Vector3(1.7, 9.6, 0.4), C_WHITE_PAINT, frame)
	var colors := [Color("35b84a"), Color("8fd12e"), Color("ffd23a"), Color("ff9a1e"), Color("ff5a28"), Color("e3242b")]
	for k in 6:
		_parts.box(at + frame * Vector3(0, 1.6 + k * 1.35, -0.26), Vector3(1.5, 1.28, 0.1), Surf.of(colors[k], Surf.PAINTED), frame)
		for s: float in [-1.0, 1.0]:
			_bulb(at + frame * Vector3(s * 0.95, 1.6 + k * 1.35, -0.3), k, 0.15)
	_parts.box(at + frame * Vector3(0, 5.0, -0.18), Vector3(0.24, 8.6, 0.1), Color("23262e"), frame)
	_star_face(at + frame * Vector3(0, 11.6, -0.4), frame, 1.2)
	_ride.lukas = Transform3D(frame, at)

# --- Market tents ------------------------------------------------------------------------------------

func _market(spots: PackedVector2Array, gaps: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var before := Vector3.INF
	for k in spots.size():
		var p := spots[k]
		if gaps.any(func(g: Array) -> bool: return p.distance_to(g[0]) < float(g[1]) + 3.0) or not _b.call("_is_clear", Vector3(p.x, 0, p.y), 4.0):
			before = Vector3.INF
			continue
		var at := _garden_v3(p)
		var pair: Array = CLOTHS[k % CLOTHS.size()]
		var cloth: Array[Color] = [Surf.of(Color(pair[0]), Surf.LINEN), Surf.of(Color(pair[1]), Surf.LINEN)]
		var r := rng.randf_range(2.7, 3.5)
		var high := rng.randf_range(2.6, 3.4)
		_parts.turned(at, PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.97, high)]), cloth, 12)
		_parts.tent_roof(at + Vector3(0, high, 0), r * 1.16, r * 1.05, cloth, 12, 0.5)
		var tip := at + Vector3(0, high + r * 1.05, 0)
		_pole(tip, tip + Vector3(0, 1.7, 0), 0.07, C_GOLD_PAINT)
		_pennant(tip + Vector3(0, 1.4, 0), Vector3(0, 0.36, 0), Vector3(1.3, 0, 0.3), Vector3(0, 0, 1), cloth[0])
		# A string of lamps from tent to tent over a striped pole halfway.
		if before != Vector3.INF and before.distance_to(tip) < 22.0:
			var foot := (before + tip) * 0.5
			foot.y = _ground
			var hook := foot + Vector3(0, 5.6, 0)
			for q in 8:
				_parts.cylinder(foot + Vector3(0, 0.35 + q * 0.7, 0), 0.13, 0.13, 0.7, C_RED_PAINT if q % 2 else C_WHITE_PAINT, Basis.IDENTITY, 10)
			_parts.ball(hook, Vector3.ONE * 0.26, C_GOLD_PAINT)
			for ends: Array in [[before, hook], [hook, tip]]:
				_sag(ends[0], ends[1], 0.035, 1.0, C_WHITE_PAINT, 8)
				for q in 7:
					var u := (q + 1) / 8.0
					_parts.ball((ends[0] as Vector3).lerp(ends[1], u) - Vector3(0, 4.0 * u * (1.0 - u) + 0.14, 0), Vector3.ONE * 0.17, Surf.of(BULBS[q % 4], Surf.GLOW), Basis.IDENTITY, 0)
		before = tip
