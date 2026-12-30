class_name SafeFile extends RefCounted
## A save file that survives a power cut and a damaged disk. It is written beside the old one first; the one
## of the last evening is kept as ".backup"; and a file nobody can read is put aside, never written over.
## `_read(file)` gives what is in it or null; `_write(file, data)` says whether it worked.

var path: String
var _read: Callable
var _write: Callable
var _backed_up := false          ## this evening's copy is made (or must not be: the backup is the good one)
var _damaged := false            ## the file itself could not be read: it has to move aside before we write

func _init(p_path: String, p_read: Callable, p_write: Callable) -> void:
	path = p_path
	_read = p_read
	_write = p_write

## What was saved, from the first copy that can be read; null when there is none. Changes nothing on the disk.
func read() -> Variant:
	_backed_up = false
	_damaged = false
	for ending: String in ["", ".new", ".backup"]:
		if not FileAccess.file_exists(path + ending):
			continue
		var data: Variant = _read.call(path + ending)
		if data != null:
			return data
		if ending == "":
			_damaged = true
			_backed_up = true
	return null

func write(data: Variant) -> void:
	if _damaged:
		_damaged = false
		DirAccess.rename_absolute(path, "%s.damaged-%d" % [path, int(Time.get_unix_time_from_system())])
	if not _backed_up:
		_backed_up = true
		if FileAccess.file_exists(path):
			DirAccess.copy_absolute(path, path + ".backup")
	if not _write.call(path + ".new", data) or DirAccess.rename_absolute(path + ".new", path) != OK:
		_write.call(path, data)

## All over again: the old one and its backup stay as ".old", and read() finds nothing any more.
func put_away() -> void:
	for ending: String in ["", ".backup"]:
		if FileAccess.file_exists(path + ending):
			DirAccess.rename_absolute(path + ending, path + ending + ".old")
	if FileAccess.file_exists(path + ".new"):
		DirAccess.remove_absolute(path + ".new")     # a half-written copy of the same thing
	_damaged = false
	_backed_up = false
