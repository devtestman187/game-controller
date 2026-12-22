## The choice of a puzzle: three big pictures, easy first, for a finger, the mouse, a remote or a pad.
extends Control

signal picked(puzzle_id: String)

const Loader := preload("res://scripts/shape/shape_loader.gd")
const Picture := preload("res://scripts/shape/shape_picture.gd")
const Style := preload("res://scripts/style.gd")

## Player words; placeholders. The level words go with Loader.PUZZLE_IDS, in its order.
const TITLE_WORD := "Pick a picture"
const LEVEL_WORDS: Array[String] = ["Easy", "Medium", "Hard"]
## Shares of the safe area: the title's text, then the three buttons side by side.
const TITLE_FONT := 0.1
const TITLE_TOP := 0.07
const BUTTON_WIDTH := 0.3
const BUTTON_GAP := 0.025
const BUTTON_TOP := 0.28
const BUTTON_HEIGHT := 0.62
const WORD_FONT := 0.075
## Shares of a button.
const PICTURE_MARGIN := 0.08
const PICTURE_HEIGHT := 0.68

var buttons: Array[Button] = []

var _paper := ColorRect.new()
var _title := Style.label(TITLE_WORD, Style.title_font(), 16)
var _pictures: Array[Picture] = []
var _words: Array[Label] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.color = Style.PAPER
	add_child(_paper)
	_title.name = "ChoiceTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	for i in Loader.PUZZLE_IDS.size():
		_add_button(i)


## The focused button is where a remote or a pad starts.
func focus(puzzle_id: String) -> void:
	buttons[maxi(0, Loader.PUZZLE_IDS.find(puzzle_id))].grab_focus()


func place(view: Vector2, safe: Rect2) -> void:
	_paper.size = view
	_title.add_theme_font_size_override("font_size", roundi(safe.size.y * TITLE_FONT))
	_title.position = safe.position + Vector2(0, safe.size.y * TITLE_TOP)
	_title.size = Vector2(safe.size.x, 0)
	var high := Vector2(BUTTON_WIDTH, BUTTON_HEIGHT) * safe.size
	var step := high.x + BUTTON_GAP * safe.size.x
	var left := safe.position.x + (safe.size.x - 2 * step - high.x) / 2.0
	for i in buttons.size():
		buttons[i].position = Vector2(left + i * step, safe.position.y + BUTTON_TOP * safe.size.y)
		buttons[i].size = high
		var margin := high.x * PICTURE_MARGIN
		_pictures[i].position = Vector2(margin, margin)
		_pictures[i].size = Vector2(high.x - 2 * margin, high.y * PICTURE_HEIGHT - margin)
		_pictures[i].queue_redraw()
		_words[i].add_theme_font_size_override("font_size", roundi(safe.size.y * WORD_FONT))
		_words[i].position = Vector2(0, high.y * PICTURE_HEIGHT)
		_words[i].size = Vector2(high.x, high.y * (1.0 - PICTURE_HEIGHT) - margin / 2.0)


func _add_button(index: int) -> void:
	var button := Style.button("")
	button.name = "Puzzle_" + Loader.PUZZLE_IDS[index]
	button.pressed.connect(func() -> void: picked.emit(Loader.PUZZLE_IDS[index]))
	var picture := Picture.new(Loader.new().load_puzzle(Loader.PUZZLE_IDS[index]))
	var word := Style.label(LEVEL_WORDS[index], Style.title_font(), 16)
	word.name = "Level%d" % index
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(picture)
	button.add_child(word)
	add_child(button)
	buttons.append(button)
	_pictures.append(picture)
	_words.append(word)
