## The music from page to page, through the party page as the game runs it: pages of the same piece share one voice that
## never starts anew, a game's piece comes in as the page's fades, and a running game loads nothing more.
extends "res://tests/music_case.gd"

const Voice := preload("res://scripts/sound/music_voice.gd")

## The cross-fade is 0.6 s; half of it, and a little past the rest.
const HALF_FADE_S := 0.3
const REST_OF_FADE_S := 0.4
const GAME_PICTURES := 30
## Long enough for the test to look at the goal.
const GOAL_SHOWN_MS := 5000
## The search for a match runs on a worker thread.
const MOST_WAITS := 400


func test_lobby_settings_and_setup_share_one_voice() -> void:
	await _open_page()
	page.title.main.pressed.emit()
	page.host.set_process(false)
	eq(await _plays(), "calm-1.ogg", "the lobby")
	var first := _voice()
	await _tap("Settings")
	_same(first, "Settings over the lobby")
	await _tap("Sound")
	_same(first, "the Sound page")
	check(page.go_back() and page.go_back(), "back to the lobby")
	await settle()
	_same(first, "the lobby again")
	_party().join(1, 1)
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	check(_seen("More") != null, "the number of games is asked")
	_same(first, "the number of games")
	eq(_times_asked("calm-1.ogg"), 1, "loaded once")


func test_picking_a_toy_alone_and_the_lobby_after_it_share_one_voice() -> void:
	await _open_page(Page.Kind.PHONE)
	(page.title.find_child("Play", true, false) as Button).pressed.emit()
	eq(await _plays(), "calm-1.ogg", "picking a toy")
	var first := _voice()
	check(_seen("LookPage") != null, "the picking page shows")
	await _tap("Done")
	check(_seen("LookPage") == null and page.lobby.visible, "the lobby shows")
	_same(first, "the lobby")
	eq(_times_asked("calm-1.ogg"), 1, "loaded once")


## The goal is in the town, the sides are picked to the calm loop.
func test_the_goal_plays_sunny_and_the_teams_cloud() -> void:
	players = 2
	await _to_card(SCREENS[1], Page.Kind.BIG, GOAL_SHOWN_MS)
	eq(_party().phase, Party.Phase.GOAL, "the goal")
	eq(await _plays(), "town-1.ogg", "the goal's")
	_party().kinds = [Result.Game.SHAPE_RACE] as Array[int]
	await _to_phase(Party.Phase.TEAMS)
	eq(await _plays(), "calm-1.ogg", "the teams'")


## A party that shows no winners' moment goes from the results straight to the board.
func test_the_results_and_the_board_share_one_voice() -> void:
	await _to_card()
	await _to_phase(Party.Phase.RESULTS)
	eq(await _plays(), "town-1.ogg", "the results")
	var first := _voice()
	_party().reward_length_ms = 0
	await _next(Party.Phase.BOARD)
	_same(first, "the board")
	eq(_times_asked("town-1.ogg"), 1, "loaded once")


## The winners' piece plays between: the town's stood at 0.5 s as it left and comes back there, not at its start.
func test_after_the_winners_moment_the_town_s_piece_goes_on_where_it_was() -> void:
	await _to_card()
	await _to_phase(Party.Phase.RESULTS)
	eq(await _plays(), "town-1.ogg", "the results")
	eq(_voice().from_s, 0.0, "from its start")
	_gate().player.position_of = func(_voice_asked: AudioStreamPlayer) -> float: return 0.5
	_party().reward_length_ms = Party.REWARD_MS
	await _next(Party.Phase.REWARD)
	eq(await _plays(), "pop-a.ogg", "the winners")
	await _next(Party.Phase.BOARD)
	eq(await _plays(), "town-1.ogg", "the board")
	eq(_voice().from_s, 0.5, "where it was")


## A race's piece left at 0.5 s for another race's and wanted back 1 s later starts at its beginning: the game's
## piece does not go on where it was. The page's piece above still goes on.
func test_a_race_piece_left_and_wanted_again_starts_at_its_beginning() -> void:
	await _to_card()
	await _to_phase(Party.Phase.GAME)
	eq(await _plays(), "rally-1.ogg", "the race's")
	_gate().player.position_of = func(_voice_asked: AudioStreamPlayer) -> float: return 0.5
	Choices.current().rally = "rally-2.ogg"
	await _pictures_drawn(2)
	eq(await _plays(), "rally-2.ogg", "another race's piece")
	Choices.current().rally = "rally-1.ogg"
	await _pictures_drawn(2)
	eq(await _plays(), "rally-1.ogg", "the race's again")
	eq(_voice().from_s, 0.0, "from its start")


## Halfway both are at half; then the page's piece is gone.
func test_the_page_s_piece_fades_as_the_game_s_comes_in() -> void:
	await _to_card()
	eq(await _plays(), "dance-c.ogg", "the card")
	var player := _gate().player
	player.set_process(false)
	player.step(1.0)
	var old := _voice()
	await _to_phase(Party.Phase.GAME)
	player.step(HALF_FADE_S)
	eq(player.playing_path().get_file(), "rally-1.ogg", "the race's")
	var new := _voice()
	check(new != old and absf(old.volume_linear - 0.5) < 0.01, "the old at half: %f" % old.volume_linear)
	check(absf(new.volume_linear - 0.5) < 0.01, "the new at half: %f" % new.volume_linear)
	player.step(REST_OF_FADE_S)
	eq([_voices(), new.volume_linear], [[new] as Array[Voice], 1.0], "only the new one, at full")


