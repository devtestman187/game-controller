## Work cut into short pieces and run from the front, as many in a picture as its owner asks for. A piece may queue more
## or empty the queue while it runs. One that waits for another thread holds up all behind it: running it would stop
## the picture.
extends RefCounted

const Step := preload("res://scripts/town/town_step.gd")

## Callables, and Steps where they came as such: hundreds may be queued in one picture, and a Step made for each would
## cost that picture more than the queueing itself.
var _pieces: Array = []


func add(run: Callable) -> void:
	_pieces.append(run)


func add_all(runs: Array[Callable]) -> void:
	_pieces.append_array(runs)


func add_steps(steps: Array[Step]) -> void:
	_pieces.append_array(steps)


## Pieces a running piece found it needs: they come next, in this order, before all that waits.
func add_first(runs: Array[Callable]) -> void:
	var behind := _pieces
	_pieces = []
	_pieces.append_array(runs)
	_pieces.append_array(behind)


## Runs one piece. False when there was none, or the first one waits for a thread.
func step() -> bool:
	if _pieces.is_empty():
		return false
	var as_step := _step_of(_pieces[0])
	if as_step != null and not as_step.can_run():
		return false
	var next: Variant = _pieces.pop_front()
	var run: Callable = next if as_step == null else as_step.run
	run.call()
	return true


# Null for a plain Callable.
static func _step_of(piece: Variant) -> Step:
	return piece if typeof(piece) == TYPE_OBJECT else null


## Runs pieces until `long` has passed on `clock` (() -> int): at least one, and none is begun after that.
func step_for(long: int, clock: Callable) -> void:
	var from: int = clock.call()
	while step():
		var now: int = clock.call()
		if now - from >= long:
			return


func left() -> int:
	return _pieces.size()


func is_empty() -> bool:
	return _pieces.is_empty()


## Lets all go that has not run, and tells those who asked to be told.
func clear() -> void:
	var thrown := _pieces
	_pieces = []
	for piece: Variant in thrown:
		var as_step := _step_of(piece)
		if as_step != null and as_step.dropped.is_valid():
			as_step.dropped.call()
