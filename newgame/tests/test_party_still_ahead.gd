## Every way to a first race finds the town and the drivers' outlines made, a piece a picture: by the shell while no
## game is on the screen (the title, the question, the lobby, setup), and what is still missing by the get-ready card.
extends "res://tests/party_whole_case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const FakeSecretFile := preload("res://tests/fake_secret_file.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const Result := preload("res://scripts/party/party_result.gd")
const TownState := preload("res://tests/town_state.gd")

## The town: the lawn, the road in 12, the start line and pads, the worn earth in 5 and 19 for its sides, the hedge in
## 9, the houses' meshes, the plants', the standing mesh, the ramps' and the packing.
const TOWN := 1 + 12 + 1 + 24 + 9 + 2 + 1 + 1 + 1
## A rally has one car of each of 4 colors: its driver's head in 4 pieces, 7 poses built and 7 outlined.
const DRIVERS := 4 * (4 + 7 + 7)
const EARLY := TOWN + DRIVERS
## The card also paints a plain and a happy face for each car, each in 6 pieces.
const CARD := EARLY + 8 * 6
## A screen's picture at 60 a second, and the card's 3 s of them with room to spare.
const SCREEN_MS := 16
const CARD_PICTURES := 195
## The goal's 5 s of a screen's pictures, with room to spare.
const GOAL_PICTURES := 400

var _saved_phone: JoinClient


func unmount() -> void:
	if _saved_phone != null:
		_saved_phone.close()
		_saved_phone.free()
		_saved_phone = null
	super()


func _forget() -> void:
	Scenery.forget()
	Poses.forget()
	DriverMesh.forget()
	HeadPicture.forget()


## The engine's own pictures: each makes at most one piece. Returns how many were made.
func _shell_pictures(page: Page, count: int) -> int:
	var first: int = page.ahead.left()
	for i in count:
		var before: int = page.ahead.left()
		await tree.process_frame
		check(before - page.ahead.left() <= 1, "one piece a picture, made %d" % (before - page.ahead.left()))
	return first - page.ahead.left()


## The card's pictures to the race, one piece each at most. The picture that opens the race has nothing to build.
func _to_race(page: Page) -> void:
	var built: Array[int] = []
	for i in CARD_PICTURES:
		built = [Scenery.builds, Poses.builds, DriverMesh.kept()]
		var card := page.card
		var before := 0 if card == null else card.ahead.left()
		page.host.picture(SCREEN_MS)
		if card != null:
			check(before - card.ahead.left() <= 1, "one piece a card's picture")
		if page.rally != null:
			break
	check(page.rally != null, "the race is up after the card's usual 3 s")
	eq([Scenery.builds, Poses.builds, DriverMesh.kept()], built, "built by the race's first picture")
	eq(Scenery.builds, 1, "towns")


func test_the_big_screen_s_start_finds_all_made_in_the_lobby() -> void:
	_forget()
	await open_big()
	# The town comes first, a piece a picture; the race's pieces start once it stands.
	for i in CARD_PICTURES:
		if not big.town.is_building():
			break
		await tree.process_frame
	check(not big.town.is_building(), "the town stands")
	check(await _shell_pictures(big, 10) == 10, "a lobby that stands makes a piece every picture")
	await _shell_pictures(big, EARLY)
	eq(big.ahead.left(), 0, "all made in the lobby")
	eq(Scenery.builds, 1, "the town")
	eq(Poses.builds, 4, "outlines")
	party().join(1, 1)
	big.lobby.refresh()
	await press(big, "Start")
	var setup_start := seen(big, "Start") as Button
	setup_start.pressed.emit()
	past_goal(party())
	_to_race(big)


