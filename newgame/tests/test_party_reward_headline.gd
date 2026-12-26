## Where the headline of the moment after a game stands: in the free sky, over no house and no toy, every winner's
## sentence whole. A winner is always named: where the sky has no room, the card may lie over raised hands, never over a
## face, a house with its stars, a "+N" or a button. By house_moment's sums the camera steps to one or two winners from 3.6 s, is there at 4.6 s and home
## at 8.0 s; with three winners it stays and they cheer from 3.6 s.
extends "res://tests/reward_town_case.gd"

const Entry := preload("res://scripts/party/party_entry.gd")
const RewardHeadline := preload("res://scripts/party/screens/reward_headline.gd")

## The least text, in px of a 1080 high screen.
const TEXT_LEAST_PX := 40.0
## Ten wide letters, the longest name the rules take.
const WIDE_NAME := "WWWWWWWWWW"
const NAMED_SCREENS: Array[Vector2i] = [TV, Vector2i(1280, 720), Vector2i(956, 440)]


## Four players with two games behind them, so that the houses are as high as in a real party; the first `winners`
## of a Shape Race between sides win. The party steps on to the reward at once, past the results page.
func _four(winners: int, names: Array[String], screen: Vector2i) -> bool:
	NetSavedJson.remove(run_path("party_reward_town.json"))
	await _mount(screen)
	for i in names.size():
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = names[i]
	page.lobby.refresh()
	await settle()
	await _click(page.lobby.find_child("Start", true, false) as Button)
	await _click(page.setup.find_child("Start", true, false) as Button)
	past_goal(_party())
	for i in names.size():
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
	for i in names.size():
		if i < winners:
			first.append(i + 1)
		else:
			second.append(i + 1)
	result.sides = [first, second] as Array[PackedInt32Array]
	result.winner = 0
	check(_party().game_done(result), "the game is taken")
	_party().next_step()
	eq(_party().phase, Party.Phase.REWARD, "the reward")
	await _picture(0)
	await _prepare()
	return page.reward != null


func _lines() -> Array[Label]:
	var out: Array[Label] = []
	for node in page.reward.find_children("Words*", "Label", true, false):
		out.append(node as Label)
	return out


# What is seen of a house or a toy that the card lies on; without `arms`, its toy's arms and hands are left out.
func _under(card: Rect2, houses: int, arms := true) -> Array[String]:
	var camera := _view().camera
	var out: Array[String] = []
	for i in houses:
		for whole: Node3D in [_view().house_of(i), _view().toy_of(i)]:
			for node in whole.find_children("*", "MeshInstance3D", true, false):
				var part := node as MeshInstance3D
				if not part.is_visible_in_tree() or (not arms and String(part.name).begins_with("Arm")):
					continue
				var box := part.mesh.get_aabb()
				var seen := Rect2(camera.unproject_position(part.global_transform * box.get_endpoint(0)), Vector2.ZERO)
				for corner in range(1, 8):
					seen = seen.expand(camera.unproject_position(part.global_transform * box.get_endpoint(corner)))
				if card.intersects(seen):
					out.append("%s of %d" % [part.name, i])
	return out


# Every sentence, large enough, on the screen and clear of the houses, from the cheer to the end of the moment.
func _check_headline(winners: int, names: Array[String], screen: Vector2i) -> void:
	if not await _four(winners, names, screen):
		check(false, "no reward page")
		return
	var seen := 0
	var reached := 0
	for at_ms: int in [4700, 5800, 6900, 7500, 7900]:
		await _picture(at_ms - reached)
		reached = at_ms
		var lines := _lines()
		var card := lines[0].get_parent() as Control
		if not card.is_visible_in_tree():
			continue
		seen += 1
		var what := "%d winners %s at %d" % [winners, screen, at_ms]
		var rect := card.get_global_rect()
		eq(_under(rect, names.size()), [] as Array[String], what + ": covered")
		check(Rect2(Vector2.ZERO, screen).encloses(rect), what + ": on the screen %s" % rect)
		check(not rect.intersects(page.reward.corner.get_global_rect()), what + ": beside Pause %s" % rect)
		eq(lines.size(), winners, what + ": a sentence each")
		for i in lines.size():
			eq(_said(lines[i]), "%s won a statue!" % names[i], what + ": the words")
			check(lines[i].get_line_count() <= 2, what + ": lines %d" % lines[i].get_line_count())
			var size := lines[i].get_theme_font_size("font_size")
			check(size >= floorf(TEXT_LEAST_PX * screen.y / 1080.0), what + ": text of %d px" % size)
			# Inside the card, which is clear of the toys, and on no other sentence.
			var words := lines[i].get_global_rect()
			check(rect.encloses(words), what + ": outside the card %s" % words)
			for other in range(i + 1, lines.size()):
				check(not words.intersects(lines[other].get_global_rect()), what + ": sentences on each other")
	check(seen >= 2, "%d winners: the headline was up %d times" % [winners, seen])
	unmount()


