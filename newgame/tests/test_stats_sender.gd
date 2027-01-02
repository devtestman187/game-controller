## The sender of the outbox's records: asks first, one file at a time, removes what the store took, keeps the rest for
## five minutes, and sends no body that the store's rules would refuse. Requests go to a small server of the test's own.
extends "res://tests/case.gd"

const Sender := preload("res://scripts/stats/sender.gd")
const Outbox := preload("res://scripts/stats/outbox.gd")

const PORTS := [47210, 47211, 47212, 47213, 47214, 47215]
const STORE := "https://firestore.googleapis.com"
const FIVE_MIN_MS := 300000
const START_MS := 1000
const QUIET_FRAMES := 30
const SIZE := Vector2i(64, 64)
const DOCS := "/v1/projects/test-project/databases/(default)/documents/sessions"

var _box_says := true
var _sender_answer: Variant = true
var _asked := 0
var _yes_asks := 1000000
var _now := START_MS
var _server: TCPServer
var _port := 0
var _conns: Array = []
var _seen: Array = []
var _replies: Array = []
var _hold := false

var FOLDER: String:
	get:
		return RunFolder.path.path_join("sender_test")


func _fresh_files() -> void:
	# Nothing is removed outside this run's own folder.
	if not RunFolder.may_remove(FOLDER):
		check(false, "not a run folder: '%s'" % FOLDER)
		return
	if DirAccess.dir_exists_absolute(FOLDER):
		for file in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
		DirAccess.remove_absolute(FOLDER)


func _begin() -> void:
	_fresh_files()
	_listen()
	_seen.clear()
	_replies.clear()
	_hold = false
	_asked = 0
	_yes_asks = 1000000
	_now = START_MS
	_box_says = true
	_sender_answer = true


func _listen() -> void:
	_server = TCPServer.new()
	for p: int in PORTS:
		if _server.listen(p, "127.0.0.1") == OK:
			_port = p
			return
	check(false, "no port free for the test server")


func _said() -> bool:
	return _box_says


func _asked_now() -> Variant:
	_asked += 1
	if _asked > _yes_asks:
		return false
	return _sender_answer


func _clock() -> int:
	return _now


func _new_box() -> Outbox:
	var box := Outbox.new()
	box.folder = FOLDER
	box.allowed = _said
	return box


func _sender(box: Outbox) -> Sender:
	var s := Sender.new()
	s.base = "http://127.0.0.1:%d" % _port
	s.target = {"project": "test-project", "key": "test-key"}
	s.outbox = box
	s.allowed = _asked_now
	s.clock = _clock
	return s


## A finished record as the host's recorder hands it over: the store's fields, two players, only the first sharing.
func _record(id: String, date := "2026-12-31", app := "new 1.2", host_type := "pc") -> Dictionary:
	return {
		"id": id,
		"schema": 3,
		"game": "rally",
		"timeS": 30,
		"date": date,
		"durationS": 30.0,
		"host": {"type": host_type, "app": app},
		"players": [{"player": 1, "share": true, "points": 4}, {"player": 2, "share": false, "points": 9}],
		"rounds": [],
	}


## Puts a record in the outbox, then replaces its file with the text given: a damaged or out-of-rule record.
func _plant(box: Outbox, id: String, record: Dictionary) -> void:
	box.add(_record(id), true)
	_overwrite(FOLDER.path_join(id + ".json"), JSON.stringify(record))


func _overwrite(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)


func _names(box: Outbox) -> PackedStringArray:
	var names := PackedStringArray()
	for path in box.pending():
		names.append(path.get_file())
	return names


func _param(query: String, key_name: String) -> String:
	for part in query.split("&"):
		if part.begins_with(key_name + "="):
			return part.substr(key_name.length() + 1)
	return ""


## The test server: accepts connections, reads each request whole, and answers with the next code (200 when none is left).
func _serve() -> void:
	while _server.is_connection_available():
		_conns.append({"peer": _server.take_connection(), "buf": "", "done": false})
	for c: Dictionary in _conns:
		if not c["done"]:
			_read(c)


