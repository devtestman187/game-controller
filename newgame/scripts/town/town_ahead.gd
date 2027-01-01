## Runs the town's steps one small piece a picture, so that building never stops the picture. A list replaced or
## cancelled half way leaves what stands as it was.
extends Node

const Step := preload("res://scripts/town/town_step.gd")

## Nothing waits any more: the list given last has run, or was cancelled. Once for each wait, so a replaced list has
## no done of its own, and whoever awaits it is never left waiting.
signal done

var _steps: Array[Step] = []
var _building := false


# Godot switches _process on at ready, so say again what it should be.
func _ready() -> void:
	set_process(_building)


## Takes this list instead of any other. It waits while out of the tree.
func build(steps: Array[Step]) -> void:
	_throw_out()
	_steps = steps.duplicate()
	_building = true
	set_process(true)


## Throws out what waits and says done, if anything waited. What stands stays as it is.
func cancel() -> void:
	var waited := _building
	_throw_out()
	if waited:
		done.emit()


## Runs this list at once instead of any other; done comes after it, if a list waited.
func run_now(steps: Array[Step]) -> void:
	var waited := _building
	_throw_out()
	for step in steps:
		step.run.call()
	if waited:
		done.emit()


func _throw_out() -> void:
	var thrown := _steps
	_steps = []
	_building = false
	set_process(false)
	for step in thrown:
		if step.dropped.is_valid():
			step.dropped.call()


## The pieces still to do.
func left() -> int:
	return _steps.size()


func _process(_delta: float) -> void:
	if not _steps.is_empty():
		var next: Step = _steps.pop_front()
		next.run.call()
	# A step that ended its own list has said done already.
	if _building and _steps.is_empty():
		_building = false
		set_process(false)
		done.emit()
