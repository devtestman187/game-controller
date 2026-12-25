## The choice of a puzzle: three big pictures, easy first, for a finger, the mouse, a remote or a pad.
extends Control

signal picked(puzzle_id: String)

const Loader := preload("res://scripts/shape/shape_loader.gd")
const Picture := preload("res://scripts/shape/shape_picture.gd")
const Style := preload("res://scripts/style.gd")
const End := preload("res://scripts/shape/shape_end.gd")

## Player words; placeholders. The level words go with Loader.PUZZLE_IDS, in its order.
const TITLE_WORD := "Pick a picture"
const TUNE_WORD := "Settings"
const LEVEL_WORDS: Array[String] = ["Easy", "Medium", "Hard"]
## Shares of the safe area: the title's text, then the three buttons side by side.
const TITLE_FONT := 0.1
const TITLE_TOP := 0.07
const BUTTON_WIDTH := 0.3
const BUTTON_GAP := 0.025
const BUTTON_TOP := 0.28
const BUTTON_HEIGHT := 0.62
const WORD_FONT := 0.075
## Back, in the top left corner above the pictures: its margin, then its size. The title keeps clear of it on both
## sides, to stay in the middle.
const BACK_MARGIN := 0.03
const BACK_SIZE := Vector2(0.17, 0.17)
## The least height of Back, so that a small view still gives a child's finger room.
const BACK_MIN_PX := 64.0
## Shares of a button.
const PICTURE_MARGIN := 0.08
const PICTURE_HEIGHT := 0.68

var buttons: Array[Button] = []
## The puzzle id of each button, in the same order as buttons.
var _ids: Array[String] = []
var _loader: Loader
## The way back to the start page, for a device with no back key.
var back := Style.button(End.BACK_WORD)
## The way to the sliders page, in the top right corner, as big as Back.
var tune := Style.button(TUNE_WORD)

var _paper := ColorRect.new()
var _title := Style.label(TITLE_WORD, Style.title_font(), 16)
var _pictures: Array[Picture] = []
var _words: Array[Label] = []


func _init(source: Loader = null) -> void:
	_loader = source if source != null else Loader.new()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.color = Style.PAPER
	add_child(_paper)
	_title.name = "ChoiceTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	for i in Loader.PUZZLE_IDS.size():
		_add_button(i)
	_add_back()


## The focused button is where a remote or a pad starts.
func focus(puzzle_id: String) -> void:
	if buttons.is_empty():
		back.grab_focus()
		return
	buttons[maxi(0, _ids.find(puzzle_id))].grab_focus()


func place(view: Vector2, safe: Rect2) -> void:
	_paper.size = view
	_title.add_theme_font_size_override("font_size", roundi(safe.size.y * TITLE_FONT))
	var edge := safe.size.y * BACK_MARGIN
	back.add_theme_font_size_override("font_size", roundi(safe.size.y * WORD_FONT))
	back.position = safe.position + Vector2.ONE * edge
	back.size = (BACK_SIZE * safe.size).max(Vector2.ONE * BACK_MIN_PX)
	tune.add_theme_font_size_override("font_size", roundi(safe.size.y * WORD_FONT))
	tune.size = back.size
	tune.position = Vector2(safe.end.x - edge - tune.size.x, back.position.y)
	var taken := back.size.x + 2.0 * edge
	_title.position = safe.position + Vector2(taken, safe.size.y * TITLE_TOP)
	_title.size = Vector2(safe.size.x - 2.0 * taken, 0)
	var high := Vector2(BUTTON_WIDTH, BUTTON_HEIGHT) * safe.size
	var step := high.x + BUTTON_GAP * safe.size.x
	var span := buttons.size() * high.x + maxi(buttons.size() - 1, 0) * BUTTON_GAP * safe.size.x
	var left := safe.position.x + (safe.size.x - span) / 2.0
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


## Up from any picture is Back, and down from Back is the easy picture.
func _add_back() -> void:
	back.name = "BackToStart"
	add_child(back)
	for button in buttons:
		button.focus_neighbor_top = button.get_path_to(back)
	tune.name = "Tuning"
	add_child(tune)
	back.focus_neighbor_right = back.get_path_to(tune)
	tune.focus_neighbor_left = tune.get_path_to(back)
	if buttons.is_empty():
		return
	back.focus_neighbor_bottom = back.get_path_to(buttons[0])
	tune.focus_neighbor_bottom = tune.get_path_to(buttons[buttons.size() - 1])


## A puzzle whose file is missing or broken gets no button: there is no picture to pick.
func _add_button(index: int) -> void:
	var id: String = Loader.PUZZLE_IDS[index]
	var puzzle := _loader.load_puzzle(id)
	if puzzle == null:
		return
	var button := Style.button("")
	button.name = "Puzzle_" + id
	button.pressed.connect(func() -> void: picked.emit(id))
	var picture := Picture.new(puzzle)
	var word := Style.label(LEVEL_WORDS[index], Style.title_font(), 16)
	word.name = "Level%d" % index
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(picture)
	button.add_child(word)
	add_child(button)
	buttons.append(button)
	_ids.append(id)
	_pictures.append(picture)
	_words.append(word)
