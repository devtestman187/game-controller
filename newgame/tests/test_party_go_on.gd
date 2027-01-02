## "Go on with your party?" through the real party page, with its buttons really pressed by a finger and by a remote:
## when it shows, what each answer does, and that no step is taken while it waits.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const PartySave := preload("res://scripts/party/party_save.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const FakeSecretFile := preload("res://tests/fake_secret_file.gd")
const Readability := preload("res://tests/readability.gd")
const SharingGate := preload("res://scripts/party/screens/sharing_gate.gd")
const TitleGate := preload("res://scripts/party/screens/title_gate.gd")
const FakeWorld := preload("res://tests/title_fake_world.gd")

const QUESTION := "Continue your party?"
const PHONE := Vector2i(844, 390)
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]

var page: Page
var phone: JoinClient
## Where the saved party's host listened.
var _port := 0


func unmount() -> void:
	if phone != null:
		phone.close()
		phone.free()
		phone = null
	super()
	page = null
	server = null
	SavedJson.remove(HostPage.default_save_path)


func _until(done: Callable) -> void:
	for i in MAX_TICKS:
		if done.call():
			return
		if page != null and page.host != null and page.host.party_host.party != null:
			page.host.picture(PICTURE_MS)
		phone.step(PICTURE_MS)
		OS.delay_msec(2)


## A party with one phone, started and so saved, and then left.
func _save_a_party() -> void:
	var host := HostPage.new()
	tree.root.add_child(host)
	check(host.start(), "hosting")
	_port = host.server.port()
	host.open_party()
	phone = JoinClient.new()
	phone.secret_file = FakeSecretFile.new()
	eq(phone.start(LOOPBACK, host.server.port(), host.server.code()), OK, "phone started")
	for i in MAX_TICKS:
		if phone.state() == JoinClient.State.PLAYING:
			break
		host.picture(PICTURE_MS)
		phone.step(PICTURE_MS)
		OS.delay_msec(2)
	check(host.party_host.party.players.size() == 1, "one player")
	check(host.party_host.ask(Asks.What.START, host.party_host.party.turn), "started")
	phone.close()
	# Left without a goodbye's clean-up, as an app that was killed.
	host.party_host.tree_exiting.disconnect(host.party_host.leave)
	tree.root.remove_child(host)
	host.free()


func _saved() -> Dictionary:
	return SavedJson.read(HostPage.default_save_path, PartySave.VERSION)


func _open(kind: Page.Kind, screen: Array = [PHONE, Rect2(0, 0, 844, 390)]) -> void:
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.has_touch = func() -> bool: return kind != Page.Kind.TV
	await mount(page, screen[0])


## The node of this name that can be seen, or null.
func _seen(node_name: String) -> Control:
	for node: Node in page.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _words(node_name: String) -> String:
	var node := _seen(node_name)
	return "" if node == null else str(node.get("text"))


## A finger on the button: the mouse a device makes of it, down and up, as the party's other tests press.
func _tap(node_name: String) -> void:
	var button := _seen(node_name)
	check(button != null, node_name + " can be seen")
	if button == null:
		return
	past_fresh(page)
	var at := button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = down
		page.get_viewport().push_input(click)
	await settle()


## One press of a remote's key.
func _key(key: Key) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		page.get_viewport().push_input(e)
	await settle()


func _focused() -> String:
	var held := page.get_viewport().gui_get_focus_owner()
	return "(none)" if held == null else str(held.name)


## Whether the question is up; it is then the only thing asked: no lobby, no step taken.
func _asked() -> bool:
	var shown := _words("GoOnTitle") == QUESTION
	check(shown, "the question shows: got '%s'" % _words("GoOnTitle"))
	if not shown:
		return false
	eq(_words("GoOn"), "Continue", "main button")
	eq(_words("NewParty"), "New party", "other button")
	eq(_focused(), "GoOn", "focus")
	eq(page.lobby, null, "no lobby yet")
	check(not page.host.is_processing(), "no step while the question waits")
	return true


func _not_asked(what: String) -> void:
	eq(_words("GoOnTitle"), "", what + ": no question")
	check(page.lobby != null and page.lobby.visible, what + ": the lobby")
	check(page.host != null and page.host.is_processing(), what + ": stepping")
	eq(page.setup, null, what + ": the same press did not press Start")