## The goal page has no game on it either, so what the lobby did not make is made during its 5 s.
func test_a_party_that_waits_out_the_goal_has_the_race_up_after_the_card() -> void:
	await open_big()
	# The lobby has not stood a picture.
	big.set_process(false)
	_forget()
	for i in 2:
		party().join(i + 1, i + 1)
		party().player(i + 1).name = ["Ava", "Sam"][i]
	big.lobby.refresh()
	await press(big, "Start")
	(seen(big, "Start") as Button).pressed.emit()
	eq(party().phase, Party.Phase.GOAL, "the goal")
	var whole: int = big.ahead.left()
	check(whole > 0, "there is something to make")
	# The players have just joined, which holds the pieces back for a moment of the pictures' own time.
	var now_ms: Array[int] = [0]
	big.ahead.clock = func() -> int: return now_ms[0]
	big.set_process(true)
	for i in GOAL_PICTURES:
		if party().phase != Party.Phase.GOAL:
			break
		now_ms[0] += SCREEN_MS
		big.host.picture(SCREEN_MS)
		var before: int = big.ahead.left()
		await tree.process_frame
		check(before - big.ahead.left() <= 1, "one piece a picture of the goal")
	eq(party().phase, Party.Phase.CARD, "the goal ends by itself")
	eq(big.ahead.left(), 0, "all made during the goal, of %d" % whole)
	_to_race(big)


func test_a_phone_s_start_at_once_leaves_the_rest_to_the_card() -> void:
	await open_big()
	# The lobby has not stood a picture.
	big.set_process(false)
	_forget()
	var phone := await add_phone("Mia")
	await press(phone, "ImReady")
	var start := seen(phone, "Start") as Button
	check(start != null and not start.disabled, "the phone may start")
	start.pressed.emit()
	for i in MOST_PICTURES:
		if big.card != null:
			break
		past_goal(party())
		OS.delay_msec(2)
		big.host.picture(1)
		joining(phone).phone.player.picture(1)
	check(big.card != null, "the card is up")
	# The phone's last message may have given the card a picture already, and the lobby painted Mia's own plain face.
	var left: int = big.card.ahead.left()
	check(left >= CARD - 6 - HEARD_PICTURES, "nearly all is left to the card: %d" % left)
	_to_race(big)
	eq(Poses.builds, 4, "outlines")


## The moment after a won game, on the big screen, with the race's pieces all still to do: a player who picked a new
## hat leaves some, and here nothing was made.
func _to_the_moment() -> bool:
	await open_big()
	for i in 2:
		party().join(i + 1, i + 1)
		party().player(i + 1).name = ["Ava", "Sam"][i]
	big.lobby.refresh()
	await press(big, "Start")
	await press(big, "Start")
	past_goal(party())
	party().step(Party.CARD_MS)
	big.host.picture(FRAME_MS)
	await settle()
	var result := Result.new()
	result.places = [1, 2] as Array[int]
	check(party().game_done(result), "the game is taken")
	await heard()
	await press(big, "Next")
	eq(party().phase, Party.Phase.REWARD, "the moment")
	# The town stands, so that it is not what holds the race's pieces back.
	TownState.run(big.town.view)
	_forget()
	big.ahead = RaceAhead.new(true)
	big.ahead.follow(party().players)
	# Long after they joined, so that only the moment holds the pieces back.
	big.ahead.clock = func() -> int: return Time.get_ticks_msec() + RaceAhead.HOLD_MS
	return party().phase == Party.Phase.REWARD


func test_no_race_piece_is_made_while_the_moment_plays_and_the_race_is_whole_all_the_same() -> void:
	if not await _to_the_moment():
		return
	var whole: int = big.ahead.left()
	check(whole > 0, "there is something to make")
	eq(await _shell_pictures(big, 10), 0, "nothing made in the moment")
	# Both buttons are pressed as early as they count: "Go on" after the moment's 1.5 s, "Next game" at once.
	pictures(MOMENT_DEAF_PICTURES)
	await press(big, "GoOn")
	eq(party().phase, Party.Phase.BOARD, "the board")
	TownState.run(big.town.view)
	check(await _shell_pictures(big, 3) == 3, "on the board it goes on, a piece every picture")
	check(big.board.next.is_visible_in_tree() and not big.board.next.disabled, "Next game can be pressed")
	big.board.next.pressed.emit()
	await settle()
	check(big.card != null, "Get ready")
	_to_race(big)


