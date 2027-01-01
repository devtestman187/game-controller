## Work cut into short pieces and run from the front, as many in a picture as its owner asks for. A piece may queue more
## or empty the queue while it runs. One that waits for another thread holds up all behind it: running it would stop
## the picture.
extends RefCounted

const Step := preload("res://scripts/town/town_step.gd")

var _steps: Array[Step] = []


func add(run: Callable) -> void:
	_steps.append(Step.new("", run))


func add_all(runs: Array[Callable]) -> void:
	for run in runs:
		add(run)


func add_steps(steps: Array[Step]) -> void:
	_steps.append_array(steps)


## Pieces a running piece found it needs: they come next, in this order, before all that waits.
func add_first(runs: Array[Callable]) -> void:
	var behind := _steps
	_steps = []
	add_all(runs)
	_steps.append_array(behind)


## Runs one piece. False when there was none, or the first one waits for a thread.
func step() -> bool:
	if _steps.is_empty() or not _steps[0].can_run():
		return false
	var next: Step = _steps.pop_front()
	next.run.call()
	return true


## Runs pieces until `long` has passed on `clock` (() -> int): at least one, and none is begun after that.
func step_for(long: int, clock: Callable) -> void:
	var from: int = clock.call()
	while step():
		var now: int = clock.call()
		if now - from >= long:
			return


func left() -> int:
	return _steps.size()


func is_empty() -> bool:
	return _steps.is_empty()


## Lets all go that has not run, and tells those who asked to be told.
func clear() -> void:
	var thrown := _steps
	_steps = []
	for step_thrown in thrown:
		if step_thrown.dropped.is_valid():
			step_thrown.dropped.call()
