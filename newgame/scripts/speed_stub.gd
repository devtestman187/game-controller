## Stand-in for the speed test scene until it is built.
extends Control

signal finished

const Style := preload("res://scripts/style.gd")

var flags: RefCounted


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := get_viewport_rect().size
	var back := ColorRect.new()
	back.color = Style.PAPER
	back.size = view
	add_child(back)
	var words := Style.label("Speed test: not built yet", Style.title_font(), int(view.y * 0.06))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.position = Vector2(0, view.y * 0.45)
	words.size = Vector2(view.x, 0)
	add_child(words)
	get_tree().create_timer(flags.seconds).timeout.connect(finished.emit)
