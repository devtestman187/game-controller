## A finder with no network, for tests and for pages built before a platform's finder exists: what say() and gone()
## are given arrives on the next step, and is dropped if the finder is stopped.
extends "res://scripts/join/finder.gd"

var begun := 0
var ended := 0
var searches := 0
## Set by a test: the search's time is up.
var over := false

var _said: Array = []
var _gone: Array[String] = []


func say(entry: Variant) -> void:
	if running():
		_said.append(entry)


func gone(address: String) -> void:
	if running():
		_gone.append(address)


func searching() -> bool:
	return running() and not over


func search_again() -> void:
	searches += 1
	over = false


func _begin() -> void:
	begun += 1


func _end() -> void:
	ended += 1
	_said.clear()
	_gone.clear()


func _poll() -> void:
	for entry: Variant in _said:
		_hear(entry)
	for address in _gone:
		_lose(address)
	_said.clear()
	_gone.clear()
