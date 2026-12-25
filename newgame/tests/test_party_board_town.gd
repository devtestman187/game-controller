## The big screen's points between two games are the whole town, standing still, through the real shell: everyone on
## their lot with the crown on the leaders, the next game's words over it and "Next game" under it, nothing covered,
## and nothing of it in the tree from get ready on.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const TownState := preload("res://tests/town_state.gd")

const TV: Array = [Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)]
const SMALL: Array = [Vector2i(844, 390), Rect2(0, 0, 844, 390)]
const PHONE: Array = [Vector2i(956, 440), Rect2(62, 0, 832, 419)]
const TABLET: Array = [Vector2i(1280, 800), Rect2(0, 0, 1280, 800)]
## A phone with a wider cut at both sides, which reaches where the outer lots' cards would stand.
const DEEP_CUT: Array = [Vector2i(956, 440), Rect2(160, 0, 636, 419)]
const FRAME_MS := 100
## Longer than the lawn's fade.
const FADE_LIMIT_S := 1.0
const NAMES: Array[String] = ["WWWWWWWWWW", "Ava", "Sam", "Mia"]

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


## The shell's lobby with `players` in, under a host that only steps when a test says so.
func _to_lobby(players: int, screen: Array, kind := Page.Kind.BIG) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_board_town.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	if kind != Page.Kind.TV:
		page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = NAMES[i]
	page.lobby.refresh()
	await settle()


## The first game is skipped, so no race has to run. The town is not run: it builds as the pictures pass.
func _to_board(players: int, screen: Array = TV, kind := Page.Kind.BIG) -> bool:
	await _to_lobby(players, screen, kind)
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().skip()
	await _picture()
	check(page.board != null, "a board page is there")
	return page.board != null


func _party() -> Party:
	return page.host.party_host.party


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


func _stand() -> void:
	TownState.run(page.town.view)
	await settle()


func _lot(index: int) -> Node3D:
	return page.town.view.get_node_or_null("Built/Lot%d" % index) as Node3D


func _sign(path: String) -> Control:
	var found := page.town.view.signs.get_node_or_null(path) as Control
	return found if found != null and found.visible else null


func _lawn() -> ColorRect:
	return page.board.get_node_or_null("Lawn") as ColorRect


func _named(called: String) -> Control:
	return page.board.find_child(called, true, false) as Control


# A part of a lot as the camera sees its vertices.
func _on_screen(index: int, part_name: String) -> Rect2:
	var camera: Camera3D = page.town.view.camera
	var part := _lot(index).get_node(part_name) as Node3D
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


func _crowned(index: int) -> bool:
	var crown := _lot(index).get_node_or_null("Toy/Crown") as Node3D
	return crown != null and crown.visible


func test_the_board_is_the_whole_town_with_everyone_on_their_lot() -> void:
	if not await _to_board(2):
		return
	_party().player(1).points = 4
	_party().player(2).points = 9
	await _picture()
	await _stand()
	check(_named("Row") == null, "no row of players")
	check(page.town.view.is_inside_tree(), "the town is in the tree")
	for i in 4:
		check(_lot(i) != null, "lot %d" % i)
	check(_lot(0) != null and _lot(0).has_node("Toy") and _lot(1).has_node("Toy"), "seats 1 and 2 have toys")
	check(_lot(2) != null and not _lot(2).has_node("Toy"), "seat 3 is free")
	var first := _sign("Card0")
	var second := _sign("Card1")
	if first == null or second == null:
		check(false, "no name cards")
		return
	eq([first.get_node("Name").get("text"), second.get_node("Name").get("text")], ["WWWWWWWWWW", "Ava"], "by seat")
	check(first.position.x < second.position.x, "seat 1 left of seat 2, whoever leads")
	check(not (page.get_node("Paper") as ColorRect).visible, "no paper over the town")


