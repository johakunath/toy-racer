class_name LiveField extends RefCounted
## The way to somebody who drives about (OpenMap.field_to is for things that stay). The search runs a
## little further every tick and begins again when it is done, so the way is at most about a second
## old and never costs a hitch. The same steps every run: the checks can replay it.

const BUDGET := 450       ## cells looked at per tick
const BEYOND := 350       ## ... and so many more after the one who follows is reached

var field := PackedInt32Array()   ## the last finished search: steps from every cell to the target

var _map: OpenMap
var _next := PackedInt32Array()
var _queue := PackedInt32Array()
var _head := 0
var _left := -1           ## cells still to do after the follower was reached (-1 = not reached yet)

func _init(map: OpenMap) -> void:
	_map = map

## Every tick: `target` is where the search begins, `from` who wants to get there.
func work(target: Vector3, from: Vector3) -> void:
	if _queue.is_empty():
		var start := _map.nearest_free_cell(target, 5)
		if start < 0:
			return
		_next = PackedInt32Array()
		_next.resize(_map.blocked.size())
		_next.fill(-1)
		_next[start] = 0
		_queue = PackedInt32Array([start])
		_head = 0
		_left = -1
	var goal := _map.nearest_free_cell(from, 3)
	for k in BUDGET:
		if _head >= _queue.size() or _left == 0:
			field = _next
			_queue = PackedInt32Array()
			return
		var i := _queue[_head]
		_head += 1
		if _left > 0:
			_left -= 1
		elif i == goal:
			_left = BEYOND
		var steps := _next[i] + 1
		for j in _map._neighbours(i):
			if _next[j] < 0:
				_next[j] = steps
				_queue.append(j)

func way(from: Vector3) -> Vector3:
	return _map.direction(field, from)

func steps(from: Vector3) -> int:
	return _map.steps(field, from)
