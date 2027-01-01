## The start page ("Test pages" on the title or in its Settings), and the shell around every scene: a scene is added as
## a child, Back (TV remote, Android, Escape) frees it and shows the page again. The app opens the party's title on it.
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
const TitleList := preload("res://scripts/title/title_list.gd")
const StartRows := preload("res://scripts/start_rows.gd")
const Device := preload("res://scripts/device.gd")
## Loaded by name, as every page is: nothing of the game is preloaded here, so that the app's first picture comes soon.
const RESULTS_VIEW := "res://scripts/results_view.gd"
## The party's scene. It has no row: the app opens it by itself, or --scene=party.
const PARTY := {"name": "party", "path": "res://scenes/party.tscn"}
## The trophy street's speed trial: no row either, only --scene=houses.
const HOUSES := {"name": "houses", "path": "res://scenes/house_trial.tscn"}
## The title screen's speed trial, the same way: only --scene=title.
const TITLE := {"name": "title", "path": "res://scenes/title_trial.tscn"}
## The scene buttons and the toggles stand this many to a row.
const COLUMNS := 2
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
## The title in front of the game while the rest is read (title_front.gd); null once the party's page has taken over.
var front: Control = null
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
## The games' effects have not been drawn yet: a title in front of the game puts it off to the first page change.
var _effects_due := false
var _leave_button := StartRows.back_button()


func _ready() -> void:
	Device.add_remote_ok()
	_args = args if args != null else OS.get_cmdline_user_args()
	flags = Flags.parse(_args)
	if graphics == null:
		graphics = Graphics.new()
	graphics.use_flags(flags)
	graphics.apply_rate()
	ColorHelp.apply_saved()  # the player colors this device chose, before any page paints with them
	if get_tree().current_scene == self: (load("res://scripts/stats/app_wire.gd") as GDScript).call("begin")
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


## The loading screen, with nothing to press under it. As the app starts, only the title is read behind it and then
## stands in front of the game. With a scene to open, every page is read and what the game draws is drawn once first.
func _load_first() -> void:
	_show_page(false)
	get_viewport().gui_release_focus()
	graphics.apply(get_viewport())
	var loading := LoadingScreen.new()
	loading.safe = safe
	if get_tree().current_scene == self and flags.scene == "":
		loading.reader = CodeAhead.new(TitleList.PATHS)
		loading.done.connect(_title_in.bind(loading), CONNECT_ONE_SHOT)
	else:
		loading.reader = CodeAhead.new(CodeAhead.PAGES)
		loading.draws_the_game = true
		loading.done.connect(_pages_in.bind(loading))
	add_child(loading)


func _pages_in(loading: LoadingScreen) -> void:
	loading.queue_free()
	_show_page(true)
	buttons[0].grab_focus()
	# The party claims the screen while the loading screen's picture is still on it, so its buffers are made once.
	_open_title()
	graphics.restore()
	_begin()


## The title's code is in: it is built under the loading screen, which goes when the street stands.
func _title_in(loading: LoadingScreen) -> void:
	front = (load(TitleList.FRONT) as GDScript).new()
	front.set("graphics", graphics)
	front.set("safe", safe)
	front.connect("shown", loading.leave)
	front.connect("go", _on_title_go)
	_effects_due = true
	add_child(front)
	move_child(front, loading.get_index())
	graphics.restore()
	_begin()


## The game is in: the party's page takes over in the same picture, or the trial page if that was asked for.
func _on_title_go(choice: StringName) -> void:
	_title_behind = true
	if front.get("drew_effects"):
		_effects_due = false
	if choice == TitleList.TEST_PAGES:
		_show_page(true)
		buttons[0].grab_focus()
	else:
		open(PARTY.name, front.call("given"))
		front.call("hand_to", current)
		if choice != &"":
			_draw_effects()
	remove_child(front)
	front.queue_free()
	front = null


## Draws the games' effects once, under the paper, at a change of page.
func _draw_effects(_choice: StringName = &"") -> void:
	if not _effects_due:
		return
	_effects_due = false
	var cover: LoadingScreen = LoadingScreen.under_paper(safe)
	cover.done.connect(cover.queue_free)
	add_child(cover)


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


## `given` is set on the page before it enters the tree.
func open(scene_name: String, given: Dictionary = {}) -> bool:
	for entry: Dictionary in scenes + [PARTY, HOUSES, TITLE]:
		if entry.name == scene_name:
			close()
			current = (load(entry.path) as PackedScene).instantiate()
			# By name: every test scene has these, but they share no base script.
			current.set("flags", _flags_for(entry))
			current.set("safe", safe)
			current.set("graphics", graphics)
			current.set("results", results)
			for key: String in given:
				current.set(key, given[key])
			if _effects_due and entry.name == PARTY.name:
				current.connect("asked", _draw_effects, CONNECT_ONE_SHOT)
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
		if front != null:
			if not front.call("go_back"):
				_leave()
		elif _title_behind:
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
	_leave_button.pressed.connect(go_back)
	add_child(_leave_button)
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
	StartRows.lay(_rows(), area, _leave_button)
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


func _show_page(shown: bool) -> void:
	for node: Control in [_back, _title, _hint, _leave_button] + buttons:
		node.visible = shown
	motion.visible = shown and graphics.offers_high()
	# The party's Settings changes the same choices.
	_name_motion()
	_name_upscale()
	upscale.visible = shown and graphics.offers_upscale()
	_last.visible = shown and not results.list().is_empty()
