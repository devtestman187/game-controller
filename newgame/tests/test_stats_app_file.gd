## The app's from_app.json: what is there is handed out, and a missing or damaged file gives nothing and no crash
## question. Every path is under build/probe; the project and key are made up.
extends "res://tests/case.gd"

const AppFile := preload("res://scripts/stats/app_file.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const SharingPage := preload("res://scripts/party/screens/sharing_page.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const FOLDER := "res://build/probe/stats_app_file_test"
const PATH := FOLDER + "/from_app.json"
const ANSWERS := FOLDER + "/data_sharing.json"
const APP_ID := "0123456789abcdef0123456789abcdef"
const WHOLE := ('{"version":1,"project":"made-up","key":"not-a-key","device":{"kind":"phone","model":"m","os":"o 1",'
	+ '"screen":"20x10"},"app":{"version":"9.9","build":"7"},"id":"0123456789abcdef0123456789abcdef","can_crash":true,'
	+ '"battery":{"level":85,"charging":false,"low_power":true,"heat":"fair"}}')


func _begin() -> Array[Variant]:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	SavedJson.remove(PATH)
	SavedJson.remove(ANSWERS)
	var before: Array[Variant] = [AppFile.default_path, SharingFile.default_path, SharingPage.can_crash]
	AppFile.default_path = PATH
	SharingFile.default_path = ANSWERS
	return before


func _end(before: Array[Variant]) -> void:
	AppFile.default_path = before[0]
	SharingFile.default_path = before[1]
	SharingPage.can_crash = before[2]


func _put(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _nothing(what: String) -> void:
	eq(AppFile.start(), false, what + ": start")
	eq(SharingPage.can_crash.call(), false, what + ": crash question")
	eq(AppFile.target(), {}, what + ": target")
	eq(AppFile.device(), {}, what + ": device")
	eq(AppFile.app(), {}, what + ": app")
	eq(AppFile.battery(), {}, what + ": battery")
	eq(FileAccess.file_exists(ANSWERS), false, what + ": no answers file made")


func test_a_whole_file_is_handed_out_and_its_id_adopted() -> void:
	var before := _begin()
	SharingPage.can_crash = func() -> bool: return false
	_put(WHOLE)
	eq(AppFile.start(), true, "start")
	eq(SharingPage.can_crash.call(), true, "crash question")
	eq(AppFile.target(), {"project": "made-up", "key": "not-a-key"}, "target")
	eq(AppFile.device(), {"kind": "phone", "model": "m", "os": "o 1", "screen": "20x10"}, "device")
	eq(AppFile.app(), {"version": "9.9", "build": "7"}, "app")
	eq(AppFile.battery(), {"level": 85, "charging": false, "low_power": true, "heat": "fair"}, "battery")
	eq(SharingFile.new().install(), APP_ID, "install id")
	_end(before)


func test_a_missing_file_gives_nothing_and_takes_the_crash_question_away() -> void:
	var before := _begin()
	SharingPage.can_crash = func() -> bool: return true
	_nothing("missing")
	_end(before)


func test_a_damaged_file_gives_nothing() -> void:
	var before := _begin()
	# Cut short, not an object, another version, and a byte that is no text.
	for text: String in [WHOLE.left(80), "[1]", WHOLE.replace('"version":1', '"version":2'), "\u0001" + WHOLE]:
		SharingPage.can_crash = func() -> bool: return true
		_put(text)
		_nothing(text.left(12))
	_end(before)


func test_parts_of_a_wrong_kind_or_half_there_are_left_out() -> void:
	var before := _begin()
	_put('{"version":1,"project":"made-up","device":"x","app":{"version":3,"build":"7"},"id":5,"can_crash":"yes",'
		+ '"battery":{"level":"full","charging":true}}')
	eq(AppFile.start(), false, "only true is a yes")
	eq(AppFile.target(), {}, "no key, no target")
	eq(AppFile.device(), {}, "device")
	eq(AppFile.app(), {"build": "7"}, "app")
	eq(AppFile.battery(), {"charging": true}, "battery")
	eq(FileAccess.file_exists(ANSWERS), false, "no answers file made")
	_end(before)


func test_a_bad_id_changes_no_answer() -> void:
	var before := _begin()
	SharingFile.new().answer_crash(true)
	var held := FileAccess.get_file_as_string(ANSWERS)
	_put('{"version":1,"id":"not-an-id"}')
	AppFile.start()
	eq(FileAccess.get_file_as_string(ANSWERS), held, "answers")
	_end(before)
