## Base of the wired play stats tests: the answers file, a real party host page, its record, the outbox and a made-up
## store on 127.0.0.1. Every file is in this run's folder; the gate is the test's own.
extends "res://tests/party_case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const StatsGate := preload("res://scripts/stats/stats_gate.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const Store := preload("res://scripts/stats/record_store.gd")
const Wire := preload("res://scripts/stats/stats_wire.gd")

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
	_open_gate()
	_host_page(count)


func _open_gate() -> void:
	_listen()
	_gate = StatsGate.new()
	_gate.set("folder", FOLDER)
	_gate.set("target", func() -> Dictionary: return _target)
	var sender: Node = _gate.get("sender")
	sender.set("base", "http://127.0.0.1:%d" % _port)
	StatsGate.current = _gate
	tree.root.add_child(_gate)


## With a `count` of 0 the page keeps the party it opens itself.
func _host_page(count: int, page: HostPage = HostPage.new()) -> void:
	_page = page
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
	if count > 0:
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


## From the results of the last game to the end page.
func _to_end() -> void:
	var party := _party_now()
	for i in 5:
		if party.phase != Party.Phase.END:
			party.next_step()
			_step()
	check(party.phase == Party.Phase.END, "the party reached its end")


## From the end page back to the lobby, which hands the record over.
func _to_lobby() -> void:
	_ask(_party_now(), Party.SCREEN, Asks.What.FRESH)
	_step()


## Three games to the end page, then back to the lobby.
func _whole_party() -> void:
	_begin_party()
	for i in 3:
		_one_game()
	_to_end()
	_to_lobby()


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


## The text of the newest kept record, "" with none.
func _kept_text() -> String:
	var outbox: Object = _gate.get("outbox")
	var paths: PackedStringArray = outbox.call("pending")
	return "" if paths.is_empty() else FileAccess.get_file_as_string(paths[paths.size() - 1])


func _kept_record() -> Dictionary:
	var parsed: Variant = JSON.parse_string(_kept_text())
	return parsed if parsed is Dictionary else {}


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
