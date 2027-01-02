## The play stats as the game wires them: the answers file, a real party host page, its record, the outbox and a made-up
## store on 127.0.0.1. Every file is in this run's folder; the gate is the test's own.
extends "res://tests/party_case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const StatsGate := preload("res://scripts/stats/stats_gate.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const Store := preload("res://scripts/stats/record_store.gd")
const Wire := preload("res://scripts/stats/stats_wire.gd")
const TextFile := preload("res://scripts/text_file.gd")

const PORTS := [47220, 47221, 47222, 47223]
const HOST_PORTS := [47230, 47231, 47232, 47233]
const QUIET_FRAMES := 20

var _gate: Node
var _page: HostPage
var _record: Node
var _server: TCPServer
var _port := 0
var _conns: Array = []
var _requests: Array[String] = []
var _hold := false
var _target := {"project": "test-project", "key": "test-key"}

var FOLDER: String:
	get:
		return RunFolder.path.path_join("stats_wired_test")


func _fresh_files() -> void:
	# Nothing is removed outside this run's own folder.
	if not RunFolder.may_remove(FOLDER):
		check(false, "not a run folder: '%s'" % FOLDER)
		return
	for folder: String in [FOLDER.path_join("out"), FOLDER]:
		DirAccess.make_dir_recursive_absolute(folder)
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
	NetSavedJson.remove(SharingFile.default_path)


## "yes", "no", "" (not asked), "later" (the file never written) or "damaged".
func _answer(what: String) -> void:
	if what == "yes" or what == "no":
		SharingFile.new().answer_stats(what == "yes")
	elif what == "damaged":
		FileAccess.open(SharingFile.default_path, FileAccess.WRITE).store_string('{"version":1,"stats":"ye')


## The app as it opens: the gate, then a host page with its party.
func _open_app(count := 2) -> void:
	_listen()
	_gate = StatsGate.new()
	_gate.set("folder", FOLDER)
	_gate.set("target", func() -> Dictionary: return _target)
	var sender: Node = _gate.get("sender")
	sender.set("base", "http://127.0.0.1:%d" % _port)
	StatsGate.current = _gate
	tree.root.add_child(_gate)
	_host_page(count)


func _host_page(count: int) -> void:
	_page = HostPage.new()
	_page.bind_address = "127.0.0.1"
	_page.save_path = FOLDER.path_join("party.json")
	for port: int in HOST_PORTS:
		_page.port = port
		tree.root.add_child(_page)
		if _page.start():
			break
		tree.root.remove_child(_page)
	_page.party_host.setup.path = FOLDER.path_join("setup.json")
	StatsGate.join(_page)
	for child in _page.party_host.get_children():
		if child.has_method("hand_over"):
			_record = child
	if _record != null:
		_record.set_process(false)
		_record.set("tuning_path", FOLDER.path_join("tuning.json"))
	_page.party_host.party = _party(count)


func _step(delta_ms := 0) -> void:
	if _record != null:
		_record.call("step", delta_ms)


func _party_now() -> Party:
	return _page.party_host.party


func _begin_party() -> void:
	var party := _party_now()
	party.set_length(3)
	_step()
	party.start()
	_step()


func _one_game() -> void:
	var party := _party_now()
	for i in 3:
		if party.phase != Party.Phase.CARD and party.phase != Party.Phase.GAME:
			party.next_step()
			_step()
	party.step(CARD_MS)
	_step(10)
	_finish(party)
	_step()


## Three games to the end page, then back to the lobby.
func _whole_party() -> void:
	_begin_party()
	for i in 3:
		_one_game()
	var party := _party_now()
	for i in 5:
		if party.phase != Party.Phase.END:
			party.next_step()
			_step()
	check(party.phase == Party.Phase.END, "the party reached its end")
	_ask(party, Party.SCREEN, Asks.What.FRESH)
	_step()


func _close() -> void:
	StatsGate.current = null
	if _page != null:
		_page.free()
		_page = null
	_record = null
	_gate.free()
	_server.stop()
	_conns.clear()
	_requests.clear()
	_hold = false
	_target = {"project": "test-project", "key": "test-key"}


func _files() -> Array[String]:
	var out: Array[String] = []
	for name: String in [Store.OPEN, Store.LAST]:
		if FileAccess.file_exists(FOLDER.path_join(name)):
			out.append(name)
	for file in DirAccess.get_files_at(FOLDER.path_join("out")):
		out.append("out/" + file)
	return out


func _sent_files() -> int:
	return _files().filter(func(name: String) -> bool: return name.begins_with("out/") and name.ends_with(".json")).size()


func _listen() -> void:
	_server = TCPServer.new()
	for port: int in PORTS:
		if _server.listen(port, "127.0.0.1") == OK:
			_port = port
			return
	check(false, "no port free for the test store")


