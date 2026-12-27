## A made-up street in place of the real one: it builds in a few pieces that only take note, and keeps what it is told.
extends "res://scripts/title/title_world.gd"

## How many pieces steps() hands out.
var pieces := 3
## The process frame each piece ran in.
var piece_frames: Array[int] = []
## What each begin() was asked.
var begun: Array[bool] = []
## The last lay_out(): area, name bottom, buttons top.
var laid: Array = []
## What is_show_over() says.
var over := true
## What the first piece waits for (town_step.gd's waits_for); not set, none waits.
var first_waits_for := Callable()


func steps() -> Array[Step]:
	var out: Array[Step] = []
	for i in pieces:
		out.append(Step.new("piece", func() -> void: piece_frames.append(Engine.get_process_frames())))
	if not out.is_empty():
		out[0].waits_for = first_waits_for
	return out


func is_built() -> bool:
	return piece_frames.size() >= pieces


func begin(show: bool) -> void:
	begun.append(show)
	super(show)


func is_show_over() -> bool:
	return over


func lay_out(area: Rect2, name_bottom: float, buttons_top: float) -> void:
	laid = [area, name_bottom, buttons_top]
