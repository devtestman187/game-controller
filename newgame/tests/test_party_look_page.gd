## Picking a toy, on one page for a child of six: the big head on its card, a folder with the tabs "Color", "Animal",
## "Face" and "Hat", "Change name" and "Done". It is told the host's looks and follows them.
extends "res://tests/look_page_case.gd"

## Ink on every sheet's paper is to be read: WCAG's ratio for text.
const LEAST_CONTRAST := 4.5


func test_the_only_words_are_the_four_tabs_change_name_and_done() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	var words: Array[String] = []
	for node in page.find_children("*", "Control", true, false):
		var text: Variant = node.get("text")
		if text is String and text != "" and (node as Control).is_visible_in_tree() and node.name != "ToyName":
			words.append(text)
	words.sort()
	eq(words, ["Animal", "Change name", "Color", "Done", "Face", "Hat"] as Array[String], "words")


func test_it_opens_on_the_animals() -> void:
	await _open()
	await _tell(7, "antenna", ALONE)
	if not _built():
		return
	eq(_shown(), _sheet_names("Animal"), "the tiles that show")


func test_a_tab_opens_its_sheet_and_open_starts_on_the_animals_again() -> void:
	await _open()
	await _tell(7, "antenna", ALONE)
	if not _built():
		return
	for sheet: String in ["Color", "Face", "Hat", "Animal", "Hat"]:
		await _tap("Tab" + sheet)
		eq(_shown(), _sheet_names(sheet), "after " + sheet)
	page.open()
	await _built_up()
	eq(_shown(), _sheet_names("Animal"), "a page opened again")


func test_the_open_tab_is_taller_than_the_others_and_reaches_the_sheet() -> void:
	await _open()
	await _tell(7, "antenna", ALONE)
	if not _built():
		return
	for open: String in ["Animal", "Hat"]:
		await _tap("Tab" + open)
		for sheet: String in SHEETS:
			var tab := _part("Tab" + sheet).get_global_rect()
			eq(is_equal_approx(tab.end.y, _part("Sheet").get_global_rect().position.y), true, sheet + " stands on it")
			if sheet != open:
				check(_part("Tab" + open).size.y > tab.size.y, "%s is taller than %s" % [open, sheet])


func test_the_four_sheets_have_their_own_papers_that_ink_is_read_on() -> void:
	await _open()
	await _tell(7, "antenna", ALONE)
	if not _built():
		return
	var papers: Array[String] = []
	for sheet: String in SHEETS:
		await _tap("Tab" + sheet)
		var box := _part("Sheet").get_theme_stylebox("panel") as StyleBoxFlat
		papers.append(box.bg_color.to_html(false))
		var on_tab: Color = _part("Tab" + sheet).get_node("TabPaper").get("fill")
		eq(on_tab, box.bg_color, sheet + "'s tab paper")
		var light := box.bg_color.srgb_to_linear().get_luminance()
		var ink := Style.INK.srgb_to_linear().get_luminance()
		check((light + 0.05) / (ink + 0.05) >= LEAST_CONTRAST, "ink on the %s sheet" % sheet)
	eq(papers, ["ffdaab", "d2eab6", "c1e1f7", "f6cddf"] as Array[String], "the picture's four papers")


func test_the_tiles_show_each_choice_on_the_own_head() -> void:
	await _open()
	await _tell(2, "bow", "--2-----", "bunny", "tongue")
	if not _built():
		return
	for i in ANIMALS.size():
		check(_shows(_head_on("Animal%d" % i), 2, ANIMALS[i], "smile", "none"), "animal %s" % ANIMALS[i])
	await _tap("TabFace")
	for i in FACES.size():
		check(_shows(_head_on("Face%d" % i), 2, "bunny", FACES[i], "none"), "face %s" % FACES[i])
	await _tap("TabHat")
	for i in HATS.size():
		check(_shows(_head_on("Hat%d" % i), 2, "bunny", "tongue", HATS[i]), "hat %s" % HATS[i])


