## The picking page: one look, a big toy, 8 colors, 6 hats, "Done" and "Change name", for a child of six. It is told
## the host's looks and follows them; presses are real ones through the viewport.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/look_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Style := preload("res://scripts/style.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const Readability := preload("res://tests/readability.gd")

## The colors of the eight, by their place.
const COLORS: Array[String] = ["#3494f3", "#f58703", "#8124bd", "#1acfbe", "#c8499d", "#f6c924", "#f20000", "#2a8448"]
## The hats in the order of the message's digits.
const HATS: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "party"]
## Own color 7 with the antenna (digit 1); color 0 is taken by a cap (digit 3), color 3 by ears (digit 0).
const THREE := "3--0---1"
const ALONE := "-------1"
## The smallest side of a touch area on the small phone.
const TOUCH_PX := 60.0

var page: Page
var view: SubViewport
var picks: Array = []
var dones := 0
var renames := 0


func _open(size := SIZES[0]) -> void:
	picks = []
	dones = 0
	renames = 0
	var root := Control.new()
	root.size = size
	var paper := Parts.paper()
	paper.size = size
	root.add_child(paper)
	page = Page.new()
	page.picked.connect(func(color: int, hat: String, _animal: String, _face: String) -> void:
		picks.append([color, hat]))
	page.done.connect(func() -> void: dones += 1)
	page.change_name.connect(func() -> void: renames += 1)
	root.add_child(page)
	view = await mount(root, size)
	page.size = size
	page.lay_out(Rect2(Vector2.ZERO, size))
	await settle()


func _tell(color: int, hat: String, heads: String) -> void:
	page.tell(Message.looks(PlayerLook.new(color, hat), heads))
	await settle()


func _part(node_name: String) -> Control:
	return page.find_child(node_name, true, false) as Control


## False, with a failed check, while the page lacks its parts.
func _built() -> bool:
	var names: Array[String] = ["Toy", "Done", "ChangeName", "ColorWord", "HatWord"]
	for i in COLORS.size():
		names.append("Color%d" % i)
	for i in HATS.size():
		names.append("Hat%d" % i)
	var missing: Array[String] = []
	for node_name in names:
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
	await settle()


func _key(code: Key) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		view.push_input(event)
	await settle()


func _focused() -> String:
	var owner := view.gui_get_focus_owner()
	return "" if owner == null else str(owner.name)


func _ticked(prefix: String, count: int) -> Array[int]:
	var out: Array[int] = []
	for i in count:
		if (_part("%s%d" % [prefix, i]).get_node("Tick") as Control).visible:
			out.append(i)
	return out


func _with_heads() -> Array[int]:
	var out: Array[int] = []
	for i in COLORS.size():
		if (_part("Color%d" % i).get_node("Head") as Control).visible:
			out.append(i)
	return out


## Whether the picture on this node is that head, at whatever size it was painted.
func _shows(node: Node, color: int, hat: String, happy := false) -> bool:
	var texture := (node as TextureRect).texture
	if texture == null:
		return false
	var want := Face.paint(Color(COLORS[color]), hat, happy, texture.get_width() / Face.SIDE)
	return texture.get_image().get_data() == want.get_image().get_data()


func test_the_only_words_are_color_hat_change_name_and_done() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	var words: Array[String] = []
	for node in page.find_children("*", "Control", true, false):
		var text: Variant = node.get("text")
		if text is String and text != "" and (node as Control).is_visible_in_tree():
			words.append(text)
	words.sort()
	eq(words, ["Change name", "Color", "Done", "Hat"] as Array[String], "words")


func test_every_text_is_readable_with_nothing_and_with_three_taken() -> void:
	for size in SIZES:
		for heads: String in [ALONE, THREE]:
			await _open(size)
			await _tell(7, "antenna", heads)
			var got := Readability.check(page.get_parent(), Vector2(size))
			eq(got.faults, [] as Array[String], "faults at %s %s" % [size, heads])
			eq(got.seen, 4, "texts at %s" % size)
			unmount()


