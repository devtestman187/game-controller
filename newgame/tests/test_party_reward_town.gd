## The big screen's moment after a game, through the real shell and a real race: prepared during the results in a
## viewport that draws nothing, played from the party's clock, ended by "Go on" or by time into the same picture.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const TownState := preload("res://tests/town_state.gd")
const View := preload("res://scripts/town/town_view.gd")
const Headline := preload("res://scripts/town/town_moment_headline.gd")

const TV := Vector2i(1920, 1080)
const FRAME_MS := 100
## The spec's 8 s of a moment, its 1.5 s without a press, and the get-ready card's 3 s.
const REWARD_MS := 8000
const DEAF_MS := 1500
const CARD_MS := 3000

var page: Page
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


func _mount() -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_reward_town.json")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = Rect2(Vector2.ZERO, TV)
	page.has_touch = func() -> bool: return true
	await mount(page, TV)
	page.title.main.pressed.emit()
	page.host.set_process(false)


func _party() -> Party:
	return page.host.party_host.party


func _picture(ms := FRAME_MS) -> void:
	page.host.picture(ms)
	await settle()


func _click(button: Button, waited := true) -> void:
	if waited:
		past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = button.get_global_rect().get_center()
		e.global_position = e.position
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


## Two players at the results of a Rally that player 1 won, over the standing race, or of the game given.
func _to_results(games_played := 0, result: Result = null) -> bool:
	NetSavedJson.remove(run_path("party_reward_town.json"))
	await _mount()
	for i in 2:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = ["WWWWWWWWWW", "Ava"][i]
	page.lobby.refresh()
	await settle()
	await _click(page.lobby.find_child("Start", true, false) as Button)
	await _click(page.setup.find_child("Start", true, false) as Button)
	_party().games_played = games_played
	_party().step(CARD_MS)
	await _picture()
	if result == null:
		result = Result.new()
		result.places = [1, 2] as Array[int]
	check(_party().game_done(result), "the game is taken")
	await _picture()
	check(page.results_page != null, "a results page")
	return page.results_page != null


## Runs every queued step of the town and the moment.
func _prepare() -> void:
	TownState.run(page.town.view)
	await settle()


func _to_reward(prepared := true, games_played := 0) -> bool:
	if not await _to_results(games_played):
		return false
	if prepared:
		await _prepare()
	await _click(page.results_page.next)
	eq(_party().phase, Party.Phase.REWARD, "the reward")
	check(page.reward != null, "a reward page is there")
	return page.reward != null


func _at(ms: int) -> void:
	_party().reward_ms = ms
	await _picture(0)


func _camera() -> Vector3:
	return page.town.view.camera.position


func _headline() -> Control:
	return page.town.view.signs.get_node_or_null("Headline0") as Control


func _said(label: Node) -> String:
	return (label as Label).text.replace("\n", " ") if label != null else ""


func _lawn_alpha(on: Control) -> float:
	var lawn := on.get_node("Lawn") as ColorRect
	return lawn.modulate.a if lawn.is_visible_in_tree() else 0.0


func test_during_results_the_town_is_built_where_nothing_is_drawn() -> void:
	if not await _to_results():
		return
	var view: Node = page.town.view
	var over := view.get_parent() as SubViewport
	check(over != null, "the town stands in its own viewport")
	if over == null:
		return
	eq(over.render_target_update_mode, SubViewport.UPDATE_DISABLED, "never drawn")
	check(over.own_world_3d, "its light stays out of the race's world")
	check(page.rally != null, "the race stays on the screen")
	await _prepare()
	eq(page.town.view.ahead.left(), 0, "all built")
	check(_headline() != null, "the moment's words are ready too")


func test_the_moment_is_on_at_once_with_go_on_focused_and_no_paper() -> void:
	if not await _to_reward():
		return
	eq(page.reward.go_on.text, "Go on", "the button")
	eq(page.get_viewport().gui_get_focus_owner(), page.reward.go_on, "focus")
	eq(_lawn_alpha(page.reward), 0.0, "the town is seen at once")
	check(not (page.get_node("Paper") as ColorRect).visible, "no paper over it")
	check(page.town.view.get_parent() == page.town, "the town is the drawn one")
	eq(page.town.view.ahead.left(), 0, "nothing to build")


func test_the_moment_is_where_the_partys_clock_says() -> void:
	if not await _to_reward():
		return
	await _at(0)
	var whole := _camera()
	# The camera is at the winner from 1.4 s on and leaves at 1.4 + 0.8 + 1 + 2.6 + 0.8 = 6.6 s.
	await _at(5500)
	check(_camera().distance_to(whole) > 0.5, "close up at 5.5 s")
	var headline := _headline()
	check(headline != null and headline.visible, "words at 5.5 s")
	if headline != null:
		eq(_said(headline.get_node("Words")), "WWWWWWWWWW won a trophy!", "the words")
	await _at(0)
	eq(_camera(), whole, "back at the start with the party's time: no clock of its own")


