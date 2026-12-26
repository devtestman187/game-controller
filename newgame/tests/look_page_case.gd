## Base of the picking page's tests: the page alone in a viewport, told the host's looks, with real presses. The heads
## it is to show are written out here through head_picture.gd, so the page is not judged by its own way of choosing.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/look_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Style := preload("res://scripts/style.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const Readability := preload("res://tests/readability.gd")

## The colors of the eight, by their place.
const COLORS: Array[String] = ["#3494f3", "#f58703", "#8124bd", "#1acfbe", "#c8499d", "#f6c924", "#f20000", "#2a8448"]
const ANIMALS: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]
const FACES: Array[String] = ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"]
## The hats in the order of the message's digits.
const HATS: Array[String] = ["none", "antenna", "bow", "cap", "tuft", "party"]
## The four tabs and how many tiles each sheet has.
const SHEETS: Dictionary[String, int] = {"Color": 8, "Animal": 8, "Face": 8, "Hat": 6}
## Own color 7 with the antenna (digit 1); color 0 is taken by a cap (digit 3), color 3 by no hat (digit 0).
const THREE := "3--0---1"
const ALONE := "-------1"

var page: Page
var view: SubViewport
var picks: Array = []
var dones := 0
var renames := 0


func unmount() -> void:
	super()
	page = null


## The page over the whole screen; `safe` is the safe area, the whole screen where none is given.
func _open(size := SIZES[0], safe := Rect2()) -> void:
	picks = []
	dones = 0
	renames = 0
	var area := Rect2(Vector2.ZERO, size) if not safe.has_area() else safe
	var root := Control.new()
	root.size = size
	var paper := Parts.paper()
	paper.size = size
	root.add_child(paper)
	page = Page.new()
	page.picked.connect(func(color: int, hat: String, animal: String, face: String) -> void:
		picks.append([color, hat, animal, face]))
	page.done.connect(func() -> void: dones += 1)
	page.change_name.connect(func() -> void: renames += 1)
	root.add_child(page)
	view = await mount(root, size)
	page.size = size
	page.lay_out(area)
	await settle()


## The host says who this phone is; without names of animal and face they are the color's own and a smile.
func _tell(color: int, hat: String, heads: String, animal := "", face := "smile") -> void:
	page.tell(Message.looks(PlayerLook.new(color, hat, animal, face), heads))
	await _built_up()


## Lets the pictures that are built in steps get there.
func _built_up() -> void:
	await settle()
	while page.has_method("building") and page.building():
		page.build_frame()
	await settle()


func _part(node_name: String) -> Control:
	return page.find_child(node_name, true, false) as Control


func _names() -> Array[String]:
	var out: Array[String] = ["Toy", "Done", "ChangeName", "ToyName", "Sheet"]
	for sheet: String in SHEETS:
		out.append("Tab" + sheet)
		for i in SHEETS[sheet]:
			out.append("%s%d" % [sheet, i])
	return out


## False, with a failed check, while the page lacks its parts.
func _built() -> bool:
	var missing: Array[String] = []
	for node_name in _names():
		if _part(node_name) == null:
			missing.append(node_name)
	eq(missing, [] as Array[String], "parts missing")
	return missing.is_empty()


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = down
	view.push_input(event)


## A finger on the part's middle, down and up, once the page takes presses.
func _tap(node_name: String, wait := true) -> void:
	if wait:
		past_fresh(page)
	var at := _part(node_name).get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	await _built_up()


## The tiles that can be seen, by node name.
func _shown() -> Array[String]:
	var out: Array[String] = []
	for sheet: String in SHEETS:
		for i in SHEETS[sheet]:
			var cell := _part("%s%d" % [sheet, i])
			if cell != null and cell.is_visible_in_tree():
				out.append(str(cell.name))
	return out


func _sheet_names(sheet: String) -> Array[String]:
	var out: Array[String] = []
	for i in SHEETS[sheet]:
		out.append("%s%d" % [sheet, i])
	return out


func _ticked(sheet: String) -> Array[int]:
	var out: Array[int] = []
	for i in SHEETS[sheet]:
		if (_part("%s%d" % [sheet, i]).get_node("Tick") as Control).visible:
			out.append(i)
	return out


func _with_heads() -> Array[int]:
	var out: Array[int] = []
	for i in COLORS.size():
		if (_part("Color%d" % i).get_node("Head") as Control).visible:
			out.append(i)
	return out


## Whether the picture on this node is that head, at whatever size it was painted.
func _shows(node: Node, color: int, animal: String, face: String, hat: String) -> bool:
	var texture := (node as TextureRect).texture
	if texture == null:
		return false
	var want := HeadPicture.paint(Color(COLORS[color]), HeadLook.new(animal, face, hat), false,
		texture.get_width() / HeadPicture.SIDE)
	return texture.get_image().get_data() == want.get_image().get_data()


func _head_on(node_name: String) -> Node:
	return _part(node_name).get_node("Head")


func _icon_of(sheet: String) -> Node:
	return _part("Tab" + sheet).get_node("Icon")
