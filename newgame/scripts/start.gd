## The start page, and the shell around every test scene: a scene is added as a child, Back (TV remote, Android,
## Escape) frees it and shows the page again.
## A scene gets `var flags` (flags.gd) set before it enters the tree and has `signal finished`.
extends Control

const Flags := preload("res://scripts/flags.gd")
const Style := preload("res://scripts/style.gd")
const SCENES: Array[Dictionary] = [{"name": "speed", "title": "Speed test", "path": "res://scenes/speed.tscn"}]

## Set before adding to the tree to replace the command line (tests).
var args: Variant = null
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
			# By name: every test scene has these two, but they share no base script.
			current.set("flags", flags)
			current.connect("finished", _on_finished)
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


func go_back() -> void:
	if current != null:
		close()
	else:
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
		var b := Button.new()
		b.name = "Pick_" + entry.name
		b.text = entry.title
		b.add_theme_font_override("font", Style.title_font())
		for state: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color",
				"font_hover_pressed_color"]:
			b.add_theme_color_override(state, Style.INK)
		for state: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, _box(true, Style.INK, 2))
		b.add_theme_stylebox_override("focus", _box(false, Style.ACCENT, 8))
		b.pressed.connect(open.bind(entry.name))
		add_child(b)
		buttons.append(b)
	_hint = Style.label("Up or down, then OK", Style.number_font(), 16)
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)


func _box(filled: bool, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = filled
	s.bg_color = Style.CARD
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(16)
	return s


func _layout() -> void:
	var view := get_viewport_rect().size
	_back.size = view
	_title.add_theme_font_size_override("font_size", int(view.y * 0.1))
	_title.position = Vector2(0, view.y * 0.1)
	_title.size = Vector2(view.x, 0)
	for i in buttons.size():
		var b := buttons[i]
		b.add_theme_font_size_override("font_size", int(view.y * 0.07))
		b.size = Vector2(view.x * 0.5, view.y * 0.16)
		b.position = Vector2(view.x * 0.25, view.y * (0.34 + 0.19 * i))
	_hint.add_theme_font_size_override("font_size", int(view.y * 0.045))
	_hint.position = Vector2(0, view.y * 0.85)
	_hint.size = Vector2(view.x, 0)


func _show_page(shown: bool) -> void:
	for node: Control in [_back, _title, _hint] + buttons:
		node.visible = shown
