## One away player on the big screen: their gray head, large for a child who cannot read yet, standing out of a small
## sign that says "<name> is away". In a crowded race the head stands alone.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const WORDS := "%s is away"
## The same words, broken after the name where one line has no room.
const TWO_LINES := "%s\nis away"
## The head's height in lines of its text: the head is the main thing.
const HEAD_LINES := 1.8
## The room of the sign over and under its words, and after them, in lines.
const PAD_LINES := 0.25
## Where the sign and its words start, as shares of the head's side: the sign behind the head's middle, the words just
## past what is drawn of the head, whose picture has clear sides.
const BACK_AT := 0.5
const TEXT_AT := 0.9
## The share of the head picture's height that is clear, so that a head may reach that far over the row above.
const HEAD_CLEAR := 0.1

var back := Panel.new()
var face := TextureRect.new()
var line := Parts.line("AwayName", "")
var _called := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	back.name = "AwayBack"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.name = "AwayFace"
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for part: Control in [back, face, line]:
		add_child(part)


## look: null for a sign that is not shown.
func set_player(called: String, look: PlayerLook) -> void:
	_called = called
	visible = look != null
	if visible:
		face.texture = Heads.for_look(look, true)


func set_look(box: StyleBoxFlat, px: int) -> void:
	back.add_theme_stylebox_override("panel", box)
	line.add_theme_font_size_override("font_size", px)


static func head_side(px: int, font: Font) -> float:
	return ceilf(font.get_height(px) * HEAD_LINES)


## The size with the words on `lines` lines, for the font size that set_look gave.
func size_with_sign(lines: int) -> Vector2:
	var font := line.get_theme_font("font")
	var px := line.get_theme_font_size("font_size")
	var one := ceilf(font.get_height(px))
	var side := head_side(px, font)
	var wide := 0.0
	for words: String in _words(lines).split("\n"):
		wide = maxf(wide, ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x))
	return Vector2(ceilf(side * TEXT_AT + wide + one * PAD_LINES * 2.0), maxf(side, _card_high(lines)))


## From this row's top to the next one's, `gap` between their signs.
func pitch(lines: int, gap: float) -> float:
	var font := line.get_theme_font("font")
	var side := head_side(line.get_theme_font_size("font_size"), font)
	return maxf(size_with_sign(lines).y - floorf(side * HEAD_CLEAR), _card_high(lines) + gap)


## The head alone, or the head with its sign of `lines` lines.
func arrange(lines: int) -> void:
	var font := line.get_theme_font("font")
	var px := line.get_theme_font_size("font_size")
	var side := head_side(px, font)
	back.visible = lines > 0
	line.visible = lines > 0
	size = Vector2(side, side)
	if lines > 0:
		line.text = _words(lines)
		size = size_with_sign(lines)
		var one := ceilf(font.get_height(px))
		var text_high := _text_high(lines)
		var card_high := _card_high(lines)
		back.position = Vector2(side * BACK_AT, roundf((size.y - card_high) / 2.0))
		back.size = Vector2(size.x - back.position.x, card_high)
		line.position = Vector2(side * TEXT_AT + one * PAD_LINES, roundf((size.y - text_high) / 2.0))
		line.size = Vector2(size.x - line.position.x - one * PAD_LINES, text_high)
	face.position = Vector2(0.0, roundf((size.y - side) / 2.0))
	face.size = Vector2(side, side)


## The words' own height, with the label's room between two lines.
func _text_high(lines: int) -> float:
	var one := ceilf(line.get_theme_font("font").get_height(line.get_theme_font_size("font_size")))
	return one * lines + line.get_theme_constant("line_spacing") * (lines - 1)


func _card_high(lines: int) -> float:
	var one := ceilf(line.get_theme_font("font").get_height(line.get_theme_font_size("font_size")))
	return ceilf(_text_high(lines) + one * PAD_LINES)


func _words(lines: int) -> String:
	return (TWO_LINES if lines == 2 else WORDS) % _called
