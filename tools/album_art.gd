extends Node
## Draws the pictures of the sticker album from the game's own models. Needs a window:
##
##   godot --path . res://tools/album_art.tscn -- --out=<folder> [--only=track_kurvenkurs,mission_haus]
##   python tools/make_album_stickers.py <folder>      (white rim, assets/stickers/album/<id>.png)
##
## The list of stickers is Album.PAGES' (tracks, missions, lost things, vehicles, toys).

const SIZE := 640
const M := "res://assets/models/%s.glb"
## Sticker -> its models: [model, where, size (below 0: how tall), yaw and pitch in degrees].
## Everything else is found by its id.
const MODELS := {
	"track_kurvenkurs": [["farm/horse", Vector3.ZERO, 1.0, 35.0]],
	"track_waldkurs": [["garden/toadstool", Vector3.ZERO, 1.0, 0.0]],
	"track_riesenrunde": [["fair/dragon_head", Vector3.ZERO, 1.0, 40.0]],
	"track_wohnzimmer": [["toys/maehnenloewe", Vector3.ZERO, 1.0, 20.0]],
	"track_gartenrunde": [["garden/gnome_can", Vector3.ZERO, 1.0, 15.0]],
	"track_weihnachtsrunde": [["xmas/santa", Vector3.ZERO, 1.0, 15.0]],
	"track_spielplatz": [["rescue/swing", Vector3.ZERO, 1.0, 30.0]],
	"track_sandburg_strand": [["bath/octopus", Vector3.ZERO, 1.0, 15.0]],
	"track_dino_vulkan": [["dinos/trex", Vector3.ZERO, 1.0, 35.0]],
	"track_sternenbahn": [["space/alien_green", Vector3.ZERO, 1.0, 15.0]],
	"track_piratenbad": [["bath/parrot", Vector3.ZERO, 1.0, 25.0, 42.0]],
	"track_bergab": [["xmas/snowman", Vector3.ZERO, 1.0, 15.0]],
	"track_stadtrennen": [["zoo/penguin", Vector3.ZERO, 1.0, 15.0]],
	"track_sofasprung": [["zoo/monkey", Vector3.ZERO, 1.0, 15.0]],
	"world_wohnzimmer": [["rescue/bed", Vector3.ZERO, 1.0, 35.0]],
	"world_spielzeugstadt": [["props/duplo_laden", Vector3.ZERO, 1.0, 30.0]],
	"world_kinderzimmer": [["kids/teddy", Vector3.ZERO, 1.0, 20.0]],
	"world_garten": [["garden/sunflower", Vector3.ZERO, 1.0, 10.0]],
	"world_sandkasten": [["rescue/hide_bucket", Vector3.ZERO, 1.0, 20.0]],
	"site_house": [["rescue/house", Vector3.ZERO, 1.0, -28.0]],
	"site_lake": [["farm/duck_mother", Vector3.ZERO, -2.0, 25.0], ["farm/duckling", Vector3(1.5, 0, 0.5), -1.1, 25.0], ["farm/duckling", Vector3(-1.4, 0, 0.6), -1.1, 10.0]],
	"site_hill": [["karts/raupe", Vector3.ZERO, 1.0, 60.0, 0.0, 24.0]],
	"site_playground": [["rescue/climbtower", Vector3.ZERO, 1.0, 15.0]],
	"mission_baeckerei": [["rescue/flame", Vector3.ZERO, 1.0, 10.0]],
	"mission_schaukel": [["rescue/plaster", Vector3.ZERO, 1.0, 10.0]],
	"mission_dino": [["dinos/baby_green", Vector3.ZERO, 1.0, 25.0]],
	"mission_katze": [["rescue/jumpsheet", Vector3.ZERO, 1.0, 0.0, 14.0], ["toys/katze", Vector3(0, 0.2, 0), -3.6, 15.0]],
	"mission_enten": [["farm/duck_mother", Vector3.ZERO, 1.0, 35.0]],
	"mission_zahnweh": [["dinos/trex", Vector3.ZERO, -4.0, 20.0], ["rescue/toothbrush", Vector3(1.9, 1.2, 1.6), -4.4, 0.0, 0.0, 78.0]],
	"mission_felsen": [["rescue/egg", Vector3.ZERO, 1.0, 20.0]],
	"mission_matsch": [["rescue/bus", Vector3.ZERO, 1.0, 40.0]],
	"mission_muell": [["rescue/container", Vector3.ZERO, 1.0, 25.0]],
	"mission_rakete": [["space/rocket", Vector3.ZERO, 1.0, 20.0]],
	"mission_schal": [["dinos/brachio", Vector3.ZERO, 1.0, 40.0]],
	"mission_teddy": [["rescue/magnifier", Vector3.ZERO, 1.0, 15.0]],
	"mission_flagge": [["dinos/ptera", Vector3.ZERO, 1.0, 30.0, 48.0]],
	"mission_ampel": [["rescue/lights", Vector3.ZERO, 1.0, 20.0]],
	"mission_unfall": [["karts/oldtimer", Vector3(-0.62, 0, 0), 1.0, 75.0], ["karts/buggy", Vector3(0.62, 0, 0), 1.0, -75.0]],
	"mission_schaum": [["rescue/soap", Vector3.ZERO, 1.0, 15.0]],
	"mission_grube": [["garden/mole", Vector3.ZERO, 1.0, 15.0]],
	"mission_beton": [["rescue/helmet", Vector3.ZERO, 1.0, 25.0]],
	"mission_haus": [["rescue/house", Vector3.ZERO, 1.0, 20.0]],
	"mission_wackelei": [["dinos/stego", Vector3.ZERO, 1.0, 50.0]],
	"mission_blumen": [["dinos/tricera", Vector3.ZERO, 1.0, 35.0]],
	"mission_rutsche": [["rescue/pool", Vector3.ZERO, 1.0, 0.0], ["garden/frog", Vector3(0, 0.7, 0.3), 2.4, 15.0]],
	"mission_pumpe": [["rescue/handpump", Vector3.ZERO, 1.0, 15.0]],
	"mission_eiswagen": [["rescue/icevan", Vector3.ZERO, 1.0, -35.0]],
	"mission_baum": [["rescue/bigtree", Vector3.ZERO, 1.0, 10.0]],
}