func _on_the_board_with_all_away() -> void:
	var party: Party = page.host.party_host.party
	check(party != null, "a party")
	if party == null:
		return
	eq(party.phase, Party.Phase.BOARD, "phase")
	eq(party.players.size(), 1, "players")
	check(not party.players[0].here, "away until the phone is back")
	check(page.board != null and page.board.visible, "the points page")


func test_a_phone_sized_device_asks_at_host_a_party_and_a_finger_goes_on() -> void:
	_save_a_party()
	await _open(Page.Kind.PHONE)
	eq(_words("GoOnTitle"), "", "not on the title")
	await _tap("Host")
	if not _asked():
		return
	for i in 5:
		await tree.process_frame
	check(not page.host.is_processing(), "still waiting")
	await _tap("GoOn")
	await settle()
	eq(_words("GoOnTitle"), "", "the question is gone")
	_on_the_board_with_all_away()
	check(page.host.is_processing(), "stepping")


func test_a_tv_asks_at_start_and_the_remotes_ok_goes_on_without_pressing_the_boards_button() -> void:
	_save_a_party()
	await _open(Page.Kind.TV)
	if not _asked():
		return
	await _key(KEY_ENTER)
	for i in 3:
		page.host.picture(PICTURE_MS)
		await tree.process_frame
	_on_the_board_with_all_away()


## A start of the app with a saved party and nothing answered about data sharing, the title's show still playing.
func _open_unanswered(kind: Page.Kind) -> FakeWorld:
	var world := FakeWorld.new()
	world.over = false
	TitleGate.default_world = func() -> FakeWorld: return world
	SharingGate.later_said = false
	await _open(kind)
	return world


## "Data sharing" is all there is: no host, so no server or network, no question, and the save is untouched.
func _only_data_sharing(save: PackedByteArray) -> void:
	check(_seen("SharingPage") != null, "the page Data sharing is up")
	eq(page.host, null, "no host behind it")
	eq(_words("GoOnTitle"), "", "no question behind it")
	eq(FileAccess.get_file_as_bytes(HostPage.default_save_path), save, "the save is untouched")


func test_a_tv_asks_about_data_sharing_before_its_saved_party() -> void:
	_save_a_party()
	var save := FileAccess.get_file_as_bytes(HostPage.default_save_path)
	var world := await _open_unanswered(Page.Kind.TV)
	eq(_seen("SharingPage"), null, "not while the show plays")
	eq(page.host, null, "and no party yet")
	world.over = true
	await settle()
	_only_data_sharing(save)
	await _tap("Later")
	if not _asked():
		return
	await _key(KEY_ENTER)
	_on_the_board_with_all_away()


func test_a_phone_asks_about_data_sharing_before_its_saved_party() -> void:
	_save_a_party()
	var save := FileAccess.get_file_as_bytes(HostPage.default_save_path)
	var world := await _open_unanswered(Page.Kind.PHONE)
	await _tap("Host")
	_only_data_sharing(save)
	world.over = true
	await _tap("Crash_yes")
	await _tap("Stats_no")
	await _tap("Done")
	eq(page.host, null, "the title again")
	await _tap("Host")
	if not _asked():
		return
	await _tap("GoOn")
	_on_the_board_with_all_away()


func test_a_party_with_every_game_played_goes_on_to_the_end_page() -> void:
	_save_a_party()
	# Saved with every game played.
	var data := _saved()
	data["played"] = data["length"]
	eq(SavedJson.write(HostPage.default_save_path, PartySave.VERSION, data), OK, "written")
	await _open(Page.Kind.BIG)
	await _tap("Host")
	if not _asked():
		return
	await _tap("GoOn")
	eq(page.host.party_host.party.phase, Party.Phase.END, "phase")
	check(page.ending != null, "the end page")


func test_new_party_forgets_the_save_and_opens_the_lobby() -> void:
	_save_a_party()
	await _open(Page.Kind.BIG)
	await _tap("Host")
	if not _asked():
		return
	await _tap("NewParty")
	_not_asked("after New party")
	check(_saved().is_empty(), "the save is forgotten")
	if page.host.party_host.party != null:
		eq(page.host.party_host.party.phase, Party.Phase.LOBBY, "a new lobby")
		eq(page.host.party_host.party.players.size(), 0, "nobody in it")


func test_a_remote_reaches_new_party_and_presses_it() -> void:
	_save_a_party()
	await _open(Page.Kind.TV)
	if not _asked():
		return
	await _key(KEY_UP)
	eq(_focused(), "NewParty", "up from Go on")
	await _key(KEY_ENTER)
	_not_asked("after New party")
	check(_saved().is_empty(), "the save is forgotten")


