## The count of a race, "3", "2", "1" and "Go!": large, on a card in the middle of the whole screen, with its ink and not
## its line centered. The one home of its sizes, for the party's screen, the race for one and the count after a pause.
## The same card also shows the place at the finish beside the road, where the race for one puts it.
extends "res://scripts/race/race_chip.gd"

## A digit's ink is this share of the screen's height: read from across a room, or at a glance on a phone.
const DIGIT_HIGH := 1.0 / 3.0
## The card of "Go!" takes this share of the screen's width: just under half, so that it stays clear of a phone's map.
const GO_WIDE := 0.48
const GO := "Go!"
## The digit that sizes them all and their card, so that neither changes between 3, 2 and 1.
const SIZING_DIGIT := "3"
## Clear card round the ink, as a share of the font size.
const INK_PAD := 0.1
## The card's line reaches this far past the ink, above and under, as a share of the font size: the smoothed edges.
const LINE_SPARE := 0.03
## The place's card is this much wider than its text on each side, and no taller, as shares of the font size: every
## pixel it does not need is road that shows.
const PLACE_PAD := Vector2(0.08, 0.0)
## The size the ink is measured at before the wanted size is known.
const MEASURE_PX := 100

## True while it shows the finish place.
var beside := false

var _font := Style.number_font() as FontVariation
var _screen := Vector2.ZERO
var _safe := Rect2()
var _place_px := 0
var _covered := false


func _init() -> void:
	super()
	label.add_theme_font_override("font", _font)


## `screen` is the whole screen, whose middle the count takes without leaving `safe`; `place_px` is the finish place's
## font size.
func lay_out_count(screen: Vector2, safe: Rect2, place_px := 0) -> void:
	_screen = screen
	_safe = safe
	_place_px = place_px
	if not label.text.is_empty():
		_fit()


func show_count(text: String) -> void:
	if beside or text != label.text:
		beside = false
		_show(text)


## The finish place: the caller says where it stands.
func show_place(text: String) -> void:
	beside = true
	_show(text)


## Unseen while another count stands over this one; the place beside the road stays.
func cover(on: bool) -> void:
	_covered = on
	modulate.a = 0.0 if _covered and not beside else 1.0


func _show(text: String) -> void:
	label.text = text
	cover(_covered)
	_fit()


func _fit() -> void:
	if beside:
		_trim(0, 0)
		pad_share = PLACE_PAD
		label.add_theme_font_size_override("font_size", _place_px)
		super()
	elif _screen != Vector2.ZERO:
		_fit_middle()


func _fit_middle() -> void:
	_trim(0, 0)
	var is_go := label.text == GO
	var sizing := GO if is_go else SIZING_DIGIT
	var ink := _ink(sizing, MEASURE_PX).size / MEASURE_PX
	var card := ink + Vector2.ONE * INK_PAD * 2.0
	# A digit's card is square.
	card.x = maxf(card.x, card.y)
	# What fits round the screen's middle without leaving the safe area.
	var middle := _screen / 2.0
	var room := (middle - _safe.position).min(_safe.end - middle) * 2.0
	var wanted := _screen.x * GO_WIDE / card.x if is_go else _screen.y * DIGIT_HIGH / ink.y
	var px := floori(minf(wanted, minf(room.x / card.x, room.y / card.y)))
	label.add_theme_font_size_override("font_size", px)
	var own := _ink(label.text, px)
	_trim(ceili(-own.position.y + LINE_SPARE * px), ceili(own.end.y + LINE_SPARE * px))
	label.update_minimum_size()
	Style.fit(label)
	size = (card * px).round()
	position = (middle - size / 2.0).round()
	# The label's baseline is its font's ascent under its top.
	label.position = size / 2.0 - own.get_center() - Vector2(0, _font.get_ascent(px))


# Makes the line reach `above` px over the baseline and `under` px below it; 0 and 0 leave the font's own line.
func _trim(above: int, under: int) -> void:
	_font.spacing_top = 0
	_font.spacing_bottom = 0
	if above == 0:
		return
	var px := label.get_theme_font_size("font_size")
	_font.spacing_top = above - roundi(_font.get_ascent(px))
	_font.spacing_bottom = under - roundi(_font.get_descent(px))


# The box round the glyphs' outlines, from the start of the line's baseline.
func _ink(text: String, px: int) -> Rect2:
	var server := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(text, _font, px)
	var out := Rect2()
	var pen := 0.0
	var first := true
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var font_rid: RID = glyph.font_rid
		var glyph_px: int = glyph.font_size
		var index: int = glyph.index
		var outlines: Dictionary = server.font_get_glyph_contours(font_rid, glyph_px, index)
		var points: PackedVector3Array = outlines.points
		for point in points:
			var at := Vector2(pen + point.x, point.y)
			out = Rect2(at, Vector2.ZERO) if first else out.expand(at)
			first = false
		var advance: float = glyph.advance
		pen += advance
	return out
