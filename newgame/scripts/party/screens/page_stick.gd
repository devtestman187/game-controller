## A menu page's child that makes one push of a pad's stick move the focus one button: the engine takes each crossing of
## the stick's push point for a new push. It acts only while its page is seen, so a game behind a hidden page reads every
## move. It is the page's last, internal child, so that it hears the stick ahead of the page.
extends Node

const StickLatch := preload("res://scripts/stick_latch.gd")

var _latch := StickLatch.new()
var _page: Control


## For the page's `_init`.
func _init(page: Control) -> void:
	_page = page
	_latch.follow(page)
	page.add_child(self, false, Node.INTERNAL_MODE_BACK)


func _input(event: InputEvent) -> void:
	if _latch.holds_back(event, _page):
		get_viewport().set_input_as_handled()
