## The start page ("Test pages" on the party's title), and the shell around every scene: a scene is added as a child,
## Back (TV remote, Android, Escape) frees it and shows the page again. The app itself opens the party's title over it.
## A scene gets `var flags` (flags.gd) and `var safe` set before it enters the tree and has `signal finished`
## and `signal back_requested`.
extends Control

const Flags := preload("res://scripts/flags.gd")
const Style := preload("res://scripts/style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Graphics := preload("res://scripts/graphics.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const ColorHelp := preload("res://scripts/party/color_help.gd")
const LoadingScreen := preload("res://scripts/loading_screen.gd")
const CodeAhead := preload("res://scripts/code_ahead.gd")
const Limits := preload("res://scripts/limits.gd")
## Loaded by name, as every page is: nothing of the game is preloaded here, so that the app's first picture comes soon.
const RESULTS_VIEW := "res://scripts/results_view.gd"
## The party's scene. It has no row: the app opens it by itself, or --scene=party.
const PARTY := {"name": "party", "path": "res://scenes/party.tscn"}
## The trophy street's speed trial: no row either, only --scene=houses.
const HOUSES := {"name": "houses", "path": "res://scenes/house_trial.tscn"}
## The title screen's speed trial, the same way: only --scene=title.
const TITLE := {"name": "title", "path": "res://scenes/title_trial.tscn"}
## Rows of buttons, as shares of the safe height: from under the title to above the hint.
const ROWS_TOP := 0.26
const ROWS_SPACE := 0.6
## The widest spacing, for a page with few rows; a row is its spacing less the gap.
const ROW_PITCH := 0.19
const ROW_GAP := 0.02
const ROW_HIGH := 0.16
## Two columns, so the scene rows and the toggles fit on a phone: shares of the safe width.
const COLUMNS := 2
const COLUMN_WIDE := 0.44
const COLUMN_GAP := 0.02
## The text is this share of the safe height, and never more than a column's width takes of the longest words.
const TEXT_HIGH := 0.07
const WIDE_PER_TEXT := 13.0
## "rules" runs the speed test with the real game rules, as --rules=rally does; a phone takes no flags.
const SCENES: Array[Dictionary] = [
	{"name": "speed", "title": "Speed test", "path": "res://scenes/speed.tscn"},
	{"name": "rally", "title": "Speed test: race rules", "path": "res://scenes/speed.tscn", "rules": "rally"},
	{"name": "join", "title": "Host and join", "path": "res://scenes/join.tscn"},
	{"name": "shape", "title": "Shape Race", "path": "res://scenes/shape.tscn"},
	# The race itself; the row named "rally" is the speed test with its rules.
	{"name": "race", "title": "Rally", "path": "res://scenes/race.tscn"},
]

## Set before adding to the tree to replace the command line (tests).
var args: Variant = null
## The same, for the safe area (safe_area.gd).
var safe: Variant = null
var quit_app := func() -> void: get_tree().quit()
var flags: Flags
var current: Node = null
## Set before adding to the tree to run the loading screen or not; null: only as the app's main scene.
var preloads: Variant = null
var buttons: Array[Button] = []
## Set before adding to the tree to replace the saved graphics choices (tests).
var graphics: Graphics
## Set before adding to the tree to replace the saved speed results (tests).
var results: SpeedResults
## The rows of the page; tests add one.
var scenes: Array[Dictionary] = SCENES.duplicate()
## The frame rate toggle, hidden on a screen that shows no more than about 60 pictures a second.
var motion: Button = null
## The sharper picture toggle, hidden where MetalFX Spatial cannot run.
var upscale: Button = null

## "Last results", shown only when a speed result is kept.
var _last: Button
var _back: ColorRect
var _title: Label
var _hint: Label
var _args := PackedStringArray()
## True once the app opened with the party's title: it is then one step behind the trial page.
var _title_behind := false


func _ready() -> void:
	_add_remote_ok()
	_args = args if args != null else OS.get_cmdline_user_args()
	flags = Flags.parse(_args)
	if graphics == null:
		graphics = Graphics.new()
	graphics.use_flags(flags)
	graphics.apply_rate()
	# The player colors this device chose, before any page paints with them.
	ColorHelp.apply_saved()
	if results == null:
		results = SpeedResults.new()
	_build()
	resized.connect(_layout)
	_layout()
	buttons[0].grab_focus()
	if preloads == true or (preloads == null and get_tree().current_scene == self):
		_load_first()
	else:
		_begin()
		_open_title.call_deferred()


## The loading screen, with nothing to press under it: the pages are read and what the game draws is drawn once, and
## only then the app goes on.
func _load_first() -> void:
	_show_page(false)
	get_viewport().gui_release_focus()
	graphics.apply(get_viewport())
	var loading := LoadingScreen.new()
	loading.reader = CodeAhead.new(CodeAhead.PAGES)
	loading.draws_the_game = true
	loading.safe = safe
	loading.done.connect(func() -> void:
		loading.queue_free()
		_show_page(true)
		buttons[0].grab_focus()
		# The party claims the screen while the loading screen's picture is still on it, so its buffers are made once.
		_open_title()
		graphics.restore()
		_begin())
	add_child(loading)


## Opens the scene the flags name.
func _begin() -> void:
	if flags.scene != "" and not open(flags.scene):
		flags.errors.append("unknown scene ignored: " + flags.scene)
	for e: String in flags.errors:
		print("FLAGS ", e)


## Only as the app's main scene: a page that a test or a measuring script mounts stays the trial page.
func _open_title() -> void:
	if flags.scene == "" and get_tree().current_scene == self:
		_title_behind = true
		open("party")


func open(scene_name: String) -> bool:
	for entry: Dictionary in scenes + [PARTY, HOUSES, TITLE]:
		if entry.name == scene_name:
			close()
			current = (load(entry.path) as PackedScene).instantiate()
			# By name: every test scene has these, but they share no base script.
			current.set("flags", _flags_for(entry))
			current.set("safe", safe)
			current.set("graphics", graphics)
			current.set("results", results)
			current.connect("finished", _on_finished)
			current.connect("back_requested", close)
			_show_page(false)
			add_child(current)
			return true
	return false


## The page's flags, or for a row with its own rules a fresh set that names them.
func _flags_for(entry: Dictionary) -> Flags:
	if not entry.has("rules"):
		return flags
	var own := _args.duplicate()
	own.append("--rules=" + str(entry.rules))
	return Flags.parse(own)


func _exit_tree() -> void:
	graphics.restore_rate()


func close() -> void:
	if current == null:
		return
	remove_child(current)
	current.queue_free()
	current = null
	_show_page(true)
	# A finished run may have brought "Last results".
	_layout()
	buttons[0].grab_focus()


func _open_results() -> void:
	var view := load(RESULTS_VIEW) as GDScript
	current = view.new(results.list(), SafeArea.of(get_viewport(), safe))
	current.connect("back_requested", close)
	_show_page(false)
	add_child(current)


## Back goes one step. A scene with a go_back() of its own is asked first, and true means it used the press. On the
## party's title it leaves the app.
func go_back() -> void:
	if current == null:
		if _title_behind:
			open("party")
		else:
			_leave()
	elif not (current.has_method("go_back") and current.call("go_back")):
		if _is_party():
			_leave()
		else:
			close()


func _is_party() -> bool:
	return current != null and current.scene_file_path == PARTY.path


## Inside the phone app the engine must never quit, so there this does nothing.
func _leave() -> void:
	if not flags.embedded:
		quit_app.call()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# A party's page that has just come up takes no Back either.
		if not (_is_party() and current.call("swallows_back")):
			go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


func _on_finished() -> void:
	if flags.quit:
		quit_app.call()


## A TV remote or pad's OK can arrive as joypad button A.
func _add_remote_ok() -> void:
	var ok := InputEventJoypadButton.new()
	ok.button_index = JOY_BUTTON_A
	ok.device = -1
	if not InputMap.action_has_event("ui_accept", ok):
		InputMap.action_add_event("ui_accept", ok)


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back = ColorRect.new()
	_back.name = "Back"
	_back.color = Style.PAPER
	add_child(_back)
	_title = Style.label("Test scenes", Style.title_font(), 16)
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	for entry in scenes:
		var b := Style.button(entry.title)
		b.name = "Pick_" + entry.name
		b.pressed.connect(open.bind(entry.name))
		add_child(b)
		buttons.append(b)
	_build_motion()
	_build_upscale()
	_last = Style.button("Last results")
	_last.name = "LastResults"
	_last.visible = not results.list().is_empty()
	_last.pressed.connect(_open_results)
	add_child(_last)
	_hint = Style.label("Up or down, then OK", Style.number_font(), 16)
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)