func test_the_back_button_leads_to_the_title_and_keeps_the_save() -> void:
	_save_a_party()
	await _open(Page.Kind.PHONE)
	await _tap("Host")
	if not _asked():
		return
	await _tap("Back")
	eq(page.host, null, "no host")
	check(page.title.visible, "the title")
	eq(_words("GoOnTitle"), "", "no question")
	check(not _saved().is_empty(), "the save stays")
	await _tap("Host")
	_asked()


func test_the_back_key_and_a_new_size_work_while_the_question_waits() -> void:
	_save_a_party()
	await _open(Page.Kind.TV)
	if not _asked():
		return
	page.get_parent().set("size", Vector2i(1280, 800))
	await settle()
	check(page.go_back(), "Back used")
	await settle()
	eq(page.host, null, "no host")
	check(page.title.visible, "the title")
	check(not _saved().is_empty(), "the save stays")


func test_a_broken_save_is_not_asked_about() -> void:
	var file := FileAccess.open(HostPage.default_save_path, FileAccess.WRITE)
	file.store_string("{not a save")
	file.close()
	await _open(Page.Kind.BIG)
	await _tap("Host")
	_not_asked("broken")


func test_a_save_of_a_newer_version_is_not_asked_about_and_stays() -> void:
	_save_a_party()
	eq(SavedJson.write(HostPage.default_save_path, PartySave.VERSION + 1, _saved()), OK, "written")
	await _open(Page.Kind.TV)
	_not_asked("newer version")
	check(not SavedJson.read(HostPage.default_save_path, PartySave.VERSION + 1).is_empty(), "the file stays")


func test_a_go_on_that_fails_keeps_the_question_and_the_next_press_goes_on() -> void:
	_save_a_party()
	await _open(Page.Kind.TV)
	if not _asked():
		return
	# A step before going on: the server then refuses the seats.
	page.host.server.step(1)
	await _key(KEY_ENTER)
	if not _asked():
		return
	check(not _saved().is_empty(), "the save stays")
	await _key(KEY_ENTER)
	_on_the_board_with_all_away()


func test_a_save_that_breaks_while_the_question_waits_leads_to_a_new_lobby() -> void:
	_save_a_party()
	await _open(Page.Kind.TV)
	if not _asked():
		return
	SavedJson.remove(HostPage.default_save_path)
	await _key(KEY_ENTER)
	_not_asked("save gone")


func test_a_phone_comes_back_with_its_secret_after_go_on() -> void:
	_save_a_party()
	# A secret goes only to the address that gave it.
	HostPage.default_port = _port
	await _open(Page.Kind.TV)
	if not _asked():
		return
	await _key(KEY_ENTER)
	if page.host.party_host.party == null:
		check(false, "not gone on")
		return
	eq(phone.start(LOOPBACK, page.host.server.port()), OK, "phone started")
	_until(func() -> bool: return page.host.party_host.party.players[0].here)
	check(page.host.party_host.party.players[0].here, "back")
	eq(page.host.party_host.party.players.size(), 1, "the same player, no new one")


func test_playing_alone_is_not_asked() -> void:
	_save_a_party()
	await _open(Page.Kind.PHONE)
	await _tap("Play")
	eq(_words("GoOnTitle"), "", "no question")
	await _tap("Done")
	check(page.lobby != null and page.lobby.is_visible_in_tree(), "the lobby")


func test_the_question_reads_well_on_every_screen() -> void:
	for screen: Array in SCREENS:
		_save_a_party()
		await _open(Page.Kind.BIG, screen)
		await _tap("Host")
		if not _asked():
			return
		var size: Vector2i = screen[0]
		var safe: Rect2 = screen[1]
		var result: Dictionary = Readability.check(page, Vector2(size))
		eq(result.faults, [] as Array[String], "readability at %s" % size)
		var rects: Array[Rect2] = []
		for node_name: String in ["GoOnTitle", "GoOn", "NewParty", "Back"]:
			var rect := _seen(node_name).get_global_rect()
			check(safe.grow(0.5).encloses(rect), "%s inside the safe area at %s" % [node_name, size])
			for other in rects:
				check(not other.intersects(rect), "%s clear of the others at %s" % [node_name, size])
			rects.append(rect)
		unmount()
		SavedJson.remove(HostPage.default_save_path)
