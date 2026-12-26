## The big screen's page after a game, through the real shell and a real race: the finished houses, built during the
## results where nothing is drawn, with who won at the top, ended by "Go on" or by time into the same picture.
extends "res://tests/reward_town_case.gd"

const Paint := preload("res://scripts/house/house_paint.gd")

## The least a headline's text may be, in px of a 1080 high screen; players are as young as 6.
const TEXT_LEAST_PX := 40
## Past the camera's arrival at the winner, when the headline is up.
const HEADLINE_MS := 5000


func _lawn_alpha(on: Control) -> float:
	var lawn := on.get_node("Lawn") as ColorRect
	return lawn.modulate.a if lawn.is_visible_in_tree() else 0.0


func _crown_shown() -> bool:
	var crown := _view().get_node_or_null("Built/Surroundings/Crown") as Node3D
	return crown != null and crown.visible


func test_the_lobby_hangs_the_crown() -> void:
	NetSavedJson.remove(run_path("party_reward_town.json"))
	await _mount()
	_party().join(1, 1)
	_party().player(1).name = "Ava"
	page.lobby.refresh()
	await _prepare()
	check(_crown_shown(), "crown in the lobby")


func test_the_board_hangs_no_crown() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	await _click(page.reward.go_on)
	await _prepare()
	check(_view().get_node_or_null("Built/Surroundings/Crown") != null, "the crown's node is there")
	check(not _crown_shown(), "no crown between games")


func test_during_results_the_houses_are_built_where_nothing_is_drawn() -> void:
	if not await _to_results():
		return
	var view := _view()
	check(view != null, "the town of houses")
	if view == null:
		return
	var over := view.get_parent() as SubViewport
	check(over != null, "the town stands in its own viewport")
	if over == null:
		return
	eq(over.render_target_update_mode, SubViewport.UPDATE_DISABLED, "never drawn")
	check(over.own_world_3d, "its light stays out of the race's world")
	await _prepare()
	eq(view.ahead.left(), 0, "all built")
	check(view.house_of(0) != null and view.house_of(1) != null, "a house for each player")


func test_the_page_shows_the_houses_with_who_won_at_the_top_and_go_on_focused() -> void:
	if not await _to_reward():
		return
	eq(page.reward.go_on.text, "Go on", "the button")
	eq(page.get_viewport().gui_get_focus_owner(), page.reward.go_on, "focus")
	eq(_lawn_alpha(page.reward), 0.0, "the town is seen at once")
	check(not (page.get_node("Paper") as ColorRect).visible, "no paper over it")
	await _picture(HEADLINE_MS)
	var words := _words()
	check(words != null and words.is_visible_in_tree(), "the headline")
	eq(_said(words), "WWWWWWWWWW won a trophy!", "who won")
	if words == null:
		return
	var rect := words.get_global_rect()
	check(rect.end.y < 1080 * 0.25, "in the top quarter: %s" % rect)
	check(rect.position.x >= 0.0 and rect.end.x <= 1920.0, "not cut: %s" % rect)
	check(not rect.intersects(page.reward.corner.get_global_rect()), "beside Pause: %s" % rect)
	check(words.get_theme_font_size("font_size") >= TEXT_LEAST_PX, "readable")


## A Shape Race both players finished together: two winners.
func _together() -> Result:
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.puzzle = "house"
	result.places = [1, 2] as Array[int]
	result.teams = Result.Teams.TOGETHER
	result.sides = [PackedInt32Array([1, 2])]
	result.finished = true
	return result


func test_with_two_winners_the_headline_names_both() -> void:
	if not await _to_results(0, _together()):
		return
	_party().player(1).name = "Mia"
	await _picture()
	await _prepare()
	await _click(page.results_page.next)
	if page.reward == null:
		check(false, "no reward page")
		return
	var said: Array[String] = [_said(_words(0)), _said(_words(1))]
	said.sort()
	eq(said, ["Ava won a statue!", "Mia won a statue!"] as Array[String], "both named")


