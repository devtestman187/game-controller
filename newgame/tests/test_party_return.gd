## Back without a code after the app was closed: the real shell as a phone, "Join a party" really pressed, against a
## real party host over loopback. One secret file and one last-host file outlive the app.
extends "res://tests/party_phone_case.gd"

const SecretFile := preload("res://scripts/join/secret_file.gd")
const FakeLastHost := preload("res://tests/fake_last_host_file.gd")
const JoinPage := preload("res://scripts/join/join_page.gd")

## Longer than the 4 s one attempt may take, far less than the 30 s of looking for a lost host.
const TRY_PICTURES := 60
## A secret no host has given: 32 hex characters.
const NO_SECRET := "00000000000000000000000000000000"

var _secrets := FakeSecretFile.new()
var _last := FakeLastHost.new()
## The port the next host listens on; 0 takes any.
var _port := 0
## Whether a page of this test's app has asked its player for the host's code.
var _asked_for_a_code := false


func start() -> void:
	server = HostServer.new()
	eq(server.start(LOOPBACK, _port), OK, "host started")


## With the big screen gone, only the phone runs.
func tick(delta_ms: int) -> void:
	if hosting != null:
		super(delta_ms)
	elif shell != null and joining(shell).phone != null:
		joining(shell).phone.player.picture(delta_ms)


## The app's two files are this test's, so that a second app reads what the first one kept.
func _keep_files() -> void:
	JoinClient.default_secret_file = func() -> SecretFile: return _secrets
	JoinPage.default_last_host = func() -> FakeLastHost: return _last


## The app is closed: its page leaves the tree and takes the line with it.
func _close_app() -> void:
	var view := shell.get_parent()
	_mounted.erase(view)
	tree.root.remove_child(view)
	view.free()
	shell = null


## The app is opened again and "Join a party" pressed; the player's page is then stepped by the test alone.
func _open_app() -> void:
	shell = Shell.new()
	shell.kind = Shell.Kind.PHONE
	shell.safe = SCREENS[0][1]
	await mount(shell, SCREENS[0][0])
	await _frames()
	_asked_for_a_code = false
	(_seen("Join") as Button).pressed.connect(_watch_for_a_code, CONNECT_ONE_SHOT)
	await _press("Join")
	_phone().player.set_process(false)


func _watch_for_a_code() -> void:
	_phone().player.client.state_changed.connect(func(state: JoinClient.State) -> void:
		_asked_for_a_code = _asked_for_a_code or state == JoinClient.State.NEEDS_CODE)


func _press(node_name: String) -> void:
	var button := _seen(node_name)
	check(button != null, node_name + " can be seen")
	if button == null:
		return
	var at := button.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	await _frames()


## Only the phone runs, for a host that is not there, until the try is over. The states it went through.
func _run_alone() -> Array[JoinClient.State]:
	var client := _phone().player.client
	var states: Array[JoinClient.State] = []
	client.state_changed.connect(func(state: JoinClient.State) -> void: states.append(state))
	for i in TRY_PICTURES:
		_phone().player.picture(100)
		OS.delay_msec(1)
	await _frames()
	return states


## The phone under test (number 1) and another, with one game's points, and then the app closed.
func _played_and_closed() -> void:
	_keep_files()
	await _to_game()
	check(pictures_to(Party.Phase.RESULTS), "game 1 over")
	await _heard()
	check(hosting.party.player(1).points > 0, "points to keep")
	_close_app()
	check(until(func() -> bool: return not hosting.party.player(1).here), "the host saw the app go")


func _back_in(points: int) -> void:
	var player := _phone().player
	check(until(_is_back), "back in")
	await _heard()
	if player.client.party() == null:
		return
	eq(player.client.seat(), 1, "the same seat")
	check(hosting.party.player(1).here, "the same player")
	eq([hosting.party.player(1).points, player.client.party().points], [points, points], "the same points")
	check(_phone().seated() and _phone().pages.is_visible_in_tree(), "the party's page")
	eq(_asked_for_a_code, false, "no code asked for")


func _is_back() -> bool:
	var client := _phone().player.client
	return client.state() == JoinClient.State.PLAYING and client.party() != null


## Today's join page, searching, with none of the quiet try's words.
func _todays_page(what: String) -> void:
	var player := _phone().player
	eq(player.client.state(), JoinClient.State.IDLE, what + ": no try left")
	check(player.found_view.is_visible_in_tree() and not player.form.is_visible_in_tree(), what + ": today's page")
	check(not _phone().turned_away() and not _phone().seated(), what + ": nothing over it")
	eq([player.found_view.message.text, player.form.message.text], ["", ""], what + ": no words")
	check(player.finder.running(), what + ": searching")


func test_the_app_closed_mid_party_is_back_by_pressing_join() -> void:
	await _played_and_closed()
	var points := hosting.party.player(1).points
	_last.kept = ""
	await _open_app()
	await _back_in(points)
	eq(_last.kept, LOOPBACK, "the host is still the last one")