func _build_motion() -> void:
	motion = Style.button("")
	motion.name = "Motion"
	motion.visible = graphics.offers_high()
	motion.pressed.connect(_switch_motion)
	add_child(motion)
	_name_motion()


func _build_upscale() -> void:
	upscale = Style.button("")
	upscale.name = "Upscale"
	upscale.visible = graphics.offers_upscale()
	upscale.pressed.connect(_switch_upscale)
	add_child(upscale)
	_name_upscale()


func _switch_upscale() -> void:
	graphics.set_upscaling(not graphics.upscaling())
	_name_upscale()


func _name_upscale() -> void:
	upscale.text = "Sharper picture: " + ("On" if graphics.upscaling() else "Off")


func _switch_motion() -> void:
	graphics.set_high_fps(not graphics.high_fps())
	graphics.apply_rate()
	_name_motion()


func _name_motion() -> void:
	motion.text = "Extra smooth: " + ("On" if graphics.high_fps() else "Off")


## The paper covers the whole screen; everything on it keeps to the safe area.
func _layout() -> void:
	_back.size = get_viewport_rect().size
	var area := SafeArea.of(get_viewport(), safe)
	var high := area.size.y
	_title.add_theme_font_size_override("font_size", int(high * 0.1))
	_title.position = area.position + Vector2(0, high * 0.1)
	_title.size = Vector2(area.size.x, 0)
	_layout_rows(area)
	_hint.add_theme_font_size_override("font_size", int(high * 0.045))
	_hint.position = area.position + Vector2(0, high * 0.85)
	_hint.size = Vector2(area.size.x, 0)


