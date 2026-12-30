extends SceneTree
## Saves, damages and restores the two save files: the family's settings (FamilySave) and the Große
## Baustelle (SiteSave). It works on files of its own and looks that the family's real ones stay untouched.
##
##   godot --headless --path . --fixed-fps 60 --script res://tools/save_check.gd
##
## The engine prints parse errors for the damaged files: they are meant. Exit code 0 = all fine.

const FOLDER := "user://save_check/"
const REAL: Array[String] = ["user://settings.cfg", "user://settings.cfg.backup", "user://site.dat", "user://site.dat.backup"]

var _fails := 0
var _checks := 0
# By path, at run time: this script is compiled before the autoloads those classes name exist.
var _family_class: GDScript
var _site_class: GDScript
var _plan: GDScript

func _process(_delta: float) -> bool:
	root.get_node("Game").save_enabled = false
	var before := REAL.map(func(file: String) -> String: return FileAccess.get_md5(file))
	_family_class = load("res://scripts/core/family_save.gd")
	_site_class = load("res://scripts/core/site_save.gd")
	_plan = load("res://scripts/site/site_plan.gd")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_empty_folder()
	_check_family()
	_empty_folder()
	_check_site()
	_empty_folder()
	_check_plan()
	DirAccess.remove_absolute(FOLDER)
	_expect("the family's own files are untouched", before == REAL.map(func(file: String) -> String: return FileAccess.get_md5(file)))
	print("SAVE CHECK: %s (%d checks, %d failed)" % ["PASS" if _fails == 0 else "FAIL", _checks, _fails])
	quit(1 if _fails > 0 else 0)
	return true

func _expect(what: String, fine: bool) -> void:
	_checks += 1
	if not fine:
		_fails += 1
		print("SAVE CHECK   FAIL: " + what)

func _empty_folder() -> void:
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)

func _damage(file: String, text := "[family\nstickers=") -> void:
	var to := FileAccess.open(file, FileAccess.WRITE)
	to.store_string(text)
	to.close()

func _put_aside(file: String) -> Array:
	return Array(DirAccess.get_files_at(FOLDER)).filter(func(name: String) -> bool: return name.begins_with(file + ".damaged-"))

# --- Settings ------------------------------------------------------------------------------

func _open_family() -> Object:
	var family: Object = _family_class.new(FOLDER + "settings.cfg")
	family.load_file()
	return family

func _check_family() -> void:
	var path := FOLDER + "settings.cfg"
	var track: Resource = root.get_node("Game").tracks[0]
	var family := _open_family()
	_expect("a new family has nothing", family.sticker_count() == 0 and family.drawings().is_empty() and family.option("play", 7) == 7)
	family.set_option("play", 2)
	family.save_device_prefs("keys:0", {"control": 1})
	_expect("the first sticker comes", family.unlock_sticker() == "star")
	family.add_family_bricks(12)
	family.count_evening()
	_expect("a first time is a record", family.submit_time(track, 0, 61.5))
	_expect("a slower one is not", not family.submit_time(track, 0, 70.0))
	var sticker: String = "track_" + str(track.get("id"))
	_expect("the album's sticker is new", family.earn([sticker] as Array[String]) == [sticker])
	_expect("... once", family.earn([sticker] as Array[String]).is_empty())
	for k in 5:
		family.keep_drawing((load("res://scripts/draw/drawing.gd") as GDScript).sample(k % 4))
	_same_family(_open_family(), track, sticker, "saved and read again")

	# The next evening keeps a copy of this one.
	family = _open_family()
	family.save()
	_expect("a backup is made", FileAccess.file_exists(path + ".backup"))
	_damage(path)
	family = _open_family()
	_same_family(family, track, sticker, "damaged file: the backup is read")
	_expect("reading alone moves nothing", _put_aside("settings.cfg").is_empty())
	family.add_family_bricks(0)
	_expect("the damaged file is put aside", _put_aside("settings.cfg").size() == 1)
	_same_family(_open_family(), track, sticker, "written again after the damage")
	DirAccess.remove_absolute(path)
	_same_family(_open_family(), track, sticker, "the backup was not replaced by the damaged file")

	# The power went between writing the new file and giving it its name.
	DirAccess.rename_absolute(path + ".backup", path + ".new")
	_same_family(_open_family(), track, sticker, "only the .new file is there")
	DirAccess.rename_absolute(path + ".new", path)
	_damage(path + ".new")
	_same_family(_open_family(), track, sticker, "a half-written .new file does not matter")

	_damage(path, "")
	_damage(path + ".backup", "")
	family = _open_family()
	_expect("nothing readable: an empty family, no crash", family.sticker_count() == 0)
	family.enabled = false
	family.add_family_bricks(5)
	_expect("switched off, it counts but does not write", family.family_bricks() == 5 and _open_family().family_bricks() == 0)

