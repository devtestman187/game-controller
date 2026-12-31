## "Play here" after a game: the moment, the board and the end are in the town, a puzzle gives its statue and a race the
## cup or, behind a computer car, the small car. On a small phone no writing stands over the newest reward, and the town
## is out of the tree again for get ready, the game and its countdown.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const TownState := preload("res://tests/town_state.gd")

## A small phone: the screen, then its safe area.
const SMALL: Array = [Vector2i(844, 390), Rect2(0, 0, 844, 390)]
const FRAME_MS := 100
## 3 s of card and 3 s of count, with room.
const MOST_PICTURES := 100

var page: Page


func unmount() -> void:
	super()
	page = null


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)
	await settle()


## From the title through the picking page, the town lobby and setup to the card, `game` first.
func _to_card(game: Result.Game, games := 3) -> bool:
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = SMALL[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, SMALL[0])
	(page.title.find_child("Play", true, false) as Button).pressed.emit()
	await settle()
	page.host.set_process(false)
	(page.find_child("Done", true, false) as Button).pressed.emit()
	await settle()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	if page.setup == null:
		check(false, "no setup")
		return false
	var kinds: Array[int] = [game, game]
	_party().offered = kinds
	_party().length = games
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, Party.Phase.CARD, "get ready")
	return _party().phase == Party.Phase.CARD


func _to_game() -> bool:
	for i in MOST_PICTURES:
		if _party().phase != Party.Phase.CARD:
			break
		page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, Party.Phase.GAME, "the game")
	return _party().phase == Party.Phase.GAME


## A finished (or lost) puzzle, as the host is told when the Shape Race's ending has run.
func _puzzle_over(finished: bool, puzzle: String) -> void:
	var alone: PartyAlone = page.host.party_host
	alone.shape_done(finished, puzzle)
	await _pictures(1)


## A race that ended with these places, player numbers, first place first.
func _race_over(places: Array[int]) -> void:
	var result := Result.new()
	result.places = places
	_party().game_done(result)
	await _pictures(1)


## "Next" on the results.
func _leave_results() -> void:
	check(page.results_page != null, "results")
	if page.results_page != null:
		page.results_page.next.pressed.emit()
		await _pictures(1)


func _stand() -> void:
	check(page.town != null, "a town")
	if page.town == null:
		return
	TownState.run(page.town.view)
	await settle()


func _town_on_screen() -> bool:
	return page.town != null and page.town.view.get_parent() == page.town


func _paper_shows() -> bool:
	return (page.get_node("Paper") as ColorRect).visible


func _won() -> Array:
	return _party().player(1).rewards.map(func(reward: Reward) -> String: return reward.text())


func test_a_finished_puzzle_gives_its_statue() -> void:
	if not await _to_card(Result.Game.SHAPE_RACE) or not await _to_game():
		return
	await _puzzle_over(true, "house")
	eq(_won(), ["statue:house"], "the statue of the puzzle")


func test_a_race_won_gives_the_cup_and_one_a_computer_car_won_the_small_car() -> void:
	var races: Array = [[[1, Player.COMPUTER], "cup"], [[Player.COMPUTER, 1], "car"]]
	for race: Array in races:
		if not await _to_card(Result.Game.RALLY) or not await _to_game():
			return
		var places: Array[int] = []
		places.assign(race[0])
		await _race_over(places)
		eq(_won(), [race[1]], "places %s" % [places])
		unmount()


func test_the_moment_is_in_the_town_for_8_s_with_go_on() -> void:
	if not await _to_card(Result.Game.SHAPE_RACE) or not await _to_game():
		return
	await _puzzle_over(true, "house")
	await _leave_results()
	eq(_party().phase, Party.Phase.REWARD, "the moment")
	check(page.reward != null, "its page")
	if page.reward == null:
		return
	check(page.reward.go_on.is_visible_in_tree() and page.reward.go_on.text == "Continue", "Continue")
	check(_town_on_screen() and not _paper_shows(), "the town, no paper")
	await _stand()
	# 8 s in all, a picture of which has passed: at 7.9 s still the moment, at 8.1 s the board.
	await _pictures(78)
	eq(_party().phase, Party.Phase.REWARD, "still there at 7.9 s")
	await _pictures(2)
	eq(_party().phase, Party.Phase.BOARD, "gone at 8.1 s")