func _read(c: Dictionary) -> void:
	var peer: StreamPeerTCP = c["peer"]
	peer.poll()
	var n := peer.get_available_bytes()
	if n > 0:
		var got: Array = peer.get_partial_data(n)
		var data: PackedByteArray = got[1]
		c["buf"] = String(c["buf"]) + data.get_string_from_utf8()
	var buf: String = c["buf"]
	var head_end := buf.find("\r\n\r\n")
	if head_end < 0:
		return
	var head := buf.substr(0, head_end)
	var body := buf.substr(head_end + 4)
	if body.to_utf8_buffer().size() < _length_of(head):
		return
	c["done"] = true
	var request_line := head.split("\r\n")[0].split(" ")
	var parts := request_line[1].split("?", true, 1)
	var query := parts[1] if parts.size() > 1 else ""
	_seen.append({"path": parts[0], "query": query, "body": body})
	if _hold:
		return
	var code: int = 200
	if not _replies.is_empty():
		code = int(_replies.pop_front())
	var reply := "HTTP/1.1 %d Test\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % code
	peer.put_data(reply.to_utf8_buffer())


func _length_of(head: String) -> int:
	for line in head.split("\r\n"):
		if line.to_lower().begins_with("content-length:"):
			return line.substr(15).strip_edges().to_int()
	return 0


## Waits for the condition, serving the test server meanwhile, for at most 10 s.
func _until(done: Callable, limit_ms := 10000) -> bool:
	var stop := Time.get_ticks_msec() + limit_ms
	while not done.call():
		if Time.get_ticks_msec() > stop:
			return false
		_serve()
		await tree.process_frame
	return true


## A bounded wait in which a request would have shown up: the absence of one is checked after it.
func _quiet() -> void:
	for i in QUIET_FRAMES:
		_serve()
		await tree.process_frame


## Every body the server got must meet the store's rules (firebase/firestore.rules).
func _fields_of(got: Dictionary) -> Dictionary:
	var parsed: Variant = JSON.parse_string(String(got["body"]))
	var body: Dictionary = {}
	if parsed is Dictionary:
		body = parsed
	return body.get("fields", {})


func _check_body(got: Dictionary) -> void:
	var fields: Dictionary = _fields_of(got)
	check(not fields.is_empty(), "body is JSON with fields")
	if fields.is_empty():
		return
	var keys: Array = fields.keys()
	keys.sort()
	eq(keys, ["app", "date", "host", "json", "schema"], "body fields")
	var json_text := String(fields["json"]["stringValue"])
	var json_bytes := json_text.to_utf8_buffer().size()
	check(json_bytes >= 1 and json_bytes <= 60000, "json 1..60000 bytes: got %d" % json_bytes)
	eq(typeof(fields["schema"]["integerValue"]), TYPE_STRING, "schema is integer text")
	eq(String(fields["date"]["stringValue"]).length(), 10, "date is 10 characters")
	check(String(fields["app"]["stringValue"]).length() <= 32, "app at most 32 characters")
	check(String(fields["host"]["stringValue"]).length() <= 16, "host at most 16 characters")
	var id := _param(String(got["query"]), "documentId")
	check(id.length() >= 1 and id.length() <= 40, "id 1..40 characters: got %d" % id.length())


func test_base_and_limits_are_the_store_and_the_spec() -> void:
	var s := Sender.new()
	eq(s.base, STORE, "store address")
	eq(Sender.TIMEOUT_S, 20, "limit per file")
	eq(Sender.WAIT_MS, FIVE_MIN_MS, "wait after a failure")
	s.free()


func test_no_target_never_sends() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("no-target"), true)
	var s := _sender(box)
	await mount(s, SIZE)
	s.target = {}
	s.send_pending()
	eq(s.is_sending(), false, "no target: request started")
	await _quiet()
	eq(_seen.size(), 0, "no target: requests got")
	eq(box.pending().size(), 1, "no target: file kept")
	s.target = {"project": "", "key": "test-key"}
	s.send_pending()
	eq(s.is_sending(), false, "empty project: request started")
	await _quiet()
	eq(_seen.size(), 0, "empty project: requests got")
	eq(box.pending().size(), 1, "empty project: file kept")