func test_pause_holds_the_moment_still() -> void:
	if not await _to_reward():
		return
	await _at(700)
	var held := _camera()
	_party().pause(Party.SCREEN)
	for i in 5:
		await _picture(1000)
	eq(_camera(), held, "still")
	eq(page.town.view.ahead.left(), 0, "nothing rebuilt")
	_party().go_on()
	await _picture(300)
	check(_camera() != held, "goes on")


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


func test_next_twice_quickly_on_the_results_still_shows_the_moment() -> void:
	if not await _to_results():
		return
	await _prepare()
	var next: Button = page.results_page.next
	await _click(next)
	if page.reward == null:
		check(false, "no reward page")
		return
	await _click(page.reward.go_on, false)
	eq(_party().phase, Party.Phase.REWARD, "still the moment")


func test_go_on_leaves_the_board_in_the_same_picture() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	await _at(5500)
	var writes: int = page.town.view.signs.writes
	var room: Vector2 = page.town.room()
	await _click(page.reward.go_on)
	_check_same_picture(page.board, writes, room)


func test_time_leaves_the_board_in_the_same_picture() -> void:
	if not await _to_reward():
		return
	await _at(5500)
	var writes: int = page.town.view.signs.writes
	var room: Vector2 = page.town.room()
	await _at(REWARD_MS - 1)
	await _picture()
	_check_same_picture(page.board, writes, room)


func _check_same_picture(next: Control, writes: int, room: Vector2) -> void:
	check(next != null and page.reward == null, "the next page took over")
	if next == null:
		return
	eq(page.town.view.ahead.left(), 0, "no second build")
	eq(page.town.view.signs.writes, writes, "no sign written again")
	eq(page.town.room(), room, "the same room above and below")
	eq([_lawn_alpha(next), page.town.view.signs.modulate.a], [0.0, 1.0], "no fade")
	check(_headline() == null, "the moment's words are gone")


func test_after_the_last_game_the_moment_then_the_end() -> void:
	# The third and last of 5 is the fifth: 4 are played.
	if not await _to_reward(true, 4):
		return
	await _picture(DEAF_MS + FRAME_MS)
	await _at(5500)
	var room: Vector2 = page.town.room()
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.END, "the end")
	if page.ending == null:
		check(false, "no end page")
		return
	eq(page.town.room(), room, "the end's room was kept")
	eq(_lawn_alpha(page.ending), 0.0, "no fade")
	check(_headline() == null, "the moment is finished")


## The champions seen large on the street.
func _large_toys() -> int:
	var out := 0
	for i in 8:
		var champion := page.town.view.get_node_or_null("Built/Champ%d" % i) as Node3D
		out += 1 if champion != null and champion.visible else 0
	return out


func test_after_the_last_game_the_moments_picture_stands_until_the_whole_end_is_there() -> void:
	# The third and last of 5 is the fifth: 4 are played.
	if not await _to_reward(true, 4):
		return
	await _picture(DEAF_MS + FRAME_MS)
	await _at(5500)
	# A tie, so that there are two large toys: with one, none could come before the other.
	_party().player(2).points = _party().player(1).points
	var view: View = page.town.view
	# The queue is run by hand here, one piece a picture.
	view.ahead.process_mode = Node.PROCESS_MODE_DISABLED
	await _click(page.reward.go_on)
	var before := TownState.of(view)
	var last := before
	var large: Array[int] = [_large_toys()]
	var changes := 0
	var pieces := 0
	while view.ahead.is_processing():
		TownState.run(view, 1)
		pieces += 1
		var now := TownState.of(view)
		changes += 0 if TownState.differences(now, last).is_empty() else 1
		last = now
		large.append(_large_toys())
		for seat in 2:
			# None is empty: each player's toy is at home or large on the street.
			var home := view.get_node("Built/Lot%d/Toy" % seat) as Node3D
			check(home.visible or large[-1] == 2, "seat %d is nowhere after piece %d" % [seat + 1, pieces])
	check(pieces > 2, "the end is built in pieces: %d" % pieces)
	eq(large.filter(func(count: int) -> bool: return count != 0 and count != 2), [], "some large toys but not all")
	eq([large[0], large[-1]], [0, 2], "none before, both after")
	eq(changes, 1, "pictures in which the town changed")
	eq(_lawn_alpha(page.ending), 0.0, "no lawn over it")


func test_without_a_built_town_the_words_and_button_stand_on_lawn_and_time_moves_on() -> void:
	if not await _to_reward(false):
		return
	check(page.town.view.ahead.left() > 0, "still building")
	eq(_lawn_alpha(page.reward), 1.0, "plain lawn")
	var words := page.reward.find_child("Words0", true, false) as Label
	check(words != null and words.is_visible_in_tree(), "words on the page")
	eq(_said(words), "WWWWWWWWWW won a trophy!", "who won")
	check(page.reward.go_on.is_visible_in_tree(), "the button")
	await _picture(REWARD_MS)
	eq(_party().phase, Party.Phase.BOARD, "never waits for ever")


