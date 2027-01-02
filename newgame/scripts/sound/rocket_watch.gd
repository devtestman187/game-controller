## Which rocket of one show leaves in this picture. It reads the picture's clock and the times the rockets leave, and
## keeps only how far the show has been heard: a rocket is heard once, also where the picture starts over.
extends RefCounted

## A show first seen this soon after a rocket left still hears it: the longest picture the tests and a slow TV draw.
const FRESH_S := 0.1
## Float slack for sums of picture times.
const SLACK := 0.0001

var _key := 0
var _next := 0
var _seen := false


## `key` names the show, `t_s` is its clock and `leaves_s` are its rockets' times in order. The rocket to be heard now,
## -1 for none. A stalled picture that passed several hears only the last.
func due(key: int, t_s: float, leaves_s: Array[float]) -> int:
	if key != _key:
		forget()
		_key = key
	# A rocket already in the air as the picture comes up stays silent.
	if not _seen:
		_seen = true
		while _next < leaves_s.size() and leaves_s[_next] < t_s - FRESH_S - SLACK:
			_next += 1
	var out := -1
	while _next < leaves_s.size() and leaves_s[_next] <= t_s + SLACK:
		out = _next
		_next += 1
	return out


## The picture is not on the screen: what leaves meanwhile is not caught up.
func unseen() -> void:
	_seen = false


## The next show starts from its first rocket, whatever its name.
func forget() -> void:
	_key = 0
	_next = 0
	_seen = false
