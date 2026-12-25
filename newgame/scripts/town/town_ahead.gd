## Runs the town's steps one small piece a picture, so that building never stops the picture. A list replaced or
## cancelled half way leaves what stands as it was. While everything stands it can tell the system to rest.
extends Node

const Step := preload("res://scripts/town/town_step.gd")

## Nothing waits any more: the list given last has run, or was cancelled. Once for each wait, so a replaced list has
## no done of its own, and whoever awaits it is never left waiting.
signal done

## Whether the system draws only on change while everything stands (OS.low_processor_usage_mode). Off until a run on
## the TV says it is safe.
const EASE_WHEN_STILL := false

var ease_when_still := EASE_WHEN_STILL

var _steps: Array[Step] = []
var _building := false
var _moving := false
var _eased := false
## What the system had before, to put back.
var _was_low := false


func _enter_tree() -> void:
	_ease()


# Godot switches _process on at ready, so say again what it should be.
func _ready() -> void:
	set_process(_building)


func _exit_tree() -> void:
	_rest(false)


## Takes this list instead of any other. It waits while out of the tree.
func build(steps: Array[Step]) -> void:
	_throw_out()
	_steps = steps.duplicate()
	_building = true
	_ease()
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
	_ease()
	for step in thrown:
		if step.dropped.is_valid():
			step.dropped.call()


## The caller says when something on the screen moves, before it does.
func set_moving(on: bool) -> void:
	_moving = on
	_ease()


## The pieces still to do.
func left() -> int:
	return _steps.size()


func _process(_delta: float) -> void:
	if not _steps.is_empty():
		var next: Step = _steps.pop_front()
		next.run.call()
	if _steps.is_empty():
		_building = false
		set_process(false)
		_ease()
		done.emit()


func _ease() -> void:
	_rest(ease_when_still and is_inside_tree() and not _building and not _moving)


func _rest(on: bool) -> void:
	if on == _eased:
		return
	_eased = on
	if on:
		_was_low = OS.low_processor_usage_mode
	OS.low_processor_usage_mode = on or _was_low