func _serve() -> void:
	while _server.is_connection_available():
		_conns.append({"peer": _server.take_connection(), "text": "", "done": false})
	for c: Dictionary in _conns:
		var peer: StreamPeerTCP = c["peer"]
		peer.poll()
		var waiting := peer.get_available_bytes()
		if c["done"] or waiting <= 0:
			continue
		var got: Array = peer.get_partial_data(waiting)
		var bytes: PackedByteArray = got[1]
		c["text"] = str(c["text"]) + bytes.get_string_from_utf8()
		var text: String = c["text"]
		if not text.contains("\r\n\r\n{") or not text.ends_with("}}}"):
			continue
		c["done"] = true
		_requests.append(text)
		if not _hold:
			peer.put_data("HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_utf8_buffer())


## Serves the store until the condition holds, at most 5 s.
func _until(done: Callable) -> bool:
	var stop := Time.get_ticks_msec() + 5000
	while not done.call() and Time.get_ticks_msec() < stop:
		_serve()
		await tree.process_frame
	return done.call()


## A bounded wait in which a request would have shown up.
func _quiet() -> void:
	for i in QUIET_FRAMES:
		_serve()
		await tree.process_frame


func test_without_a_yes_there_is_no_file_and_no_request() -> void:
	for answer: String in ["", "later", "damaged", "no"]:
		_fresh_files()
		_answer(answer)
		# What an earlier yes left behind goes too.
		Store.write(FOLDER, Store.OPEN, {"record": {}})
		Store.write(FOLDER, Store.LAST, {"ended": 1})
		_open_app()
		check(_record != null, "the host has a record")
		_whole_party()
		await _quiet()
		eq(_files(), [] as Array[String], "files after a party with answer '%s'" % answer)
		eq(_requests.size(), 0, "requests with answer '%s'" % answer)
		_close()


func test_with_a_yes_a_party_ends_in_one_file_and_one_request() -> void:
	_fresh_files()
	_answer("yes")
	_hold = true
	_open_app()
	_whole_party()
	eq(_sent_files(), 1, "records waiting as the lobby comes")
	await _until(func() -> bool: return _requests.size() >= 1)
	await _quiet()
	eq(_requests.size(), 1, "requests")
	var name := _files().filter(func(n: String) -> bool: return n.ends_with(".json") and n.begins_with("out/"))
	check(name.size() == 1 and _requests[0].contains("documentId=" + str(name[0]).get_file().get_basename()),
		"the request is the waiting record's")
	_close()


func test_a_yes_turned_to_no_empties_all_and_stops_the_send() -> void:
	_fresh_files()
	_answer("yes")
	_hold = true
	_open_app()
	_whole_party()
	await _until(func() -> bool: return _requests.size() >= 1)
	var sender: Node = _gate.get("sender")
	check(sender.call("is_sending"), "a send is running")
	_begin_party()
	_one_game()
	check(_files().has(Store.OPEN) and _files().has(Store.LAST), "a party's files are there: %s" % [_files()])
	_answer("no")
	await tree.process_frame
	await tree.process_frame
	eq(_files(), [] as Array[String], "files after the no")
	check(not sender.call("is_sending"), "the running send is stopped")
	_one_game()
	eq(_files(), [] as Array[String], "files after a further game")
	eq(_requests.size(), 1, "no further request")
	_close()


func test_a_phone_without_a_yes_has_nothing_in_the_unfinished_record() -> void:
	_fresh_files()
	_answer("yes")
	_open_app(3)
	var stats: Object = _page.server.stats
	stats.call("take", 1, Wire.Message.share(true))
	stats.call("take", 3, Wire.Message.share(true))
	_begin_party()
	_one_game()
	var saved := Store.read(FOLDER, Store.OPEN)
	var tallies: Dictionary = saved.get("players", {})
	var handed: Dictionary = saved.get("handed", {})
	var held: Dictionary = saved.get("record", {})
	eq(tallies.keys(), ["1", "3"], "tallies of those who said yes")
	eq(handed.keys(), ["1", "3"], "handed in")
	var rounds: Array = held.get("rounds", [])
	eq(rounds.size(), 1, "rounds saved")
	if rounds.size() == 1:
		var round_one: Dictionary = rounds[0]
		var each: Array = round_one.get("each", [])
		eq(each.map(func(e: Dictionary) -> int: return int(str(e["player"]))), [1, 3], "entries of the round")
		# Seat 1 finishes first.
		eq(round_one.get("winner", -1), 1, "the winner, who shares")
	# A yes taken back leaves nothing of them either.
	stats.call("take", 1, Wire.Message.share(false))
	var after: Dictionary = Store.read(FOLDER, Store.OPEN).get("players", {})
	eq(after.keys(), ["3"], "after player 1's no")
	_close()


func test_without_a_store_nothing_is_sent_and_the_outbox_stays_bounded() -> void:
	_fresh_files()
	_answer("yes")
	_target = {}
	_open_app()
	_whole_party()
	await _quiet()
	eq(_requests.size(), 0, "requests")
	eq(_sent_files(), 1, "the record waits")
	var outbox: Object = _gate.get("outbox")
	for i in 60:
		outbox.call("add", {"id": "extra%d" % i}, true)
	eq(_sent_files(), 50, "the outbox keeps the newest 50")
	_close()


func test_a_saved_party_leaves_the_apps_page_times_alone() -> void:
	_fresh_files()
	_answer("yes")
	_open_app()
	_begin_party()
	_one_game()
	var saved := Store.read(FOLDER, Store.OPEN)
	check(not saved.is_empty(), "a party was saved")
	saved["times"]["pages"] = {"title": 999000}
	Store.write(FOLDER, Store.OPEN, saved)
	_page.free()
	_page = null
	var times: Object = _gate.get("times")
	times.call("take_pages")
	times.call("open", "title")
	times.call("step", 2000)
	Store.write(FOLDER, Store.OPEN, saved)
	_host_page(2)
	var handed: Array[Dictionary] = []
	_record.connect("finished", func(record: Dictionary, _yes: bool) -> void: handed.append(record))
	# No saved party stands behind the unfinished record, so it is closed and handed over at once.
	_step()
	eq(handed.size(), 1, "the saved record is handed over")
	if handed.size() == 1:
		var pages: Dictionary = handed[0]["pages"]
		eq(pages.get("title", 0), 2, "the app's own seconds on the title")
	_close()
