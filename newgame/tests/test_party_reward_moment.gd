## The page after a game plays the moment from the party's reward time. Player 1 (ten wide letters) won the Rally with 3
## stars, player 2 has 2: by house_moment's sums player 2's floor comes from 0.6 s, player 1's from 1.6 s, the camera is
## close to player 1 from 3.6 s and home again at 8.0 s.
extends "res://tests/reward_town_case.gd"

const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const Paint := preload("res://scripts/house/house_paint.gd")

const WINNER := 0
const OTHER := 1
const TABLET := Vector2i(1280, 800)
const NEAR := 0.01
## The headline's floor: 40 px of a 1080 high screen.
const TEXT_LEAST_800_PX := 30


func _floor(house: int) -> MeshInstance3D:
	return _view().house_of(house).get_node("Newest") as MeshInstance3D


# Whether the new floor stands seen where `at` says.
func _in_place(house: int, at: Vector3) -> bool:
	return _floor(house).visible and _floor(house).position.distance_to(at) < NEAR


# Where the two new floors stand when the town is built, before anything moves them.
func _rests() -> Array[Vector3]:
	return [_floor(WINNER).position, _floor(OTHER).position]


func _plus() -> int:
	return _view().veil.get_parent().find_children("Plus*", "Label", false, false).size()


# The reward with the town standing, and what that town looked like before the moment.
func _reward(screen := TV) -> Dictionary:
	if not await _to_results(0, null, screen):
		return {}
	await _prepare()
	var out := {"town": TownState.of(_view()), "rests": _rests()}
	await _click(page.results_page.next)
	if page.reward == null:
		check(false, "no reward page")
		return {}
	return out


func _check_settled(before: Dictionary, what: String) -> void:
	eq(TownState.differences(TownState.of(_view()), before.town), [] as Array[String], what + ": the town")
	eq([_in_place(WINNER, before.rests[WINNER]), _in_place(OTHER, before.rests[OTHER])], [true, true],
		what + ": floors")
	eq([_plus(), Paint.is_still()], [0, false], what + ": no sign left, prizes let go")


func test_a_floor_is_not_in_place_mid_moment_and_is_at_the_end() -> void:
	var before := await _reward()
	if before.is_empty():
		return
	eq(_floor(WINNER).visible, false, "not there at the start")
	await _picture(1000)
	eq([_floor(WINNER).visible, _in_place(OTHER, before.rests[OTHER])], [false, false], "2 stars on the way first")
	await _picture(1000)
	eq(_in_place(OTHER, before.rests[OTHER]), true, "the 2-star floor is in")
	eq(_in_place(WINNER, before.rests[WINNER]), false, "the 3-star floor on the way")
	check(Paint.is_still(), "prizes held")
	await _picture(5900)
	eq(_in_place(WINNER, before.rests[WINNER]), true, "in at 7.9 s")


func test_between_two_pictures_the_floor_moves_with_the_reward_time() -> void:
	if (await _reward()).is_empty():
		return
	await _picture(1900)
	var first := _floor(WINNER).position
	await _picture(16)
	check(_floor(WINNER).position.distance_to(first) > 0.0, "moved within one picture's time")


func test_pause_holds_the_moment_and_going_on_moves_it_again() -> void:
	var before := await _reward()
	if before.is_empty():
		return
	await _picture(1900)
	check(page.go_back(), "taken")
	await _picture()
	var held := _floor(WINNER).position
	await _picture(3000)
	eq(_floor(WINNER).position, held, "held under Pause")
	_party().go_on()
	await _picture(3000)
	eq(_in_place(WINNER, before.rests[WINNER]), true, "on again")


func test_go_on_mid_moment_leaves_a_settled_town() -> void:
	var before := await _reward()
	if before.is_empty():
		return
	await _picture(2000)
	check(_plus() > 0, "signs while it runs")
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.BOARD, "the board")
	_check_settled(before, "go on")


func test_the_end_of_the_time_leaves_a_settled_town() -> void:
	var before := await _reward()
	if before.is_empty():
		return
	await _picture(2000)
	await _picture(REWARD_MS)
	eq(_party().phase, Party.Phase.BOARD, "the board")
	_check_settled(before, "time")


func test_ending_the_party_mid_moment_leaves_no_sign_and_no_hold() -> void:
	if (await _reward()).is_empty():
		return
	await _picture(2000)
	_party().end_party()
	await _picture()
	check(page.reward == null, "left")
	eq([_plus(), Paint.is_still()], [0, false], "no sign left, prizes let go")


func test_the_page_thrown_away_mid_moment_leaves_nothing_held() -> void:
	if (await _reward()).is_empty():
		return
	await _picture(2000)
	page.get_parent().remove_child(page)
	page.free()
	eq(Paint.is_still(), false, "prizes let go")


## Only the page goes, the town stays: nothing else would give the camera back to it.
func test_the_reward_page_leaving_the_tree_gives_the_camera_back() -> void:
	if (await _reward()).is_empty():
		return
	await _picture(2000)
	eq(_view().posed, true, "the moment has the camera")
	var reward := page.reward
	var parent := reward.get_parent()
	parent.remove_child(reward)
	eq(_view().posed, false, "given back")
	parent.add_child(reward)


