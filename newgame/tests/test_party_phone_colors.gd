## In a party the big screen's "Colorblind mode" counts for every phone; a phone's own counts again when it has left,
## and its file is never written. Host and phones run in one process here, so the host's set is given by `color_set`.
extends "res://tests/party_phone_case.gd"

const ColorHelp := preload("res://scripts/party/color_help.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PhoneColors := preload("res://scripts/party/phone_colors.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const TownState := preload("res://tests/town_state.gd")

## The big screen's set, read by the host in every picture.
var _big := 0


func unmount() -> void:
	_big = 0
	super()


## Every host of these tests tells `_big`, not this process's own choice, which is the phone's.
func mount_host() -> void:
	super()
	hosting.color_set = func() -> int: return _big


## The phone's own saved choice, then the party with the big screen on `set_number`.
func _party_on(set_number: int, own: int) -> void:
	eq(ColorHelp.choose(own), OK, "the phone's own is saved")
	_big = set_number


func _file() -> String:
	return FileAccess.get_file_as_string(ColorHelp.default_path)


## The lobby as _in_lobby makes it, with the big screen's set given before any phone is told.
func _lobby(set_number: int, own: int) -> void:
	_party_on(set_number, own)
	await _in_lobby()


## Every player's color on this phone is the one of this set.
func _shows(set_number: int, when: String) -> void:
	for color in PlayerColors.all().size():
		eq(PlayerColors.of(color), PlayerColors.of_set(set_number, color), "color %d %s" % [color, when])


## The lobby's head of this phone is the one painted in this set.
func _head_is_of(set_number: int, when: String) -> void:
	var client := _phone().player.client
	var look := Heads.own(client.looks(), client.seat())
	var want := Face.paint(PlayerColors.of_set(set_number, look.color), CarParts.worn(look.drawn_hat()))
	var shown := false
	for node: Node in _phone().lobby.find_children("*", "TextureRect", true, false):
		shown = shown or (node as TextureRect).texture == want
	check(shown, "the lobby's head is in set %d %s" % [set_number, when])


## The toy on this phone's own lot, once the town's queue has run, is painted in this set and in no other.
func _lot_is_in(set_number: int, when: String) -> void:
	var lot := _phone().pages.lot
	TownState.run(lot.view)
	lot.finish_drop()
	await _frames()
	var client := _phone().player.client
	var look := Heads.own(client.looks(), client.seat())
	var toy := lot.view.get_node_or_null("Built/Lot0/Toy")
	if toy == null or not lot.is_visible_in_tree():
		check(false, "no lot shown %s" % when)
		return
	for other_set in 3:
		eq(TownState.painted(toy, PlayerColors.of_set(other_set, look.color)), other_set == set_number,
			"the lot's toy is painted in set %d, asked of set %d %s" % [set_number, other_set, when])


func test_a_phones_lot_is_painted_again_when_the_set_changes_in_the_lobby_and_on_the_board() -> void:
	await _lobby(1, 0)
	await _lot_is_in(1, "after the welcome")
	_big = 2
	await _heard()
	await _lot_is_in(2, "after a change in the lobby")
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	settle(CARD_PICTURES)
	await _heard()
	var result := Result.new()
	result.places = [1, 2] as Array[int]
	result.kind = Result.Game.RALLY
	result.finished = true
	var kinds: Array[int] = [Result.Game.RALLY]
	hosting.party.kinds = kinds
	check(hosting.party.game_done(result), "the game is done")
	await _heard()
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	await _watch_moment()
	await _heard()
	eq(hosting.party.phase, Party.Phase.BOARD, "the board")
	await _lot_is_in(2, "on the board")
	_big = 1
	await _heard()
	await _lot_is_in(1, "after a change on the board")


func test_the_phone_shows_the_big_screens_set_and_draws_its_head_again_when_it_changes() -> void:
	await _lobby(1, 2)
	var file := _file()
	_shows(1, "after the welcome")
	_head_is_of(1, "after the welcome")
	for set_number: int in [2, 0, 1]:
		_big = set_number
		await _heard()
		_shows(set_number, "after a change in the lobby")
		_head_is_of(set_number, "after a change in the lobby")
	eq(_file(), file, "the phone's file is as it was")


func test_leaving_by_back_gives_the_phone_its_own_again() -> void:
	await _lobby(1, 2)
	var file := _file()
	_shows(1, "while joined")
	(_seen("LeaveJoin") as Button).pressed.emit()
	await _frames()
	_shows(2, "after Back")
	eq(_file(), file, "the phone's file is as it was")


func test_the_big_screen_closing_the_party_gives_the_phone_its_own_again() -> void:
	await _lobby(1, 2)
	_shows(1, "while joined")
	hosting.leave()
	await _heard()
	_shows(2, "after the big screen closed")


func test_a_set_chosen_at_the_big_screen_is_what_a_phone_is_told_by_default() -> void:
	open_room(0)
	hosting.color_set = ColorHelp.own
	var phone := join_phone("Mia")
	settle()
	eq(phone.party().colors, 0, "off at first")
	eq(ColorHelp.choose(2), OK, "chosen in the lobby")
	settle()
	eq(phone.party().colors, 2, "told at the change")


func test_a_change_during_a_race_waits_for_the_next_page() -> void:
	_party_on(1, 2)
	await _to_game()
	_shows(1, "as the race began")
	_big = 0
	await _heard()
	eq(_phone().player.client.party().colors, 0, "the phone has heard of it")
	_shows(1, "still in the race")
	await _skip()
	_shows(0, "on the results")


func test_a_phone_that_comes_back_in_a_race_paints_its_race_page_in_the_hosts_set() -> void:
	_party_on(1, 2)
	await _to_game()
	var player := _phone().player
	# What a return to the app does when the line has to be opened anew.
	player.client.close()
	_shows(2, "while away")
	eq(player.client.start(LOOPBACK, server.port()), OK, "back on the same host")
	check(until(func() -> bool: return player.race.driving()), "racing again")
	await _heard()
	_shows(1, "back in the race")
	var paper := player.race.find_child("*", false, false) as ColorRect
	var color := PlayerColors.all().find(paper.color)
	check(color >= 0, "the race page's paper is a color of set 1: %s" % paper.color.to_html())


## The line drops without a word, as when a phone walks out of the network's reach: the host's set stays through the
## search and after the phone is back.
func test_a_line_lost_in_a_race_keeps_the_hosts_set_until_the_phone_is_back() -> void:
	_party_on(1, 2)
	await _to_game()
	_shows(1, "racing")
	var client := _phone().player.client
	server._links[server.connection_of(client.seat())].socket.close(-1)
	var searched: Array[JoinClient.State] = []
	# Only the phone runs, so its tries go unanswered: 5 s of pictures, far short of the half minute it gives up after.
	for i in 50:
		_phone().player.picture(100)
		OS.delay_msec(1)
		if not searched.has(client.state()):
			searched.append(client.state())
		_shows(1, "searching, state %d" % client.state())
	check(searched.has(JoinClient.State.RECONNECTING), "the line was never looked for: %s" % [searched])
	check(until(func() -> bool: return _phone().player.race.driving()), "racing again")
	await _heard()
	_shows(1, "back in the race")


func test_after_a_host_restart_the_phone_takes_the_new_hosts_set() -> void:
	_party_on(1, 0)
	open_room(0)
	var phone := join_phone("Mia")
	var colors := PhoneColors.new()
	phone.state_changed.connect(colors.state)
	phone.party_received.connect(colors.told)
	settle()
	# The first party message may be in before the signals were connected.
	colors.told(phone.party())
	_shows(1, "first host")
	drop_host()
	mount_host()
	hosting.open_party()
	check(until(func() -> bool: return phone.state() != JoinClient.State.PLAYING), "the line is lost")
	_big = 2
	phone.close()
	rejoin(phone)
	settle()
	_shows(2, "restarted host")


func test_every_way_out_gives_the_phone_its_own_again_and_a_lost_line_keeps_the_hosts() -> void:
	eq(ColorHelp.choose(2), OK, "own")
	var message := Message.party()
	message.colors = 1
	message.phase = "lobby"
	# Left, another host or the leave button (IDLE); a code wanted again; turned away for a party; gone, ended, full.
	for state: JoinClient.State in [JoinClient.State.IDLE, JoinClient.State.NEEDS_CODE, JoinClient.State.WAITING,
			JoinClient.State.FAILED]:
		var colors := PhoneColors.new()
		colors.told(message)
		_shows(1, "joined")
		colors.state(state)
		_shows(2, "state %d" % state)
	for state: JoinClient.State in [JoinClient.State.RECONNECTING, JoinClient.State.CONNECTING,
			JoinClient.State.JOINING, JoinClient.State.PLAYING]:
		var colors := PhoneColors.new()
		colors.told(message)
		colors.state(state)
		_shows(1, "kept in state %d" % state)
