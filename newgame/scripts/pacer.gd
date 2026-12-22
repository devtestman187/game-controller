## How the game and the iPhone host talk about the frame rate. The host owns the display link (Engine.max_fps only
## sleeps inside the engine and uneven pictures follow), so the game asks through the process environment, and the host
## writes back what it set. Both run on the main thread. Tests put a fake in its place.
extends RefCounted

## The same two names are in GodotHostController.swift.
const WISH := "THUMB_GAME_RATE_WISH"
const APPLIED := "THUMB_GAME_RATE_APPLIED"


## What is asked for now: "60", "0" for the screen's own rate, or "" when never asked.
func wish() -> String:
	return _read(WISH)


## Written only when it changes.
func ask(rate: String) -> void:
	if wish() != rate:
		_write(WISH, rate)


## The rate the host last set, or "" when it has not said.
func applied() -> String:
	return _read(APPLIED)


func _read(name: String) -> String:
	return OS.get_environment(name)


func _write(name: String, value: String) -> void:
	OS.set_environment(name, value)