## A party with one phone, started and so saved, and then left; returns its port.
func _save_a_party() -> int:
	var host := HostPage.new()
	tree.root.add_child(host)
	check(host.start(), "hosting")
	var port := host.server.port()
	host.open_party()
	_saved_phone = JoinClient.new()
	_saved_phone.secret_file = FakeSecretFile.new()
	eq(_saved_phone.start(LOOPBACK, port, host.server.code()), OK, "phone started")
	_pump(host, func() -> bool: return _saved_phone.party() != null)
	_saved_phone.ask("ready", _saved_phone.party().turn)
	_pump(host, func() -> bool: return _saved_phone.party().can_start)
	_saved_phone.ask("start", _saved_phone.party().turn)
	_pump(host, func() -> bool: return host.party_host.party.phase == Party.Phase.CARD)
	tree.root.remove_child(host)
	host.free()
	return port


func _pump(host: HostPage, done: Callable) -> void:
	for i in MAX_TICKS:
		if done.call():
			return
		if host.party_host.party != null:
			host.picture(PICTURE_MS)
		_saved_phone.step(PICTURE_MS)
		OS.delay_msec(2)
	check(false, "the line answered")


func test_go_on_makes_pieces_on_the_question_and_finds_them_made() -> void:
	# A secret goes only to the address that gave it.
	HostPage.default_port = _save_a_party()
	_forget()
	var page := await _page(Page.Kind.BIG, BIG_SIZE)
	page.title.main.pressed.emit()
	await settle()
	check(seen(page, "GoOn") != null, "the question is up")
	page.host.set_process(false)
	await _shell_pictures(page, EARLY)
	eq(page.ahead.left(), 0, "all made while the question stands")
	(seen(page, "GoOn") as Button).pressed.emit()
	await settle()
	eq(_saved_phone.start(LOOPBACK, page.host.server.port()), OK, "phone back")
	_pump(page.host, func() -> bool: return page.host.party_host.party.players[0].here)
	check(page.board != null, "the board is up")
	page.board.next.pressed.emit()
	await settle()
	_to_race(page)


func test_play_here_makes_pieces_on_the_title_and_the_card_finishes() -> void:
	_forget()
	var page := await _page(Page.Kind.PHONE, PHONE_SIZE)
	check(await _shell_pictures(page, 10) == 10, "the title makes a piece every picture")
	await _shell_pictures(page, EARLY)
	eq(page.ahead.left(), 0, "all made on the title")
	(seen(page, "Play") as Button).pressed.emit()
	await settle()
	(seen(page, "Done") as Button).pressed.emit()
	await settle()
	# The lobby's Start, which brings setup.
	(seen(page, "Start") as Button).pressed.emit()
	await settle()
	page.host.set_process(false)
	# Alone, the first game may be a puzzle, which needs none of this.
	var rallies: Array[int] = [0, 0, 0]
	page.host.party_host.party.offered = rallies
	(seen(page, "Start") as Button).pressed.emit()
	past_goal(page.host.party_host.party)
	page.host.picture(SCREEN_MS)
	await settle()
	check(page.card != null, "the card is up")
	_to_race(page)


func test_a_phone_that_joins_makes_no_more() -> void:
	_forget()
	var page := await _page(Page.Kind.PHONE, PHONE_SIZE)
	page.set_process(false)
	_forget()
	page.set_process(true)
	(seen(page, "Join") as Button).pressed.emit()
	var left: int = page.ahead.left()
	check(left > 0, "not all was made yet")
	await _shell_pictures(page, 5)
	eq(page.ahead.left(), left, "nothing more for a phone that steers another screen's game")
