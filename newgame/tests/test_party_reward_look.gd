## The look of the moment after a game: close up the winner's new floor and toy stand in the middle of the free part,
## and the headline is as large as the board's title (8 % of the height), smaller only when it must, away without room,
## and on no house or toy while the camera glides back (7.0 to 8.0 s).
extends "res://tests/reward_town_case.gd"

const Entry := preload("res://scripts/party/party_entry.gd")
const RewardHeadline := preload("res://scripts/party/screens/reward_headline.gd")

const PHONE := Vector2i(956, 440)
## The title plate is 96 px of a 1080 high screen.
const PLATE_SHARE := 96.0 / 1080.0
## How far from the middle of the free part still counts as the middle, in shares of the screen.
const MIDDLE_OFF := 0.1


## `players` with two games behind them; the first `winners` win a Shape Race between sides.
func _reward_of(players: int, winners: int, screen: Vector2i) -> bool:
	NetSavedJson.remove(run_path("party_reward_town.json"))
	await _mount(screen)
	var names := ["Leo", "Mia", "Sam", "Ava", "Ben", "Zoe", "Max", "Kim"]
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = names[i]
	page.lobby.refresh()
	await settle()
	await _click(page.lobby.find_child("Start", true, false) as Button)
	await _click(page.setup.find_child("Start", true, false) as Button)
	past_goal(_party())
	for i in players:
		for game in 2:
			_party().player(i + 1).entries.append(Entry.of("", 1 + (i + game) % 3, false))
	_party().games_played = 2
	# The result is handed in before the next picture: the Rally takes at most four and would be passed over.
	_party().step(CARD_MS)
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.puzzle = "lighthouse"
	result.teams = Result.Teams.SIDES
	var first: PackedInt32Array = []
	var second: PackedInt32Array = []
	for i in players:
		if i < winners:
			first.append(i + 1)
		else:
			second.append(i + 1)
	result.sides = [first, second] as Array[PackedInt32Array]
	result.winner = 0
	check(_party().game_done(result), "the game is taken")
	_party().next_step()
	await _picture(0)
	await _prepare()
	return page.reward != null


func _seen(part: MeshInstance3D) -> Rect2:
	var camera := _view().camera
	var box := part.mesh.get_aabb()
	var out := Rect2(camera.unproject_position(part.global_transform * box.get_endpoint(0)), Vector2.ZERO)
	for i in range(1, 8):
		out = out.expand(camera.unproject_position(part.global_transform * box.get_endpoint(i)))
	return out


func _meshes(whole: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in whole.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).is_visible_in_tree():
			out.append(node as MeshInstance3D)
	return out


func test_close_up_the_winner_stands_in_the_middle_over_go_on() -> void:
	for screen: Vector2i in [TV, PHONE]:
		for winners: int in [1, 2]:
			if not await _reward_of(4, winners, screen):
				check(false, "no reward page")
				return
			await _picture(5800)
			var button := page.reward.go_on.get_global_rect()
			var all := Rect2()
			for house in winners:
				var parts := _meshes(_view().toy_of(house))
				parts.append(_view().house_of(house).get_node("Newest") as MeshInstance3D)
				for part in parts:
					var rect := _seen(part)
					check(not rect.intersects(button), "%s %s of %d on Go on" % [screen, part.name, house])
					all = rect if all.size == Vector2.ZERO else all.merge(rect)
			var free := Rect2(0, screen.y * PLATE_SHARE, screen.x, button.position.y - screen.y * PLATE_SHARE)
			var off := all.get_center() - free.get_center()
			check(absf(off.x) <= screen.x * MIDDLE_OFF and absf(off.y) <= screen.y * MIDDLE_OFF,
				"%s %d winners: %s of the middle by %s" % [screen, winners, all, off])
			unmount()


func test_the_headline_is_on_nothing_while_the_camera_glides_back() -> void:
	for screen: Vector2i in [TV, PHONE]:
		if not await _reward_of(4, 1, screen):
			check(false, "no reward page")
			return
		var reached := 0
		for at_ms: int in [6900, 7200, 7350, 7500, 7650, 7800]:
			await _picture(at_ms - reached)
			reached = at_ms
			var card := page.reward.find_child("WonCard", true, false) as Control
			if not card.is_visible_in_tree():
				continue
			for i in 4:
				for whole: Node3D in [_view().house_of(i), _view().toy_of(i)]:
					for part in _meshes(whole):
						check(not card.get_global_rect().intersects(_seen(part)),
							"%s at %d: %s of %d covered" % [screen, at_ms, part.name, i])
		unmount()


