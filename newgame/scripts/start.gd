## The start page, and the shell around every test scene: a scene is added as a child, Back (TV remote, Android,
## Escape) frees it and shows the page again.
## A scene gets `var flags` (flags.gd) and `var safe` set before it enters the tree and has `signal finished`
## and `signal back_requested`.
extends Control

const Flags := preload("res://scripts/flags.gd")
const Style := preload("res://scripts/style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
## The least height a finger can hit.
const MIN_TOUCH_PX := 48.0
const SCENES: Array[Dictionary] = [
	{"name": "speed", "title": "Speed test", "path": "res://scenes/speed.tscn"},
	{"name": "join", "title": "Host and join", "path": "res://scenes/join.tscn"},
]

## Set before adding to the tree to replace the command line (tests).
var args: Variant = null
## The same, for the safe area (safe_area.gd).
var safe: Variant = null
var quit_app := func() -> void: get_tree().quit()
var flags: Flags
var current: Node = null
var buttons: Array[Button] = []

var _back: ColorRect
var _title: Label
var _hint: Label


func _ready() -> void:
	_add_remote_ok()
	flags = Flags.parse(args if args != null else OS.get_cmdline_user_args())
	_build()
	resized.connect(_layout)
	_layout()
	buttons[0].grab_focus()
	if flags.scene != "" and not open(flags.scene):
		flags.errors.append("unknown scene ignored: " + flags.scene)
	for e: String in flags.errors:
		print("FLAGS ", e)


func open(scene_name: String) -> bool:
	for entry in SCENES:
		if entry.name == scene_name:
			close()
			current = (load(entry.path) as PackedScene).instantiate()
			# By name: every test scene has these, but they share no base script.
			current.set("flags", flags)
			current.set("safe", safe)
			current.connect("finished", _on_finished)
			current.connect("back_requested", close)
			_show_page(false)
			add_child(current)
			return true
	return false


func close() -> void:
	if current == null:
		return
	remove_child(current)
	current.queue_free()
	current = null
	_show_page(true)
	buttons[0].grab_focus()


## Inside the phone app the engine must never quit, so Back on the start page does nothing there.
func go_back() -> void:
	if current != null:
		close()
	elif not flags.embedded:
		quit_app.call()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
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
	for entry in SCENES:
		var b := Style.button(entry.title)
		b.name = "Pick_" + entry.name
		b.pressed.connect(open.bind(entry.name))
		add_child(b)
		buttons.append(b)
	_hint = Style.label("Up or down, then OK", Style.number_font(), 16)
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)


## The paper covers the whole screen; everything on it keeps to the safe area.
func _layout() -> void:
	_back.size = get_viewport_rect().size
	var area := SafeArea.of(get_viewport(), safe)
	var high := area.size.y
	_title.add_theme_font_size_override("font_size", int(high * 0.1))
	_title.position = area.position + Vector2(0, high * 0.1)
	_title.size = Vector2(area.size.x, 0)
	for i in buttons.size():
		var b := buttons[i]
		b.add_theme_font_size_override("font_size", int(high * 0.07))
		b.size = Vector2(area.size.x * 0.5, maxf(high * 0.16, MIN_TOUCH_PX))
		b.position = area.position + Vector2(area.size.x * 0.25, high * (0.34 + 0.19 * i))
	_hint.add_theme_font_size_override("font_size", int(high * 0.045))
	_hint.position = area.position + Vector2(0, high * 0.85)
	_hint.size = Vector2(area.size.x, 0)


func _show_page(shown: bool) -> void:
	for node: Control in [_back, _title, _hint] + buttons:
		node.visible = shown