func test_a_town_that_is_late_comes_and_the_moment_joins_at_the_partys_time() -> void:
	if not await _to_reward(false):
		return
	await _prepare()
	await _at(5500)
	check(_headline() != null and _headline().visible, "playing at 5.5 s")
	var words := page.reward.find_child("Words0", true, false) as Label
	check(words == null or not words.is_visible_in_tree(), "the page's own words make way")


func test_the_winner_leaving_in_the_moment_does_not_stop_it() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	await _at(3000)
	_party().set_here(1, false)
	await _at(5500)
	check(_headline() != null and _headline().visible, "still playing")
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.BOARD, "then the board")


func test_a_player_leaving_and_coming_back_in_the_moment_changes_nothing_until_after() -> void:
	if not await _to_reward():
		return
	await _picture(DEAF_MS + FRAME_MS)
	await _at(3000)
	var writes: int = page.town.view.signs.writes
	_party().set_here(2, false)
	await _picture(0)
	_party().set_here(2, true)
	await _picture(0)
	eq(page.town.view.ahead.left(), 0, "nothing rebuilt")
	eq(page.town.view.signs.writes, writes, "no sign written")
	await _at(5500)
	check(_headline() != null and _headline().visible, "still playing")
	await _click(page.reward.go_on)
	eq(_party().phase, Party.Phase.BOARD, "then the board")


func test_with_two_winners_the_moment_names_both_and_each_keeps_one_statue() -> void:
	if not await _to_results(0, _both_solved()):
		return
	eq(_party().rewarded, [1, 2] as Array[int], "both won")
	# A short name: two cards of ten W have no room by their lots, and then the town shows no words.
	_party().player(1).name = "Mia"
	await _picture()
	await _prepare()
	await _click(page.results_page.next)
	eq(_party().phase, Party.Phase.REWARD, "the reward")
	await _at(5500)
	var said: Array[String] = []
	var cards: Array[Control] = [_headline(), page.town.view.signs.get_node_or_null("Headline1") as Control]
	for headline: Control in cards:
		if headline != null and headline.visible:
			said.append(_said(headline.get_node("Words")))
	said.sort()
	eq(said, ["Ava won a statue!", "Mia won a statue!"] as Array[String], "both named")
	_check_clear(cards)
	await _at(REWARD_MS - 1)
	await _picture()
	eq(_party().phase, Party.Phase.BOARD, "then the board")
	eq([_party().player(1).rewards.size(), _party().player(2).rewards.size()], [1, 1], "one each")


## No card covers another, or any lot's toy or new reward as they stand now.
func _check_clear(cards: Array[Control]) -> void:
	if cards.has(null):
		return
	var first := cards[0].get_global_rect()
	var second := cards[1].get_global_rect()
	check(not first.intersects(second), "cards apart: got %s and %s" % [first, second])
	var view: View = page.town.view
	var looked := 0
	for lot: Node in view.get_node("Built").get_children():
		var reward := lot.get_node_or_null("Reward0") as Node3D
		var toy := lot.get_node_or_null("Toy") as Node3D
		if toy == null or reward == null or not reward.is_visible_in_tree():
			continue
		for node: Node3D in [toy, reward]:
			# The placing's own measure of where a toy is on the screen.
			var box: Rect2 = Headline._grown_over(Rect2(), view.camera, node)
			looked += 1
			for card: Control in cards:
				check(not card.get_global_rect().intersects(box), "%s over %s of %s" % [card.name, node.name, lot.name])
	eq(looked, 4, "both winners' toys and rewards looked at")


## A puzzle both solved as one team.
func _both_solved() -> Result:
	var result := Result.new()
	result.kind = Result.Game.SHAPE_RACE
	result.puzzle = "house"
	result.places = [1, 2] as Array[int]
	result.teams = Result.Teams.TOGETHER
	result.sides = [PackedInt32Array([1, 2])]
	result.finished = true
	return result


func test_back_in_the_moment_asks_for_pause() -> void:
	if not await _to_reward():
		return
	check(page.go_back(), "taken")
	await _picture()
	eq([_party().phase, _party().paused], [Party.Phase.REWARD, true], "paused")
	check(page.pause != null and page.reward != null, "over the moment")


func test_a_restart_in_the_moment_opens_the_board() -> void:
	if not await _to_reward():
		return
	page.get_parent().remove_child(page)
	page.free()
	unmount()
	await _mount()
	await _click(page.find_child("GoOn", true, false) as Button)
	eq(_party().phase, Party.Phase.BOARD, "the board")
	check(page.board != null and page.reward == null, "with no moment")
	eq(_party().player(1).rewards.size(), 1, "the reward once")


func test_a_length_of_zero_prepares_nothing() -> void:
	if not await _to_results():
		return
	_party().reward_length_ms = 0
	_party().player(1).here = false
	await _picture()
	await _click(page.results_page.next)
	eq(_party().phase, Party.Phase.BOARD, "straight to the board")
	check(page.reward == null, "no moment")
