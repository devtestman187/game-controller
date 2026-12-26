## The big crown hangs in the sky until the end: on the board between games and in the moment, for two or more players
## in free sky over nothing; alone at its fixed height over its gold line. The towers stay the main thing.
extends "res://tests/sky_crown_case.gd"

const HouseGoalLine := preload("res://scripts/house/house_goal_line.gd")
const HouseEndShow := preload("res://scripts/house/house_end_show.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")

## Eight floors of 2 stars (4 parts of 0.656) over the foundation and under the roof, by hand: 1.846 + 32 * 0.656.
const LINE_OF_7 := 22.838
## Four floors of them: 1.846 + 16 * 0.656.
const LINE_OF_3 := 12.342
## Name text, px of a 1080 high screen.
const TEXT_LEAST_PX := 40.0


func _check_board(screen: Array, players: int, played: int, games: int) -> void:
	await _to_board(players, played, games, screen)
	var what := "board %s, %d players after %d of %d" % [screen[0], players, played, games]
	var taken := _solids()
	taken.merge(_controls(page.board, ["NextCard", "Next", "PauseBoard"]))
	_check_sky_crown(screen, what, taken)
	check(HouseGoalLine.height_in(page.town.view.get_node("Built")) == 0.0, what + ": no gold line")
	var kept := _house_px()
	page.town.view.show_crown(false)
	var bare := _house_px()
	check(kept >= TOWERS_KEPT * bare, "%s: the tower is %.0f px, %.0f without the crown" % [what, kept, bare])
	unmount()


func test_the_board_on_a_tv_has_the_crown_after_each_game_and_the_last_floors() -> void:
	await _check_board(TV, 2, 1, 5)
	await _check_board(TV, 4, 4, 5)
	await _check_board(TV, 8, 6, 7)


func test_the_board_on_a_phone_and_a_tablet_has_the_crown() -> void:
	await _check_board(PHONE, 2, 1, 5)
	await _check_board(PHONE, 4, 6, 7)
	await _check_board(TABLET, 4, 4, 5)


func test_full_towers_of_seven_games_leave_room_for_the_crown() -> void:
	await _check_board(TV, 4, 6, 7)
	await _check_board(TV, 8, 6, 7)


func _check_moment(screen: Array, players: int, played: int, games: int) -> void:
	await _to_moment(players, played, games, screen)
	var reached := 0
	# The whole row before the camera's way (0 s, 3.6 s), close to the winner (5 s) and home again (8 s).
	for at_ms: int in [0, 1000, 2000, 5000, 6500, 7600]:
		await _picture_of(at_ms - reached)
		reached = at_ms
		var what := "moment %s, %d players after %d of %d at %d" % [screen[0], players, played, games, at_ms]
		var taken := _controls(page.reward, ["WonCard", "GoOn", "PauseReward"])
		for node in page.town.view.get_node("Over").get_parent().find_children("Plus*", "Label", true, false):
			var label := node as Label
			if label.is_visible_in_tree():
				taken[String(label.name) + str(label.get_instance_id())] = label.get_global_transform() \
					* Rect2(Vector2.ZERO, label.size)
		taken.merge(_solids())
		var row: bool = at_ms <= 2000
		if row:
			_check_sky_crown(screen, what, taken)
		elif _crown().visible:
			eq(_covered(taken), [] as Array[String], what + ": covered")
	unmount()


func _picture_of(ms: int) -> void:
	page.host.picture(ms)
	await settle()


func test_the_moment_has_the_crown_over_the_row_and_on_nothing() -> void:
	await _check_moment(TV, 2, 1, 5)
	await _check_moment(TV, 4, 4, 5)
	await _check_moment(PHONE, 4, 1, 5)


func test_the_moment_of_the_last_game_has_the_crown() -> void:
	await _check_moment(TV, 3, 3, 3)


func test_several_players_have_no_line_after_the_last_game() -> void:
	await _to_moment(3, 3, 3, TV)
	var built: Node3D = page.town.view.get_node("Built")
	eq(HouseGoalLine.height_in(built), 0.0, "no gold line")
	check(page.town.view.crown_under > 0.0, "the crown hangs under the words")
	unmount()


func test_the_crown_does_not_jump_from_the_moment_to_the_board() -> void:
	await _to_moment(4, 4, 5, TV)
	var before := _gold_box()
	await _picture_of(8000)
	await _stand()
	check(page.board != null, "the board")
	var after := _gold_box()
	check(before.position.distance_to(after.position) <= NEAR_PX and absf(before.size.y - after.size.y) <= NEAR_PX,
		"moment %s, board %s" % [before, after])
	unmount()