func test_nothing_overlaps_and_everything_is_on_the_screen() -> void:
	for size in SIZES:
		await _open(size)
		await _tell(7, "antenna", THREE)
		if not _built():
			return
		var parts: Array[Control] = [_part("Toy"), _part("Done"), _part("ChangeName"), _part("ColorWord"),
			_part("HatWord")]
		for i in COLORS.size():
			parts.append(_part("Color%d" % i))
		for i in HATS.size():
			parts.append(_part("Hat%d" % i))
		for i in parts.size():
			var box := parts[i].get_global_rect()
			check(Rect2(Vector2.ZERO, size).encloses(box), "%s off %s: %s" % [parts[i].name, size, box])
			for j in range(i + 1, parts.size()):
				check(not box.intersects(parts[j].get_global_rect()),
					"%s over %s at %s" % [parts[i].name, parts[j].name, size])
		unmount()


func test_touch_areas_are_at_least_60_px_on_the_small_phone() -> void:
	await _open(SIZES[0])
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	for node in page.find_children("*", "Button", true, false):
		var button := node as Button
		check(button.size.x >= TOUCH_PX and button.size.y >= TOUCH_PX, "%s is %s" % [button.name, button.size])


func test_the_big_toy_is_painted_at_least_as_large_as_it_shows() -> void:
	for size in SIZES:
		await _open(size)
		await _tell(7, "antenna", ALONE)
		if not _built():
			return
		var toy := _part("Toy") as TextureRect
		check(toy.size.x >= size.y * 0.5, "a big toy at %s: %s" % [size, toy.size])
		check(toy.texture.get_width() >= toy.size.x, "sharp at %s: %s for %s" % [size, toy.texture.get_width(), toy.size])
		# The face of the game, two eyes and a smile: the laughing one is for a win.
		check(_shows(toy, 7, "antenna"), "the green toy with the antenna at %s" % size)
		unmount()


func test_a_head_is_128_px_unless_a_larger_one_is_asked() -> void:
	eq(Face.paint(Color.RED, "cap").get_width(), 128, "as every page has it")
	eq(Face.paint(Color.RED, "cap", false, 3).get_width(), 384, "three times as large")
	var big := Face.paint(Color.RED, "cap", false, 3).get_image()
	# The head's middle is (64, 76) of 128; the pale skin's lower left is drawn there at either size.
	eq(big.get_pixel(90, 228), Face.paint(Color.RED, "cap").get_image().get_pixel(30, 76), "the same drawing")


func test_taken_colors_are_faded_and_show_their_holders_head() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	eq(_with_heads(), [0, 3] as Array[int], "colors with a head")
	check(_shows(_part("Color0").get_node("Head"), 0, "cap"), "blue with a cap")
	# No hat, and the looks name no animal: teal's own, the dog, which shows the cap for now.
	check(_shows(_part("Color3").get_node("Head"), 3, "cap"), "teal with no hat")
	for i in COLORS.size():
		var cell := _part("Color%d" % i) as Button
		var faded: bool = (cell.get_node("Swatch") as Control).modulate.a < 0.5
		eq(faded, i == 0 or i == 3, "color %d faded" % i)
		eq(cell.disabled, i == 0 or i == 3, "color %d off" % i)
	for i in HATS.size():
		check(not (_part("Hat%d" % i) as Button).disabled, "hats are never taken")


func test_the_own_color_and_hat_are_marked_by_a_tick_and_a_thick_frame() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	eq(_ticked("Color", 8), [7] as Array[int], "color ticks")
	eq(_ticked("Hat", 6), [1] as Array[int], "hat ticks")
	for pair: Array in [["Color7", "Color6"], ["Hat1", "Hat2"]]:
		var chosen := _part(pair[0]).get_theme_stylebox("normal") as StyleBoxFlat
		var other := _part(pair[1]).get_theme_stylebox("normal") as StyleBoxFlat
		check(chosen.border_width_left >= other.border_width_left * 3, "%s has a thick frame" % pair[0])
	check(_shows(_part("Hat3").get_node("Head"), 7, "cap"), "a hat is shown on the own color")


func test_before_the_first_looks_the_seats_look_shows() -> void:
	await _open()
	page.show_look(PlayerLook.new(2, "bow"))
	await settle()
	if not _built():
		return
	eq(_ticked("Color", 8), [2] as Array[int], "color")
	eq(_ticked("Hat", 6), [2] as Array[int], "hat")
	eq(_with_heads(), [] as Array[int], "nothing taken")
	check(_shows(_part("Toy"), 2, "bow"), "the toy")