func test_a_running_rally_loads_nothing_more() -> void:
	await _to_card()
	await _to_phase(Party.Phase.GAME)
	eq(await _plays(), "rally-1.ogg", "the race's")
	await _loads_nothing("in the race")


## The drum layer is there from the start: the change to the busier version only turns two levels.
func test_a_shape_race_loads_nothing_more_as_it_gets_busier() -> void:
	await _to_card()
	_party().kinds = [Result.Game.SHAPE_RACE] as Array[int]
	await _to_phase(Party.Phase.GAME)
	for i in MOST_WAITS:
		if page.host.party_host.shape.game_match != null:
			break
		# wait: a worker makes the match; the loop ends as soon as it is there.
		OS.delay_msec(5)
		page.host.picture(FRAME_MS)
	check(page.host.party_host.shape.game_match != null, "the match is there")
	# On a beat (every 0.5 s in PIECES), so the change comes at once.
	_gate().player.position_of = func(_voice_asked: AudioStreamPlayer) -> float: return 0.5
	await _pictures(1)
	eq(await _plays(), "shape-1.ogg", "the game's")
	var both := _voice().stream as AudioStreamSynchronized
	check(both != null, "with its layer")
	if both == null:
		return
	page.host.party_host.shape.game_match.time_left_s = 9.0
	await _loads_nothing("in the last seconds")
	eq(both.get_sync_stream_volume(1), 0.0, "and it is busier")


## The page asks the gate in every one of the engine's pictures.
func test_the_piece_is_looked_up_only_when_something_changes() -> void:
	await _to_card()
	await _to_phase(Party.Phase.GAME)
	eq(await _plays(), "rally-1.ogg", "the race's")
	var before := _gate().lookups
	check(before > 0, "looked up once at least")
	var pictures := Engine.get_process_frames()
	await _pictures_drawn(GAME_PICTURES)
	check(Engine.get_process_frames() - pictures >= GAME_PICTURES, "pictures went by")
	eq(_gate().lookups - before, 0, "lookups while nothing changes")
	Choices.current().volume = 20
	await _pictures_drawn(2)
	eq(_gate().lookups - before, 0, "another loudness is no other piece")
	Choices.current().rally = "rally-2.ogg"
	await _pictures_drawn(2)
	eq(_gate().lookups - before, 1, "another piece chosen")
	eq(await _plays(), "rally-2.ogg", "and heard")
	await _to_phase(Party.Phase.RESULTS)
	await _pictures_drawn(2)
	eq(_gate().lookups - before, 2, "another page")
	eq(await _plays(), "town-1.ogg", "the results'")


func test_the_app_away_holds_the_page_s_voice_and_it_goes_on() -> void:
	await _open_page()
	page.title.main.pressed.emit()
	eq(await _plays(), "calm-1.ogg", "the lobby")
	var first := _voice()
	page.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await settle()
	check(first.stream_paused, "held")
	page.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await settle()
	_same(first, "back")
	check(not first.stream_paused, "going on")


func test_music_off_loads_nothing_on_any_page() -> void:
	Choices.current().volume = 0
	await _to_card()
	for phase: Party.Phase in [Party.Phase.GAME, Party.Phase.RESULTS]:
		await _to_phase(phase)
		eq(await _plays(), "", "silent in phase %d" % phase)
	_party().reward_length_ms = Party.REWARD_MS
	for phase: Party.Phase in [Party.Phase.REWARD, Party.Phase.BOARD]:
		await _next(phase)
		eq(await _plays(), "", "silent in phase %d" % phase)
	eq(_loader().asked, [] as Array[String], "nothing asked")


## One page on, as "Next" does.
func _next(phase: Party.Phase) -> void:
	_party().next_step()
	await _pictures(1)
	eq(_party().phase, phase, "phase")


## The engine's pictures, with the party's time standing still.
func _pictures_drawn(count: int) -> void:
	for i in count:
		await tree.process_frame


func _loads_nothing(when: String) -> void:
	var asked := _loader().asked.size()
	var taken := _loader().taken.size()
	var voice := _voice()
	for i in GAME_PICTURES:
		await _pictures(1)
	eq([_loader().asked.size(), _loader().taken.size()], [asked, taken], when + ": files asked for and taken")
	_same(voice, when)


func _loader() -> FakeLoader:
	return _gate().player.loader as FakeLoader


func _times_asked(file: String) -> int:
	return _loader().asked.filter(func(path: String) -> bool: return path.get_file() == file).size()


## The voices that are not let go, the newest last.
func _voices() -> Array[Voice]:
	var out: Array[Voice] = []
	for child: Node in _gate().player.get_children():
		var voice := child as Voice
		if voice != null and not voice.is_queued_for_deletion():
			out.append(voice)
	return out


func _voice() -> Voice:
	var all := _voices()
	check(not all.is_empty(), "a piece plays")
	return null if all.is_empty() else all[all.size() - 1]


func _same(first: Voice, where: String) -> void:
	check(first != null and _voice() == first and first.playing, where + ": the same voice, still playing")
