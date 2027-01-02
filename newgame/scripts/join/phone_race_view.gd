## The phone's page during a party race: two halves to steer, place, lap and bolts along the top as the race for one
## shows them, the seat's color all over, so a child knows which car is theirs. A card in place of them says the place when the race is done, and "Next
## race!" to a phone a race runs without. It shows what the host says and tells which way the fingers hold; it decides
## nothing.
extends Control

const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Chip := preload("res://scripts/race/race_chip.gd")
const Mark := preload("res://scripts/race/race_mark.gd")
const Words := preload("res://scripts/race/race_words.gd")
const Half := preload("res://scripts/join/phone_race_half.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const Style := preload("res://scripts/style.gd")
const ControlCounts := preload("res://scripts/stats/control_counts.gd")

## The marks' text and places, as shares of the area's height. A child must read them: at least 5%.
const CHIP_FONT_SHARE := 0.07
## The place's number against that text: the one big thing in the row.
const PLACE_NUMBER := 2.1
const CHIP_TOP_SHARE := 0.03
const CHIP_GAP_SHARE := 0.03
## The card's text as shares of the area's height: the place is the one big thing on the page, and the longer "Next
## race!" still has to fit across a phone.
const PLACE_FONT_SHARE := 0.3
const WAIT_FONT_SHARE := 0.16

## The halves came or went: the page's Back moves to the corner or back.
signal driving_changed

## The page's own Back, which stays pressable: a finger on it does not steer.
var below: Control
## What this page covers, hidden while it shows so that nothing is read through or twice.
var covers: Control
## The play stats' counts of this phone, which this page gives the pictures' time; null counts nothing.
var counts: ControlCounts

var _paper := ColorRect.new()
var _left := Half.new(-1)
var _right := Half.new(1)
var _place := Mark.new(Mark.Icon.NONE, true)
var _lap := Mark.new(Mark.Icon.FLAG)
var _bolts := Mark.new(Mark.Icon.BOLT)
var _row: Array[Mark] = [_place, _lap, _bolts]
var _area := Rect2()
var _card := Chip.new()
var _card_share := PLACE_FONT_SHARE
## The halves and chips show, and fingers steer.
var _driving := false
## Which half each finger came down on, by the finger's number.
var _fingers: Dictionary[int, int] = {}
## The last race message, to paint the page anew.
var _taken: Message


## Paints the page that shows anew: the player color set may have changed since its message.
func repaint() -> void:
	if visible and _taken != null:
		take(_taken)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for part: Control in [_paper, _left, _right, _place, _lap, _bolts, _card]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)


## A race message from the host. A phone told to wait while no race is on looks as it did before there was one.
func take(message: Message) -> void:
	_taken = message
	match message.phase:
		Message.PHASE_COUNT, Message.PHASE_RACE:
			_place.show_parts("", str(message.place), Words.ordinal(message.place).trim_prefix(str(message.place)))
			_lap.show_parts("", str(message.lap), " of %d" % message.laps)
			_bolts.show_parts("", str(message.bolts))
			_place_chips()
			_open(PlayerLook.of_color(message.color).ink(), true)
		Message.PHASE_DONE:
			_say(Words.ordinal(message.place), PLACE_FONT_SHARE, PlayerLook.of_color(message.color).ink())
		_:
			# The host counts the cars of the race that is on, and 1 without one; a race has at least 2. A phone that
			# waits has no car, so its color says nothing: the plain paper of the other pages (D2).
			if message.of > 1:
				_say("Next race!", WAIT_FONT_SHARE, Style.PAPER)
			else:
				forget()


## Lets every finger go. False when the page is not one that steers.
func release() -> bool:
	if not (visible and _driving):
		return false
	_fingers.clear()
	_show_held()
	return true


## The page leaves, and no finger stays held.
func forget() -> void:
	if not visible:
		return
	visible = false
	covers.visible = true
	_fingers.clear()
	_show_held()
	if _driving:
		driving_changed.emit()


## The halves show.
func driving() -> bool:
	return visible and _driving


## -1 left, 1 right, 0 for neither or both.
func x() -> float:
	var sides := _fingers.values()
	return float(int(sides.has(1)) - int(sides.has(-1)))


func lay_out(area: Rect2) -> void:
	_area = area
	var screen := get_viewport_rect().size
	_paper.size = screen
	var half := Vector2(screen.x / 2.0, screen.y)
	_left.lay_out(Rect2(Vector2.ZERO, half), area)
	_right.lay_out(Rect2(Vector2(half.x, 0), half), area)
	_place_chips()
	_place_card()


