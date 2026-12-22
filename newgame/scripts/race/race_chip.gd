## A short piece of text on its own card, so that it reads over the 3D world. It is as big as its text and passes all
## input on.
extends Panel

const Style := preload("res://scripts/style.gd")

## Room between the text and the card's edge, as shares of the font size.
const PAD_WIDE := 0.5
const PAD_HIGH := 0.1

var label: Label
## The padding this chip uses, as shares of the font size; set it before set_font_px.
var pad_share := Vector2(PAD_WIDE, PAD_HIGH)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := StyleBoxFlat.new()
	card.bg_color = Style.CARD
	card.set_corner_radius_all(12)
	add_theme_stylebox_override("panel", card)
	label = Style.label("", Style.number_font(), 16)
	add_child(label)


func show_text(text: String) -> void:
	if text != label.text:
		label.text = text
		_fit()


func set_font_px(px: int) -> void:
	label.add_theme_font_size_override("font_size", px)
	_fit()


func _fit() -> void:
	var px := label.get_theme_font_size("font_size")
	var pad := px * pad_share
	# A label keeps the minimum size of its old text and font until later, and could not shrink past it.
	label.update_minimum_size()
	Style.fit(label)
	label.position = pad
	size = label.size + pad * 2.0
