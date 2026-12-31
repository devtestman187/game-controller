## Colors, fonts and text shared by the test scenes. Text sizes are shares of the screen height, so they hold the
## readability floors on any pixel density.
extends RefCounted

const PAPER := Color("fff6e4")
const CARD := Color("ffffff")
const INK := Color("241c3a")
const ACCENT := Color("e4572e")
## Greyed-out text and border: 5.4:1 on PAPER (the readability floor is 4.5), clearly weaker than INK.
const DISABLED_INK := Color("666666")
## A corner button's text as a share of the safe height: the floor on large screens.
const CORNER_TEXT := 0.045

## The font files read so far. Held, or the next text after a moment without any would read them again.
static var _files: Dictionary[String, Font] = {}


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


## Makes a one-line label as big as its text. Asked of the font, because a label's own minimum size can lag behind a
## changed font size.
static func fit(l: Label) -> void:
	var px := l.get_theme_font_size("font_size")
	var need := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	l.size = need.ceil()


## A card button in ink; the remote's focus is a thick accent frame.
static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", title_font())
	for state: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color",
			"font_hover_pressed_color"]:
		b.add_theme_color_override(state, INK)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, _box(true, INK, 2))
	b.add_theme_stylebox_override("focus", _box(false, ACCENT, 8))
	# Greyed out (no phone for Again): paper inside, a thin grey edge, the same corners.
	b.add_theme_color_override("font_disabled_color", DISABLED_INK)
	b.add_theme_stylebox_override("disabled", _box(true, DISABLED_INK, 2, PAPER))
	return b


static func _box(filled: bool, border: Color, width: int, fill: Color = CARD) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = filled
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(16)
	return s


static func _font(path: String, weight: int) -> Font:
	if not _files.has(path):
		_files[path] = load(path)
	var f := FontVariation.new()
	f.base_font = _files[path]
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f