func test_no_answer_yet_sends_nothing_and_keeps_the_file() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("no-answer"), true)
	var s := _sender(box)
	await mount(s, SIZE)
	s.allowed = Callable()
	s.send_pending()
	eq(s.is_sending(), false, "no answer: request started")
	await _quiet()
	eq(_seen.size(), 0, "no answer: requests got")
	eq(box.pending().size(), 1, "no answer: file kept")


func test_null_answer_sends_nothing_and_keeps_the_file() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("null-answer"), true)
	_sender_answer = null
	var s := _sender(box)
	await mount(s, SIZE)
	s.send_pending()
	eq(s.is_sending(), false, "null answer: request started")
	await _quiet()
	eq(_seen.size(), 0, "null answer: requests got")
	eq(box.pending().size(), 1, "null answer: file kept")


func test_no_sends_nothing_and_empties_the_outbox() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("said-no-1"), true)
	box.add(_record("said-no-2"), true)
	_sender_answer = false
	var s := _sender(box)
	await mount(s, SIZE)
	s.send_pending()
	eq(s.is_sending(), false, "no: request started")
	await _quiet()
	eq(_seen.size(), 0, "no: requests got")
	eq(box.pending().size(), 0, "no: outbox emptied")


func test_yes_sends_one_request_with_the_right_body() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("rec-1"), true)
	var text := FileAccess.get_file_as_string(box.pending()[0])
	var s := _sender(box)
	await mount(s, SIZE)
	s.send_pending()
	var ok := await _until(func() -> bool: return _seen.size() == 1 and not s.is_sending())
	check(ok, "one request reached the server")
	eq(_seen.size(), 1, "requests got")
	if _seen.size() != 1:
		return
	var got: Dictionary = _seen[0]
	eq(got["path"], DOCS, "path")
	eq(got["query"], "documentId=rec-1&key=test-key", "query")
	var fields: Dictionary = _fields_of(got)
	eq(fields["json"]["stringValue"], text, "json is the file's text")
	eq(fields["schema"]["integerValue"], "3", "schema as text")
	eq(fields["date"]["stringValue"], "2026-12-31", "date")
	eq(fields["app"]["stringValue"], "new 1.2", "app")
	eq(fields["host"]["stringValue"], "pc", "host")
	_check_body(got)
	var http: HTTPRequest = s.get("_http")
	eq(int(http.timeout), 20, "request limit in seconds")
	eq(box.pending().size(), 0, "file goes after 200")


func test_409_also_removes_the_file() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("dup-1"), true)
	_replies = [409]
	var s := _sender(box)
	await mount(s, SIZE)
	s.send_pending()
	var ok := await _until(func() -> bool: return _seen.size() == 1 and not s.is_sending())
	check(ok, "request reached the server")
	eq(box.pending().size(), 0, "file goes after 409")


func test_offline_then_back_after_five_minutes() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("rec-off"), true)
	var s := _sender(box)
	# Offline: the test's own server is stopped, so its port refuses at once.
	_server.stop()
	s.base = "http://127.0.0.1:%d" % _port
	await mount(s, SIZE)
	s.send_pending()
	# A refused connection can take a while to report (up to the request's own 20 s limit).
	var failed := await _until(func() -> bool: return not s.is_sending(), 30000)
	check(failed, "refused request ended")
	eq(box.pending().size(), 1, "offline: file kept")
	_listen()
	s.base = "http://127.0.0.1:%d" % _port
	_now = START_MS + FIVE_MIN_MS - 1
	s.send_pending()
	eq(s.is_sending(), false, "4 min 59.999 s: request started")
	await _quiet()
	eq(_seen.size(), 0, "4 min 59.999 s: requests got")
	_now = START_MS + FIVE_MIN_MS
	s.send_pending()
	var ok := await _until(func() -> bool: return _seen.size() == 1 and not s.is_sending())
	check(ok, "request after five minutes reached the server")
	eq(box.pending().size(), 0, "sent after five minutes")


