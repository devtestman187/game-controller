## One head the picking page waits for: what it shows, how large, and where it goes once painted.
extends RefCounted

const HeadLook := preload("res://scripts/toys/head_picture_look.gd")

var color: Color
var look: HeadLook
var times: int
## Takes the finished picture.
var put: Callable


func _init(head_color: Color, head_look: HeadLook, head_times: int, to: Callable) -> void:
	color = head_color
	look = head_look
	times = head_times
	put = to