func test_pause_brings_the_prizes_to_rest_and_going_on_moves_them_again() -> void:
	if not await _to_reward():
		return
	# The moment holds the prizes itself, so it is let run out in a reward that lasts longer.
	_party().reward_length_ms = REWARD_MS * 2
	await _picture(REWARD_MS)
	eq(Paint.is_still(), false, "moving before the pause")
	check(page.go_back(), "taken")
	await _picture()
	eq([_party().phase, _party().paused], [Party.Phase.REWARD, true], "paused")
	check(page.pause != null and page.reward != null, "over the page")
	eq(Paint.is_still(), true, "at rest under Pause")
	check(_view().can_process(), "the houses go on, so that no prize stops in mid air")
	_party().go_on()
	await _picture()
	eq(Paint.is_still(), false, "moving again")


func test_go_on_takes_no_press_in_the_first_second_and_a_half() -> void:
	if not await _to_reward():
		return
	await _click(page.reward.go_on, false)
	eq(_party().phase, Party.Phase.REWARD, "too early")


func test_go_on_twice_quickly_opens_the_board_and_starts_no_game() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.BOARD, "the board")
	check(page.board != null, "a board page")
	if page.board == null:
		return
	await _click(page.board.next, false)
	eq(_party().phase, Party.Phase.BOARD, "no game starts")


func test_next_twice_quickly_on_the_results_still_shows_the_reward() -> void:
	if not await _to_results():
		return
	await _prepare()
	await _click(page.results_page.next)
	if page.reward == null:
		check(false, "no reward page")
		return
	await _click(page.reward.go_on, false)
	eq(_party().phase, Party.Phase.REWARD, "still the reward")


func test_go_on_leaves_the_board_in_the_same_picture() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	var room: Vector2 = page.town.room()
	await _click(page.reward.go_on)
	_check_same_picture(page.board, settled, room)


func test_time_leaves_the_board_in_the_same_picture() -> void:
	if not await _to_reward():
		return
	var room: Vector2 = page.town.room()
	_party().reward_ms = REWARD_MS - 1
	await _picture(0)
	await _picture()
	_check_same_picture(page.board, settled, room)


func _check_same_picture(next: Control, before: Dictionary, room: Vector2) -> void:
	check(next != null and page.reward == null, "the next page took over")
	if next == null:
		return
	eq(_view().ahead.left(), 0, "no second build")
	eq(TownState.differences(TownState.of(_view()), before), [] as Array[String], "the same town")
	eq(page.town.room(), room, "the same room above and below")
	eq([_lawn_alpha(next), _view().signs.modulate.a], [0.0, 1.0], "no fade")


func test_after_the_last_game_the_reward_then_the_end_in_the_same_picture() -> void:
	# The third and last of 5 is the fifth: 4 are played.
	if not await _to_reward(true, 4):
		return
	await _picture(DEAF_MS + FRAME_MS)
	var room: Vector2 = page.town.room()
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.END, "the end")
	if page.ending == null:
		check(false, "no end page")
		return
	eq(page.town.room(), room, "the end's room was kept")
	eq(_lawn_alpha(page.ending), 0.0, "no fade")


func test_without_a_built_town_the_words_and_button_stand_on_lawn_and_time_moves_on() -> void:
	if not await _to_reward(false):
		return
	check(_view().ahead.left() > 0, "still building")
	eq(_lawn_alpha(page.reward), 1.0, "plain lawn")
	var words := _words()
	check(words != null and words.is_visible_in_tree(), "words on the page")
	eq(_said(words), "WWWWWWWWWW won a trophy!", "who won")
	check(page.reward.go_on.is_visible_in_tree(), "the button")
	await _picture(REWARD_MS)
	eq(_party().phase, Party.Phase.BOARD, "never waits for ever")


func test_a_player_leaving_in_the_reward_changes_nothing_until_after() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	var before := TownState.of(_view())
	_party().set_here(2, false)
	await _picture(0)
	eq(_view().ahead.left(), 0, "nothing rebuilt")
	eq(TownState.differences(TownState.of(_view()), before), [] as Array[String], "the same town")
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.BOARD, "then the board")


func test_a_restart_in_the_reward_opens_the_board() -> void:
	if not await _to_reward():
		return
	page.get_parent().remove_child(page)
	page.free()
	unmount()
	await _mount()
	await _click(page.find_child("GoOn", true, false) as Button)
	eq(_party().phase, Party.Phase.BOARD, "the board")
	check(page.board != null and page.reward == null, "with no reward")