## The board of a phone's "Play here", from a won puzzle.
func _to_board(games := 3) -> bool:
	if not await _to_card(Result.Game.SHAPE_RACE, games) or not await _to_game():
		return false
	await _puzzle_over(true, "house")
	await _leave_results()
	await _pictures(81)
	return true


func test_the_board_is_in_the_town() -> void:
	if not await _to_board():
		return
	check(page.board != null and page.board.shows_town, "the board over the town")
	check(_town_on_screen() and not _paper_shows(), "the town, no paper")


func test_the_end_is_in_the_town() -> void:
	if not await _to_board(1):
		return
	check(page.ending != null and page.ending.shows_town, "the end over the town")
	check(_town_on_screen() and not _paper_shows(), "the town, no paper")


func _check_town_gone(where: String) -> void:
	check(page.town != null and not page.town.view.is_inside_tree(), "the town is out of the tree " + where)
	eq(page.town.view.ahead.left() if page.town != null else -1, 0, "nothing of it waits " + where)


func test_after_the_board_the_town_is_put_away_in_get_ready_and_the_game() -> void:
	for game: Result.Game in [Result.Game.RALLY, Result.Game.SHAPE_RACE]:
		if not await _to_card(game) or not await _to_game():
			return
		if game == Result.Game.RALLY:
			await _race_over([1])
		else:
			await _puzzle_over(true, "house")
		await _leave_results()
		await _stand()
		await _pictures(81)
		if page.board == null:
			check(false, "no board")
			return
		page.board.next.pressed.emit()
		await settle()
		eq(_party().phase, Party.Phase.CARD, "get ready")
		_check_town_gone("on the card")
		if await _to_game():
			_check_town_gone("in game %d, its countdown included" % game)
		unmount()


func _on_screen(part: Node3D) -> Rect2:
	var camera: Camera3D = page.town.view.camera
	var meshes: Array[Node] = part.find_children("*", "MeshInstance3D", true, false)
	if part is MeshInstance3D:
		meshes.append(part)
	var out := Rect2()
	var first := true
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree():
			continue
		for surface in mesh.mesh.get_surface_count():
			for at: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var seen := camera.unproject_position(mesh.global_transform * at)
				out = Rect2(seen, Vector2.ZERO) if first else out.expand(seen)
				first = false
	return out


## The newest floor of the player's house, with its prize, against the writing on the foundation. The older floors are
## the town's own placing, which every screen shares; they are not measured here.
func _check_newest_clear(where: String) -> void:
	var house := page.town.view.house_of(0)
	var newest: Node3D = null if house == null else house.get_node_or_null("Newest") as Node3D
	var writing := page.town.view.writing_of(0)
	check(newest != null and writing != null and writing.is_visible_in_tree(), "a floor and a writing " + where)
	if newest == null or writing == null:
		return
	var rect := _on_screen(newest)
	var said := (writing.get_node("Plate") as Panel).get_global_rect()
	check(rect.has_area() and not rect.intersects(said), "newest floor %s under the writing %s %s" % [rect, said, where])


## Four rewards: the three of before and the statue of this game.
func _give_three() -> void:
	_party().player(1).rewards = [Reward.new(Message.REWARD_CUP), Reward.new(Message.REWARD_CAR),
		Reward.new(Message.REWARD_STATUE, "house")]


func test_on_a_small_phone_no_writing_stands_over_the_newest_reward() -> void:
	for games: int in [3, 1]:
		if not await _to_card(Result.Game.SHAPE_RACE, games) or not await _to_game():
			return
		_give_three()
		await _puzzle_over(true, "house")
		await _leave_results()
		await _stand()
		# 7 s into the moment: the new reward has landed.
		await _pictures(70)
		_check_newest_clear("in the moment of %d" % games)
		await _pictures(11)
		await _stand()
		check((page.board != null) if games == 3 else (page.ending != null), "the page after")
		_check_newest_clear("on the board" if games == 3 else "at the end")
		unmount()
