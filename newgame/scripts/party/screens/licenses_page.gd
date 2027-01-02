## "Licenses": the full license texts under "Back". A finger drags them; up and down of a remote, a d-pad, a stick or a
## keyboard move them, while the focus stays on "Back".
extends Control

signal back_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Focus := preload("res://scripts/party/screens/party_focus.gd")
const LicenseText := preload("res://scripts/party/screens/license_text.gd")
const ScrollText := preload("res://scripts/party/screens/scroll_text.gd")

const TITLE_WORDS := "Licenses"
## Shares of the safe area: the room under the corner button, at the foot and at each side.
const TOP_GAP := 0.03
const FOOT := 0.03
const SIDE := 0.02
## The text's share of the safe height, and its floor in points.
const TEXT := 0.03
const TEXT_LEAST_PT := 14.0
## A press moves this many lines at once; held, the text goes this many views a second.
const STEP_LINES := 3.0
const VIEWS_PER_S := 1.5

var text := ScrollText.new()

var _title := Style.label(TITLE_WORDS, Style.title_font(), 16)
var _back := Parts.button("Back", "Back")
## -1 while up is held, 1 while down is, else 0.
var _held := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.name = "Title"
	add_child(_title)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	text.put(LicenseText.blocks())
	add_child(text)
	set_process(false)


## Once, in the tree and laid out.
func show_page() -> void:
	Focus.column([_back])
	_back.grab_focus()


func lay_out(area: Rect2) -> void:
	var corner := Parts.left_corner_rect(area)
	Parts.place(_back, corner, Parts.CORNER_TEXT, area)
	Parts.place_title(_title, area, corner)
	var least := ceili(TEXT_LEAST_PT * Parts.Limits.MIN_TOUCH_PX / Parts.Limits.MIN_TOUCH_PT)
	var from := Vector2(area.position.x + area.size.x * SIDE, corner.end.y + area.size.y * TOP_GAP)
	var to := Vector2(area.end.x - area.size.x * SIDE, area.end.y - area.size.y * FOOT)
	text.lay_out(Rect2(from, to - from), maxi(int(area.size.y * TEXT), least))


## Ahead of the focus, which would take the press for a move between buttons.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# A stick's motion is "of" both up and down, whichever way it points: only a press says which.
	if not (event.is_action("ui_down") or event.is_action("ui_up")):
		return
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	var way := int(event.is_action_pressed("ui_down")) - int(event.is_action_pressed("ui_up"))
	if way != 0:
		# A stick sends a motion for every change of its push, so only the first one over the mark is a press.
		if way != _held:
			_hold(way)
			text.scroll_by(way * STEP_LINES * text.line_px())
	elif event is InputEventJoypadMotion or event.is_action_released("ui_down" if _held > 0 else "ui_up"):
		_hold(0)


func _notification(what: int) -> void:
	# The release may never come to an app in the background.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_hold(0)


func _process(delta: float) -> void:
	text.scroll_by(_held * VIEWS_PER_S * text.size.y * delta)


func _hold(way: int) -> void:
	_held = way
	set_process(way != 0)