func test_the_crown_is_on_each_leader_and_on_nobody_at_no_points() -> void:
	if not await _to_board(3):
		return
	await _stand()
	eq([_crowned(0), _crowned(1), _crowned(2)], [false, false, false], "nobody leads at 0")
	# Two share the most points.
	_party().player(1).points = 7
	_party().player(2).points = 3
	_party().player(3).points = 7
	await _picture()
	await _stand()
	eq([_crowned(0), _crowned(1), _crowned(2)], [true, false, true], "both leaders")


func test_an_away_player_is_away_as_in_the_town() -> void:
	if not await _to_board(2):
		return
	_party().set_here(2, false)
	await _picture()
	await _stand()
	var card := _sign("Card1")
	check(card != null and (card.get_node("AwayWords") as Control).visible, "said to be away")
	check(card != null and (card.get_node("AwayFace") as Control).visible, "with their gray head")


func test_the_next_games_words_are_on_a_card_over_the_town_with_next_game_under_it() -> void:
	if not await _to_board(1):
		return
	_party().games_played = 4
	await _picture()
	await _stand()
	var card := _named("NextCard")
	if card == null:
		check(false, "no card for the words")
		return
	for called: String in ["Next", "Last"]:
		var line := _named(called)
		check(line.is_visible_in_tree() and card.get_global_rect().grow(0.5).encloses(line.get_global_rect()),
			"%s is on the card" % called)
	eq((_named("Last") as Label).text, "Last game! Double points!", "the warning stays")
	eq(page.board.next.text, "Next game", "button")
	check(page.board.next.get_global_rect().position.y > card.get_global_rect().end.y, "under the words")


func test_while_the_town_builds_the_words_and_button_stand_on_plain_lawn() -> void:
	if not await _to_board(1):
		return
	var lawn := _lawn()
	if lawn == null:
		check(false, "no lawn")
		return
	check(page.town.view.ahead.left() > 0, "still building")
	check(lawn.is_visible_in_tree() and lawn.modulate.a == 1.0, "plain lawn over the half built town")
	eq(lawn.color, Kit.GRASS, "the lawn's color")
	eq(page.town.view.signs.modulate.a, 0.0, "no sign before the town")
	check(_named("Next").is_visible_in_tree() and page.board.next.is_visible_in_tree(), "words and Next game")
	await _stand()
	await tree.create_timer(FADE_LIMIT_S).timeout
	eq([lawn.modulate.a, page.town.view.signs.modulate.a], [0.0, 1.0], "the town fades in")


func test_between_games_nothing_moves_and_nothing_is_built_again() -> void:
	if not await _to_board(2):
		return
	await _stand()
	var writes: int = page.town.view.signs.writes
	var builds := page.board.builds
	for i in 10:
		page.host.picture(17)
	await settle()
	eq(page.town.view.ahead.left(), 0, "nothing queued")
	eq(page.town.view.signs.writes, writes, "no sign written")
	eq(page.board.builds, builds, "no page builds")
	check(not page.town.drop.is_processing(), "nothing drops")


func test_under_pause_the_town_stands_still_and_stays() -> void:
	if not await _to_board(2):
		return
	await _stand()
	var writes: int = page.town.view.signs.writes
	_party().pause(Party.SCREEN)
	await _picture()
	check(page.pause != null, "paused")
	_party().player(1).points = 6
	await _picture()
	check(page.town.view.is_inside_tree(), "still there")
	eq([page.town.view.ahead.left(), page.town.view.signs.writes], [0, writes], "nothing changed")


func test_a_hidden_board_puts_the_town_away_and_showing_it_brings_it_back() -> void:
	if not await _to_board(1):
		return
	await _stand()
	page.board.visible = false
	check(not page.town.view.is_inside_tree(), "away")
	page.board.visible = true
	await settle()
	check(page.town.view.is_inside_tree(), "back")


