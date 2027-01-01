## Which piece plays where: Dance on the title and the card, Cloud in the lobby, teams and Settings, Sunny for the goal,
## the results and the board, Pop for the winners and the party's end, each game its chosen piece; quieter in a pause,
## and nothing at all on a phone that joined somebody.
extends "res://tests/music_case.gd"


## By the owner's choice (Jan 1): the piece of every phase, and of no party at all.
func test_each_phase_has_its_piece() -> void:
	var choices := Choices.current()
	var list := MusicList.shared()
	var party := Party.new([Result.Game.RALLY, Result.Game.SHAPE_RACE], RandomNumberGenerator.new())
	eq(_file_of(null, choices, list), "dance-c.ogg", "no party: the title")
	eq(_file_of(null, choices, list, true), "calm-1.ogg", "no party: Settings")
	var wanted: Dictionary = {Party.Phase.LOBBY: "calm-1.ogg", Party.Phase.TEAMS: "calm-1.ogg",
			Party.Phase.GOAL: "town-1.ogg", Party.Phase.BOARD: "town-1.ogg", Party.Phase.CARD: "dance-c.ogg",
			Party.Phase.REWARD: "pop-a.ogg", Party.Phase.END: "pop-a.ogg"}
	for phase: Party.Phase in wanted:
		party.phase = phase
		eq(_file_of(party, choices, list), wanted[phase], "phase %d" % phase)
	party.phase = Party.Phase.GAME
	eq(_file_of(party, choices, list), "rally-1.ogg", "in a Rally")
	eq(_file_of(party, choices, list, true), "rally-1.ogg", "Settings in a game keeps the game's piece")
	party.games_played = 1
	eq(_file_of(party, choices, list), "shape-1.ogg", "in a Shape Race")
	party.phase = Party.Phase.RESULTS
	eq(_file_of(party, choices, list), "town-1.ogg", "the results")
	party.phase = Party.Phase.GAME
	choices.shape = Choices.OFF
	check(MusicGate.piece_of(party, choices, list) == null, "Off: nothing")


func test_the_title_plays_dance_and_the_lobby_cloud() -> void:
	await _open_page()
	eq(await _plays(), "dance-c.ogg", "title")
	page.title.main.pressed.emit()
	eq(await _plays(), "calm-1.ogg", "lobby")
	check(absf(_bus_level() - 0.6) < 0.001, "at 60%%: %f" % _bus_level())


func test_settings_over_the_title_plays_cloud_and_back_dance() -> void:
	await _open_page()
	await _tap("Settings")
	eq(await _plays(), "calm-1.ogg", "Settings")
	check(page.go_back(), "back")
	eq(await _plays(), "dance-c.ogg", "the title again")


func test_the_race_plays_its_piece_and_is_quieter_in_a_pause() -> void:
	await _to_card()
	eq(await _plays(), "dance-c.ogg", "the get-ready card")
	await _to_phase(Party.Phase.GAME)
	eq(await _plays(), "rally-1.ogg", "the race")
	if not await _paused_by(Party.SCREEN):
		return
	eq(await _plays(), "rally-1.ogg", "paused: the same piece")
	check(absf(_bus_level() - 0.18) < 0.001, "30%% of 60%%: %f" % _bus_level())


func test_off_in_the_settings_loads_nothing() -> void:
	Choices.current().volume = 0
	await _open_page()
	page.title.main.pressed.emit()
	await settle()
	var loader := _gate().player.loader as FakeLoader
	eq(loader.asked, [] as Array[String], "nothing asked")
	eq(await _plays(), "", "silent")


func test_a_phone_that_joins_somebody_is_silent() -> void:
	await _open_page(Page.Kind.PHONE)
	eq(await _plays(), "dance-c.ogg", "on the title")
	page.title.main.pressed.emit()
	await settle()
	check(page.joining.is_open(), "joining")
	for i in 3:
		await tree.create_timer(0.3).timeout
	eq(await _plays(), "", "silent")


func test_a_phone_that_plays_alone_has_music() -> void:
	await _open_page(Page.Kind.PHONE)
	(page.title.find_child("Play", true, false) as Button).pressed.emit()
	eq(await _plays(), "calm-1.ogg", "alone, picking a toy")
	check(page.host != null, "a party")


## "" for no piece.
func _file_of(party: Party, choices: Choices, list: MusicList, settings_open := false) -> String:
	var piece := MusicGate.piece_of(party, choices, list, settings_open)
	return "" if piece == null else piece.file
