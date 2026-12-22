## The "Laps" row of the Host page: one button that shows the saved lap count. A remote's left and right step it and
## stop at the ends; a tap or OK takes the next one and goes round, for a finger that has no arrows. A change is saved
## at once with the sliders, where the race reads it.
extends RefCounted

const Style := preload("res://scripts/style.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")

## The row's place in the safe area's top left corner, beside the page's title: width and height as shares.
const WIDE_SHARE := 0.24
const LEFT_SHARE := 0.02
## The page's caption starts just under this, 48 px high on a phone of 390 included.
const HIGH_SHARE := 0.12
## The least a finger's button is high.
const MIN_TOUCH_PX := 48.0

var button := Style.button("")

var _file: RaceFile


func _init() -> void:
	button.name = "Laps"
	button.pressed.connect(_next)
	button.gui_input.connect(_on_button_input)


func use_file(file: RaceFile) -> void:
	_file = file
	_show(Sliders.load_from(file).laps)


func lay_out(safe: Rect2, font_size: int) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.position = safe.position + Vector2(safe.size.x * LEFT_SHARE, 0.0)
	button.size = Vector2(safe.size.x * WIDE_SHARE, maxf(safe.size.y * HIGH_SHARE, MIN_TOUCH_PX))


## Up from the page's lower buttons comes here; down goes to `below`.
func link_focus(above_of: Array[Button], below: Button) -> void:
	for under in above_of:
		under.focus_neighbor_top = under.get_path_to(button)
	button.focus_neighbor_bottom = button.get_path_to(below)


# Left and right are the row's own, so they never move the focus off it.
func _on_button_input(event: InputEvent) -> void:
	for way: Array in [["ui_left", -1], ["ui_right", 1]]:
		var action: String = way[0]
		var by: int = way[1]
		if event.is_action(action):
			if event.is_action_pressed(action, true):
				_take(clampi(_index() + by, 0, Options.LAP_CHOICES.size() - 1))
			button.accept_event()


func _next() -> void:
	_take((_index() + 1) % Options.LAP_CHOICES.size())


func _index() -> int:
	return Options.LAP_CHOICES.find(Sliders.load_from(_file).laps)


func _take(index: int) -> void:
	var options := Sliders.load_from(_file)
	options.laps = Options.LAP_CHOICES[index]
	Sliders.save(options, _file)
	_show(options.laps)


func _show(laps: int) -> void:
	button.text = "Laps %d" % laps
