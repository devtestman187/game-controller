## The name field and a finger: whoever picks it types over the old name. Only real events here, sent the way a
## tablet's screen sends them, since the cursor goes where a press is let go.
extends "res://tests/case.gd"

const NamePage := preload("res://scripts/party/screens/name_page.gd")

const SCREEN := Vector2i(1280, 800)
## A name no list has, so the page opens in the field with it, as on a tablet that calls itself so.
const OLD := "Tablet"
## How far in from the field's left edge a tap is left of the whole name.
const LEFT_OF_NAME_PX := 6.0

var page: NamePage
var _size_before := Vector2i.ZERO


func unmount() -> void:
	super()
	page = null
	if _size_before != Vector2i.ZERO:
		tree.root.size = _size_before
		_size_before = Vector2i.ZERO


## In the window itself: a touch becomes a mouse press too only on the way through Input.
func _open(current: String) -> void:
	_size_before = tree.root.size
	tree.root.size = SCREEN
	page = NamePage.new()
	tree.root.add_child(page)
	_mounted.append(page)
	await settle()
	page.lay_out(Rect2(Vector2.ZERO, SCREEN))
	page.open(current)
	await settle()


func _field() -> LineEdit:
	return page.find_child("NameField", true, false) as LineEdit


func _middle(node_name: String) -> Vector2:
	return (page.find_child(node_name, true, false) as Control).get_global_rect().get_center()


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await tree.process_frame


func _finger(at: Vector2) -> void:
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = tree.root.get_final_transform() * at
		touch.pressed = down
		await _send(touch)
	await settle()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		click.position = tree.root.get_final_transform() * at
		click.global_position = click.position
		click.pressed = down
		await _send(click)
	await settle()


func _key(code: Key, letter: int = 0) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = letter
		event.pressed = down
		await _send(event)
	await settle()


func _type(word: String) -> void:
	for i in word.length():
		await _key(OS.find_keycode_from_string(word[i].to_upper()), word.unicode_at(i))


func _focused() -> String:
	var owner := tree.root.gui_get_focus_owner()
	return str(owner.name) if owner != null else "nothing"


func test_a_first_tap_in_the_old_name_types_over_it() -> void:
	await _open(OLD)
	eq([_field().text, _focused()], [OLD, "Done"], "shown, not picked yet")
	await _finger(_middle("NameField"))
	eq(_focused(), "NameField", "the tap lands")
	await _type("Zoe")
	eq(_field().text, "Zoe", "typed over")


func test_a_first_mouse_click_in_the_old_name_types_over_it() -> void:
	await _open(OLD)
	await _click(_middle("NameField"))
	await _type("Zoe")
	eq(_field().text, "Zoe", "typed over")


func test_ok_on_the_field_types_over_the_old_name() -> void:
	await _open(OLD)
	await _key(KEY_UP)
	eq(_focused(), "NameField", "up from Done")
	await _key(KEY_ENTER)
	await _type("Zoe")
	eq(_field().text, "Zoe", "typed over")


func test_type_it_again_types_over_the_typed_name() -> void:
	await _open(OLD)
	await _finger(_middle("Back"))
	await _finger(_middle("TypeIt"))
	eq([_field().text, _focused()], [OLD, "NameField"], "the field with the name")
	await _type("Zoe")
	eq(_field().text, "Zoe", "typed over")


func test_a_second_tap_places_the_cursor() -> void:
	await _open(OLD)
	await _finger(_middle("NameField"))
	var box := _field().get_global_rect()
	await _finger(Vector2(box.position.x + LEFT_OF_NAME_PX, box.get_center().y))
	await _type("Z")
	# The cursor went to the front, so the letter stands before the old name.
	eq(_field().text, "ZTablet", "added at the front")


func test_a_tap_after_leaving_the_field_types_over_the_name_again() -> void:
	await _open(OLD)
	await _finger(_middle("NameField"))
	await _type("Leo")
	await _finger(_middle("NameField") * Vector2(0.1, 1.0))
	eq(_focused(), "Done", "a tap beside leaves the field")
	await _finger(_middle("NameField"))
	await _type("Zoe")
	eq(_field().text, "Zoe", "typed over")