## Skipped while the crown is away for the close view, or just shrinking: the board has it whole, where the row had it.
func test_a_skipped_moment_gives_the_crown_back() -> void:
	for players: int in [1, 3, 4]:
		for ms: int in [3900, 5000]:
			await _to_moment(players, players, 5, TV)
			var before := _gold_box()
			await _picture_of(ms)
			var away := _gold_box().size.y if _crown().visible else 0.0
			_party().next_step()
			await _picture()
			await _stand()
			var what := "%d players, skipped at %d ms (crown %.0f px)" % [players, ms, away]
			eq(_party().phase, Party.Phase.BOARD, what)
			check(_crown().visible, what + ": a crown")
			var after := _gold_box()
			check(before.position.distance_to(after.position) <= NEAR_PX and absf(before.size.y - after.size.y) <= NEAR_PX,
				"%s: moment %s, board %s" % [what, before, after])
			print("MEASURE skip %s" % what)
			unmount()


## A turned phone moves its insets while the crown is away for the close view: the moment's end must not put back the
## crown as it hung for the old picture.
func test_new_insets_during_the_moment_keep_the_new_hang() -> void:
	for players: int in [3, 4]:
		await _to_moment(players, players, 5, TV)
		await _picture_of(5000)
		page.safe = Rect2(150, 0, 1620, 1080)
		page.resized.emit()
		await settle()
		await _picture()
		await _stand()
		await _picture_of(7999 - _party().reward_ms)
		eq(_party().phase, Party.Phase.REWARD, "%d players: the moment" % players)
		var shown := _crown().transform
		# Hung anew, as the row's camera wants it now.
		page.town.view.show_crown(true)
		check(shown.is_equal_approx(_crown().transform), "%d players: the crown is at %s, the row wants %s"
			% [players, shown, _crown().transform])
		unmount()


# Alone: the crown's foot at `want`, the line there, the name readable.
func _check_alone(screen: Array, line: float, want: float, what: String) -> void:
	var view := Vector2(screen[0])
	var built: Node3D = page.town.view.get_node("Built")
	check(absf(HouseGoalLine.height_in(built) - line) < 0.01,
		"%s: line at %f, want %f" % [what, HouseGoalLine.height_in(built), line])
	var crown := _crown()
	check(crown != null and crown.visible, what + ": a crown")
	if crown == null:
		return
	var foot := crown.position.y - 0.2 * 3.2 * crown.scale.x
	check(absf(foot - want) < 0.01, "%s: the crown's foot at %f, want %f" % [what, foot, want])
	check(Rect2(Vector2.ZERO, view).encloses(_gold_box()), "%s: whole, %s" % [what, _gold_box()])
	var name_line := page.town.view.writing_of(0).get_node("Name") as Label
	var px := name_line.get_theme_font_size("font_size")
	check(px >= floorf(TEXT_LEAST_PX * view.y / 1080.0), "%s: the name is %d px" % [what, px])
	eq(_covered(_solids()), [] as Array[String], what + ": covered")


func test_alone_the_board_holds_house_line_and_crown() -> void:
	for screen: Array in [TV, PHONE]:
		# The crown's foot: at the line, or just over the toy (4.2 and a gap of 0.3) where the tower and its two pale
		# floors (1.968 each) before the last game would reach past it. Floors of 3 stars are 3.28: after 2 games the
		# tower with them is 12.342, after 6 it is 25.462.
		for row: Array in [[1, 3, LINE_OF_3, LINE_OF_3], [2, 3, LINE_OF_3, 16.842], [1, 7, LINE_OF_7, LINE_OF_7],
				[6, 7, LINE_OF_7, 29.962]]:
			await _to_board(1, row[0], row[1], screen)
			_check_alone(screen, row[2], row[3], "alone board %s after %d of %d" % [screen[0], row[0], row[1]])
			unmount()


func test_alone_the_moment_row_holds_the_crown_and_line() -> void:
	for screen: Array in [TV, PHONE]:
		await _to_moment(1, 1, 3, screen)
		_check_alone(screen, LINE_OF_3, LINE_OF_3, "alone moment %s" % [screen[0]])
		unmount()


