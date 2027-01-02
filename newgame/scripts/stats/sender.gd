## Sends the outbox's finished party records to the store, one file at a time, when main asks (title, lobby, end page).
## The same request as the party host's uploader (packages/party_host/lib/src/session_uploader.dart). It starts nothing by
## itself, and starts no new file while a game runs (set_game_running); a file in flight finishes. Must be in the tree.
extends Node

const Outbox := preload("res://scripts/stats/outbox.gd")

const BASE := "https://firestore.googleapis.com"
## The most one request may take, in seconds.
const TIMEOUT_S := 20
## After a failed request nothing is tried again for this long, in ms.
const WAIT_MS := 300000
## The store's limits (firebase/firestore.rules), counted in bytes, which are never fewer than its characters.
const MAX_JSON_BYTES := 60000
const MAX_APP_BYTES := 32
const MAX_HOST_BYTES := 16
const DATE_LENGTH := 10

## The store's address. Only the tests replace it, with a 127.0.0.1 server of their own.
var base := BASE
## {project, key}, handed in by main. No project (empty or missing) = never a request.
var target: Dictionary = {}
var outbox: Outbox
## Asked before every request. Only a true answer sends; a false one also empties the outbox; any other sends nothing.
var allowed: Callable
## Milliseconds now. The tests replace it.
var clock: Callable = Time.get_ticks_msec

var _http: HTTPRequest
var _current := ""
var _game_running := false
var _failed := false
var _failed_at_ms := 0


## The one public function. Sends the oldest file, then the next after each 200 or 409, until the list is empty, a game
## runs, or a request fails (then nothing is tried for five minutes).
func send_pending() -> void:
	if outbox == null or not is_inside_tree() or is_sending() or _waiting():
		return
	_next()


## Main says a game runs (true) or is over (false). While one runs no new file is started.
func set_game_running(on: bool) -> void:
	_game_running = on


func is_sending() -> bool:
	return _current != ""


func _next() -> void:
	if _game_running or str(target.get("project", "")) == "":
		return
	for path: String in outbox.pending():
		if _game_running or not _allowed_now():
			return
		var body := _body_of(path)
		if body == "":
			outbox.remove(path)
			continue
		_send(path, body)
		return


## Stops a request in flight: for when the answer turns to no.
func cancel() -> void:
	if _http != null:
		_http.cancel_request()
	_current = ""


## Asked before every request. A false answer empties the outbox; a missing or any other answer only sends nothing.
func _allowed_now() -> bool:
	if not allowed.is_valid():
		return false
	var answer: Variant = allowed.call()
	if typeof(answer) != TYPE_BOOL:
		return false
	if answer == false:
		outbox.empty()
		return false
	return true


## The request body for a file, or "" when the store's rules would refuse it (the file is then removed, unsent).
func _body_of(path: String) -> String:
	if not Outbox._valid_id(path.get_file().trim_suffix(".json")):
		return ""
	var text := FileAccess.get_file_as_string(path)
	var size := text.to_utf8_buffer().size()
	if size < 1 or size > MAX_JSON_BYTES:
		return ""
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return ""
	var record: Dictionary = json.data
	var host: Dictionary = {}
	if record.get("host") is Dictionary:
		host = record["host"]
	var schema: Variant = record.get("schema")
	var date: Variant = record.get("date")
	if not _is_whole(schema) or typeof(date) != TYPE_STRING or str(date).length() != DATE_LENGTH:
		return ""
	var app := _text_of(host.get("app"))
	var kind := _text_of(host.get("type"))
	if app.to_utf8_buffer().size() > MAX_APP_BYTES or kind.to_utf8_buffer().size() > MAX_HOST_BYTES:
		return ""
	return JSON.stringify({"fields": {
		"json": {"stringValue": text},
		"schema": {"integerValue": str(int(schema))},
		"date": {"stringValue": str(date)},
		"app": {"stringValue": app},
		"host": {"stringValue": kind},
	}})


func _send(path: String, body: String) -> void:
	var id := path.get_file().trim_suffix(".json")
	var url := "%s/v1/projects/%s/databases/(default)/documents/sessions?documentId=%s" % [
		base, str(target["project"]).uri_encode(), id]
	var key := str(target.get("key", ""))
	if key != "":
		url += "&key=" + key.uri_encode()
	_current = path
	var http := _request()
	http.timeout = TIMEOUT_S
	if http.request(url, PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, body) != OK:
		_record_failure()


func _request() -> HTTPRequest:
	if _http == null:
		_http = HTTPRequest.new()
		_http.request_completed.connect(_on_completed)
		add_child(_http)
	return _http


func _on_completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var path := _current
	_current = ""
	if result == HTTPRequest.RESULT_SUCCESS and (code == 200 or code == 409):
		_failed = false
		outbox.remove(path)
		_next()
	else:
		_record_failure()


func _record_failure() -> void:
	_current = ""
	_failed = true
	_failed_at_ms = int(clock.call())


func _waiting() -> bool:
	return _failed and int(clock.call()) - _failed_at_ms < WAIT_MS


func _exit_tree() -> void:
	if _http != null:
		_http.cancel_request()
		remove_child(_http)
		_http.free()
		_http = null
	_current = ""


static func _is_whole(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) != TYPE_FLOAT:
		return false
	var number: float = value
	return number == floorf(number)


static func _text_of(value: Variant) -> String:
	if typeof(value) != TYPE_STRING:
		return ""
	return value
