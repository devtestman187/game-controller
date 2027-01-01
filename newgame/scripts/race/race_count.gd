## The count of a race, "3", "2", "1" and "Go!": large, on a card in the middle of the whole screen, with its ink and not
## its line centered. The one home of its sizes, for the party's screen, the race for one and the count after a pause.
## The same card also shows the place at the finish beside the road, where the race for one puts it.
extends "res://scripts/race/race_chip.gd"

const Ink := preload("res://scripts/ink.gd")

## A digit's ink is this share of the screen's height: read from across a room, or at a glance on a phone. "Go!" has the
## same font size, so its capital is as high as a digit and its card as high as theirs: no jump, and no more road hidden.
const DIGIT_HIGH := 1.0 / 3.0
const GO := "Go!"
## How long "Go!" stays, in seconds of race time: long enough to read, gone before the first bend.
const GO_SHOW_S := 1.0
## Float slack, so that pictures adding up to exactly that long count as that long.
const TIMER_SLACK_S := 1e-9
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
# Whether a race's count ran when it was last followed, and what is left of its "Go!".
var _counting := false
var _go_left_s := 0.0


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


## A race's start: the digits while `left_s` of its count is left, then "Go!", then nothing. delta_s: the race time
## since the last call.
func follow(left_s: float, delta_s: float) -> void:
	if left_s > 0.0:
		_counting = true
		show_count(str(ceili(left_s)))
	elif _counting:
		_counting = false
		_go_left_s = GO_SHOW_S
		show_count(GO)
	else:
		_go_left_s = maxf(0.0, _go_left_s - delta_s)
	visible = _counting or _go_left_s > TIMER_SLACK_S


## The race it followed is over or another begins: no "Go!" is left of it.
func stop() -> void:
	_counting = false
	_go_left_s = 0.0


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
	# Sizes of the two cards as shares of the font size. A digit's is square.
	var digit := Ink.box(_font, SIZING_DIGIT, MEASURE_PX).size / MEASURE_PX
	var digit_card := digit + Vector2.ONE * INK_PAD * 2.0
	digit_card.x = maxf(digit_card.x, digit_card.y)
	var go_wide := Ink.box(_font, GO, MEASURE_PX).size.x / MEASURE_PX + INK_PAD * 2.0
	var go_card := Vector2(maxf(go_wide, digit_card.y), digit_card.y)
	# One font size for all four, so that the wider card must fit round the screen's middle inside the safe area.
	var middle := _screen / 2.0
	var room := (middle - _safe.position).min(_safe.end - middle) * 2.0
	var widest := maxf(digit_card.x, go_card.x)
	var px := floori(minf(_screen.y * DIGIT_HIGH / digit.y, minf(room.x / widest, room.y / digit_card.y)))
	label.add_theme_font_size_override("font_size", px)
	var own := Ink.box(_font, label.text, px)
	_trim(ceili(-own.position.y + LINE_SPARE * px), ceili(own.end.y + LINE_SPARE * px))
	label.update_minimum_size()
	Style.fit(label)
	size = ((go_card if label.text == GO else digit_card) * px).round()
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