func test_a_restarted_host_that_went_on_lets_the_phone_back() -> void:
	await _played_and_closed()
	var points := hosting.party.player(1).points
	_port = server.port()
	phones.clear()
	other.free()
	other = null
	drop_host()
	mount_host()
	check(hosting.go_on_saved(), "goes on")
	await _open_app()
	await _back_in(points)


func test_a_host_that_is_gone_gives_todays_page_after_one_try_and_keeps_the_secret() -> void:
	await _played_and_closed()
	var kept := _secrets.kept
	phones.clear()
	other.free()
	other = null
	drop_host()
	await _open_app()
	var states := await _run_alone()
	# One attempt's failure and the end of it: no second attempt. Sorted, since a listener added after the try's own
	# hears of the close before it hears of the failure that was closed on.
	states.sort()
	eq(states, [JoinClient.State.IDLE, JoinClient.State.RECONNECTING], "one try")
	_todays_page("host gone")
	eq(_secrets.kept, kept, "the secret is kept")


func test_a_broken_secret_file_means_no_try() -> void:
	_keep_files()
	NameFile.new().keep("Mia")
	open_room(0)
	_secrets.kept = "ws://%s:%d\nnot a secret" % [LOOPBACK, server.port()]
	await _open_app()
	_todays_page("broken file")
	settle()
	eq(hosting.party.players.size(), 0, "nobody came")


func test_an_unknown_secret_gives_todays_page_without_words() -> void:
	_keep_files()
	NameFile.new().keep("Mia")
	open_room(0)
	_secrets.kept = "ws://%s:%d\n%s" % [LOOPBACK, server.port(), NO_SECRET]
	await _open_app()
	check(until(func() -> bool: return _secrets.kept == ""), "the host does not know it: forgotten")
	await _frames()
	_todays_page("unknown secret")


func test_a_party_that_is_on_and_does_not_know_the_phone_gives_todays_page() -> void:
	_keep_files()
	NameFile.new().keep("Mia")
	open_room(0)
	join_phone("Leo")
	await _heard()
	hosting.ask(Asks.What.START, hosting.party.turn)
	settle()
	_secrets.kept = "ws://%s:%d\n%s" % [LOOPBACK, server.port(), NO_SECRET]
	await _open_app()
	settle(TRY_PICTURES)
	await _frames()
	_todays_page("party on")
	eq(hosting.party.players.size(), 1, "not let in")


func test_back_during_the_try_goes_to_the_title_and_closes_it() -> void:
	await _played_and_closed()
	await _open_app()
	var client := _phone().player.client
	eq(client.state(), JoinClient.State.CONNECTING, "trying")
	await _press("LeaveJoin")
	check(_phone() == null and _seen("Join") != null, "the title")
	check(not is_instance_valid(client), "the try's line is gone")
	settle()
	check(not hosting.party.player(1).here, "never got in")


## The big screen is heard by the search and joined with its code, every button pressed.
func _join_by_code() -> void:
	var player := _phone().player
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server.port(), "name": "Den"})
	await _heard()
	player.found_view.code.text = server.code()
	await _press("JoinNow")
	check(until(_is_back), "joined by code")
	await _heard()


## The try made by itself finds nothing; the screen is back later and its code is typed wrong. The kept secret, sent
## with the code, is what says who this is.
func test_a_wrong_code_typed_by_hand_still_gives_the_seat_back_by_the_secret() -> void:
	await _played_and_closed()
	var points := hosting.party.player(1).points
	_port = server.port()
	phones.clear()
	other.free()
	other = null
	drop_host()
	await _open_app()
	await _run_alone()
	_todays_page("the unasked try failed")
	mount_host()
	check(hosting.go_on_saved(), "goes on")
	var player := _phone().player
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server.port(), "name": "Den"})
	await _heard()
	var wrong := "%04d" % ((server.code().to_int() + 1) % 10000)
	check(wrong != server.code(), "the code is wrong")
	player.found_view.code.text = wrong
	await _press("JoinNow")
	await _back_in(points)


## Mia in the lobby, then out by Back and "Join a party" once more.
func _left_the_lobby_and_came_again() -> void:
	_keep_files()
	await _in_lobby()
	_phone().player.set_process(false)
	await _press("LeaveJoin")
	check(_phone() == null, "the title")
	await _press("Join")
	_phone().player.set_process(false)


func test_after_back_from_the_lobby_no_try_is_made_by_itself() -> void:
	await _left_the_lobby_and_came_again()
	_todays_page("left on purpose")
	await _press("LeaveJoin")
	await _press("Join")
	_phone().player.set_process(false)
	_todays_page("and again")


func test_the_try_is_back_once_the_player_joins_that_host_again() -> void:
	await _left_the_lobby_and_came_again()
	await _join_by_code()
	await _lose_the_line_and_leave()
	await _press("Join")
	eq(_phone().player.client.state(), JoinClient.State.CONNECTING, "tried by itself")