## The moment after the last game keeps line and crown at the height to build up to. The tower: 1.846 and 0.656 a
## part, a floor of 1 star 3 parts, of 2 stars 4, of 3 stars 5; the last game counts double, two floors of 3 stars. The
## crown's foot is 4.5 (a toy and the gap) over the tower, or on the line where that is higher. Each row: games, the
## earlier games' stars, the line, the foot.
const LAST_MOMENTS: Array = [
	# 3 + 3 and 10 parts are the line's 16: the tower reaches it.
	[3, [1, 1], LINE_OF_3, 16.842],
	# 5 + 5 and 10 parts: 14.966, past the line.
	[3, [3, 3], LINE_OF_3, 19.466],
	# Six of 3 parts and 10: 20.214, short of the line.
	[7, [1, 1, 1, 1, 1, 1], LINE_OF_7, 24.714],
	# 22 parts and 10 are the line's 32: the tower reaches it.
	[7, [3, 2, 2, 1, 1, 1], LINE_OF_7, 27.338],
]


func test_alone_the_last_games_moment_keeps_the_crown_and_line() -> void:
	for screen: Array in [TV, PHONE]:
		for row: Array in LAST_MOMENTS:
			earlier_stars.assign(row[1])
			await _to_moment(1, row[0], row[0], screen)
			var what := "alone last moment %s of %d, stars %s" % [screen[0], row[0], row[1]]
			_check_alone(screen, row[2], row[3], what)
			# A hair before the end: the camera is home and the moment not yet over.
			await _picture_of(7999 - _party().reward_ms)
			eq(_party().phase, Party.Phase.REWARD, what + ", home again")
			_check_alone(screen, row[2], row[3], what + ", home again")
			unmount()


func test_one_phone_with_a_big_screen_is_told_to_build_up_to_the_crown() -> void:
	await _to_goal(1, 3, TV)
	await _stand()
	eq((page.goal.find_child("Title", true, false) as Label).text, "Build up to the crown!", "words")
	var built: Node3D = page.town.view.get_node("Built")
	check(absf(HouseGoalLine.height_in(built) - LINE_OF_3) < 0.01, "line %f" % HouseGoalLine.height_in(built))
	unmount()
	await _to_goal(2, 3, TV)
	await _stand()
	eq((page.goal.find_child("Title", true, false) as Label).text, "Build the tallest trophy tower!", "two players")
	unmount()


func test_alone_ended_before_any_floor_says_nothing() -> void:
	await _to_goal(1, 3, TV)
	_party().skip()
	await _picture()
	_party().end_party()
	await _picture()
	await _stand()
	page.ending.set_process(false)
	page.ending.advance(3.0)
	eq(_words("Title"), "", "no words over an empty house")
	unmount()


# "Play again" and "New party": whoever asks for the crown last has it, whatever order the pages close in. Three floors
# of 1 star are as high as the goal page's three pale floors, so the next page's camera is the one already aimed.
func _leave_the_end(players: int, button: String) -> void:
	await _to_goal(players, 3, TV)
	_party().skip()
	await _picture()
	for player in _party().players:
		player.entries.clear()
		for game in 3:
			player.entries.append(Entry.of("", 1))
	_party().end_party()
	await _picture()
	await _stand()
	page.ending.set_process(false)
	page.ending.advance(3.0)
	(page.ending.find_child(button, true, false) as Button).pressed.emit()
	await _picture()
	check(page.ending == null, "the end is left")
	await _stand()
	await _picture()
	await _stand()
	var crown := _crown()
	check(crown != null and crown.visible, "%s, %d players: the crown is back" % [button, players])
	unmount()


func test_the_crown_is_there_after_play_again() -> void:
	await _leave_the_end(2, "Again")
	await _leave_the_end(8, "Again")


func test_the_crown_is_there_after_new_party() -> void:
	await _leave_the_end(2, "NewParty")
	await _leave_the_end(8, "NewParty")


# The order the pages close in, alone: the next page has asked for the sky crown before the end's show leaves. With the
# camera already where it belongs no later step would bring the crown back.
func test_the_end_show_leaves_a_crown_somebody_has_asked_for() -> void:
	await _to_goal(2, 3, TV)
	_party().skip()
	await _picture()
	_party().end_party()
	await _picture()
	await _stand()
	var town := page.town.view
	var show := HouseEndShow.new()
	town.add_child(show)
	show.setup(town, TownGate.lots_of(_party()), [] as Array[int], -1.0, [] as Array[Rect2])
	town.show_crown(true)
	show.leave()
	check(_crown().visible, "asked for: it stays")
	town.show_crown(false)
	show.setup(town, TownGate.lots_of(_party()), [] as Array[int], -1.0, [] as Array[Rect2])
	show.leave()
	check(not _crown().visible, "nobody asks: it goes")
	unmount()
