class_name SiteSave extends RefCounted
## How far the family has built in the "Große Baustelle" (`Game.site`): the ground, the project, the phase.
## In its own file, because the earth is large. What the state means is up to SiteGame and SitePlan.

const PATH := "user://site.dat"
const VERSION := 1

## Off in checks: what they build stays in memory.
var enabled := true
var _state := {}
var _file: SafeFile

func _init(path := PATH) -> void:
	_file = SafeFile.new(path, _load, _store)

## {} = nothing built yet.
func state() -> Dictionary:
	if _state.is_empty() and enabled:
		var saved: Variant = _file.read()
		if saved != null:
			_state = saved
	return _state.duplicate()

func keep(now: Dictionary) -> void:
	_state = now.duplicate()
	_state["version"] = VERSION
	if enabled:
		_file.write(_state)

## Only in memory, for checks and pictures.
func pretend(what: Dictionary) -> void:
	_state = what

func is_begun() -> bool:
	var now := state()
	return int(now.get("project", 0)) > 0 or int(now.get("phase", 0)) > 0

## All over again. The old district stays as a copy, for the day a child pressed the wrong card.
func forget() -> void:
	_state = {}
	if enabled:
		_file.put_away()

func _load(file: String) -> Variant:
	var from := FileAccess.open_compressed(file, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if from == null:
		return null
	var data: Variant = from.get_var()
	if data is Dictionary and data.get("version") == VERSION and data.get("h") is PackedFloat32Array and data.get("paint") is PackedByteArray:
		return data
	return null

func _store(file: String, data: Dictionary) -> bool:
	var to := FileAccess.open_compressed(file, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if to == null:
		return false
	var fine := to.store_var(data)
	to.close()
	return fine
