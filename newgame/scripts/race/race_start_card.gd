## Before the race: what to do, and Start, Sliders or Back.
extends "res://scripts/race/race_card.gd"

signal start_pressed
signal sliders_pressed
signal back_pressed

var _how: Label


func _init() -> void:
	super()
	title.text = "Rally"
	_how = Style.label("Hold left or right to steer.", Style.number_font(), 16)
	_how.name = "How"
	_panel.add_child(_how)
	_add_button("Start", start_pressed)
	_add_button("Sliders", sliders_pressed)
	_add_button("Back", back_pressed)


## Sliders shows only where there is a page for it to open.
func offer_sliders(on: bool) -> void:
	_offer(buttons[1], on)


func _fit_lines(text_px: int) -> Array[Control]:
	_how.add_theme_font_size_override("font_size", text_px)
	Style.fit(_how)
	return [_how]
