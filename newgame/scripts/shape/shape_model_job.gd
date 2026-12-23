## The finished model's arrays, worked out on a worker thread during the round. The thread makes plain arrays only: no
## node, mesh or material. Arrays once built are kept for the next round of the same puzzle.
extends RefCounted

const ModelArrays := preload("res://scripts/shape/models/model_arrays.gd")
const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")

## Replaces the model's own builder in tests; takes nothing and returns a ModelArrays.
var builder := Callable()

var _puzzle_id := ""
var _task := -1
## Written by the task, and read only after it is joined.
var _arrays: ModelArrays


## Starts building this puzzle's model, if it has one and it is not built yet.
func start(puzzle_id: String) -> void:
	join()
	if puzzle_id == _puzzle_id and _arrays != null:
		return
	_puzzle_id = puzzle_id
	_arrays = null
	var script: String = FinishedModels.BY_ID.get(puzzle_id, "")
	if script == "":
		return
	# Loaded here, so that the thread only runs it.
	var build := builder if builder.is_valid() else Callable(load(script), "build_arrays")
	_task = WorkerThreadPool.add_task(_run.bind(build))


## The arrays, or null while they are not built. Never waits.
func ready_arrays() -> ModelArrays:
	if _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		return null
	join()
	return _arrays


## True from a start until its task is joined.
func working() -> bool:
	return _task >= 0


## Waits for the task and lets the pool forget it.
func join() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


func _run(build: Callable) -> void:
	_arrays = build.call()
