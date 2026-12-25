## A newcomer's toy falls onto its lot with one bounce. Only the toy's height moves, and every way out of the fall (its
## end, the town put away, a pause) leaves the toy standing; after it nothing runs.
extends Node

## The whole fall and bounce: short, so that nobody waits for it.
const DROP_S := 0.6
## The share of it that is the fall; the rest is the bounce.
const FALL_SHARE := 0.65
## How high over its place the toy starts and how high it bounces, in the town's units (a toy is about 2.5 high).
const HIGH_UNITS := 3.0
const BOUNCE_UNITS := 0.4


## One toy in the air.
class Fall:
	var toy: Node3D
	var ground := 0.0
	var time_s := 0.0


var _awaited: Dictionary[int, bool] = {}
var _falls: Array[Fall] = []


func _ready() -> void:
	set_process(not _falls.is_empty())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_PAUSED:
		finish()


## The next toy that stands on this lot falls onto it.
func expect(index: int) -> void:
	_awaited[index] = true


## A lot was just built or swapped in.
func land(index: int, holder: Node3D) -> void:
	var toy := holder.get_node_or_null("Toy") as Node3D
	if toy == null or not _awaited.erase(index):
		return
	var fall := Fall.new()
	fall.toy = toy
	fall.ground = toy.position.y
	_falls.append(fall)
	toy.position.y = fall.ground + HIGH_UNITS
	set_process(true)


## Stands every toy that is in the air, and forgets whom it waited for.
func finish() -> void:
	_awaited.clear()
	for fall in _falls:
		_stand(fall)
	_falls.clear()
	set_process(false)


func _process(delta: float) -> void:
	advance(delta)


## One step of the fall; the engine calls it each picture while a toy is in the air.
func advance(delta_s: float) -> void:
	for i in range(_falls.size() - 1, -1, -1):
		var fall := _falls[i]
		fall.time_s += delta_s
		# A lot built anew meanwhile has freed this toy; the new one stands already.
		if fall.time_s >= DROP_S or not is_instance_valid(fall.toy):
			_stand(fall)
			_falls.remove_at(i)
		else:
			fall.toy.position.y = fall.ground + _high(fall.time_s / DROP_S)
	set_process(not _falls.is_empty())


static func _stand(fall: Fall) -> void:
	if is_instance_valid(fall.toy):
		fall.toy.position.y = fall.ground


static func _high(share: float) -> float:
	if share < FALL_SHARE:
		return HIGH_UNITS * (1.0 - pow(share / FALL_SHARE, 2.0))
	var bounce := (share - FALL_SHARE) / (1.0 - FALL_SHARE)
	return 4.0 * BOUNCE_UNITS * bounce * (1.0 - bounce)
