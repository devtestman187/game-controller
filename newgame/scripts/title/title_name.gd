## The game's name on the title as colorful wooden puzzle pieces. They fly in and join; after that the whole name is one
## still picture, made once and kept for the run.
extends Control

## From here on nothing of it moves.
const JOINED_S := 2.0


## Fits the name into this rect (in the parent's px), as large as it goes, in its middle.
func lay_out(rect: Rect2) -> void:
	position = rect.position
	size = rect.size


## How it stands `time_s` after the title came up; INF for the finished name.
func pose(_time_s: float) -> void:
	pass