func test_the_tabs_show_the_current_choices() -> void:
	await _open()
	await _tell(2, "bow", "--2-----", "bunny", "tongue")
	if not _built():
		return
	check(_shows(_icon_of("Animal"), 2, "bunny", "smile", "none"), "the animal")
	check(_shows(_icon_of("Face"), 2, "bunny", "tongue", "none"), "the face")
	check(_shows(_icon_of("Hat"), 2, "bunny", "tongue", "bow"), "the hat")
	var disc := _part("TabColor").get_node("Disc") as Panel
	eq((disc.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, Color(COLORS[2]), "the color")
	check(_shows(_part("Toy"), 2, "bunny", "tongue", "bow"), "the big head")


func test_the_chosen_tile_is_yellow_with_a_thick_frame_and_a_tick() -> void:
	await _open()
	await _tell(2, "bow", "--2-----", "bunny", "tongue")
	if not _built():
		return
	for pair: Array in [["Color", 2], ["Animal", 2], ["Face", 2], ["Hat", 2]]:
		var sheet: String = pair[0]
		await _tap("Tab" + sheet)
		eq(_ticked(sheet), [pair[1]] as Array[int], sheet + " ticks")
		var chosen := _part("%s%d" % [sheet, pair[1]]).get_theme_stylebox("normal") as StyleBoxFlat
		var other := _part(sheet + "4").get_theme_stylebox("normal") as StyleBoxFlat
		check(chosen.border_width_left >= other.border_width_left * 3, sheet + " has a thick frame")
		eq(chosen.bg_color, Color("ffe08a"), sheet + " is yellow")


func test_every_tap_changes_the_big_head_at_once_and_is_said() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	await _tap("Animal2")
	eq(picks, [[7, "antenna", "bunny", "smile"]], "an animal")
	check(_shows(_part("Toy"), 7, "bunny", "smile", "antenna"), "the bunny")
	await _tap("TabFace")
	await _tap("Face6")
	eq(picks.back(), [7, "antenna", "bunny", "cool"], "a face")
	check(_shows(_part("Toy"), 7, "bunny", "cool", "antenna"), "with glasses")
	await _tap("TabHat")
	await _tap("Hat4")
	eq(picks.back(), [7, "tuft", "bunny", "cool"], "a hat")
	await _tap("TabColor")
	await _tap("Color4")
	eq(picks.back(), [4, "tuft", "bunny", "cool"], "a color")
	eq(picks.size(), 4, "each said once")
	check(_shows(_part("Toy"), 4, "bunny", "cool", "tuft"), "the pink bunny")
	# The heads still hold color 7 for this player until the host answers.
	eq(_with_heads(), [0, 3] as Array[int], "the color just left is not another's")
	check(not (_part("Color7") as Button).disabled, "it can be taken back")


## A review found that the no-hat tile made the player a bear.
func test_picking_a_hat_never_changes_the_animal() -> void:
	await _open()
	await _tell(2, "bow", "--2-----", "bunny", "tongue")
	if not _built():
		return
	await _tap("TabHat")
	for i: int in [0, 1, 3, 5, 0]:
		await _tap("Hat%d" % i)
		eq(picks.back(), [2, HATS[i], "bunny", "tongue"], "hat " + HATS[i])
		check(_shows(_part("Toy"), 2, "bunny", "tongue", HATS[i]), "still the bunny with " + HATS[i])


func test_a_tap_on_a_taken_color_or_on_what_is_chosen_does_nothing() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	await _tap("Animal7")
	await _tap("TabColor")
	await _tap("Color0")
	await _tap("Color7")
	await _tap("TabHat")
	await _tap("Hat1")
	eq(picks, [], "no pick")


func test_taken_colors_are_faded_and_show_their_holders_head() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	if not _built():
		return
	await _tap("TabColor")
	eq(_with_heads(), [0, 3] as Array[int], "colors with a head")
	check(_shows(_head_on("Color0"), 0, "bear", "smile", "cap"), "blue's bear with a cap")
	check(_shows(_head_on("Color3"), 3, "dog", "smile", "none"), "teal's dog")
	for i in COLORS.size():
		var cell := _part("Color%d" % i) as Button
		var faded: bool = (cell.get_node("Swatch") as Control).modulate.a < 0.5
		eq(faded, i == 0 or i == 3, "color %d faded" % i)
		eq(cell.disabled, i == 0 or i == 3, "color %d off" % i)


func test_before_the_first_looks_the_seats_look_shows() -> void:
	await _open()
	page.show_look(PlayerLook.new(2, "bow", "lion", "star"))
	await _built_up()
	if not _built():
		return
	eq(_ticked("Animal"), [6] as Array[int], "animal")
	check(_shows(_part("Toy"), 2, "lion", "star", "bow"), "the head")
	await _tap("TabColor")
	eq(_ticked("Color"), [2] as Array[int], "color")
	eq(_with_heads(), [] as Array[int], "nothing taken")


func test_the_page_follows_the_host_each_time_it_is_told() -> void:
	await _open()
	await _tell(7, "antenna", THREE)
	await _tell(5, "party", "--2--5--", "frog", "wink")
	if not _built():
		return
	check(_shows(_part("Toy"), 5, "frog", "wink", "party"), "the head")
	eq(_ticked("Animal"), [4] as Array[int], "animal")
	await _tap("TabColor")
	eq(_ticked("Color"), [5] as Array[int], "color")
	eq(_with_heads(), [2] as Array[int], "taken")
	check(not (_part("Color0") as Button).disabled, "a freed color is live again")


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
	await _tap("Animal3", false)
	await _tap("TabHat", false)
	await _tap("Done", false)
	eq([picks.size(), dones, _shown()], [0, 0, _sheet_names("Animal")], "swallowed")
	check(page.swallows_back(), "Back too")
	# Half a second for the page and 0.3 s without a press.
	page.pass_time(0.6)
	await _tap("Done", false)
	eq(dones, 1, "taken after the wait")
	page.visible = false
	page.visible = true
	await _tap("Done", false)
	eq(dones, 1, "a page shown again waits again")