func _same_family(family: Object, track: Resource, sticker: String, when: String) -> void:
	_expect(when + ": options", family.option("play", 0) == 2)
	_expect(when + ": device", family.device_prefs("keys:0") == {"control": 1})
	_expect(when + ": stickers", family.sticker_count() == 1 and family.album_count(sticker) == 2 and family.album_fresh() == [sticker])
	_expect(when + ": bricks and evenings", family.family_bricks() == 12 and family.evenings() == 1)
	_expect(when + ": best time", is_equal_approx(family.best_time(track, 0), 61.5))
	_expect(when + ": four newest drawings", family.drawings().size() == 4 and family.drawings()[0].number == 5)

# --- Große Baustelle -----------------------------------------------------------------------

func _open_site() -> Object:
	return _site_class.new(FOLDER + "site.dat")

func _state(phase: int) -> Dictionary:
	var h := PackedFloat32Array()
	h.resize(129 * 129)
	h.fill(phase * 0.5)
	var paint := PackedByteArray()
	paint.resize(129 * 129 * 4)
	var state := {"project": 1, "phase": phase, "h": h, "paint": paint, "whole": 80.0}
	state.merge(_plan.names_of(1, phase))
	return state

func _check_site() -> void:
	var path := FOLDER + "site.dat"
	var site := _open_site()
	_expect("nothing built yet", site.state().is_empty() and not site.is_begun())
	site.keep(_state(1))
	_expect("the ground comes back", _open_site().state().get("h") == _state(1)["h"] and _open_site().is_begun())
	site = _open_site()
	site.state()
	site.keep(_state(2))
	_expect("the newest state counts", int(_open_site().state()["phase"]) == 2)

	# Cut off in the middle, as after a power cut.
	var bytes := FileAccess.get_file_as_bytes(path)
	var to := FileAccess.open(path, FileAccess.WRITE)
	to.store_buffer(bytes.slice(0, bytes.size() / 2))
	to.close()
	site = _open_site()
	_expect("cut-off file: the evening before", int(site.state().get("phase", -1)) == 1)
	site.keep(_state(3))
	_expect("the cut-off file is put aside", _put_aside("site.dat").size() == 1)
	_expect("... and building goes on", int(_open_site().state()["phase"]) == 3)

	# From another version of the game, and no backup.
	DirAccess.remove_absolute(path + ".backup")
	var other := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	other.store_var({"version": 99, "h": PackedFloat32Array(), "paint": PackedByteArray()})
	other.close()
	site = _open_site()
	_expect("another version: from the start", site.state().is_empty())
	site.keep(_state(0))
	_expect("... but that file is kept", _put_aside("site.dat").size() >= 1 and int(_open_site().state()["phase"]) == 0)

	site = _open_site()
	site.state()
	site.keep(_state(2))
	site.forget()
	_expect("all over again stays all over again", _open_site().state().is_empty())
	_expect("... with the old district as a copy", FileAccess.file_exists(path + ".old"))

func _check_plan() -> void:
	var projects: Array = _plan.get_script_constant_map()["PROJECTS"]
	var ids := {}
	for p in projects.size():
		for q in (projects[p]["phases"] as Array).size():
			var names: Dictionary = _plan.names_of(p, q)
			ids["%s %s" % [names["project_id"], names["phase_id"]]] = true
			# The numbers are wrong on purpose, as if a project had been added in front.
			names.merge({"project": 0, "phase": 0})
			var place: Dictionary = _plan.place_of(names)
			_expect("%s.%d is found by name" % [projects[p]["id"], q], place == {"project": p, "phase": q, "same": true})
	_expect("every phase has a name of its own", ids.size() == projects.reduce(func(sum: int, p: Dictionary) -> int: return sum + p["phases"].size(), 0))
	_expect("all built stays all built", _plan.place_of(_plan.names_of(projects.size(), 0))["project"] == projects.size())
	var grown := {"project": 3, "phase": 0, "project_id": "", "phase_id": "", "last_built": projects[2]["id"]}
	_expect("a project added at the end comes next", _plan.place_of(grown)["project"] == 3)
	_expect("a phase that is gone: the project's first", _plan.place_of({"project": 1, "phase": 3, "project_id": "house", "phase_id": "gone"}) == {"project": 1, "phase": 0, "same": false})
	_expect("a file with numbers only", _plan.place_of({"project": 2, "phase": 1}) == {"project": 2, "phase": 1, "same": true})
	_expect("numbers beyond the plan", _plan.place_of({"project": 99, "phase": 99})["project"] == projects.size())