# The "+N" signs that are seen and that the card lies on.
func _under_signs(card: Rect2) -> Array[String]:
	var out: Array[String] = []
	for node in _view().get_parent().find_children("Plus*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and card.intersects(label.get_global_transform() * Rect2(Vector2.ZERO, label.size)):
			out.append(String(label.name))
	return out


# Who won is on the screen at every time from the cheer on, whole, in at most two rows, over no face, house, "+N" or
# button.
func _check_named(winners: int, names: Array[String], screen: Vector2i) -> void:
	if not await _four(winners, names, screen):
		check(false, "no reward page")
		return
	# The card's size is searched over the pictures of the first second or so; this test's time jumps past them.
	var searched := page.reward.find_child("WonCard", true, false) as RewardHeadline
	for picture in 20:
		if searched.searching:
			await tree.process_frame
	var reached := 0
	for at_ms: int in [4700, 5800, 6900, 7500, 7900]:
		await _picture(at_ms - reached)
		reached = at_ms
		var what := "%d winners %s at %d" % [winners, screen, at_ms]
		var card := page.reward.find_child("WonCard", true, false) as Control
		var lines := _lines()
		if not card.is_visible_in_tree() or lines.size() != winners:
			check(false, what + ": nobody is named")
			break
		var rect := card.get_global_rect()
		eq(_under(rect, names.size(), false), [] as Array[String], what + ": covered")
		eq(_under_signs(rect), [] as Array[String], what + ": +N covered")
		check(Rect2(Vector2.ZERO, screen).encloses(rect), what + ": on the screen %s" % rect)
		for button: Button in [page.reward.corner, page.reward.go_on]:
			check(not rect.intersects(button.get_global_rect()), "%s: on %s %s" % [what, button.name, rect])
		var rows: Dictionary[float, bool] = {}
		for i in lines.size():
			eq(_said(lines[i]), "%s won a statue!" % names[i], what + ": the words")
			check(lines[i].get_line_count() <= 2, what + ": lines %d" % lines[i].get_line_count())
			var size := lines[i].get_theme_font_size("font_size")
			check(size >= floorf(TEXT_LEAST_PX * screen.y / 1080.0), what + ": text of %d px" % size)
			check(rect.encloses(lines[i].get_global_rect()), what + ": outside the card")
			rows[lines[i].position.y] = true
		check(rows.size() <= RewardHeadline.MOST_ROWS, what + ": rows %d" % rows.size())
	unmount()


func test_two_long_names_are_said() -> void:
	for screen in NAMED_SCREENS:
		await _check_named(2, [WIDE_NAME, WIDE_NAME, "Sam", "Ava"] as Array[String], screen)


func test_three_long_names_are_said() -> void:
	for screen in NAMED_SCREENS:
		await _check_named(3, [WIDE_NAME, WIDE_NAME, WIDE_NAME, "Ava"] as Array[String], screen)


func test_four_long_names_are_said() -> void:
	for screen in NAMED_SCREENS:
		await _check_named(4, [WIDE_NAME, WIDE_NAME, WIDE_NAME, WIDE_NAME] as Array[String], screen)


func test_long_and_short_names_are_said() -> void:
	for winners: int in [2, 3]:
		for screen in NAMED_SCREENS:
			await _check_named(winners, [WIDE_NAME, "Al", WIDE_NAME, "Sam"] as Array[String], screen)


## Eight winners with ten wide letters make the longest search for the card's size. It may not all be done in the
## picture that starts the show, and no later picture tries more sizes than the card's share of one.
func test_the_card_of_eight_is_written_over_several_pictures() -> void:
	var names: Array[String] = []
	for i in 8:
		names.append(WIDE_NAME.left(9) + str(i))
	if not await _four(8, names, TV):
		check(false, "no reward page")
		return
	var card := page.reward.find_child("WonCard", true, false) as RewardHeadline
	page.reward.end_moment()
	page.reward.refresh()
	eq([card.tries, card.searching, card.visible], [0, true, false], "in the picture that starts the show")
	var shares: Array[int] = []
	var before := 0
	for picture in 10:
		await tree.process_frame
		shares.append(card.tries - before)
		before = card.tries
	check(shares.max() <= RewardHeadline.SIZES_A_PICTURE, "sizes a picture: %s" % [shares])
	check(not card.searching and card.tries > 0, "found after ten pictures: %s" % [shares])


func test_one_winner() -> void:
	await _check_headline(1, ["Leo", "Mia", "Sam", "Ava"] as Array[String], TV)


func test_two_winners_with_ten_wide_letters() -> void:
	await _check_headline(2, [WIDE_NAME.left(9) + "A", WIDE_NAME.left(9) + "B", "Sam", "Ava"] as Array[String],
		Vector2i(1280, 800))


func test_three_winners() -> void:
	for screen: Vector2i in [TV, Vector2i(1280, 800)]:
		await _check_headline(3, ["Leo", "Mia", "Sam", "Ava"] as Array[String], screen)


func test_close_up_the_new_floor_is_seen_over_go_on() -> void:
	if not await _four(1, ["Leo", "Mia", "Sam", "Ava"] as Array[String], TV):
		return
	await _picture(5800)
	var floor := _view().house_of(0).get_node("Newest") as MeshInstance3D
	var box := floor.mesh.get_aabb()
	var low := 0.0
	for corner in 8:
		low = maxf(low, _view().camera.unproject_position(floor.global_transform * box.get_endpoint(corner)).y)
	var button := page.reward.go_on.get_global_rect().position.y
	check(low <= button, "the floor ends at %s, the button starts at %s" % [low, button])
