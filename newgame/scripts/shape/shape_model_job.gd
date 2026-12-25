## The finished model's data, loaded on a worker thread during the round, so that the reveal never waits for it. The
## thread makes no node, mesh or material. Data once loaded is kept for the next round of the same puzzle.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const FinishedModels := preload("res://scripts/shape/shape_finished_models.gd")

## Replaces the loading in tests; takes nothing and returns a ModelData.
var loader := Callable()

var _puzzle_id := ""
var _task := -1
## Written by the task, and read only after it is joined.
var _data: ModelData


## Starts loading this puzzle's model, if it is not loaded yet. Without one the data stays null.
func start(puzzle_id: String) -> void:
	join()
	if puzzle_id == _puzzle_id and _data != null:
		return
	_puzzle_id = puzzle_id
	_data = null
	var load_it := loader if loader.is_valid() else FinishedModels.load_data.bind(puzzle_id)
	_task = WorkerThreadPool.add_task(_run.bind(load_it))


## The data, or null while it is not loaded. Never waits.
func ready_data() -> ModelData:
	if _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		return null
	join()
	return _data


## True from a start until its task is joined.
func working() -> bool:
	return _task >= 0


## Waits for the task and lets the pool forget it.
func join() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


func _run(load_it: Callable) -> void:
	_data = load_it.call()
