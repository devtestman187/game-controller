## Which piece plays where: Dance C on the title, in the lobby and the town, Pop A for the winners and the party's end,
## each game its chosen piece; quieter in a pause, and nothing at all on a phone that joined somebody.
extends "res://tests/music_case.gd"


## What the party's phase and game call for, by the brief: the pages' piece, the winners' piece or the game's own.
func test_each_phase_has_its_piece() -> void:
	var choices := Choices.current()
	var list := MusicList.shared()
	var party := Party.new([Result.Game.RALLY, Result.Game.SHAPE_RACE], RandomNumberGenerator.new())
	eq(MusicGate.piece_of(null, choices, list).file, "dance-c.ogg", "no party: the title")
	for phase: Party.Phase in [Party.Phase.LOBBY, Party.Phase.GOAL, Party.Phase.TEAMS, Party.Phase.CARD,
			Party.Phase.BOARD]:
		party.phase = phase
		var piece := MusicGate.piece_of(party, choices, list)
		eq("" if piece == null else piece.file, "dance-c.ogg", "phase %d" % phase)
	for phase: Party.Phase in [Party.Phase.REWARD, Party.Phase.END]:
		party.phase = phase
		var piece := MusicGate.piece_of(party, choices, list)
		eq("" if piece == null else piece.file, "pop-a.ogg", "phase %d" % phase)
	party.phase = Party.Phase.GAME
	eq(MusicGate.piece_of(party, choices, list).file, "rally-1.ogg", "in a Rally")
	party.games_played = 1
	eq(MusicGate.piece_of(party, choices, list).file, "shape-1.ogg", "in a Shape Race")
	# At the results the game has been counted, so the party's kind is the next one's already.
	party.phase = Party.Phase.RESULTS
	party.last_result = Result.new()
	party.last_result.kind = Result.Game.RALLY
	eq(MusicGate.piece_of(party, choices, list).file, "rally-1.ogg", "a Rally's results, a Shape Race next")
	party.games_played = 2
	party.last_result.kind = Result.Game.SHAPE_RACE
	eq(MusicGate.piece_of(party, choices, list).file, "shape-1.ogg", "a Shape Race's results, a Rally next")
	choices.shape = Choices.OFF
	check(MusicGate.piece_of(party, choices, list) == null, "Off: nothing")


func test_the_title_and_the_lobby_play_dance_c() -> void:
	await _open_page()
	eq(await _plays(), "dance-c.ogg", "title")
	page.title.main.pressed.emit()
	eq(await _plays(), "dance-c.ogg", "lobby")
	check(absf(_bus_level() - 0.6) < 0.001, "at 60%%: %f" % _bus_level())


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
	eq(await _plays(), "dance-c.ogg", "alone")
	check(page.host != null, "a party")