func test_after_a_lost_line_the_try_stays() -> void:
	_keep_files()
	await _in_lobby()
	await _lose_the_line_and_leave()
	await _press("Join")
	eq(_phone().player.client.state(), JoinClient.State.CONNECTING, "tried by itself")


func test_after_the_app_starts_anew_the_try_is_back() -> void:
	await _left_the_lobby_and_came_again()
	_close_app()
	await _open_app()
	eq(_phone().player.client.state(), JoinClient.State.CONNECTING, "tried by itself")


## The host cuts the line and the phone, on "Finding the screen…", leaves by its Back.
func _lose_the_line_and_leave() -> void:
	var client := _phone().player.client
	server._links[server.connection_of(client.seat())].socket.close(-1)
	for i in TRY_PICTURES:
		if client.state() != JoinClient.State.PLAYING:
			break
		_phone().player.picture(100)
		OS.delay_msec(1)
	await _frames()
	await _press("LostBack")
	check(_phone() == null, "the title")


## The kept secret is for a host that takes the line and never answers, so the try lasts as long as a test needs.
func _open_app_while_the_last_host_is_deaf() -> TCPServer:
	var deaf := TCPServer.new()
	eq(deaf.listen(0, LOOPBACK), OK, "a deaf host")
	_keep_files()
	NameFile.new().keep("Mia")
	open_room(0)
	_secrets.kept = "ws://%s:%d\n%s" % [LOOPBACK, deaf.get_local_port(), NO_SECRET]
	await _open_app()
	eq(_phone().player.client.state(), JoinClient.State.CONNECTING, "trying")
	return deaf


func _say(address: String) -> void:
	(_phone().player.finder as Object).call("say", {"address": address, "port": server.port(), "name": "Den"})
	_phone().player.picture(100)
	await _frames()


func test_games_are_shown_during_the_try_and_joining_one_ends_it() -> void:
	var deaf := await _open_app_while_the_last_host_is_deaf()
	var player := _phone().player
	eq([player.found_view.message.text, player.form.message.text], ["", ""], "none of the try's words")
	await _say(LOOPBACK)
	check(player.finder.running(), "searching during the try")
	# A name that is no kind of device reads "Game", then the address's last part.
	eq(_words("Found"), "Found Game 1", "the game found")
	_phone().player.found_view.code.text = server.code()
	await _press("JoinNow")
	check(until(_is_back), "in the other game")
	deaf.stop()


func test_picking_a_game_ends_the_try() -> void:
	var deaf := await _open_app_while_the_last_host_is_deaf()
	await _say(LOOPBACK)
	await _say("192.168.0.9")
	# The list's half second: a list that has just appeared takes no press.
	_phone().player.picture(500)
	await _press("Host1")
	eq(_phone().player.client.state(), JoinClient.State.IDLE, "the try is over")
	check(_seen("CodeField") != null, "the picked game's code box")
	deaf.stop()


func test_typing_a_code_ends_the_try() -> void:
	var deaf := await _open_app_while_the_last_host_is_deaf()
	await _say(LOOPBACK)
	await _press("CodeField")
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_1
		key.unicode = "1".unicode_at(0)
		key.pressed = down
		shell.get_viewport().push_input(key)
	await _frames()
	eq(_phone().player.found_view.code.text, "1", "typed")
	eq(_phone().player.client.state(), JoinClient.State.IDLE, "the try is over")
	deaf.stop()


func test_choosing_to_type_the_address_ends_the_try() -> void:
	var deaf := await _open_app_while_the_last_host_is_deaf()
	await _press("TypeIt")
	eq(_phone().player.client.state(), JoinClient.State.IDLE, "the try is over")
	check(_phone().player.form.is_visible_in_tree(), "the address form")
	deaf.stop()


func test_the_stored_host_is_read_only_from_a_whole_file() -> void:
	var file := FakeSecretFile.new()
	file.kept = "ws://192.168.1.20:47810\n" + NO_SECRET
	var host := file.host()
	eq([host.address, host.port] if host != null else [], ["192.168.1.20", 47810], "an address and port")
	file.kept = "ws://[fe80::1]:5000\n" + NO_SECRET
	host = file.host()
	eq([host.address, host.port] if host != null else [], ["fe80::1", 5000], "brackets off")
	for broken: String in ["", "ws://192.168.1.20:47810", "192.168.1.20:47810\n" + NO_SECRET,
			"ws://192.168.1.20:0\n" + NO_SECRET, "ws://192.168.1.20:65536\n" + NO_SECRET,
			"ws://192.168.1.20:047810\n" + NO_SECRET, "ws://somewhere:47810\n" + NO_SECRET,
			"ws://192.168.1.20:47810\n" + NO_SECRET.left(31)]:
		file.kept = broken
		check(file.host() == null, "no host from " + broken.c_escape())