func test_a_length_of_zero_shows_no_reward() -> void:
	if not await _to_results():
		return
	_party().reward_length_ms = 0
	_party().player(1).here = false
	await _picture()
	await _click(page.results_page.next)
	eq(_party().phase, Party.Phase.BOARD, "straight to the board")
	check(page.reward == null, "no reward page")


# How often the town has written its signs, once everything it has queued has run.
func _writes() -> int:
	await _prepare()
	return _view().signs.writes


func test_going_on_writes_no_sign_again() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	var before := await _writes()
	check(before > 0, "the signs were written")
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.BOARD, "the board")
	eq(await _writes(), before, "the same words stand")


func test_time_running_out_writes_no_sign_again() -> void:
	if not await _to_reward():
		return
	var before := await _writes()
	check(before > 0, "the signs were written")
	_party().reward_ms = REWARD_MS - 1
	await _picture(0)
	await _picture()
	eq(_party().phase, Party.Phase.BOARD, "the board")
	eq(await _writes(), before, "the same words stand")


func test_a_leaver_in_the_reward_writes_no_sign_again() -> void:
	if not await _to_reward():
		return
	var before := await _writes()
	_party().set_here(2, false)
	await _picture()
	eq(await _writes(), before, "the same words stand")


func test_a_winner_who_leaves_mid_moment_keeps_their_house_and_headline() -> void:
	if not await _to_reward():
		return
	await _picture(2000)
	var before := await _writes()
	var toy := _view().toy_of(0)
	_party().set_here(1, false)
	# The camera is at the winner from 4.6 s.
	await _picture(3000)
	eq(await _writes(), before, "no sign written again")
	check(is_instance_valid(toy) and _view().toy_of(0) == toy, "the same toy")
	check(_view().house_of(0).is_visible_in_tree(), "the house stands")
	check(_words().is_visible_in_tree(), "the headline")
	eq(_said(_words()), "WWWWWWWWWW won a trophy!", "who won")


func test_a_player_who_comes_back_in_the_reward_finds_the_same_town() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	var writes := await _writes()
	var toy := _view().toy_of(1)
	_party().set_here(2, false)
	await _picture()
	await _prepare()
	_party().set_here(2, true)
	await _picture()
	eq(await _writes(), writes, "no sign written again")
	check(is_instance_valid(toy) and _view().toy_of(1) == toy, "the same toy")


func test_the_race_stays_on_the_screen_during_the_results() -> void:
	if not await _to_results():
		return
	check(page.rally != null and page.rally.is_visible_in_tree(), "the race under the results")
	await _prepare()
	await _picture()
	check(page.rally != null and page.rally.is_visible_in_tree(), "and still when the town is built")


func test_the_town_is_drawn_only_when_nothing_is_left_to_build() -> void:
	if not await _to_reward(false):
		return
	check(_view().ahead.left() > 0, "still building")
	var early := 0
	while _view().ahead.left() > 0:
		if page.reward.town_seen:
			early += 1
		TownState.run(page.town.view, 1)
	eq(early, 0, "pieces left while the town was shown")
	check(page.reward.town_seen, "shown once built")


# The reward's players' things, as (rewards, floors) by player number.
func _given() -> Array:
	return [1, 2].map(func(number: int) -> Array:
		var player := _party().player(number)
		return [player.rewards.size(), player.entries.size()])


func test_a_restart_in_the_reward_gives_the_reward_once() -> void:
	if not await _to_reward():
		return
	# Player 1 won the Rally: one cup. Both have the one floor of the one game.
	eq(_given(), [[1, 1], [0, 1]], "before")
	page.get_parent().remove_child(page)
	page.free()
	unmount()
	await _mount()
	# The kept party comes back with its own "Go on".
	await _click(page.find_child("GoOn", true, false) as Button)
	eq(_given(), [[1, 1], [0, 1]], "after the restart")


func test_two_winners_get_one_each() -> void:
	if not await _to_results(0, _together()):
		return
	await _prepare()
	await _click(page.results_page.next)
	if page.reward == null:
		check(false, "no reward page")
		return
	await _picture(DEAF_MS + FRAME_MS)
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.BOARD, "the board")
	eq(_given(), [[1, 1], [1, 1]], "a statue and a floor each")
