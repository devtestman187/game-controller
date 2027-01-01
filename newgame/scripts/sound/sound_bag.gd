## Which of a kind's sounds comes next: a shuffled bag, so that each comes once before any comes again, and never the
## same twice in a row, also where one bag ends and the next begins.
extends RefCounted

var _count: int
var _rng: RandomNumberGenerator
var _left: Array[int] = []
var _last := -1


## `rng` is the sounds' own: the rules' numbers are never drawn here.
func _init(count: int, rng: RandomNumberGenerator) -> void:
	_count = count
	_rng = rng


func next() -> int:
	if _left.is_empty():
		_fill()
	_last = _left.pop_back()
	return _last


func _fill() -> void:
	for i in _count:
		_left.insert(_rng.randi_range(0, i), i)
	# The next one is taken from the back.
	if _count > 1 and _left[-1] == _last:
		var other := _rng.randi_range(0, _count - 2)
		_left[-1] = _left[other]
		_left[other] = _last
