## Hosting for the party shell, without the lobby's look: the start order with and without a saved party, what the phones
## hear on leaving, a host that cannot start, and the title's way in and back.
extends "res://tests/join_net_case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const PartySave := preload("res://scripts/party/party_save.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

## The tests' own file, never the game's user://party.json; git ignores build/.
static var SAVE_FOLDER: String = run_path("party_hosting_test")
static var SAVE_PATH: String = SAVE_FOLDER + "/party.json"

var host: HostPage


func unmount() -> void:
	for client in clients:
		client.socket.close(-1)
	clients.clear()
	leave_host()
	# The server here is the host's own, freed with it.
	server = null
	super()
	_remove_save()


func tick(delta_ms: int) -> void:
	if host != null and host.party_host != null and host.party_host.party != null:
		host.picture(delta_ms)
	elif server != null:
		server.step(delta_ms)
	for client in clients:
		client.poll()
	OS.delay_msec(1)


func _remove_save() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_FOLDER)
	for path: String in [SAVE_PATH, SAVE_PATH + SavedJson.SECOND_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _saved_players() -> int:
	var players: Array = SavedJson.read(SAVE_PATH, PartySave.VERSION).get("players", [])
	return players.size()


## A host page in the tree, not yet started.
func new_host(port := 0) -> HostPage:
	host = HostPage.new()
	host.bind_address = LOOPBACK
	host.port = port
	host.save_path = SAVE_PATH
	host.rng.seed = 1
	tree.root.add_child(host)
	server = host.server
	return host


func leave_host() -> void:
	if host == null:
		return
	tree.root.remove_child(host)
	host.free()
	host = null
	server = null


func _join() -> Client:
	var client := connect_client()
	client.socket.send_text(join_text())
	check(got(client, 1), "join answered")
	return client


func _players() -> int:
	if host.party_host == null or host.party_host.party == null:
		return -1
	return host.party_host.party.players.size()


func _ask(what: Asks.What) -> bool:
	if _players() < 0:
		return false
	var done := host.party_host.ask(what, host.party_host.party.turn)
	host.picture(PICTURE_MS)
	return done


## A new party with one phone, started by the big screen, so that it is saved; then the host is left.
func _save_a_party() -> void:
	_remove_save()
	new_host()
	check(host.start(), "hosting")
	host.open_party()
	_join()
	check(_ask(Asks.What.START), "started")
	clients.clear()
	leave_host()


func test_hosting_takes_no_step_until_a_party_is_opened() -> void:
	new_host()
	check(host.start(), "hosting")
	await settle()
	check(not host.is_processing(), "not stepping")
	# The server takes saved seats only before its first step.
	check(host.server.restore([], 0), "no step was taken")


func test_an_opened_party_steps_each_picture_and_hears_the_first_phone() -> void:
	new_host()
	check(host.start(), "hosting")
	host.open_party()
	check(host.is_processing(), "stepping")
	eq(host.code().length(), 4, "digits of the code")
	_join()
	eq(_players(), 1, "players")


func test_each_picture_is_told_once() -> void:
	new_host()
	check(host.start(), "hosting")
	host.open_party()
	var told := [0]
	host.stepped.connect(func() -> void: told[0] += 1)
	host.picture(PICTURE_MS)
	host.picture(PICTURE_MS)
	eq(told[0], 2, "told")


func test_the_rest_of_a_millisecond_waits_for_the_next_picture() -> void:
	new_host()
	# 62.5 ms, three times: 62 with 0.5 left, then 63, then 62.
	eq(host.take_ms(0.0625), 62, "first")
	eq(host.take_ms(0.0625), 63, "second")
	eq(host.take_ms(0.0625), 62, "third")


func test_hosting_draws_nothing() -> void:
	new_host()
	check(host.start(), "hosting")
	host.open_party()
	eq(host.find_children("*", "CanvasItem", true, false).size(), 0, "things drawn")
	eq(host.get_child_count(), 2, "the server and the party")


func test_a_saved_party_is_gone_on_with_before_the_first_step() -> void:
	_save_a_party()
	new_host()
	check(host.start(), "hosting")
	check(host.has_saved(), "there is a saved party")
	await settle()
	check(not host.is_processing(), "waits while a question is asked")
	check(host.go_on(), "gone on")
	check(host.is_processing(), "stepping")
	eq(_players(), 1, "players")
	if _players() == 1:
		eq(host.party_host.party.phase, Party.Phase.BOARD, "phase")


func test_after_going_on_fails_the_server_is_started_anew() -> void:
	_save_a_party()
	new_host()
	check(host.start(), "hosting")
	# A step before going on: the server then refuses the seats.
	host.server.step(1)
	check(not host.go_on(), "not gone on")
	check(not host.is_processing(), "still waiting")
	eq(_saved_players(), 1, "the save stays")
	check(host.go_on(), "gone on with the new server")
	eq(_players(), 1, "players")


func test_a_new_party_writes_over_the_save_at_start_only() -> void:
	_save_a_party()
	new_host()
	check(host.start(), "hosting")
	host.open_party()
	_join()
	_join()
	eq(_saved_players(), 1, "the old save before Start")
	check(_ask(Asks.What.START), "started")
	eq(_saved_players(), 2, "the new save")


func test_leaving_tells_the_phones_and_frees_the_port() -> void:
	_save_a_party()
	new_host()
	check(host.start(), "hosting")
	host.open_party()
	var phone := _join()
	var port := host.server.port()
	leave_host()
	check(until(func() -> bool: return phone.state() == WebSocketPeer.STATE_CLOSED), "closed")
	# The reason comes with the close: a message read together with it is dropped by the engine.
	eq(phone.socket.get_close_reason(), "closing", "why")
	eq(_saved_players(), 1, "a party left in the lobby keeps the save")
	var next := TCPServer.new()
	eq(next.listen(port, LOOPBACK), OK, "the port is free")
	next.stop()


func test_leaving_a_party_that_is_over_says_it_ended_and_removes_the_save() -> void:
	_remove_save()
	new_host()
	check(host.start(), "hosting")
	host.open_party()
	var phone := _join()
	check(_ask(Asks.What.START), "started")
	# A party played to its end keeps its save until it is left.
	if _players() == 1:
		host.party_host.party.games_played = host.party_host.party.length
	check(_ask(Asks.What.END), "ended")
	eq(_saved_players(), 1, "kept on the end page")
	leave_host()
	check(until(func() -> bool: return phone.state() == WebSocketPeer.STATE_CLOSED), "closed")
	eq(phone.socket.get_close_reason(), "ended", "why")
	eq(_saved_players(), 0, "removed")


func test_a_taken_port_is_told_in_the_trial_hosts_words() -> void:
	var holder := TCPServer.new()
	eq(holder.listen(0, LOOPBACK), OK, "port held")
	new_host(holder.get_local_port())
	check(not host.start(), "not hosting")
	eq(host.problem(), "Can't host now.\nClose the other game.", "words")
	eq(host.code(), "", "no code")
	host.open_party()
	check(not host.go_on(), "nothing to go on with")
	check(not host.is_processing(), "not stepping")
	holder.stop()


func _shell(kind: Page.Kind) -> Page:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	await mount(page, Vector2i(844, 390))
	return page


func _choose_host(page: Page) -> void:
	(page.title.find_child("Host", true, false) as Button).pressed.emit()
	await settle()


func test_the_host_choice_opens_a_party_and_hides_the_title() -> void:
	var page := await _shell(Page.Kind.PHONE)
	eq(page.host, null, "no host on the title")
	await _choose_host(page)
	check(not page.title.visible, "title hidden")
	if page.host == null:
		check(false, "no host")
		return
	server = page.host.server
	check(page.host.is_processing(), "stepping")
	var refreshes := page.title.refreshes
	page.get_parent().set("size", Vector2i(1280, 800))
	await settle()
	eq(page.title.refreshes, refreshes, "the hidden title is left alone")
	server = null


func test_back_from_the_lobby_closes_the_host_and_shows_the_title() -> void:
	var page := await _shell(Page.Kind.BIG)
	await _choose_host(page)
	if page.host == null:
		check(false, "no host")
		return
	var listening := page.host.server.port()
	check(page.go_back(), "Back used")
	await settle()
	eq(page.host, null, "no host")
	check(page.title.visible, "title shown")
	var held := page.get_viewport().gui_get_focus_owner()
	eq(str(held.name) if held != null else "(none)", "Host", "focus")
	var next := TCPServer.new()
	eq(next.listen(listening, LOOPBACK), OK, "the port is free")
	next.stop()
	check(not page.go_back(), "Back on the title is not used")


func test_a_tv_hosts_at_once() -> void:
	var page := await _shell(Page.Kind.TV)
	check(page.host != null and page.host.is_processing(), "hosting")
	check(not page.title.visible, "title hidden")
