class_name FreeWork extends SiteWork
## Everything is built: dig, push, tip and roll wherever they like. Driving over a round plate with a
## picture changes the vehicle.

const CARS := ["bagger", "kipper", "raupe", "walze", "betonmischer", "feuerwehr"]

var _plates: Array[Vector3] = []

func begin() -> void:
	for k in CARS.size():
		var at := Vector3(-34.0 + k * 13.6, 0, 41.5)
		at.y = earth.height_at(at)
		_plates.append(at)
		var plate := Node3D.new()
		var parts := ToyParts.new(0.4)
		parts.cylinder(Vector3(0, 0.05, 0), 2.2, 2.3, 0.1, Color("ffc21e"), Basis.IDENTITY, 40)
		parts.cylinder(Vector3(0, 0.09, 0), 1.9, 1.9, 0.1, Color("fff6e4"), Basis.IDENTITY, 40)
		plate.add_child(parts.build())
		if not Surf.unseen():
			var board := Sprite3D.new()
			board.texture = Album.picture("kart_" + CARS[k])
			board.pixel_size = 3.0 / maxf(board.texture.get_height() if board.texture else 256.0, 1.0)
			board.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			board.position.y = 2.6
			plate.add_child(board)
		plate.position = at
		world.add_child(plate)

func while_driving() -> bool:
	return true

func target(_rig: SiteRig) -> Vector3:
	return Vector3.INF

func work(rig: SiteRig, _delta: float) -> void:
	var from := rig.kart.ground_position()
	for k in _plates.size():
		if rig.kind != CARS[k] and Vector2(_plates[k].x - from.x, _plates[k].z - from.z).length() < 2.2:
			game.change_car(rig, CARS[k])
			return
	match rig.kind:
		"bagger":
			var at := rig.spot(3.6)
			if earth.is_soft(at) and rig.strikes(EarthWork.EVERY):
				rig.dig_at(earth.on_ground(at))
				game.later(0.32, func() -> void:
					var volume := earth.dig(at, 1.9, 0.75)
					rig.say("rock", -9.0, 1.3)
					game.later(0.2, func() -> void: _throw(rig, volume), rig, _drop(at, volume)), rig)
		"kipper":
			var at := rig.spot(4.2)
			if rig.pressed and rig.wait <= 0.0:
				rig.wait = 0.6
				if rig.cargo > 8.0 or (rig.cargo > 1.0 and earth.height_at(at) < 0.4):
					var volume := rig.cargo
					rig.cargo = 0.0
					rig.tip()
					rig.say("rock", -4.0, 0.7)
					game.throw(rig.tray_top(), func() -> Vector3: return earth.on_ground(at), 0.5, SiteRig.EARTH, func() -> void: earth.heap(at, 3.4, volume, 6.0))
				elif earth.is_soft(at):
					var got := earth.dig(at, 1.9, 0.8)
					rig.say("rock", -10.0, 1.2)
					game.throw(at, rig.tray_top, 0.45, SiteRig.EARTH, func() -> void: rig.cargo += got, rig, _drop(at, got))
		"raupe":
			if rig.at_it() and rig.kart.speed() > 0.5:
				var at := rig.spot(PushWork.AHEAD)
				rig.cargo = earth.push(at, rig._flat_way(), PushWork.HALF_WIDE * 2.0, maxf(0.02, minf(from.y, 5.0)), rig.cargo, SiteRig.BLADE_ROOM)
				if not rig.held and rig.kart.speed() < 1.0:
					rig.cargo -= earth.heap(at, 2.0, rig.cargo)
		"walze":
			if rig.at_it() and rig.kart.speed() > 0.5 and earth.is_soft(rig.spot(1.0)) and game.ticks % 3 == 0:
				earth.flatten(rig.spot(1.0), 2.4, 0.25)
				earth.cover(rig.spot(1.0), 2.4, Earth.Top.ASPHALT)
		"betonmischer":
			var at := rig.spot(4.0)
			rig.stream(earth.on_ground(at) if rig.held and earth.is_soft(at) else Vector3.INF)
			if rig.held and game.ticks % 6 == 0 and earth.is_soft(at):
				earth.fill(at, 2.6, 0.5, minf(0.3, from.y + 0.2))
				earth.cover(at, 2.0, Earth.Top.ASPHALT)
				earth.cover(at, 2.0, Earth.Top.SAND)
		"feuerwehr":
			rig.stream(rig.spot(8.0) if rig.held else Vector3.INF)
	rig.quiet = 0.0

## The vehicle that should have taken this earth is gone: it falls back to the ground.
func _drop(at: Vector3, volume: float) -> Callable:
	return func() -> void: earth.heap(at, 1.9, volume, 6.0)

func _throw(rig: SiteRig, volume: float) -> void:
	var from := rig.bucket()
	for other in game.rigs:
		if other.kind == "kipper" and other.cargo < SiteRig.ROOM and other.kart.ground_position().distance_to(from) < EarthWork.TO_TRUCK:
			game.throw(from, other.tray_top, 0.55, SiteRig.EARTH, func() -> void: other.cargo += volume, other, _drop(from, volume))
			return
	var way := rig._flat_way()
	var at := rig.spot(1.0) + Vector3(-way.z, 0, way.x) * 6.0
	game.throw(from, func() -> Vector3: return earth.on_ground(at), 0.7, SiteRig.EARTH, func() -> void: earth.heap(at, 3.0, volume, 6.0))
