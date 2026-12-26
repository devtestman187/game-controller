## The big screen's page of a Shape Race: the boards, the 3-2-1, the clock, the counts and heads, at the TV's and the
## tablet's size. It only looks at the match.
extends "res://tests/shape_page_case.gd"

const Heads := preload("res://scripts/party/screens/player_heads.gd")
const BigView := preload("res://scripts/shape/shape_big_view.gd")
const Readability := preload("res://tests/readability.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")


func test_two_boards_show_their_words_counts_clock_and_heads() -> void:
	await open([0, 1, 0, 1])
	var of_match := start()
	if of_match == null:
		return
	picture()
	var total := of_match.boards[0].lies.size()
	eq([shown_text("Word0"), shown_text("Word1")], ["Left", "Right"], "the sides")
	eq([shown_text("Count0"), shown_text("Count1")], ["0/%d" % total, "0/%d" % total], "the counts")
	# 120 s is the party's "Puzzle time" at first.
	eq(shown_text("Time"), "2:00", "the clock")
	eq([heads_of(0), heads_of(1)], [2, 2], "heads over each board")


func heads_of(side: int) -> int:
	return named("Side%d" % side).find_children("Head*", "TextureRect", true, false).filter(
		func(head: TextureRect) -> bool: return head.is_visible_in_tree()).size()


func test_one_board_has_no_side_word() -> void:
	await open([0, 0], TV, false, true)
	if start() == null:
		return
	picture()
	check(page.find_child("Word1", true, false) == null, "no second board's words")
	eq(shown_text("Word0"), "", "no side word")
	eq(heads_of(0), 2, "both heads")


func test_the_counts_follow_the_placed_pieces() -> void:
	await open([0, 1])
	var of_match := start()
	if of_match == null:
		return
	fill(0, 2)
	picture()
	var total := of_match.boards[0].lies.size()
	eq([shown_text("Count0"), shown_text("Count1")], ["2/%d" % total, "0/%d" % total], "the counts")


func test_the_count_of_three_stands_in_the_middle_of_the_screen() -> void:
	await open([0, 1])
	if start() == null:
		return
	picture()
	var count := named("CountNumber") as Label
	eq(shown_text("CountNumber"), "3", "the first number")
	if count == null:
		return
	var middle := (count.get_parent() as Control).get_global_rect().get_center()
	check(middle.distance_to(Vector2(960, 540)) <= 1.0, "in the middle: %s" % middle)
	# 2500 of the 3000 ms have passed: the last number.
	pictures(25, 100)
	eq(shown_text("CountNumber"), "1", "the last number")
	pictures(6, 100)
	eq(shown_text("CountNumber"), "", "gone")


func test_an_away_player_has_a_gray_head_on_their_side() -> void:
	await open([0, 1, 0, 1])
	if start() == null:
		return
	var party := host.party_host.party
	party.player(3).here = false
	shape.gone(3)
	picture()
	var head := named("Side0").find_child("Head1", true, false) as TextureRect
	if head == null:
		check(false, "the second head of the left side")
		return
	eq(head.texture, Heads.for_look(party.player(3).look, true), "gray")
	var other := named("Side1").find_child("Head0", true, false) as TextureRect
	eq(other.texture if other != null else null, Heads.for_look(party.player(2).look), "in color")


func test_getting_ready_shows_empty_plates_and_no_words() -> void:
	await open([0, 1])
	check(shape.start(host.party_host.party.players, 5), "started")
	# The search has not been taken: no step of the game.
	for i in 80:
		host.stepped.emit()
	await settle()
	eq(shape.game_match, null, "no match yet")
	eq(words(), [] as Array[String], "no words")
	var meshes := page.find_children("*", "MeshInstance3D", true, false).filter(
		func(node: MeshInstance3D) -> bool: return node.is_visible_in_tree() and node.mesh != null)
	# A plate and a tray for each of the two boards, and nothing else.
	eq(meshes.size(), 4, "plates")


func test_no_word_is_under_the_floor_clipped_or_over_a_board() -> void:
	for row: Array in [[TV, [0, 1, 0, 1], false], [TABLET, [0, 1, 0, 1], false], [TV, [0, 1, 1, 1], false],
			[TABLET, [1, 0, 0, 0], false], [TV, [0, 0, 0, 0], true], [TABLET, [0, 0, 0, 0], true]]:
		var size: Vector2i = row[0]
		await open(row[1], size, true, row[2])
		if start() == null:
			return
		play()
		fill(0, 2)
		picture()
		await settle()
		var what := "%s %s" % [size, row[1]]
		var got := Readability.check(page, Vector2(size))
		eq(got.faults, [] as Array[String], what)
		# Words: the clock, a count a board, two side words, and Pause.
		var one_team: bool = row[2]
		eq(got.seen, 3 if one_team else 6, what + ": texts seen")
		_check_clear(what)
		unmount()


