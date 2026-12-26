## More, off setup: laps, car speed and steering help are the race's own rows, kept in the race's own file, so there is
## one truth. The rows about Shape Race are kept in the party's choices; a party with phones does not see them yet.
## Back at the top left, "Back to normal" at the bottom left. A hidden page is not refreshed, and only what changed is
## written.
extends Control

signal back_chosen
## One of the race's rows was written to its file.
signal race_saved

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Row := preload("res://scripts/party/screens/more_row.gd")
const Switch := preload("res://scripts/party/screens/more_switch.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const SliderRow := preload("res://scripts/race/race_slider.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Clock := preload("res://scripts/shape/shape_clock.gd")
const StickLatch := preload("res://scripts/stick_latch.gd")

## The words of SetupFile.PUZZLES, in its order.
const PUZZLE_WORDS: Array[String] = ["Easy", "Mixed", "Hard"]
## The words of SetupFile.GAMES, in its order.
const GAME_WORDS: Array[String] = ["Both", "Rally", "Shape Race"]
## Whether a party with phones is shown the rows about Shape Race: off until the host can play it with phones.
const PHONE_PARTY_ROWS := false
## Shares of the safe area: the title's text, the rows' top, the gap under them, the gaps between rows and between the
## two columns, the margin at the sides, and "Back to normal"'s width and margin under it.
const TITLE_TEXT := 0.075
const ROWS_TOP := 0.165
const ROWS_ABOVE_NORMAL := 0.015
const ROW_GAP := 0.01
const COLUMN_GAP := 0.025
const SIDE := 0.02
const NORMAL_WIDE := 0.28
const NORMAL_BOTTOM := 0.03
## The rows of the longer column.
const ROWS := 3

## True when playing alone, which always has the rows about Shape Race. Set before adding to the tree, like the two
## below it.
var alone := false
var phone_rows := PHONE_PARTY_ROWS
var race_file: RaceFile = RaceFile.new()
var setup_file: SetupFile = SetupFile.new()
var refreshes := 0
## Changes made to what is on screen.
var writes := 0

var _title := Style.label("More", Style.title_font(), 16)
var _back := Parts.button("Back", "Back")
var _normal := Parts.button("Normal", "Back to normal")
var _laps: Row
var _help: Row
var _speed: Row
var _games: Row
var _puzzles: Row
var _time: Row
## The switch beside "Back to normal", and the track drawn on it.
var _one_team := Switch.button("OneTeam", "One team")
var _track: Switch = _one_team.get_node("Track")
## The race's rows by their names in its file.
var _race_rows: Dictionary[String, SliderRow] = {}
var _stick := StickLatch.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.name = "Title"
	add_child(_title)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	for row in Sliders.every():
		_race_rows[row.key] = row
	_games = _add_row("games", "Games", PackedStringArray(GAME_WORDS), false)
	_games.picked.connect(_pick_games)
	_puzzles = _add_row("puzzles", "Puzzles", PackedStringArray(PUZZLE_WORDS), false)
	_puzzles.picked.connect(_pick_puzzles)
	_time = _add_row("time", "Puzzle time", _time_texts(), false)
	_time.picked.connect(_pick_time)
	_laps = _add_race_row("laps", false)
	_help = _add_race_row("help", false)
	_speed = _add_race_row("car_speed", true)
	_normal.pressed.connect(_back_to_normal)
	add_child(_normal)
	_one_team.pressed.connect(_turn_one_team)
	_one_team.visible = false
	add_child(_one_team)
	visibility_changed.connect(refresh)
	_stick.follow(self)


func _ready() -> void:
	for row: Row in [_games, _puzzles, _time]:
		row.visible = _shape_rows()


## Ahead of the engine's own move of the focus, which takes each crossing of the stick's push point for a new push.
func _input(event: InputEvent) -> void:
	_stick.hold_back(event, self)


## Once, in the tree and laid out. The first row's chosen button has the focus.
func show_page() -> void:
	refresh()
	_link_focus()
	var first: Row = _columns()[0][0]
	first.chosen().grab_focus()


func lay_out(area: Rect2) -> void:
	var corner := Parts.corner_rect(area)
	Parts.place(_back, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)
	var normal := Vector2(area.size.x * NORMAL_WIDE, corner.size.y)
	var bottom := area.end.y - area.size.y * NORMAL_BOTTOM - normal.y
	var left := area.position.x + area.size.x * SIDE
	Parts.place(_normal, Rect2(Vector2(left, bottom), normal), Parts.CORNER_TEXT, area)
	var right := area.end.x - area.size.x * SIDE - normal.x
	_track.lay_out(Rect2(Vector2(right, bottom), normal), area)
	_title.add_theme_font_size_override("font_size", int(area.size.y * TITLE_TEXT))
	Style.fit(_title)
	_title.position = Vector2(area.get_center().x - _title.size.x / 2.0, corner.get_center().y - _title.size.y / 2.0)
	_lay_out_rows(area, bottom - area.size.y * ROWS_ABOVE_NORMAL)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	refreshes += 1
	var options := Sliders.load_from(race_file)
	for pair: Array in [[_laps, "laps"], [_help, "help"], [_speed, "car_speed"]]:
		var row: Row = pair[0]
		_put(row, _race_rows[pair[1]].index_in(options))
	if _shape_rows():
		_put(_games, SetupFile.GAMES.find(setup_file.game_choice()))
		_put(_puzzles, SetupFile.PUZZLES.find(setup_file.puzzles()))
		_put(_time, SetupFile.PUZZLE_TIMES_S.find(setup_file.puzzle_time_s()))
		_refresh_one_team()


## "One team" is there only with phones and where Shape Race can come up; the walk of the focus follows it.
func _refresh_one_team() -> void:
	var shown := not alone and setup_file.game_choice() != SetupFile.GAMES_RALLY_ONLY
	if _track.put(setup_file.one_team()):
		writes += 1
	if _one_team.visible != shown:
		_one_team.visible = shown
		writes += 1
		_link_focus()


func _turn_one_team() -> void:
	_report(setup_file.set_one_team(not setup_file.one_team()))
	refresh()


func _shape_rows() -> bool:
	return alone or phone_rows


func _put(row: Row, index: int) -> void:
	if row.put(index):
		writes += 1


func _add_row(key: String, words: String, texts: PackedStringArray, with_steps: bool) -> Row:
	var row := Row.new(key, words, texts, with_steps)
	add_child(row)
	return row


## A row of the race's own settings: its words and its steps are the race's.
func _add_race_row(key: String, with_steps: bool) -> Row:
	var own := _race_rows[key]
	var row := _add_row(key, own.words, own.texts, with_steps)
	if with_steps:
		row.stepped.connect(func(by: int) -> void:
			_take(key, own.index_in(Sliders.load_from(race_file)) + by))
	else:
		row.picked.connect(func(index: int) -> void: _take(key, index))
	return row


func _take(key: String, index: int) -> void:
	var options := Sliders.load_from(race_file)
	_race_rows[key].put(options, index)
	Sliders.save(options, race_file)
	race_saved.emit()
	refresh()


func _pick_games(index: int) -> void:
	_report(setup_file.set_game_choice(SetupFile.GAMES[index]))
	refresh()


func _pick_puzzles(index: int) -> void:
	_report(setup_file.set_puzzles(SetupFile.PUZZLES[index]))
	refresh()


func _pick_time(index: int) -> void:
	_report(setup_file.set_puzzle_time_s(SetupFile.PUZZLE_TIMES_S[index]))
	refresh()


## Only what this page shows: the race's other settings and the party's length stay.
func _back_to_normal() -> void:
	var options := Sliders.load_from(race_file)
	var fresh := Options.new()
	options.laps = fresh.laps
	options.help = fresh.help
	options.car_speed = fresh.car_speed
	Sliders.save(options, race_file)
	race_saved.emit()
	if _shape_rows():
		_report(setup_file.set_game_choice(SetupFile.GAMES_START))
		_report(setup_file.set_puzzles(SetupFile.PUZZLES_START))
		_report(setup_file.set_puzzle_time_s(SetupFile.PUZZLE_TIME_START_S))
		if not alone:
			_report(setup_file.set_one_team(false))
	refresh()


func _report(error: Error) -> void:
	if error != OK:
		push_error("cannot save the party's choices: " + error_string(error))


static func _time_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for seconds in SetupFile.PUZZLE_TIMES_S:
		out.append(Clock.text_of(seconds))
	return out


## The rows shown, column by column, top to bottom.
func _columns() -> Array[Array]:
	var out: Array[Array] = []
	if _shape_rows():
		out.append([_games, _puzzles, _time])
	out.append([_laps, _help, _speed])
	return out


## Two columns with the rows about Shape Race, else one in the middle, as wide as one of the two.
func _lay_out_rows(area: Rect2, bottom: float) -> void:
	var top := area.position.y + area.size.y * ROWS_TOP
	var gap := area.size.y * ROW_GAP
	var between := area.size.x * COLUMN_GAP
	var wide := (area.size.x * (1.0 - SIDE * 2.0) - between) / 2.0
	var high := (bottom - top - gap * (ROWS - 1)) / ROWS
	var columns := _columns()
	var total := wide * columns.size() + between * (columns.size() - 1)
	for c in columns.size():
		var left := area.get_center().x - total / 2.0 + (wide + between) * c
		for r in columns[c].size():
			var row: Row = columns[c][r]
			row.lay_out(Rect2(left, top + (high + gap) * r, wide, high), area)


## Left and right walk a row and cross to the row beside it; up and down walk a column, with Back above and "Back to
## normal" below, or under the right column "One team" when it shows. The ends stop.
func _link_focus() -> void:
	var columns := _columns()
	var all: Array[Button] = [_back]
	for c in columns.size():
		var past: Button = _one_team if c > 0 and _one_team.visible else _normal
		for r in columns[c].size():
			var row: Row = columns[c][r]
			for i in row.buttons.size():
				_link(row.buttons[i], _beside(columns, Vector2i(c, r), i - 1), _below(columns[c], r - 1, i, _back),
						_beside(columns, Vector2i(c, r), i + 1), _below(columns[c], r + 1, i, past))
			all.append_array(row.buttons)
	all.append(_normal)
	var first: Row = columns[0][0]
	var last: Row = columns[0][-1]
	_link(_back, _back, _back, _back, first.buttons[0])
	var across: Button = _normal
	if columns.size() > 1:
		var other: Row = columns[1][-1]
		across = other.buttons[0]
	if _one_team.visible:
		_link(_one_team, _normal, across, _one_team, _one_team)
		across = _one_team
		all.append(_one_team)
	_link(_normal, _normal, last.buttons[0], across, _normal)
	for i in all.size():
		all[i].focus_next = all[i].get_path_to(all[(i + 1) % all.size()])
		all[i].focus_previous = all[i].get_path_to(all[i - 1])


# The button at that place of the row; past an end, the near end of the row in the next column, if there is one.
func _beside(columns: Array[Array], at: Vector2i, index: int) -> Button:
	var row: Row = columns[at.x][at.y]
	if index >= 0 and index < row.buttons.size():
		return row.buttons[index]
	var column := at.x + (1 if index > 0 else -1)
	if column < 0 or column >= columns.size():
		return row.buttons[clampi(index, 0, row.buttons.size() - 1)]
	var other: Row = columns[column][mini(at.y, columns[column].size() - 1)]
	return other.buttons[0 if index > 0 else other.buttons.size() - 1]


# The button under the same place in that row of a column, or `past` when the column has no such row.
func _below(column: Array, r: int, index: int, past: Button) -> Button:
	if r < 0 or r >= column.size():
		return past
	var row: Row = column[r]
	return row.buttons[mini(index, row.buttons.size() - 1)]


func _link(b: Button, left: Button, up: Button, right: Button, down: Button) -> void:
	b.focus_neighbor_left = b.get_path_to(left)
	b.focus_neighbor_top = b.get_path_to(up)
	b.focus_neighbor_right = b.get_path_to(right)
	b.focus_neighbor_bottom = b.get_path_to(down)