func test_from_get_ready_on_nothing_of_the_town_waits_or_stands_in_the_tree() -> void:
	if not await _to_board(1):
		return
	check(page.town.view.ahead.left() > 0, "still building when Next game is pressed")
	page.board.next.pressed.emit()
	await settle()
	eq(_party().phase, Party.Phase.CARD, "get ready")
	check(not page.town.view.is_inside_tree(), "out of the tree")
	eq(page.town.view.ahead.left(), 0, "nothing waits")


func test_a_board_that_opens_over_a_shown_lobby_keeps_the_town() -> void:
	await _to_lobby(1, TV)
	# Two steps between two pictures: the shell sees the board while its lobby is still up.
	_party().start()
	_party().skip()
	await _picture()
	if page.board == null:
		check(false, "no board: phase %d" % _party().phase)
		return
	check(page.town.view.is_inside_tree(), "the town is in the tree")
	check(not (page.get_node("Paper") as ColorRect).visible, "no paper over it")


func test_the_lobby_after_a_board_waits_under_the_lawn_for_its_own_town() -> void:
	await _to_lobby(2, TV)
	await _stand()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_party().skip()
	await _picture()
	await _stand()
	_party().end_party()
	await _picture()
	check(page.host.party_host.ask(Asks.What.FRESH, _party().turn), "New party is taken")
	await _picture()
	check(page.lobby.is_visible_in_tree(), "back in the lobby")
	var lawn := page.lobby.get_node("Lawn") as ColorRect
	check(page.town.view.ahead.left() > 0, "the town is changed for the lobby")
	eq([lawn.modulate.a, page.town.view.signs.modulate.a], [1.0, 0.0], "not seen while it changes")
	await _stand()
	await tree.create_timer(FADE_LIMIT_S).timeout
	eq([lawn.modulate.a, page.town.view.signs.modulate.a], [0.0, 1.0], "then it fades in")


func test_every_name_card_stays_inside_the_side_safe_area() -> void:
	if not await _to_board(4, DEEP_CUT):
		return
	for i in 4:
		_party().player(i + 1).points = 999
	_party().player(4).name = NAMES[0]
	await _picture()
	await _stand()
	var safe: Rect2 = DEEP_CUT[1]
	for i in 4:
		var card := _sign("Card%d" % i)
		if card == null:
			check(false, "no card %d" % i)
			continue
		var rect := card.get_global_rect()
		check(rect.position.x >= safe.position.x and rect.end.x <= safe.end.x, "card %d inside: %s" % [i, rect])


func test_no_card_or_button_covers_a_face_a_name_card_or_a_newest_reward() -> void:
	for screen: Array in [TV, SMALL, PHONE, TABLET]:
		for players: int in [2, 4]:
			if await _to_board(players, screen):
				await _check_clear(players, screen)
			page.get_parent().remove_child(page)
			page.free()
			unmount()


func _check_clear(players: int, screen: Array) -> void:
	for i in players:
		_party().player(i + 1).points = 999
		_party().player(i + 1).rewards = [Reward.new(Message.REWARD_CUP), Reward.new(Message.REWARD_CAR)]
	# The last game: the taller card.
	_party().games_played = 4
	await _picture()
	await _stand()
	await tree.create_timer(FADE_LIMIT_S).timeout
	var at := "%s with %d" % [screen[0], players]
	var card := _named("NextCard")
	if card == null:
		check(false, "no card at " + at)
		return
	var covers: Array[Rect2] = [card.get_global_rect(), page.board.next.get_global_rect(),
		page.board.corner.get_global_rect()]
	for i in players:
		if _lot(i) == null or not _lot(i).has_node("Toy") or _sign("Card%d" % i) == null:
			check(false, "no toy or card %d at %s" % [i, at])
			return
		for part: Rect2 in [_on_screen(i, "Toy"), _on_screen(i, "Reward0"), _sign("Card%d" % i).get_global_rect()]:
			for cover in covers:
				check(not part.intersects(cover), "lot %d %s under %s at %s" % [i, part, cover, at])
	eq(Readability.check(page, Vector2(screen[0])).faults, [] as Array[String], "readable at " + at)
