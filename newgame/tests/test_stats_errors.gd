## The game's own script errors: counted always, written for the app only with a crash yes, and never with a player's
## name in them. Errors are handed to the logger as the engine does; every path is under build/probe.
extends "res://tests/case.gd"

const ErrorNotes := preload("res://scripts/stats/error_notes.gd")
const Start := preload("res://scripts/start.gd")
const AppWire := preload("res://scripts/stats/app_wire.gd")
const AppFile := preload("res://scripts/stats/app_file.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Names := preload("res://scripts/party/party_names.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const PhoneStats := preload("res://scripts/stats/phone_stats.gd")
const HeardNames := preload("res://scripts/stats/heard_names.gd")

const FOLDER := "res://build/probe/stats_errors_test"
const PATH := FOLDER + "/errors.jsonl"
const ANSWERS := FOLDER + "/data_sharing.json"
const OWN_NAME := FOLDER + "/party_name.json"
const FROM_APP := FOLDER + "/from_app.json"
const SCRIPT := "res://scripts/x.gd"


## Clean files, no name heard yet, and the paths replaced; returns the paths to put back. The names of other tests
## stay forgotten: a name of one letter among them would change the texts here.
func _begin() -> Array[String]:
	HeardNames._names.clear()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for path: String in [PATH, ANSWERS, OWN_NAME, FROM_APP]:
		SavedJson.remove(path)
	var before: Array[String] = [SharingFile.default_path, NameFile.default_path, AppFile.default_path,
		ErrorNotes.default_path]
	SharingFile.default_path = ANSWERS
	NameFile.default_path = OWN_NAME
	AppFile.default_path = FROM_APP
	ErrorNotes.default_path = PATH
	return before


func _end(before: Array[String]) -> void:
	SharingFile.default_path = before[0]
	NameFile.default_path = before[1]
	AppFile.default_path = before[2]
	ErrorNotes.default_path = before[3]


func _say(notes: ErrorNotes, text: String, script := SCRIPT, kind := Logger.ERROR_TYPE_SCRIPT) -> void:
	# function, file, line, code, rationale, editor_notify, error_type, script_backtraces
	notes._log_error("f", script, 12, text, "", false, kind, [])


func _lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line in FileAccess.get_file_as_string(PATH).split("\n", false):
		var held: Dictionary = JSON.parse_string(line)
		out.append(held)
	return out


func _texts() -> Array[String]:
	var out: Array[String] = []
	for held in _lines():
		var text: String = held["text"]
		out.append(text)
	return out


func _yes() -> ErrorNotes:
	SharingFile.new().answer_crash(true)
	return ErrorNotes.new(true)


func test_a_lobby_name_is_written_as_name_in_any_case_and_in_the_script_too() -> void:
	var before := _begin()
	# As a host hears it: from a phone's hello.
	Names.from_wire(Names.to_wire("Quillon"))
	_say(_yes(), "No seat for QUILLON or quillon", "res://x/Quillon.gd")
	eq(_lines(), [{"text": "No seat for [name] or [name]", "script": "res://x/[name].gd", "line": 12.0}] as Array[Dictionary],
		"the line")
	_end(before)


func test_accented_curly_and_wire_forms_of_a_name_are_hidden() -> void:
	var before := _begin()
	Names.clean("Zoë")
	Names.clean("D'Arvo")
	var notes := _yes()
	_say(notes, "ZOË and D’Arvo")
	_say(notes, "bad key " + Marshalls.utf8_to_base64("Zoë"))
	eq(_texts(), ["[name] and [name]", "bad key [name]"] as Array[String], "the texts")
	_end(before)


func test_a_numbered_double_is_hidden_as_it_is_shown() -> void:
	var before := _begin()
	# Ten characters, cut to eight before its number.
	Names.unique("Wilhelmina", ["Wilhelmina"] as Array[String])
	_say(_yes(), "Wilhelmi 2 left")
	eq(_texts(), ["[name] left"] as Array[String], "the text")
	_end(before)


func test_the_longer_of_two_names_is_hidden_whole() -> void:
	var before := _begin()
	Names.clean("Ysa")
	Names.clean("Ysabella")
	_say(_yes(), "Ysabella and Ysa")
	eq(_texts(), ["[name] and [name]"] as Array[String], "the text")
	_end(before)


func test_the_own_name_of_this_device_is_hidden_from_the_start() -> void:
	var before := _begin()
	# Written by hand, as a file of an earlier run: nothing in this run has read it.
	var file := FileAccess.open(OWN_NAME, FileAccess.WRITE)
	file.store_string('{"name":"Brambo","version":1}')
	file.close()
	var errors_before := PhoneStats.errors
	AppWire.wire(true)
	SharingFile.new().answer_crash(true)
	if AppWire.notes != null:
		_say(AppWire.notes, "brambo's car")
	eq(_texts(), ["[name]'s car"] as Array[String], "the text")
	_unwire(errors_before)
	_end(before)


func test_without_a_yes_nothing_is_written_and_the_error_is_counted() -> void:
	var before := _begin()
	var notes := ErrorNotes.new(true)
	_say(notes, "unasked")
	SharingFile.new().answer_crash(false)
	_say(notes, "refused")
	eq(FileAccess.file_exists(PATH), false, "a file")
	eq(notes.count(), 2, "counted")
	_end(before)


func test_a_build_that_cannot_send_reports_writes_nothing() -> void:
	var before := _begin()
	SharingFile.new().answer_crash(true)
	var notes := ErrorNotes.new(false)
	_say(notes, "x")
	eq(FileAccess.file_exists(PATH), false, "a file")
	eq(notes.count(), 1, "counted")
	_end(before)


func test_a_no_stops_the_writing_and_a_yes_starts_it_again() -> void:
	var before := _begin()
	var notes := _yes()
	_say(notes, "one")
	SharingFile.new().answer_crash(false)
	_say(notes, "two")
	SharingFile.new().answer_crash(true)
	_say(notes, "three")
	eq(_texts(), ["one", "three"] as Array[String], "written")
	eq(notes.count(), 3, "counted")
	_end(before)


func test_twenty_lines_a_run_at_most_and_every_error_counted() -> void:
	var before := _begin()
	var notes := _yes()
	for i in 25:
		_say(notes, "e%d" % i)
	eq(_lines().size(), 20, "lines")
	eq(notes.count(), 25, "counted")
	_end(before)


func test_warnings_and_engine_errors_are_not_the_games_script_errors() -> void:
	var before := _begin()
	var notes := _yes()
	_say(notes, "w", SCRIPT, Logger.ERROR_TYPE_WARNING)
	_say(notes, "e", "core/x.cpp", Logger.ERROR_TYPE_ERROR)
	eq(notes.count(), 0, "counted")
	eq(FileAccess.file_exists(PATH), false, "a file")
	_end(before)


func test_a_file_the_app_emptied_is_appended_to_from_its_start() -> void:
	var before := _begin()
	var notes := _yes()
	_say(notes, "one")
	FileAccess.open(PATH, FileAccess.WRITE).close()
	_say(notes, "two")
	_say(notes, "three")
	eq(_texts(), ["two", "three"] as Array[String], "written")
	_end(before)


func test_errors_from_several_threads_are_all_counted_and_twenty_written_whole() -> void:
	var before := _begin()
	var notes := _yes()
	var threads: Array[Thread] = []
	for t in 4:
		var thread := Thread.new()
		thread.start(func() -> void:
			for i in 50:
				_say(notes, "from a thread"))
		threads.append(thread)
	for thread in threads:
		thread.wait_to_finish()
	eq(notes.count(), 200, "counted")
	eq(_texts().size(), 20, "whole lines")
	_end(before)


func test_the_app_start_registers_one_logger_and_hands_out_its_count() -> void:
	var before := _begin()
	var errors_before := PhoneStats.errors
	AppWire.wire(false)
	var first := AppWire.notes
	AppWire.wire(false)
	check(first != null and AppWire.notes == first, "one logger, kept")
	if first != null:
		_say(first, "x")
	eq(PhoneStats.errors.call(), 1, "the phone's count")
	_unwire(errors_before)
	_end(before)


func test_a_start_page_that_is_not_the_apps_main_scene_wires_nothing() -> void:
	var before := _begin()
	var page := Start.new()
	page.args = PackedStringArray()
	page.preloads = false
	page.graphics = NetGraphics.new(NetFakeGraphicsFile.new())
	await mount(page, SIZES[0])
	check(AppWire.notes == null, "no logger")
	unmount()
	_end(before)


## No logger stays registered after a test.
func _unwire(errors_before: Callable) -> void:
	if AppWire.notes != null:
		OS.remove_logger(AppWire.notes)
	AppWire.notes = null
	PhoneStats.errors = errors_before