func test_the_page_follows_the_host_each_time_it_is_told() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	await _tell(5, "party", "--2--5--")
	if not _built():
		return
	eq(_ticked("Color", 8), [5] as Array[int], "color")
	eq(_ticked("Hat", 6), [5] as Array[int], "hat")
	eq(_with_heads(), [2] as Array[int], "taken")
	check(not (_part("Color0") as Button).disabled, "a freed color is live again")
	check(_shows(_part("Toy"), 5, "party"), "the toy")


func test_a_tap_on_a_free_color_or_a_hat_picks_and_shows_at_once() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	await _tap("Color4")
	eq(picks, [[4, "antenna"]], "a color")
	eq(_ticked("Color", 8), [4] as Array[int], "color tick")
	check(_shows(_part("Toy"), 4, "antenna"), "the pink toy")
	# The heads still hold color 7 for this player until the host answers.
	eq(_with_heads(), [0, 3] as Array[int], "the color just left is not another's")
	check(not (_part("Color7") as Button).disabled, "it can be taken back")
	await _tap("Hat4")
	eq(picks, [[4, "antenna"], [4, "tuft"]], "a hat")
	eq(_ticked("Hat", 6), [4] as Array[int], "hat tick")
	check(_shows(_part("Toy"), 4, "tuft"), "the toy with the tuft")


func test_a_tap_on_a_taken_color_or_on_what_is_chosen_does_nothing() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	await _tap("Color0")
	await _tap("Color7")
	await _tap("Hat1")
	eq(picks, [], "no pick")
	eq(_ticked("Color", 8), [7] as Array[int], "color stays")


func test_done_and_change_name_say_so() -> void:
	await _open()
	await _tell(7, "antenna", ALONE)
	if not _built():
		return
	await _tap("Done")
	eq([dones, renames], [1, 0], "done")
	await _tap("ChangeName")
	eq([dones, renames], [1, 1], "change name")


func test_a_page_that_has_just_come_up_takes_no_press() -> void:
	await _open()
	await _tell(7, "antenna", ALONE)
	if not _built():
		return
	await _tap("Color4", false)
	await _tap("Done", false)
	eq([picks.size(), dones], [0, 0], "swallowed")
	check(page.swallows_back(), "Back too")
	# Half a second for the page and 0.3 s without a press.
	page.pass_time(0.6)
	await _tap("Done", false)
	eq(dones, 1, "taken after the wait")
	page.visible = false
	page.visible = true
	await _tap("Done", false)
	eq(dones, 1, "a page shown again waits again")


func test_a_remote_starts_on_the_own_color_and_steps_over_taken_ones() -> void:
	await _open(SIZES[2])
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	page.open()
	await settle()
	eq(_focused(), "Color7", "start")
	for want: String in ["Color6", "Color5", "Color4", "Color2", "Color1", "Color1"]:
		await _key(KEY_LEFT)
		eq(_focused(), want, "left")
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	eq(_focused(), "Color4", "right over the taken one")
	await _key(KEY_ENTER)
	eq(picks, [[4, "antenna"]], "OK picks")
	for step: Array in [[KEY_DOWN, "Hat1"], [KEY_RIGHT, "Hat2"], [KEY_DOWN, "Done"], [KEY_UP, "Hat1"],
			[KEY_UP, "Color4"], [KEY_UP, "ChangeName"], [KEY_DOWN, "Color4"]]:
		await _key(step[0])
		eq(_focused(), step[1], "after %s" % OS.get_keycode_string(step[0]))
	var focus := _part("Color4").get_theme_stylebox("focus") as StyleBoxFlat
	check(focus.border_color == Style.ACCENT and focus.border_width_left >= 8, "a frame a child can see")


func test_a_focused_color_that_is_taken_hands_the_focus_to_the_own_one() -> void:
	await _open()
	await _tell(7, "antenna", ALONE)
	if not _built():
		return
	page.open()
	await _key(KEY_LEFT)
	eq(_focused(), "Color6", "on red")
	await _tell(7, "antenna", "------21")
	eq(_focused(), "Color7", "red is gone")