## A moment that ends while the town is out of the tree cannot aim it: the town is aimed as it comes back.
func test_a_town_put_away_before_its_moment_ends_comes_back_aimed() -> void:
	if (await _reward()).is_empty():
		return
	await _picture(5000)
	var view := _view()
	var gate := view.get_parent() as TownGate
	gate.set_shown(false)
	page.reward.end_moment()
	eq(view.posed, false, "given back")
	gate.set_shown(true)
	check(view.camera.transform.is_equal_approx(view.row_eye()), "the camera is back at the whole row")
	check(not view._aim_is_due(), "nothing is left to aim")


func test_a_player_who_leaves_mid_moment_changes_nothing() -> void:
	var before := await _reward()
	if before.is_empty():
		return
	await _picture(2000)
	_party().set_here(2, false)
	await _picture(1000)
	eq(_view().ahead.left(), 0, "nothing rebuilt")
	await _click(page.reward.go_on)
	_check_settled_floors(before)


func _check_settled_floors(before: Dictionary) -> void:
	eq([_in_place(WINNER, before.rests[WINNER]), _plus()], [true, 0], "settled, no sign left")


func test_a_town_that_stands_late_joins_at_the_time_reached() -> void:
	if not await _to_reward(false):
		return
	await _picture(2000)
	await _prepare()
	# At 2.0 s the 2-star floor is in and the 3-star one is on its way.
	eq(_floor(WINNER).visible, true, "on its way")
	var on_the_way := _floor(WINNER).position
	await _picture(6000 - DEAF_MS)
	check(_floor(WINNER).position.distance_to(on_the_way) > NEAR, "it was not at rest yet")


func test_a_game_nobody_won_plays_its_floors_without_a_headline() -> void:
	var unfinished := Result.new()
	unfinished.kind = Result.Game.SHAPE_RACE
	unfinished.puzzle = "house"
	unfinished.places = [1, 2] as Array[int]
	if not await _to_results(0, unfinished):
		return
	await _prepare()
	await _click(page.results_page.next)
	check(page.reward != null, "a reward page")
	if page.reward == null:
		return
	eq(_floor(WINNER).visible, false, "the floor is still to come")
	await _picture(5000)
	eq(_floor(WINNER).visible, true, "it came")
	eq(page.reward.find_children("Words*", "Label", true, false).size(), 0, "no headline")


func test_after_no_game_result_nothing_is_played() -> void:
	if not await _to_results():
		return
	await _prepare()
	_party().last_result = null
	await _click(page.results_page.next)
	eq([_floor(WINNER).visible, _plus()], [true, 0], "the floors stand")


func test_the_headline_comes_top_left_when_the_camera_arrives() -> void:
	if (await _reward(TABLET)).is_empty():
		return
	await _picture(3000)
	eq(_words().is_visible_in_tree(), false, "not before the camera is there")
	await _picture(2000)
	var words := _words()
	check(words.is_visible_in_tree(), "up")
	eq(_said(words), "WWWWWWWWWW won a trophy!", "the words")
	check(words.get_line_count() <= 2, "lines: %d" % words.get_line_count())
	var rect := words.get_global_rect()
	check(rect.position.x >= 0.0 and rect.position.x < 80.0 and rect.end.x <= 640.0, "left: %s" % rect)
	check(rect.position.y >= 0.0 and rect.end.y <= 200.0, "top: %s" % rect)
	var need := words.get_theme_font("font").get_multiline_string_size(
		words.text, HORIZONTAL_ALIGNMENT_CENTER, -1, words.get_theme_font_size("font_size"))
	check(words.size.x >= need.x - NEAR and words.size.y >= need.y - NEAR, "not cut: %s in %s" % [need, words.size])
	check(words.get_theme_font_size("font_size") >= TEXT_LEAST_800_PX, "readable")


# What a mesh covers of the picture.
func _covered(part: MeshInstance3D) -> Rect2:
	var camera := _view().camera
	var box := part.mesh.get_aabb()
	var out := Rect2(camera.unproject_position(part.global_transform * box.get_endpoint(0)), Vector2.ZERO)
	for i in range(1, 8):
		out = out.expand(camera.unproject_position(part.global_transform * box.get_endpoint(i)))
	return out


func test_close_up_the_headline_covers_no_toy_and_no_floor() -> void:
	for screen: Vector2i in [TABLET, TV]:
		if (await _reward(screen)).is_empty():
			return
		for ms: int in [3700, 1000, 1000, 1200]:
			await _picture(ms)
			var card := (_words().get_parent() as Control).get_global_rect()
			check(_words().is_visible_in_tree(), "up")
			for house: int in [WINNER, OTHER]:
				var parts := _view().toy_of(house).find_children("*", "MeshInstance3D", true, false)
				parts.append(_floor(house))
				for part: MeshInstance3D in parts:
					check(not card.intersects(_covered(part)),
						"%s: %s of house %d under %s" % [screen, part.name, house, card])
		unmount()