## What the card says, or "" while there is none.
func card_text() -> String:
	return _card.label.text if visible and _card.visible else ""


func card_font_px() -> int:
	return _card.label.get_theme_font_size("font_size")


func card_rect() -> Rect2:
	return _card.get_global_rect()


func color_shown() -> Color:
	return _paper.color


func chip_texts() -> Array[String]:
	var out: Array[String] = []
	for chip in _row:
		out.append(chip.says())
	return out


func chip_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for chip in _row:
		out.append(chip.get_global_rect())
	return out


func arrow_rects() -> Array[Rect2]:
	return [_left.arrow_rect(), _right.arrow_rect()]


## A finger steers from the half it is on, once it has come down on one.
func _input(event: InputEvent) -> void:
	# A page laid over this one hides what it is in, and then no finger steers.
	if not (is_visible_in_tree() and _driving):
		return
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	var on_below := touch != null and below != null and below.get_global_rect().has_point(touch.position)
	if _counting() and not (on_below and touch.pressed):
		counts.event(event)
	if touch != null and not touch.pressed:
		_fingers.erase(touch.index)
	elif touch != null and not on_below:
		_fingers[touch.index] = _side_of(touch.position)
	elif drag != null and _fingers.has(drag.index):
		_fingers[drag.index] = _side_of(drag.position)
	_show_held()


func _process(delta: float) -> void:
	if counts != null:
		_counting()
		counts.step(delta)


## Whether the two halves are counted; their count begins once they steer.
func _counting() -> bool:
	if counts == null:
		return false
	if not counts.running() and driving() and is_visible_in_tree():
		var screen := get_viewport_rect().size
		var half := Vector2(screen.x / 2.0, screen.y)
		counts.begin(screen, {"left": Rect2(Vector2.ZERO, half), "right": Rect2(Vector2(half.x, 0), half)})
	return counts.running("left")


func _side_of(at: Vector2) -> int:
	return -1 if at.x < get_viewport_rect().size.x / 2.0 else 1


func _say(text: String, share: float, paper: Color) -> void:
	_fingers.clear()
	_show_held()
	_card_share = share
	_card.show_text(text)
	_place_card()
	_open(paper, false)


func _open(paper: Color, steering: bool) -> void:
	var drove := driving()
	_paper.color = paper
	_driving = steering
	for part: Control in [_left, _right, _place, _lap, _bolts]:
		part.visible = steering
	_card.visible = not steering
	if not visible:
		visible = true
		covers.visible = false
	if drove != steering:
		driving_changed.emit()


# In the middle of the area.
func _place_card() -> void:
	_card.set_font_px(int(_area.size.y * _card_share))
	_card.position = _area.get_center() - _card.size / 2.0


func _show_held() -> void:
	var left := _fingers.values().has(-1)
	var right := _fingers.values().has(1)
	_left.show_held(left)
	_right.show_held(right)
	if counts != null:
		counts.held("left", left)
		counts.held("right", right)


# In one row, in the middle of the area's top. Where the middle would reach the corner's Back it moves left, and a row
# wider than the room there (long lap and bolt numbers on a narrow screen) gets smaller text.
func _place_chips() -> void:
	var gap := _area.size.y * CHIP_GAP_SHARE
	var gaps := gap * (_row.size() - 1)
	var end := RaceHud.corner_rect(_area).position.x - gap
	var room := end - _area.position.x
	var full_px := int(_area.size.y * CHIP_FONT_SHARE)
	var wide := _row_wide(full_px) + gaps
	if wide > room:
		wide = _row_wide(int(full_px * (room - gaps) / (wide - gaps))) + gaps
	var left := minf(_area.position.x + (_area.size.x - wide) / 2.0, end - wide)
	for chip in _row:
		chip.position = Vector2(left, _area.position.y + _area.size.y * CHIP_TOP_SHARE)
		left += chip.size.x + gap


# The chips' width together at a font size, which they keep.
func _row_wide(px: int) -> float:
	var place := roundi(px * PLACE_NUMBER)
	_place.set_sizes(place, roundi(place * RaceHud.SUFFIX))
	_lap.set_sizes(roundi(px * RaceHud.BIG_NUMBER), px)
	_bolts.set_sizes(roundi(px * RaceHud.BOLT_NUMBER), px)
	var wide := 0.0
	for mark in _row:
		wide += mark.size.x
	return wide
