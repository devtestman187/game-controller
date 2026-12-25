## What lies behind Pause on the big screen: the covered page is not drawn anew, and the race counts 3-2-1 back in.
extends "res://tests/party_pause_case.gd"

const Ink := preload("res://tests/count_ink.gd")
const Readability := preload("res://tests/readability.gd")
const TownState := preload("res://tests/town_state.gd")
const COVERED_PICTURES := 60


func test_going_on_shows_3_2_1_large_over_the_race() -> void:
	await _to_card()
	await _to_driving()
	eq(_party().phase, Party.Phase.GAME, "game")
	check(not page.rally.count_chip.visible, "no count while driving")
	if not await _paused_by(Party.SCREEN):
		return
	check(not page.rally.count_chip.visible, "no count while paused")
	page.pause.keep.pressed.emit()
	for want: String in ["3", "2", "1"]:
		await _pictures(1)
		check(page.rally.count_chip.visible, "count shown")
		eq(page.rally.count_line.text, want, "number")
		# A fifth of the screen's height is large from across a room.
		var px := page.rally.count_line.get_theme_font_size("font_size")
		check(px >= 390 / 5, "large: %d px" % px)
		await _pictures(9)
	await _pictures(2)
	check(not page.rally.count_chip.visible, "gone when the race runs")


func test_a_pause_during_the_count_leaves_no_digit_standing() -> void:
	await _to_card()
	await _to_driving()
	if not await _paused_by(Party.SCREEN):
		return
	page.pause.keep.pressed.emit()
	await _pictures(1)
	check(page.rally.count_chip.visible, "counting")
	if not await _paused_by(Party.SCREEN):
		return
	check(not page.rally.count_chip.visible, "no digit under the second Pause")
	page.pause.keep.pressed.emit()
	await _pictures(1)
	check(page.rally.count_chip.visible, "counting again")
	eq(page.rally.count_line.text, "3", "from 3")


func test_the_count_reads_well_at_every_size() -> void:
	for screen: Array in SCREENS:
		await _to_card(screen)
		await _to_driving()
		if not await _paused_by(Party.SCREEN):
			return
		page.pause.keep.pressed.emit()
		await _pictures(1)
		var size: Vector2i = screen[0]
		var found: Dictionary = Readability.check(page.rally.count_chip, Vector2(size))
		eq(found.faults, [] as Array[String], "count at %s" % [screen[0]])
		eq(found.seen, 1, "one number")
		var area: Rect2 = screen[1]
		check(area.encloses(page.rally.count_chip.get_global_rect()), "inside the safe area")
		var middle := Ink.box(page.rally.count_line).get_center()
		check(middle.distance_to(Vector2(size) / 2.0) <= 2.0, "the number's ink at %s of %s" % [middle, size])
		unmount()


func test_a_go_still_up_is_unseen_under_the_count_after_a_pause() -> void:
	await _to_card()
	await _pictures(65)  # 30 for the card and 30 for the race's count: "Go!" is up.
	eq(page.rally.hud.count_chip.label.text, "Go!", "the race's own word")
	if not await _paused_by(Party.SCREEN):
		return
	page.pause.keep.pressed.emit()
	await _pictures(1)
	eq(page.rally.hud.count_chip.modulate.a, 0.0, "unseen under the other")
	await _pictures(35)
	eq(page.rally.hud.count_chip.modulate.a, 1.0, "seen again")


func test_the_covered_card_is_not_redrawn_and_is_up_to_date_when_it_closes() -> void:
	await _to_card()
	if not await _paused_by(Party.SCREEN):
		return
	_party().length = 7
	eq(await _redraws(page.card), 0, "redraws while covered")
	eq(_lines(page.card, "Game 1 of 7"), 0, "held while covered")
	page.pause.keep.pressed.emit()
	eq(_lines(page.card, "Game 1 of 7"), 1, "shown when Pause closes")


func test_the_covered_race_is_not_redrawn_and_counts_back_in_when_it_closes() -> void:
	await _to_card()
	await _to_driving()
	if not await _paused_by(Party.SCREEN):
		return
	eq(await _redraws(page.rally), 0, "redraws while covered")
	page.pause.keep.pressed.emit()
	# The 3-2-1 lasts 3 s, so it starts at "3", with no picture in between.
	eq(page.rally.count_line.text, "3", "shown when Pause closes")


func test_the_covered_results_are_not_redrawn_and_are_up_to_date_when_it_closes() -> void:
	await _to_card()
	await _to_phase(Party.Phase.RESULTS)
	if not await _paused_by(Party.SCREEN):
		return
	_party().player(1).name = "Mia"
	eq(await _redraws(page.results_page), 0, "redraws while covered")
	eq(_lines(page.results_page, "Mia"), 0, "held while covered")
	page.pause.keep.pressed.emit()
	eq(_lines(page.results_page, "Mia"), 1, "shown when Pause closes")


func test_the_covered_board_is_not_redrawn_and_is_up_to_date_when_it_closes() -> void:
	await _to_card()
	await _to_board()
	if not await _paused_by(Party.SCREEN):
		return
	TownState.run(page.town.view)
	var signs: Control = page.town.view.signs
	_party().player(1).name = "Mia"
	eq(await _redraws(page.board) + await _redraws(signs), 0, "redraws while covered")
	eq(_lines(signs, "Mia"), 0, "held while covered")
	page.pause.keep.pressed.emit()
	TownState.run(page.town.view)
	eq(_lines(signs, "Mia"), 1, "shown when Pause closes")


## How often anything on `under` is drawn anew over the covered pictures, each given its frame.
func _redraws(under: Control) -> int:
	var count: Array[int] = [0]
	var items: Array[Node] = under.find_children("*", "CanvasItem", true, false)
	items.append(under)
	for item: CanvasItem in items:
		item.draw.connect(func() -> void: count[0] += 1)
	for i in COVERED_PICTURES:
		page.host.picture(FRAME_MS)
		await tree.process_frame
	return count[0]


func _lines(under: Control, words: String) -> int:
	return under.find_children("*", "Label", true, false).filter(
		func(line: Label) -> bool: return line.text == words).size()
