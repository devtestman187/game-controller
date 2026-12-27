## The picking page with a remote, a pad or a keyboard: a frame a child can see on tabs and tiles, left, right, up and
## down reach everything, a tab opens on OK, and no focus is lost when a sheet changes.
extends "res://tests/look_page_case.gd"

## The narrowest focus frame a child sees from a sofa or a lap, in px of the smallest view here.
const FRAME_PX := 8


func _key(code: Key) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		view.push_input(event)
	await _built_up()


func _focused() -> String:
	var owner := view.gui_get_focus_owner()
	return "" if owner == null else str(owner.name)


## Presses the keys one by one and checks where the focus is after each.
func _walk(steps: Array) -> void:
	for step: Array in steps:
		var code: Key = step[0]
		await _key(code)
		eq(_focused(), step[1], "after %s" % OS.get_keycode_string(code))


## The page as it comes up for a remote; false while it lacks its parts.
func _opened(color := 0, heads := ALONE, hat := "none") -> bool:
	await _open()
	await _tell(color, hat, heads)
	if not _built():
		return false
	page.open()
	await _built_up()
	return true


func test_the_page_opens_with_the_focus_on_the_own_animal() -> void:
	if not await _opened(2):
		return
	# Color 2's own animal is the bunny, the third tile.
	eq(_focused(), "Animal2", "start")


func test_the_arrows_walk_the_tiles_and_stop_at_the_ends() -> void:
	if not await _opened():
		return
	await _walk([[KEY_RIGHT, "Animal1"], [KEY_RIGHT, "Animal2"], [KEY_RIGHT, "Animal3"], [KEY_RIGHT, "Animal3"],
		[KEY_DOWN, "Animal7"], [KEY_LEFT, "Animal6"], [KEY_UP, "Animal2"], [KEY_UP, "TabAnimal"],
		[KEY_UP, "TabAnimal"], [KEY_DOWN, "Animal0"], [KEY_DOWN, "Animal4"], [KEY_DOWN, "Done"],
		[KEY_LEFT, "ChangeName"], [KEY_RIGHT, "Done"], [KEY_UP, "Animal0"], [KEY_LEFT, "ChangeName"],
		[KEY_UP, "Animal0"]])


func test_the_tabs_are_walked_and_open_on_ok_with_the_focus_staying() -> void:
	if not await _opened(2):
		return
	await _walk([[KEY_UP, "TabAnimal"], [KEY_RIGHT, "TabFace"], [KEY_RIGHT, "TabHat"], [KEY_RIGHT, "TabHat"]])
	eq(_shown(), _sheet_names("Animal"), "a focused tab is not open yet")
	await _walk([[KEY_ENTER, "TabHat"]])
	eq(_shown(), _sheet_names("Hat"), "OK opens it")
	await _walk([[KEY_LEFT, "TabFace"], [KEY_ENTER, "TabFace"]])
	eq(_shown(), _sheet_names("Face"), "the faces")
	await _walk([[KEY_DOWN, "Face0"], [KEY_UP, "TabFace"], [KEY_LEFT, "TabAnimal"], [KEY_LEFT, "TabColor"],
		[KEY_ENTER, "TabColor"], [KEY_DOWN, "Color2"], [KEY_UP, "TabColor"], [KEY_LEFT, "ChangeName"]])


func test_ok_on_a_tile_picks_it_and_the_focus_stays() -> void:
	if not await _opened():
		return
	await _walk([[KEY_RIGHT, "Animal1"], [KEY_ENTER, "Animal1"]])
	eq(picks, [[0, "none", "cat", "smile"]], "OK picks")


## Six hats stand in rows of four and two.
func test_the_short_row_of_hats_is_reached_from_every_column() -> void:
	if not await _opened():
		return
	await _walk([[KEY_UP, "TabAnimal"], [KEY_RIGHT, "TabFace"], [KEY_RIGHT, "TabHat"], [KEY_ENTER, "TabHat"],
		[KEY_DOWN, "Hat0"], [KEY_RIGHT, "Hat1"], [KEY_RIGHT, "Hat2"], [KEY_RIGHT, "Hat3"], [KEY_DOWN, "Hat5"],
		[KEY_RIGHT, "Hat5"], [KEY_LEFT, "Hat4"], [KEY_LEFT, "ChangeName"]])


## Every place can be reached from every other by the arrows alone, on each sheet, with and without taken colors.
func test_the_arrows_reach_everything_from_everywhere() -> void:
	# The last one: only color 5, the player's own, is free.
	for heads: String in [ALONE, "3--0---1", "01234-05"]:
		if not await _opened(5 if heads == "01234-05" else 7, heads):
			return
		for sheet: String in SHEETS:
			await _tap("Tab" + sheet)
			var want := _live(sheet)
			for from: Control in want:
				var reached := _reached(from)
				for to: Control in want:
					check(reached.has(to), "%s: %s not reached from %s (%s)" % [sheet, to.name, from.name, heads])
		unmount()


func _live(sheet: String) -> Array[Control]:
	var out: Array[Control] = [_part("ChangeName"), _part("Done")]
	for tab: String in SHEETS:
		out.append(_part("Tab" + tab))
	for i in SHEETS[sheet]:
		var cell := _part("%s%d" % [sheet, i]) as Button
		if not cell.disabled:
			out.append(cell)
	return out


func _reached(from: Control) -> Array[Control]:
	var out: Array[Control] = [from]
	var at := 0
	while at < out.size():
		var here := out[at]
		for path: NodePath in [here.focus_neighbor_left, here.focus_neighbor_right, here.focus_neighbor_top,
				here.focus_neighbor_bottom]:
			var next := here.get_node(path) as Control
			if not out.has(next):
				check((next as Button).focus_mode == Control.FOCUS_ALL and next.is_visible_in_tree(),
					"%s leads to %s, which takes no focus" % [here.name, next.name])
				out.append(next)
		at += 1
	return out


func test_taken_colors_are_stepped_over() -> void:
	if not await _opened(7, "3--0---1"):
		return
	# Color 7's dino stands in the second row.
	await _walk([[KEY_UP, "Animal3"], [KEY_UP, "TabAnimal"], [KEY_LEFT, "TabColor"], [KEY_ENTER, "TabColor"], [KEY_DOWN, "Color7"],
		[KEY_LEFT, "Color6"], [KEY_LEFT, "Color5"], [KEY_LEFT, "Color4"], [KEY_LEFT, "ChangeName"]])


func test_a_focused_color_that_is_taken_hands_the_focus_to_the_own_one() -> void:
	if not await _opened(7):
		return
	await _walk([[KEY_UP, "Animal3"], [KEY_UP, "TabAnimal"], [KEY_LEFT, "TabColor"], [KEY_ENTER, "TabColor"],
		[KEY_DOWN, "Color7"], [KEY_LEFT, "Color6"]])
	await _tell(7, "none", "------21")
	eq(_focused(), "Color7", "red is gone")


func test_tabs_and_tiles_have_a_frame_a_child_can_see() -> void:
	if not await _opened():
		return
	for node_name: String in ["TabColor", "TabHat", "Animal3", "Done", "ChangeName"]:
		var frame := _part(node_name).get_theme_stylebox("focus") as StyleBoxFlat
		check(frame.border_color == Style.ACCENT and frame.border_width_left >= FRAME_PX, node_name + "'s frame")
