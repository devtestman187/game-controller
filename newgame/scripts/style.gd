## Colors, fonts and text shared by the test scenes. Text sizes are shares of the screen height, so they hold the
## readability floors on any pixel density.
extends RefCounted

const PAPER := Color("fff6e4")
const CARD := Color("ffffff")
const INK := Color("241c3a")
const ACCENT := Color("e4572e")


static func title_font() -> Font:
	return _font("res://assets/fonts/fredoka/Fredoka-Variable.ttf", 600)


static func number_font() -> Font:
	return _font("res://assets/fonts/nunito/Nunito-Variable.ttf", 700)


static func label(text: String, font: Font, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	return l


static func _font(path: String, weight: int) -> Font:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f