## No card, clock or button over a board or a tray, or over one another.
func _check_clear(what: String) -> void:
	var cards: Array[Control] = [named("Clock") as Control, page.corner]
	for side in shape.layout.boards.size():
		cards.append(named("Side%d" % side) as Control)
	for i in cards.size():
		var rect := cards[i].get_global_rect()
		for plate: Rect2 in shape.layout.boards + shape.layout.shelves:
			check(not rect.intersects(plate), "%s: %s over a board: %s, %s" % [what, cards[i].name, rect, plate])
		for k in range(i + 1, cards.size()):
			check(not rect.intersects(cards[k].get_global_rect()),
				"%s: %s over %s" % [what, cards[i].name, cards[k].name])


func test_the_page_changes_nothing_in_the_match() -> void:
	await open([0, 1, 0, 1])
	var of_match := start()
	if of_match == null:
		return
	play()
	var before := _state(of_match)
	for i in 10:
		host.passed_s = 0.1
		host.stepped.emit()
	eq(_state(of_match), before, "the match")


func _state(of_match: Match) -> Array:
	var out: Array = [of_match.phase, of_match.time_left_s]
	for board in of_match.boards:
		out.append(board.lies.map(func(lie: Lie) -> Array: return [lie.pos, lie.angle_deg, lie.state]))
	return out


func test_covered_nothing_moves_and_uncovered_it_shows_at_once() -> void:
	await open([0, 1])
	var of_match := start()
	if of_match == null:
		return
	play()
	page.covered = true
	var toy := page.ahead.view.hands[0].toy
	var at := toy.spot()
	of_match.hand_of(0).pointer += Vector2(5, 0)
	fill(0, 1)
	picture(100)
	eq(toy.spot(), at, "the toy stands")
	eq(shown_text("Count0"), "0/%d" % of_match.boards[0].lies.size(), "the count stands")
	page.covered = false
	check(toy.spot() != at, "moved")
	eq(shown_text("Count0"), "1/%d" % of_match.boards[0].lies.size(), "counted")


## The lit target pulses with the page's time: one stalled picture of 5 s counts as the longest step, 0.1 s.
func test_a_stalled_picture_counts_as_one_short_step() -> void:
	await open([0, 1])
	var of_match := start()
	if of_match == null:
		return
	play()
	pictures(1)
	var marks := page.ahead.view.marks[0]
	var time_before: float = marks.get("_time_s")
	of_match.hand_of(0).hint_slot = 0
	host.passed_s = 5.0
	host.stepped.emit()
	var want := Marks.hint_transform(of_match.boards[0], 0, time_before + Constants.MAX_STEP_S)
	check(marks.lit[0].transform.is_equal_approx(want), "one short step: %s, want %s" % [marks.lit[0].transform, want])


func test_a_finger_has_a_pause_button_and_a_tv_has_none() -> void:
	await open([0, 1], TV, true)
	var asked := [0]
	page.pause.connect(func() -> void: asked[0] += 1)
	check(page.corner.is_visible_in_tree(), "there for a finger")
	page.corner.pressed.emit()
	eq(asked[0], 1, "it asks")
	page.covered = true
	check(not page.corner.is_visible_in_tree(), "gone under Pause")
	unmount()
	await open([0, 1], TV, false)
	check(not page.corner.is_visible_in_tree(), "none on a TV")


func test_a_second_round_shows_nothing_of_the_first() -> void:
	await open([0, 1])
	var of_match := start(5)
	if of_match == null:
		return
	play()
	fill(0, 3)
	picture()
	shape.stop()
	var next := start(8)
	if next == null:
		return
	picture()
	eq(shown_text("Count0"), "0/%d" % next.boards[0].lies.size(), "counted anew")
	eq(shown_text("Time"), "2:00", "a full clock")
	eq(shown_text("CountNumber"), "3", "counted in again")
	eq(page.get_children().filter(func(node: Node) -> bool:
		return node.get_script() == BigView and not node.is_queued_for_deletion()).size(), 1, "one picture")


## Placing them makes fonts and boxes anew: not in every picture of the wait.
func test_while_it_waits_the_words_are_placed_once_for_each_layout() -> void:
	await open([0, 1])
	pictures(MOST_STEPS)
	check(page.places_made <= 3, "placed %d times" % page.places_made)
	var before := page.places_made
	page.lay_out(Rect2(40, 20, 1840, 1040))
	eq(page.places_made, before + 1, "a new area places them")


func test_a_hand_whose_phone_is_gone_is_shown_gray_and_stays() -> void:
	await open([0, 1, 0, 1])
	var of_match := start()
	if of_match == null:
		return
	play()
	shape.gone(2)
	picture(100)
	var look := page.ahead.view.hands[1]
	check(of_match.hand_of(1).away and look.visible, "away and seen")
	var ring := look.toy.ring_color()
	check(is_equal_approx(ring.r, ring.g) and is_equal_approx(ring.g, ring.b), "a gray ring")