func test_a_no_in_the_middle_stops_the_run_and_waits() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("a1"), true)
	box.add(_record("b2"), true)
	box.add(_record("c3"), true)
	_replies = [200, 500]
	var s := _sender(box)
	await mount(s, SIZE)
	s.send_pending()
	var ok := await _until(func() -> bool: return _seen.size() == 2 and not s.is_sending())
	check(ok, "two requests reached the server, then the run stopped")
	eq(_seen.size(), 2, "requests got: the third file is not tried")
	eq(_names(box), PackedStringArray(["b2.json", "c3.json"]), "files kept")
	s.send_pending()
	eq(s.is_sending(), false, "no new try within five minutes")
	await _quiet()
	eq(_seen.size(), 2, "requests got after the no")
	for got: Dictionary in _seen:
		_check_body(got)


func test_damaged_file_is_removed_without_a_request() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("bad1"), true)
	_overwrite(FOLDER.path_join("bad1.json"), "{not json")
	box.add(_record("ok1"), true)
	var s := _sender(box)
	await mount(s, SIZE)
	s.send_pending()
	var ok := await _until(func() -> bool: return _seen.size() == 1 and not s.is_sending())
	check(ok, "one request reached the server")
	if _seen.size() == 1:
		eq(_param(String(_seen[0]["query"]), "documentId"), "ok1", "only the good file is sent")
	eq(box.pending().size(), 0, "damaged file removed, good file gone after 200")


func test_rules_limits_hold_for_every_body() -> void:
	_begin()
	var box := _new_box()
	var s := _sender(box)
	await mount(s, SIZE)
	var bad := {}
	bad["lim-date"] = _record("lim-date", "2026-12-3")
	bad["lim-app"] = _record("lim-app", "2026-12-31", "x".repeat(33))
	bad["lim-host"] = _record("lim-host", "2026-12-31", "new 1.2", "p".repeat(17))
	var as_text := _record("lim-schema")
	as_text["schema"] = "3"
	bad["lim-schema"] = as_text
	var big := _record("lim-big")
	big["pad"] = "x".repeat(60000)
	bad["lim-big"] = big
	for id: String in bad:
		_plant(box, id, bad[id])
		s.send_pending()
		eq(s.is_sending(), false, "%s: request started" % id)
		await _quiet()
		eq(_seen.size(), 0, "%s: requests got" % id)
		eq(box.pending().size(), 0, "%s: removed" % id)
	var edge := "l".repeat(40)
	box.add(_record(edge, "2026-12-31", "a".repeat(32), "h".repeat(16)), true)
	s.send_pending()
	var ok := await _until(func() -> bool: return _seen.size() == 1 and not s.is_sending())
	check(ok, "edge record reached the server")
	if _seen.size() == 1:
		_check_body(_seen[0])
		eq(_param(String(_seen[0]["query"]), "documentId"), edge, "edge id of 40 characters")


func test_allowed_is_asked_again_before_each_request() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("ask-1"), true)
	box.add(_record("ask-2"), true)
	_yes_asks = 1
	var s := _sender(box)
	await mount(s, SIZE)
	s.send_pending()
	var ok := await _until(func() -> bool: return box.pending().size() == 0 and not s.is_sending())
	check(ok, "the second answer ended the run")
	eq(_seen.size(), 1, "requests got: only the first file")
	eq(_asked, 2, "answers asked: one before each file")


func test_game_running_starts_nothing_until_it_is_over() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("game-1"), true)
	var s := _sender(box)
	await mount(s, SIZE)
	s.set_game_running(true)
	s.send_pending()
	eq(s.is_sending(), false, "game running: request started")
	await _quiet()
	eq(_seen.size(), 0, "game running: requests got")
	eq(box.pending().size(), 1, "game running: file kept")
	s.set_game_running(false)
	s.send_pending()
	var ok := await _until(func() -> bool: return _seen.size() == 1 and not s.is_sending())
	check(ok, "request after the game reached the server")


func test_leaving_the_tree_closes_the_open_request() -> void:
	_begin()
	var box := _new_box()
	box.add(_record("exit-1"), true)
	_hold = true
	var s := _sender(box)
	await mount(s, SIZE)
	s.send_pending()
	var reached := await _until(func() -> bool: return _seen.size() == 1)
	check(reached, "held request reached the server")
	var http: Object = s.get("_http")
	check(is_instance_valid(http), "request node is open while the request runs")
	var vp := s.get_parent()
	vp.remove_child(s)
	s.free()
	eq(is_instance_valid(http), false, "request node closed when the sender left the tree")
