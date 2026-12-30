extends Control
## A picture sheet of every vehicle with a toy driver, as the menu preview shows them. For checks
## by eye (no built-in Kenney figure may show, the toy must not clip into the vehicle) and for
## the Kart's paint in every player colour.
##   godot --path . res://tools/vehicle_sheet.tscn -- --shot=<png> [--driver=<id>] [--paints=1]
##     [--only=<kart or driver ids>] [--yaws=<degrees, ...>] [--cell=<width>] [--columns=N]
## "--paints=1": the paintable karts once per player colour instead of every vehicle.

var _cell := Vector2(420, 310)

func _ready() -> void:
	var driver_id: String = Game.smoke_args.get("driver", "paper_junge")
	var driver: DriverDef = Game.drivers[0]
	for d in Game.drivers:
		if d.id == driver_id:
			driver = d
	var cells: Array = []  # [kart, paint, label, driver, yaw]
	var only: PackedStringArray = String(Game.smoke_args.get("only", "")).split(",", false)
	var yaws: PackedStringArray = String(Game.smoke_args.get("yaws", "26")).split(",", false)
	if Game.smoke_args.has("cell"):
		var wide := float(Game.smoke_args["cell"])
		_cell = Vector2(wide, wide * 0.74)
	if Game.smoke_args.get("paints", "0") == "1":
		for kart in Game.karts:
			if kart.paint_key.a > 0.0:
				for color in Game.PLAYER_COLORS:
					cells.append([kart, color, kart.display_name, driver, 26.0])
	else:
		for kart: KartDef in Game.karts + (Game.mission_karts if not only.is_empty() else ([] as Array[KartDef])):
			if only.is_empty() or only.has(kart.id):
				for yaw in yaws:
					cells.append([kart, Game.PLAYER_COLORS[0], kart.display_name, driver, float(yaw)])
		for d in Game.drivers:   # toys that drive themselves
			if d.is_vehicle and (only.is_empty() or only.has(d.id)):
				for yaw in yaws:
					cells.append([Game.karts[0], Game.PLAYER_COLORS[0], "", d, float(yaw)])
	var bg := ColorRect.new()
	bg.color = Color("f4efe4")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var grid := GridContainer.new()
	grid.columns = int(Game.smoke_args.get("columns", "3"))
	add_child(grid)
	for cell in cells:
		var box := VBoxContainer.new()
		grid.add_child(box)
		var preview := KartPreview.new()
		preview.custom_minimum_size = _cell
		preview.spin_speed = 0.0
		box.add_child(preview)
		preview.base_yaw = deg_to_rad(cell[4])
		preview.show_kart(cell[0], cell[3], cell[1])
		var label := Label.new()
		label.text = "%s %s" % [cell[2], (cell[3] as DriverDef).display_name]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", Color.BLACK)
		label.add_theme_font_size_override("font_size", 22)
		box.add_child(label)
	var shot: String = Game.smoke_args.get("shot", "")
	if shot.is_empty():
		return
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot)
	print("SHEET saved ", shot)
	get_tree().quit()