## Eight sentences in two rows, four side by side, are wider than the sky left of Pause.
func test_eight_winners_leave_no_room_for_a_headline() -> void:
	for screen: Vector2i in [TV, PHONE]:
		if not await _reward_of(8, 8, screen):
			check(false, "no reward page")
			return
		await _picture(5000)
		var card := page.reward.find_child("WonCard", true, false) as Control
		eq(card.is_visible_in_tree(), false, "%s: the card is away %s" % [screen, card.get_global_rect()])
		unmount()


func _card(taken: Array[Rect2], hands: Array[Rect2] = []) -> RewardHeadline:
	var card := RewardHeadline.new()
	await mount(card, TV)
	card.write(["Leo won a trophy!"], ["Leo"], Rect2(Vector2.ZERO, TV), taken, hands)
	await settle()
	return card


func _px(card: RewardHeadline) -> int:
	return card.lines[0].get_theme_font_size("font_size")


# Two sentences of ten wide letters stand in one row from 125 px down: wider than the 1.1 screen heights (1188 px) a
# card takes where the sky has room for two rows.
func test_where_only_one_row_fits_the_card_takes_all_the_width() -> void:
	var card := RewardHeadline.new()
	await mount(card, TV)
	var said: PackedStringArray = ["WWWWWWWWWW won a statue!", "WWWWWWWWWW won a statue!"]
	var low := Rect2(0, 125, TV.x, TV.y - 125)
	card.write(said, ["WWWWWWWWWW", "WWWWWWWWWW"], Rect2(Vector2.ZERO, TV), [low])
	await settle()
	check(card.visible, "seen")
	if card.visible:
		eq(card.lines[0].position.y, card.lines[1].position.y, "one row")
		check(card.size.x > 1188.0 and Rect2(0, 0, TV.x, 125).encloses(Rect2(card.position, card.size)),
			"%s %s" % [card.position, card.size])


# The corner is 2 % of 1920 and 3 % of 1080 in: (38.4, 32.4). The least text is 40 px of a 1080 high screen.
func test_with_only_hands_in_the_way_the_card_covers_them_at_the_least_size() -> void:
	var card := await _card([], [Rect2(Vector2.ZERO, TV)])
	eq(card.visible, true, "seen")
	if card.visible:
		eq([_px(card), card.position.is_equal_approx(Vector2(38.4, 32.4))], [40, true], "at the corner")


func test_where_a_face_is_at_the_corner_the_card_moves() -> void:
	var face := Rect2(0, 0, TV.x, 300)
	var card := await _card([face])
	eq(card.visible, true, "seen")
	if card.visible:
		eq(_px(card), 40, "text")
		check(card.position.y >= 300.0 and Rect2(Vector2.ZERO, TV).encloses(Rect2(card.position, card.size)),
			"moved to %s" % card.position)


# The hands take the left half below the face: the card goes where it covers nothing of them.
func test_a_moved_card_goes_where_it_covers_the_least() -> void:
	var face := Rect2(0, 0, TV.x, 300)
	var hands := Rect2(0, 300, 960, 780)
	var card := await _card([face], [hands])
	eq(card.visible, true, "seen")
	if card.visible:
		check(card.position.x >= 960.0 and card.position.y >= 300.0, "at %s" % card.position)


# 8 % of 1080 is 86.4.
func test_with_room_the_words_are_as_large_as_the_boards_title() -> void:
	var card := await _card([])
	eq(card.lines[0].get_theme_font_size("font_size"), 86, "text")


# A house from 180 px down: two lines of 86 px do not fit over it, one line does (about 130 px high at most).
func test_the_words_get_smaller_only_when_they_must() -> void:
	var low := Rect2(0, 180, TV.x, TV.y - 180)
	var card := await _card([low])
	var size := card.lines[0].get_theme_font_size("font_size")
	check(card.visible and size >= 40 and size <= 86, "seen at %d px" % size)
	check(not Rect2(card.position, card.size).intersects(low), "clear of the house")
	unmount()
	card = await _card([Rect2(0, 130, TV.x, TV.y - 130)])
	size = card.lines[0].get_theme_font_size("font_size")
	check(card.visible and size < 86 and size >= 40, "smaller: %d px" % size)


func test_without_any_room_the_card_stays_away() -> void:
	var card := await _card([Rect2(Vector2.ZERO, TV)])
	eq([card.visible, card.lines.size()], [false, 0], "away")
