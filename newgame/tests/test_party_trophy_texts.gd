## The Trophy House's sentences are for readers of 6: at least 40 px of a 1080 high picture, at most 2 lines, whole and
## on the screen, on every size of screen.
extends "res://tests/sky_crown_case.gd"

const SCREENS: Array = [TV, TABLET, PHONE, SMALL]
## Px of a 1080 high picture.
const TEXT_LEAST_PX := 40.0
const HIGH_PX := 1080.0


# The seen label under `on` that says `words`.
func _saying(on: Node, words: String) -> Label:
	for node in on.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == words and label.is_visible_in_tree():
			return label
	return null


func _measure(on: Node, words: String, screen: Array) -> void:
	var view := Vector2(screen[0])
	var what := "\"%s\" at %s" % [words, screen[0]]
	var label := _saying(on, words)
	check(label != null, what + ": said")
	if label == null:
		return
	var px := label.get_theme_font_size("font_size")
	check(px >= floorf(TEXT_LEAST_PX * view.y / HIGH_PX), "%s: %d px" % [what, px])
	check(label.get_line_count() <= 2, "%s: %d lines" % [what, label.get_line_count()])
	eq(label.get_visible_line_count(), label.get_line_count(), what + ": every line shows")
	check(Rect2(Vector2.ZERO, view).encloses(label.get_global_rect()), "%s: on the screen %s" % [what, label.get_global_rect()])
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var wide := label.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		check(wide <= label.size.x + NEAR_PX, "%s: %.0f wide in %.0f" % [what, wide, label.size.x])


func test_the_goal_and_the_last_board_are_read_on_every_screen() -> void:
	for screen: Array in SCREENS:
		for row: Array in [[2, "Build the tallest trophy tower!"], [1, "Build up to the crown!"]]:
			await _to_goal(row[0], 5, screen)
			await _stand()
			_measure(page.goal, row[1], screen)
			unmount()
		await _to_board(2, 4, 5, screen)
		_measure(page.board, "Last game! Golden floor!", screen)
		unmount()


# The end of a party with these points and floors, its title up.
func _end_with(points: Array[int], screen: Array, floors: int, first_name: String) -> void:
	await _to_end(points, screen, floors)
	_party().player(1).name = first_name
	await _picture()
	await _stand()
	page.ending.set_process(false)
	page.ending.advance(3.0)
	await settle()


func test_the_end_titles_are_read_on_every_screen() -> void:
	for screen: Array in SCREENS:
		for row: Array in [[[3], "Great tower!", "Leo"], [[3, 1], "Leo wins the party!", "Leo"],
				[[3, 1], "WWWWWWWWWW wins the party!", "WWWWWWWWWW"], [[3, 3], "It's a tie!", "Leo"]]:
			var points: Array[int] = []
			points.assign(row[0])
			await _end_with(points, screen, 1, row[2])
			_measure(page.ending, row[1], screen)
			unmount()
