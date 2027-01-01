## The hosts at the Shape Race through the game's shell: their lines are asked for at the card, the round is told with
## the players' colors, they stop as the page closes and not as the results come, and "Play here" has them too.
extends "res://tests/music_case.gd"

const HostsGate := preload("res://scripts/party/screens/hosts_gate.gd")
const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const HostsLoader := preload("res://tests/hosts_loader.gd")
const Boards := preload("res://tests/hosts_boards.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")

const READY := "man-ready-set-build"
const FITS := "man-it-fits"
## The search for a match runs on a worker thread.
const MOST_WAITS := 400

var _said: Array[String] = []


func _init() -> void:
	super()
	_said.clear()
	HostsGate.default_loader = func() -> MusicLoader: return HostsLoader.new()
	HostsGate.default_exists = func(path: String) -> bool: return path.ends_with("-1.ogg")


func unmount() -> void:
	super()
	HostsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()
	HostsGate.default_exists = func(_path: String) -> bool: return false


func _talk() -> Talk:
	return _gate().hosts.talk


func _asked() -> Array[String]:
	return (_talk().takes.loader as HostsLoader).asked


func _asked_for(slug: String) -> bool:
	return _asked().any(func(path: String) -> bool: return path.get_file() == slug + "-1.ogg")


func _listen() -> void:
	_said.clear()
	_talk().set_process(false)
	_talk().started.connect(func(slug: String) -> void: _said.append(slug))


func _run_for(pictures: int) -> void:
	for i in pictures:
		page.host.picture(FRAME_MS)
		_talk().step(FRAME_MS / 1000.0)
		await tree.process_frame


# From the first game's card to the second's, a Shape Race.
func _to_shape_card() -> void:
	await _to_card()
	_listen()
	# This headless window is too small for the host to offer a Shape Race by itself.
	_party().kinds = [Result.Game.RALLY, Result.Game.SHAPE_RACE] as Array[int]
	await _to_board()
	_party().next_step()
	await _run_for(2)
	eq(_party().phase, Party.Phase.CARD, "the card")


func _game_match() -> Match:
	return page.host.party_host.shape.game_match


func _to_match() -> void:
	await _to_shape_card()
	await _to_phase(Party.Phase.GAME)
	for i in MOST_WAITS:
		if _game_match() != null:
			break
		OS.delay_msec(5)
		page.host.picture(FRAME_MS)
	check(_game_match() != null, "the match is there")
	# No phone is connected: the players are brought back, so that the match waits for them.
	_game_match().come_back(0)
	await _run_for(1)


func _past_count() -> void:
	await _run_for(40)


func test_the_lines_are_asked_for_at_the_card() -> void:
	await _to_card()
	_listen()
	await _run_for(2)
	check(not _asked_for(READY), "not yet at a Rally's card")
	_party().kinds = [Result.Game.RALLY, Result.Game.SHAPE_RACE] as Array[int]
	await _to_board()
	_party().next_step()
	await _run_for(2)
	check(_asked_for(READY), "at the Shape Race's card")


func test_the_round_is_told_with_the_player_s_color() -> void:
	await _to_match()
	check(_said.has(READY), "ready: %s" % [_said])
	await _past_count()
	var board := _game_match().board_of(0)
	var color: int = _party().players[0].look.color
	var long_line := Line.new("man-{color}-has-the-long-rectangle-but-where-does-it-go", color).slug()
	check(_asked_for(long_line), "the color's line: " + long_line)
	Boards.place(board, 0, 1)
	await _run_for(45)
	check(_said.has(FITS), "it fits: %s" % [_said])


func test_the_ending_is_told_over_the_results_and_stops_as_the_page_closes() -> void:
	await _to_match()
	await _past_count()
	_talk().forget()
	_said.clear()
	var board := _game_match().board_of(0)
	Boards.place(board, 0, board.lies.size())
	await _run_for(1)
	await _to_phase(Party.Phase.RESULTS)
	await _run_for(60)
	check(_said.has("man-they-did-it"), "did it: %s" % [_said])
	_talk().say(Moment.new(Line.new("man-go"), Moment.Rank.WIN))
	await _run_for(1)
	check(_talk().talking(), "talking over the results")
	await _to_board()
	await _run_for(1)
	eq(_talk().talking(), false, "stopped as the page closed")


func test_a_finished_match_is_let_go_as_the_party_is_left() -> void:
	await _to_match()
	await _past_count()
	var board := _game_match().board_of(0)
	Boards.place(board, 0, board.lies.size())
	await _run_for(1)
	var hosts := _gate().hosts
	# Private: nothing else tells what the gate still holds.
	check(hosts._colored == _game_match(), "held while it is read")
	# As the shell calls it once the party is left: there is no host any more.
	hosts.follow(null, false, true)
	eq(hosts._colored, null, "let go")


func test_a_pause_stops_them_and_colorblind_mode_leaves_out_colors() -> void:
	PlayerColors.use(PlayerColors.RED_GREEN)
	await _to_match()
	eq(_talk().colorblind, true, "colorblind")
	# The match is on the screen by now, so the page builds its boards anew with the other colors.
	await _run_for(60)
	PlayerColors.use(PlayerColors.EVERYONE)
	await _past_count()
	_talk().say(Moment.new(Line.new("man-go"), Moment.Rank.WIN))
	check(_talk().talking(), "talking")
	if not await _paused_by(Party.SCREEN):
		return
	await _run_for(1)
	eq(_talk().talking(), false, "stopped")


func test_play_here_tells_the_lone_round_too() -> void:
	var save := HostPage.default_save_path
	var names := NameFile.default_path
	var choices := SetupFile.default_path
	HostPage.default_save_path = run_path("shape_hosts_alone.json")
	NameFile.default_path = run_path("shape_hosts_name.json")
	SetupFile.default_path = run_path("shape_hosts_setup.json")
	DirAccess.remove_absolute(SetupFile.default_path)
	NameFile.new().keep("Mia")
	await _lone_to_shape()
	await _hear_lone_round()
	HostPage.default_save_path = save
	NameFile.default_path = names
	SetupFile.default_path = choices


# "Play here" on a phone, from the title to a Shape Race as its first game.
func _lone_to_shape() -> void:
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.PHONE
	page.safe = SCREENS[1][1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, SCREENS[1][0])
	await _press(page.title, "Play")
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	page.host.set_process(false)
	_listen()
	await _press(page.setup, "Start")
	var first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	_party().kinds = first
	past_goal(_party())
	await _run_for(2)
	await _to_phase(Party.Phase.GAME)


func _hear_lone_round() -> void:
	var scene: ShapeScene = page.shape
	check(scene != null, "the Shape Race is on the screen")
	if scene == null:
		return
	scene.set_process(false)
	# The scene's own time, by hand: its process is what the game calls every picture.
	for i in 120:
		scene._process(0.05)
		_talk().step(0.05)
		await tree.process_frame
	check(_asked_for(READY), "its lines are asked for")
	check(_said.has(READY), "ready: %s" % [_said])
	_talk().say(Moment.new(Line.new("man-go"), Moment.Rank.WIN))
	_party().skip()
	await _run_for(2)
	eq(_talk().talking(), false, "stopped as the page closed")


func _press(on: Control, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null, "a button " + node_name)
	if button != null:
		past_fresh(button)
		button.pressed.emit()
	await settle()