var _view := SubViewport.new()
var _camera := Camera3D.new()

func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	var out: String = args.get("out", "user://album")
	DirAccess.make_dir_recursive_absolute(out)
	var only: PackedStringArray = (args.get("only", "") as String).split(",", false)
	_view.size = Vector2i(SIZE, SIZE)
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_8X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("dfe8ff")
	environment.ambient_light_energy = 0.75
	var holder := WorldEnvironment.new()
	holder.environment = environment
	_view.add_child(holder)
	for spec: Array in [[Vector3(-38, 32, 0), 1.25, Color("fff4e0")], [Vector3(-20, -60, 0), 0.35, Color("dbe8ff")]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = spec[0]
		sun.light_energy = spec[1]
		sun.light_color = spec[2]
		_view.add_child(sun)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_camera)
	var made := 0
	for page: Dictionary in Album.pages():
		for id: String in page["stickers"]:
			if not only.is_empty() and not only.has(id):
				continue
			var thing := _thing(id)
			if thing == null:
				push_error("no picture for the sticker " + id)
				continue
			_view.add_child(thing)
			_aim(thing)
			for k in 5:
				await RenderingServer.frame_post_draw
			_view.get_texture().get_image().save_png(out.path_join(id + ".png"))
			thing.queue_free()
			made += 1
	print("ALBUM ART: %d pictures" % made)
	get_tree().quit()

func _thing(id: String) -> Node3D:
	var root := Node3D.new()
	if MODELS.has(id):
		for spec: Array in MODELS[id]:
			_put(root, M % spec[0], spec[1], spec[2], spec[3], spec[4] if spec.size() > 4 else 0.0, spec[5] if spec.size() > 5 else 0.0)
		return root
	var kind := id.get_slice("_", 0)
	var rest := id.trim_prefix(kind + "_")
	match kind:
		"site":
			var build := SiteBuild.make({"road": "lamps"}.get(rest, rest))
			build.ready.connect(func() -> void:
				build.complete()
				if rest == "road":
					for k in build.pieces.size():
						build.pieces[k].node.transform = Transform3D(Basis(Vector3.UP, 0.9 - k * 1.8), Vector3(k * 3.4, 0, 0))
						build.pieces[k].node.visible = k < 2)
			root.add_child(build)
			root.rotation.y = deg_to_rad(50.0 if rest == "bridge" else 25.0)
		"cup":
			root.add_child(Trophy.build(rest, Color("ffc62e")))
			root.rotation.y = deg_to_rad(10.0)
		"find":
			_put(root, M % ("finds/" + rest), Vector3.ZERO, 1.0, 20.0, {"puzzle": 60.0, "remote": 40.0, "sock": 45.0, "dummy": 20.0, "crayon": 25.0}.get(rest, 0.0))
		"toy":
			_put(root, M % ("toys/" + rest.trim_prefix("paper_")), Vector3.ZERO, 1.0, 22.0)
		"kart":
			var def := load("res://data/karts/%s.tres" % rest) as KartDef
			var visual := KartVisual.new()
			root.add_child(visual)
			visual.build(def, null, Game.PLAYER_COLORS[0])
			visual.rotation.y = deg_to_rad(38.0)
			ToyLook.apply(visual, ToyLook.Kind.KART)
			return root
	return root if root.get_child_count() > 0 else null

func _put(root: Node3D, path: String, at: Vector3, size: float, yaw: float, pitch := 0.0, roll := 0.0) -> void:
	if not ResourceLoader.exists(path):
		push_error("no model " + path)
		return
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.position = at
	if size < 0.0:
		var box := AABB()
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(mi.get_aabb())
		size = -size / maxf(box.get_longest_axis_size() if roll != 0.0 else box.size.y, 0.01)
	node.basis = Basis.from_euler(Vector3(deg_to_rad(pitch), 0, deg_to_rad(roll))) * Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)) * Basis.from_scale(Vector3.ONE * size)
	root.add_child(node)
	ToyLook.apply(node, ToyLook.Kind.DRIVER)

## Looks from the front, a little from above, and fits everything into the picture.
func _aim(thing: Node3D) -> void:
	var look := Basis.from_euler(Vector3(deg_to_rad(-14), 0, 0))
	var low := Vector3.INF
	var high := -Vector3.INF
	for node in thing.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null or not part.is_visible_in_tree():
			continue
		var box := part.global_transform * part.get_aabb()
		if part.mesh is ArrayMesh:
			for v in part.mesh.get_faces():
				var p := look.inverse() * (part.global_transform * v)
				low = low.min(p)
				high = high.max(p)
		else:
			for k in 8:
				var q := look.inverse() * box.get_endpoint(k)
				low = low.min(q)
				high = high.max(q)
	var middle := (low + high) * 0.5
	_camera.transform = Transform3D(look, look * Vector3(middle.x, middle.y, high.z + 5.0))
	_camera.far = high.z - low.z + 20.0
	_camera.size = maxf(high.x - low.x, high.y - low.y) * 1.08
