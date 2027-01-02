## The Join page's form: the host's address, the 4-digit code, the Join button and one short message. All of it sits
## in the upper half, clear of a phone's keyboard. Emits submitted; what was typed is read with typed_address() and
## typed_code().
extends Control

const Codec := preload("res://scripts/join/codec.gd")
const Style := preload("res://scripts/style.gd")

## [top of each row, height of a row, font size], as shares of the area's height.
const ROW_TOPS: Array[float] = [0.03, 0.18, 0.33]
const ROW_SHARE := 0.13
const FIELD_FONT_SHARE := 0.07
const MESSAGE_SHARE := Vector2(0.49, 0.06)
## [left, width] of the captions and of the fields, as shares of the area's width. Caption and field make one block
## from 0.125 to 0.875, in the middle. The captions are wider than the found hosts' one, so that "Number or IP" keeps
## clear of its field.
const CAPTION_SPAN := Vector2(0.125, 0.28)
const FIELD_SPAN := Vector2(0.425, 0.45)
## The least height a finger can hit.
static var MIN_TOUCH_PX: float = preload("res://scripts/limits.gd").MIN_TOUCH_PX

signal submitted

var address := new_field("AddressField", LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL)
var code := new_field("CodeField", LineEdit.KEYBOARD_TYPE_NUMBER)
var button := Style.button("Join")
var message := Style.label("", Style.number_font(), 16)
## Shown after giving up.
var again := Style.button("Try again")
## The control under the button (the scene's Back), for a remote.
var below: Control

## The first field takes the host's join number or its whole address.
var _address_caption := Style.label("Number or IP",Style.number_font(), 16)
var _code_caption := Style.label("Code", Style.number_font(), 16)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_address_caption.name = "AddressCaption"
	_code_caption.name = "CodeCaption"
	button.name = "JoinNow"
	message.name = "Message"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code.max_length = Codec.CODE_DIGITS
	again.name = "TryAgain"
	again.visible = false
	for node: Control in [_address_caption, address, _code_caption, code, button, message, again]:
		add_child(node)
	button.pressed.connect(submitted.emit)
	for field: LineEdit in [address, code]:
		field.gui_input.connect(leave_on_up_or_down.bind(field))
	address.text_submitted.connect(func(_text: String) -> void: code.grab_focus())
	code.text_submitted.connect(func(_text: String) -> void: submitted.emit())


func typed_address() -> String:
	return address.text.strip_edges()


## Empty unless the field holds exactly the code's digits.
func typed_code() -> String:
	return code_in(code.text)


static func code_in(text: String) -> String:
	if text.length() != Codec.CODE_DIGITS:
		return ""
	for digit: String in text:
		if not Codec.DIGITS.contains(digit):
			return ""
	return text


## Puts the focus on the address and ties the remote's up and down to the rows.
func focus_first() -> void:
	var order: Array[Control] = [address, code, button, below]
	for i in order.size() - 1:
		order[i].focus_neighbor_bottom = order[i].get_path_to(order[i + 1])
		order[i + 1].focus_neighbor_top = order[i + 1].get_path_to(order[i])
	# Try again sits left of Join.
	button.focus_neighbor_left = button.get_path_to(again)
	again.focus_neighbor_right = again.get_path_to(button)
	again.focus_neighbor_top = again.get_path_to(code)
	again.focus_neighbor_bottom = again.get_path_to(below)
	address.grab_focus()


func lay_out(area: Rect2) -> void:
	var height := maxf(area.size.y * ROW_SHARE, MIN_TOUCH_PX)
	var font_px := int(area.size.y * FIELD_FONT_SHARE)
	var captions: Array[Label] = [_address_caption, _code_caption]
	var fields: Array[Control] = [address, code, button]
	for i in fields.size():
		var top := area.position.y + area.size.y * ROW_TOPS[i]
		fields[i].add_theme_font_size_override("font_size", font_px)
		fields[i].position = Vector2(area.position.x + area.size.x * FIELD_SPAN.x, top)
		fields[i].size = Vector2(area.size.x * FIELD_SPAN.y, height)
		if i < captions.size():
			captions[i].add_theme_font_size_override("font_size", font_px)
			captions[i].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			captions[i].position = Vector2(area.position.x + area.size.x * CAPTION_SPAN.x, top)
			captions[i].size = Vector2(area.size.x * CAPTION_SPAN.y, height)
	# In the Join button's row, under the captions.
	again.add_theme_font_size_override("font_size", int(area.size.y * MESSAGE_SHARE.y))
	again.position = Vector2(area.position.x + area.size.x * CAPTION_SPAN.x, area.position.y + area.size.y * ROW_TOPS[2])
	again.size = Vector2(area.size.x * CAPTION_SPAN.y, height)
	message.add_theme_font_size_override("font_size", int(area.size.y * MESSAGE_SHARE.y))
	message.position = area.position + Vector2(0, area.size.y * MESSAGE_SHARE.x)
	message.size = Vector2(area.size.x, 0)


## A field being typed in keeps up and down for itself, which would leave a remote stuck in it.
static func leave_on_up_or_down(event: InputEvent, field: LineEdit) -> void:
	for move: Array in [["ui_up", SIDE_TOP], ["ui_down", SIDE_BOTTOM]]:
		if event.is_action_pressed(move[0]):
			var next := field.find_valid_focus_neighbor(move[1])
			if next != null:
				next.grab_focus()
			field.accept_event()


## Ink on a white card, with the buttons' focus frame.
static func new_field(node_name: String, keyboard: LineEdit.VirtualKeyboardType) -> LineEdit:
	var field := LineEdit.new()
	field.name = node_name
	field.virtual_keyboard_type = keyboard
	field.add_theme_font_override("font", Style.number_font())
	for color: String in ["font_color", "caret_color"]:
		field.add_theme_color_override(color, Style.INK)
	var look := Style.button("")
	field.add_theme_stylebox_override("normal", look.get_theme_stylebox("normal"))
	field.add_theme_stylebox_override("focus", look.get_theme_stylebox("focus"))
	look.free()
	return field
