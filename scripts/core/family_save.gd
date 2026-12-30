class_name FamilySave extends RefCounted
## What the family has collected and picked (`Game.family`), in user://settings.cfg: options, picks per
## device, best times, painted tracks, bricks, stickers and the album. Game holds the options in use.

const PATH := "user://settings.cfg"
const DRAWINGS := 4               ## so many painted tracks are kept, the newest first

## Off in checks: everything counts on in memory, nothing is written.
var enabled := true
var _config := ConfigFile.new()
var _file: SafeFile

func _init(path := PATH) -> void:
	_file = SafeFile.new(path, _load, func(file: String, config: ConfigFile) -> bool: return config.save(file) == OK)

func load_file() -> void:
	var saved: Variant = _file.read()
	_config = saved if saved != null else ConfigFile.new()
	if saved == null and FileAccess.file_exists(_file.path):
		_config.load(_file.path)           # better the readable half than nothing

func save() -> void:
	if enabled:
		_file.write(_config)

## A new family, for checks and pictures.
func start_blank() -> void:
	_config = ConfigFile.new()

static func _load(file: String) -> Variant:
	var config := ConfigFile.new()
	return config if config.load(file) == OK and not config.get_sections().is_empty() else null

func option(key: String, fallback: Variant) -> Variant:
	return _config.get_value("options", key, fallback)

func set_option(key: String, value: Variant) -> void:
	_config.set_value("options", key, value)

## Evenings of the Einsatz so far.
func evenings() -> int:
	return _config.get_value("family", "evenings", 0)

func count_evening() -> void:
	_config.set_value("family", "evenings", evenings() + 1)
	save()

## Per-device memory: colour, driver, kart, control mode. Returns {} for a device never seen before.
func device_prefs(device_id: String) -> Dictionary:
	return _config.get_value("devices", device_id, {})

## Two pads of the same model are told apart only by the order they were switched on, so a
## saved "Profi" could land in the kid's hands. True when this pad has such a twin with a
## different saved control mode: its panel then starts as Kind, the safe one.
func pad_mode_unsure(device_id: String) -> bool:
	var cut := device_id.rfind(":")
	if not device_id.begins_with("pad:") or cut < 0 or not _config.has_section("devices"):
		return false
	var mine: int = device_prefs(device_id).get("control", -1)
	for other in _config.get_section_keys("devices"):
		if other != device_id and other.begins_with(device_id.left(cut + 1)):
			if int(device_prefs(other).get("control", -1)) != mine:
				return true
	return false

func save_device_prefs(device_id: String, prefs: Dictionary) -> void:
	_config.set_value("devices", device_id, prefs)
	save()

## The tracks the family has painted, the newest first.
func drawings() -> Array[Drawing]:
	var out: Array[Drawing] = []
	for data: Dictionary in _config.get_value("family", "drawings", []):
		out.append(Drawing.from_dict(data))
	return out

func keep_drawing(drawing: Drawing) -> void:
	var all: Array = _config.get_value("family", "drawings", []).duplicate()
	drawing.number = int(_config.get_value("family", "drawn", 0)) + 1
	_config.set_value("family", "drawn", drawing.number)
	all.push_front(drawing.to_dict())
	_config.set_value("family", "drawings", all.slice(0, DRAWINGS))
	save()

## Times count for one number of laps. (The section "best_times" holds those of the old, shorter races.)
const BEST_TIMES := "best_times_2"

static func _best_key(track: TrackDef, speed: int) -> String:
	return "%s_%d_%d" % [track.id, speed, track.laps]

func best_time(track: TrackDef, speed: int) -> float:
	return _config.get_value(BEST_TIMES, _best_key(track, speed), 0.0)

## Stores the time if it beats the old one. Returns true for a new record.
func submit_time(track: TrackDef, speed: int, seconds: float) -> bool:
	var old := best_time(track, speed)
	if old > 0.0 and seconds >= old:
		return false
	_config.set_value(BEST_TIMES, _best_key(track, speed), seconds)
	save()
	return true

## Bricks the family has collected in all races together (the jar on the finish screen).
func family_bricks() -> int:
	return _config.get_value("family", "bricks", 0)

func add_family_bricks(count: int) -> void:
	_config.set_value("family", "bricks", family_bricks() + count)
	save()

## Stickers: after every race the family opens a present with the next sticker (in this
## order). Collected stickers show on every player's kart. With all of them collected, the
## present holds a star and confetti.
const STICKERS: Array[String] = ["star", "heart", "lightning", "flower", "rainbow", "ladybug", "rocket", "moon", "paw", "sun"]
## The sticker the last present held ("" = all collected already); the finish screen shows it.
var last_sticker := ""
var _stickers_in_memory := -1  # test runs never save, but still count up within the run

func sticker_count() -> int:
	if _stickers_in_memory < 0:
		_stickers_in_memory = clampi(_config.get_value("family", "stickers", 0), 0, STICKERS.size())
	return _stickers_in_memory

func sticker_ids() -> Array[String]:
	return STICKERS.slice(0, sticker_count())

func sticker_texture(id: String) -> Texture2D:
	return load(KartVisual.STICKER_PATH % id) as Texture2D

## "--stickers=N" in checks.
func show_stickers(count: int) -> void:
	_stickers_in_memory = clampi(count, 0, STICKERS.size())

## Opens the next present: returns the new sticker, or "" when all are collected.
func unlock_sticker() -> String:
	var count := sticker_count()
	if count >= STICKERS.size():
		last_sticker = ""
		return ""
	_stickers_in_memory = count + 1
	_config.set_value("family", "stickers", _stickers_in_memory)
	save()
	last_sticker = STICKERS[count]
	return last_sticker

# --- The sticker album (Album) -------------------------------------------------------------

## How often the family earned this sticker (0 = not yet).
func album_count(id: String) -> int:
	return _config.get_value("album", id, 0)

## Something was done: a race driven, a mission finished, a thing found. Returns the stickers
## the album did not have yet (StickerPop shows them).
func earn(ids: Array[String]) -> Array[String]:
	var new_ones: Array[String] = []
	for id in ids:
		if Album.picture(id) == null:
			continue
		if album_count(id) == 0 and not new_ones.has(id):
			new_ones.append(id)
		_config.set_value("album", id, album_count(id) + 1)
	if not new_ones.is_empty():
		var waiting := album_fresh()
		waiting.append_array(new_ones)
		_config.set_value("family", "album_fresh", waiting)
	save()
	return new_ones

## Earned, but nobody has looked at them in the album yet.
func album_fresh() -> Array[String]:
	var out: Array[String] = []
	out.assign(_config.get_value("family", "album_fresh", []))
	return out

func album_seen(ids: Array) -> void:
	_config.set_value("family", "album_fresh", album_fresh().filter(func(id: String) -> bool: return not ids.has(id)))
	save()
