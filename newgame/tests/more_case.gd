## Base of More's test files: the page alone on the paper, and how it is read and worked.
extends "res://tests/join_net_case.gd"

const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const More := preload("res://scripts/party/screens/more_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const SCREENS: Array = [
	[Vector2i(640, 356), Rect2(0, 0, 640, 356)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
	[Vector2i(740, 360), Rect2(0, 0, 740, 360)],
]
## The screens named by their places in SCREENS.
const PHONE := 1
## The least height a finger hits.
const FINGER_PX := 48.0

var PATH := run_path("party_more_setup.json")

var more: More
var race: FakeRaceFile
## Set before _more: whether a party with phones is shown the shape rows. The files about the race's own rows ask for
## the page without them.
var phone_rows := false
## Set before _more: the page keeps its own choice of that, as the game makes it.
var as_made := false
var _backs := 0


func unmount() -> void:
	more = null
	phone_rows = false
	as_made = false
	super()
	SavedJson.remove(PATH)


func _setup_file() -> SetupFile:
	var file := SetupFile.new()
	file.path = PATH
	return file


## The page alone on the paper. content is what the race's file holds.
func _more(alone: bool, content := "", screen: Array = SCREENS[PHONE], keep_setup := false) -> More:
	if not keep_setup:
		SavedJson.remove(PATH)
	race = FakeRaceFile.new(content)
	var root := Control.new()
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	root.add_child(paper)
	more = More.new()
	more.alone = alone
	if not as_made:
		more.phone_rows = phone_rows
	more.race_file = race
	more.setup_file = _setup_file()
	root.add_child(more)
	_backs = 0
	more.back_chosen.connect(func() -> void: _backs += 1)
	await mount(root, screen[0])
	more.lay_out(screen[1])
	more.show_page()
	await settle()
	return more


func _button(name: String) -> Button:
	var found := more.find_child(name, true, false) as Button
	if found == null or not found.is_visible_in_tree():
		check(false, "no button " + name)
		return null
	return found


func _press(name: String) -> void:
	var b := _button(name)
	if b != null:
		await _click(more, b.get_global_rect().get_center())


func _texts() -> Array[String]:
	var out: Array[String] = []
	for node: Node in more.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			out.append(str(node.get("text")))
	out.sort()
	return out


## The names of the buttons marked as chosen, by their thicker edge.
func _marked() -> Array[String]:
	var out: Array[String] = []
	for node: Node in more.find_children("*", "Button", true, false):
		var b := node as Button
		if not b.is_visible_in_tree():
			continue
		var box := b.get_theme_stylebox("normal") as StyleBoxFlat
		if box.bg_color == Parts.CHOSEN_FILL:
			out.append(str(b.name))
	out.sort()
	return out


func _focused(page: Control) -> String:
	var held := page.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null else "(none)"


func _key(page: Control, code: Key) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _click(page: Control, at: Vector2) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


## Inside the safe area, apart, and every button high enough for a finger.
func _check_boxes(safe: Rect2, at: String) -> void:
	var boxes: Array[Control] = []
	for node: Node in more.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
			boxes.append(node as Control)
	for i in boxes.size():
		var box := boxes[i].get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s %s outside the safe area %s" % [boxes[i].name, box, at])
		if boxes[i] is Button:
			check(box.size.y >= FINGER_PX - 0.5, "%s %s low for a finger %s" % [boxes[i].name, box.size, at])
		for j in i:
			check(not box.intersects(boxes[j].get_global_rect()),
					"%s overlaps %s %s" % [boxes[i].name, boxes[j].name, at])
