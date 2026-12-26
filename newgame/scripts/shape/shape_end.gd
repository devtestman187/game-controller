## The card after a round: how it ended, the time, Again and Back. It stands over the emptied shelf, so the picture on
## the board stays in view.
extends Panel

signal again_pressed
signal back_pressed

const Style := preload("res://scripts/style.gd")
const Clock := preload("res://scripts/shape/shape_clock.gd")

## Player words; placeholders.
const DONE_WORD := "Done!"
const TIME_UP_WORD := "Time is up"
const AGAIN_WORD := "Again"
const BACK_WORD := "Back"
## Top and height of each row, and its text size, as shares of the card's height.
const TITLE_ROW := Vector3(0.04, 0.14, 0.09)
const TIME_ROW := Vector3(0.19, 0.2, 0.15)
const AGAIN_ROW := Vector3(0.44, 0.23, 0.09)
const BACK_ROW := Vector3(0.72, 0.23, 0.09)
const BUTTON_WIDTH := 0.82
const CORNER_SHARE := 0.06
## A card at a narrow shelf has its text by its width instead: "Time is up" then still fits in it.
const TEXT_PER_WIDTH := 0.2

var title := Style.label("", Style.title_font(), 16)
var time := Style.label("", Style.number_font(), 16)
var again := Style.button(AGAIN_WORD)
var back := Style.button(BACK_WORD)

var _box := StyleBoxFlat.new()


func _init() -> void:
	_box.bg_color = Style.CARD
	_box.border_color = Style.INK
	_box.set_border_width_all(3)
	add_theme_stylebox_override("panel", _box)
	title.name = "EndTitle"
	time.name = "EndTime"
	again.name = "Again"
	back.name = "BackToChoice"
	for label: Label in [title, time]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for node: Control in [title, time, again, back]:
		add_child(node)
	again.pressed.connect(again_pressed.emit)
	back.pressed.connect(back_pressed.emit)


func place(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	_box.set_corner_radius_all(roundi(rect.size.y * CORNER_SHARE))
	_row(title, TITLE_ROW, 1.0)
	_row(time, TIME_ROW, 1.0)
	_row(again, AGAIN_ROW, BUTTON_WIDTH)
	_row(back, BACK_ROW, BUTTON_WIDTH)


## For a party, which goes on by itself: the card only says how it ended.
func drop_buttons() -> void:
	again.visible = false
	back.visible = false


## Again has the focus: the likeliest next wish.
func show_end(finished: bool, taken_s: float) -> void:
	title.text = DONE_WORD if finished else TIME_UP_WORD
	time.text = Clock.text_of(floori(taken_s))
	if again.visible:
		again.grab_focus()


func _row(node: Control, row: Vector3, width: float) -> void:
	node.add_theme_font_size_override("font_size", roundi(minf(size.y * row.z, size.x * TEXT_PER_WIDTH)))
	node.size = Vector2(size.x * width, size.y * row.y)
	node.position = Vector2((size.x - node.size.x) / 2.0, size.y * row.x)
