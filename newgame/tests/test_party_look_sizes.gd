## The picking page's sizes on a small old phone, a large phone with its safe area, two tablets and a TV: tiles a
## child's finger hits, tab words no smaller than today's "Color", nothing clipped or over another thing.
extends "res://tests/look_page_case.gd"

## The screen and its safe area, in logical px.
const VIEWS: Array = [
	[Vector2i(667, 375), Rect2(0, 0, 667, 375)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1194, 834), Rect2(0, 0, 1194, 834)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## The smallest a finger's target may be, in logical px.
const FINGER_PX := 56.0
## The word "Color" on the page before the tabs, as a share of the safe height.
const WORD_SHARE := 0.07
## Ten of the widest letter: the longest name there is.
const WIDEST := "WWWWWWWWWW"


## The page in this view with the widest name and three colors taken, this sheet open.
func _view(at: Array, sheet: String) -> bool:
	var size: Vector2i = at[0]
	var safe: Rect2 = at[1]
	await _open(size, safe)
	await _tell(7, "party", "3--0---1", "bunny")
	page.show_name(WIDEST)
	if not _built():
		return false
	await _tap("Tab" + sheet)
	return true


## Every sheet in every view is opened once, and all its rules are read from it: the checks change nothing.
func test_every_sheet_is_large_clear_and_readable_in_every_view() -> void:
	for at: Array in VIEWS:
		for sheet: String in SHEETS:
			if not await _view(at, sheet):
				return
			_check_large_enough_for_a_finger(at, sheet)
			_check_nothing_overlaps_and_all_is_in_the_safe_area(at, sheet)
			_check_every_text_is_readable(at, sheet)
			if sheet == "Animal":
				_check_tab_words_are_as_large_as_color_was_and_on_their_tabs(at)
				_check_all_tiles_are_of_one_size_and_the_hats_too(at)
				_check_the_big_head_is_large_and_painted_as_large_as_it_shows(at)
			unmount()


func _check_large_enough_for_a_finger(at: Array, sheet: String) -> void:
	var want: Array[String] = _sheet_names(sheet)
	want.append_array(["TabColor", "TabAnimal", "TabFace", "TabHat", "Done", "ChangeName"])
	for node_name in want:
		var box := _part(node_name).size
		check(box.x >= FINGER_PX and box.y >= FINGER_PX, "%s at %s is %s" % [node_name, at[0], box])


func _check_tab_words_are_as_large_as_color_was_and_on_their_tabs(at: Array) -> void:
	var safe: Rect2 = at[1]
	for sheet: String in SHEETS:
		var tab := _part("Tab" + sheet)
		var word := tab.get_node("Word") as Label
		var px := word.get_theme_font_size("font_size")
		check(px >= int(safe.size.y * WORD_SHARE), "%s at %s: %d px" % [sheet, at[0], px])
		var need := word.get_theme_font("font").get_string_size(sheet, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var box := word.get_global_rect()
		check(need.x <= box.size.x + 0.5 and need.y <= box.size.y + 0.5, "%s at %s cut" % [sheet, at[0]])
		check(tab.get_global_rect().grow(0.5).encloses(box), "%s at %s: the word off its tab" % [sheet, at[0]])
		# The sides lean in, so the word needs paper left and right of it: a twelfth of the tab at least.
		check(need.x <= tab.size.x * 0.88, "%s at %s: the word fills its tab, %s of %s" % [sheet, at[0],
			need.x, tab.size.x])
		var picture := tab.get_node("Icon" if sheet != "Color" else "Disc") as Control
		check(tab.get_global_rect().grow(0.5).encloses(picture.get_global_rect()),
			"%s at %s: the picture off its tab" % [sheet, at[0]])
		check(not picture.get_global_rect().intersects(box), "%s at %s: the picture on the word" % [sheet, at[0]])
		check(picture.size.x >= safe.size.y * WORD_SHARE, "%s at %s: a small picture %s" % [sheet, at[0], picture.size])


func _check_nothing_overlaps_and_all_is_in_the_safe_area(at: Array, sheet: String) -> void:
	var safe: Rect2 = at[1]
	var names: Array[String] = _sheet_names(sheet)
	names.append_array(["ToyCard", "TabColor", "TabAnimal", "TabFace", "TabHat", "Done", "ChangeName"])
	for i in names.size():
		var box := _part(names[i]).get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s off %s: %s" % [names[i], at[0], box])
		for j in range(i + 1, names.size()):
			check(not box.intersects(_part(names[j]).get_global_rect()),
				"%s over %s at %s" % [names[i], names[j], at[0]])
	var paper := _part("Sheet").get_global_rect()
	for node_name in _sheet_names(sheet):
		check(paper.encloses(_part(node_name).get_global_rect()), "%s off its sheet at %s" % [node_name, at[0]])


func _check_all_tiles_are_of_one_size_and_the_hats_too(at: Array) -> void:
	var size := _part("Animal0").size
	for sheet: String in SHEETS:
		for node_name in _sheet_names(sheet):
			check(_part(node_name).size.is_equal_approx(size),
				"%s at %s: %s, not %s" % [node_name, at[0], _part(node_name).size, size])


func _check_every_text_is_readable(at: Array, sheet: String) -> void:
	var size: Vector2i = at[0]
	var got := Readability.check(page.get_parent(), Vector2(size))
	eq(got.faults, [] as Array[String], "%s at %s" % [sheet, size])
	# Four tab words, the name, "Change name" and "Done".
	eq(got.seen, 7, "texts at %s" % size)


func _check_the_big_head_is_large_and_painted_as_large_as_it_shows(at: Array) -> void:
	var safe: Rect2 = at[1]
	var toy := _part("Toy") as TextureRect
	# The approved picture's big head is about 240 of the page's 590 high.
	check(toy.size.x >= safe.size.y * 0.4,"a big head at %s: %s" % [at[0], toy.size])
	check(toy.texture.get_width() >= toy.size.x, "sharp at %s: %d" % [at[0], toy.texture.get_width()])
	check(_shows(toy, 7, "bunny", "smile", "party"), "the own bunny at %s" % [at[0]])