## The scene buttons, two to a row, under them the toggles that are offered, and then "Last results". An odd last
## scene row takes "Last results" beside it: a row of its own for it does not fit a phone.
func _rows() -> Array[Array]:
	var rows: Array[Array] = []
	var grid: Array[Button] = buttons.duplicate()
	var shares := _last.visible and buttons.size() % COLUMNS != 0
	if shares:
		grid.append(_last)
	for i in range(0, grid.size(), COLUMNS):
		rows.append(grid.slice(i, i + COLUMNS))
	var toggles: Array[Button] = []
	if graphics.offers_high():
		toggles.append(motion)
	if graphics.offers_upscale():
		toggles.append(upscale)
	if not toggles.is_empty():
		rows.append(toggles)
	if _last.visible and not shares:
		rows.append([_last])
	return rows


func _layout_rows(area: Rect2) -> void:
	var rows := _rows()
	var pitch := minf(ROW_PITCH, ROWS_SPACE / rows.size())
	var high := area.size.y
	var wide := area.size.x * COLUMN_WIDE
	var text_size := int(minf(high * TEXT_HIGH, wide / WIDE_PER_TEXT))
	var tall := maxf(high * minf(ROW_HIGH, pitch - ROW_GAP), Limits.MIN_TOUCH_PX)
	for r in rows.size():
		# A row with one button has it in the middle.
		var count: int = rows[r].size()
		var left := (area.size.x - wide * count - area.size.x * COLUMN_GAP * (count - 1)) / 2.0
		for c in count:
			var b: Button = rows[r][c]
			b.add_theme_font_size_override("font_size", text_size)
			b.size = Vector2(wide, tall)
			b.position = area.position + Vector2(left + (wide + area.size.x * COLUMN_GAP) * c,
				high * (ROWS_TOP + pitch * r))
	_link_focus(rows)


## Arrows move by row and column and stop at the edges; Tab goes through them all in reading order.
func _link_focus(rows: Array[Array]) -> void:
	var all: Array[Button] = []
	for row: Array in rows:
		all.append_array(row)
	for r in rows.size():
		for c in rows[r].size():
			var b: Button = rows[r][c]
			var above: Array = rows[maxi(r - 1, 0)]
			var below: Array = rows[mini(r + 1, rows.size() - 1)]
			b.focus_neighbor_left = b.get_path_to(rows[r][maxi(c - 1, 0)])
			b.focus_neighbor_right = b.get_path_to(rows[r][mini(c + 1, rows[r].size() - 1)])
			b.focus_neighbor_top = b.get_path_to(b if r == 0 else above[mini(c, above.size() - 1)])
			b.focus_neighbor_bottom = b.get_path_to(b if r == rows.size() - 1 else below[mini(c, below.size() - 1)])
			var i := all.find(b)
			b.focus_next = b.get_path_to(all[(i + 1) % all.size()])
			b.focus_previous = b.get_path_to(all[i - 1])


func _show_page(shown: bool) -> void:
	for node: Control in [_back, _title, _hint] + buttons:
		node.visible = shown
	motion.visible = shown and graphics.offers_high()
	# The party's Settings changes the same choices.
	_name_motion()
	_name_upscale()
	upscale.visible = shown and graphics.offers_upscale()
	_last.visible = shown and not results.list().is_empty()
