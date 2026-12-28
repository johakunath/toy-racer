class_name GhostRun extends RefCounted
## One drive through a time trial, written down ten times a second: where the vehicle was, how it was
## turned and how far along the race it had come. The best one per track, speed and way of steering
## (Kind or Profi) is kept in user://ghosts, so he always meets himself and not his dad.

const STEP := 0.1                ## seconds between two entries
const FOLDER := "user://ghosts/"
const VERSION := 1

static var _in_memory := {}      ## test runs never write to the family's folder

var seconds := 0.0               ## the finish time
var course := ""                 ## laps and length of the road: another road needs a new ghost
var kart := ""
var driver := ""
var paint := Color(0, 0, 0, 0)
var places := PackedVector3Array()
var turns := PackedVector4Array()
var way := PackedFloat32Array()  ## metres driven, never less than before

static func key(track: String, speed: int, kid: bool) -> String:
	return "%s_%d_%s" % [track, speed, "kind" if kid else "profi"]

## Writes down what is due by `time`.
func note(time: float, at: Transform3D, metres: float) -> void:
	while places.size() * STEP <= time:
		places.append(at.origin)
		var q := at.basis.get_rotation_quaternion()
		turns.append(Vector4(q.x, q.y, q.z, q.w))
		way.append(maxf(metres, way[-1] if not way.is_empty() else metres))

func pose(time: float) -> Transform3D:
	var last := places.size() - 1
	var f := clampf(time / STEP, 0.0, last)
	var i := mini(int(f), last - 1)
	var at := places[i].cubic_interpolate(places[i + 1], places[maxi(i - 1, 0)], places[mini(i + 2, last)], f - i)
	return Transform3D(Basis(_turn(i).slerp(_turn(i + 1), f - i)), at)

func _turn(i: int) -> Quaternion:
	return Quaternion(turns[i].x, turns[i].y, turns[i].z, turns[i].w).normalized()

## When this drive had come as far as `metres`.
func time_at(metres: float) -> float:
	var i := way.bsearch(metres)
	if i <= 0:
		return 0.0
	if i >= way.size():
		return seconds
	return (i - 1 + inverse_lerp(way[i - 1], way[i], metres) if way[i] > way[i - 1] else float(i)) * STEP

## Keeps this drive as the ghost to beat.
func keep(name: String) -> void:
	if not Game.save_enabled:
		_in_memory[name] = self
		return
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open_compressed(FOLDER + name + ".ghost", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file:
		file.store_var({"version": VERSION, "seconds": seconds, "course": course, "kart": kart, "driver": driver, "paint": paint, "places": places, "turns": turns, "way": way})

## The kept drive, or null: none yet, or one from before the road was changed.
static func kept(name: String, p_course: String) -> GhostRun:
	if not Game.save_enabled:
		var known := _in_memory.get(name) as GhostRun
		return known if known and known.course == p_course else null
	if not FileAccess.file_exists(FOLDER + name + ".ghost"):
		return null
	var file := FileAccess.open_compressed(FOLDER + name + ".ghost", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return null
	var data: Variant = file.get_var()
	if not data is Dictionary or data.get("version") != VERSION or data.get("course") != p_course:
		return null
	var run := GhostRun.new()
	for part: String in ["seconds", "course", "kart", "driver", "paint", "places", "turns", "way"]:
		run.set(part, data[part])
	return run if run.places.size() > 2 and run.turns.size() == run.places.size() and run.way.size() == run.places.size() else null
