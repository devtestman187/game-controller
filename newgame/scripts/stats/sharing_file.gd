## The data-sharing file: the two answers (crash, stats) and the install id, in one versioned file. The only place that reads
## and writes them. Nothing unclear is a yes: a missing, damaged or half answer reads as not asked.
extends RefCounted

const SavedJson := preload("res://scripts/party/saved_json.gd")

const VERSION := 1
const CRASH_KEY := "crash"
const STATS_KEY := "stats"
const INSTALL_KEY := "install"
const YES := "yes"
const NO := "no"
const NOT_ASKED := ""
## The install id: 16 random bytes as 32 lowercase hex characters.
const ID_LENGTH := 32
const ID_BYTES := 16
const ID_PATTERN := "^[0-9a-f]{32}$"

## Where the app keeps its answers; tests replace it, so none touches the player's file.
static var default_path := "user://data_sharing.json"

## Counts the answers given in this run, so that a reader can notice one without reading the file.
static var changes := 0

var path: String


func _init(file_path: String = default_path) -> void:
	path = file_path


## "yes", "no" or "" (not asked).
func crash() -> String:
	return _answer(CRASH_KEY)


## "yes", "no" or "" (not asked).
func stats() -> String:
	return _answer(STATS_KEY)


func may_crash() -> bool:
	return crash() == YES


func may_stats() -> bool:
	return stats() == YES


## The answer is on disk when this returns.
func answer_crash(yes: bool) -> Error:
	return _answer_key(CRASH_KEY, yes)


## The answer is on disk when this returns.
func answer_stats(yes: bool) -> Error:
	return _answer_key(STATS_KEY, yes)


## The saved install id. When there is none, or it is not 32 lowercase hex, one is made once and saved. "" when it
## could not be saved.
func install() -> String:
	var held := _held()
	var saved := _saved_install(held)
	if saved != NOT_ASKED:
		return saved
	var id: String = Crypto.new().generate_random_bytes(ID_BYTES).hex_encode()
	held[INSTALL_KEY] = id
	if SavedJson.write(path, VERSION, held) != OK:
		return NOT_ASKED
	return id


## Takes an id from another app (the iPhone's) when it is 32 lowercase hex. Otherwise nothing changes.
func adopt_install(id: String) -> Error:
	if not _is_id(id):
		return ERR_INVALID_PARAMETER
	var held := _held()
	held[INSTALL_KEY] = id
	return SavedJson.write(path, VERSION, held)


func _answer(key: String) -> String:
	var held := _held()
	var value: Variant = held.get(key)
	if typeof(value) != TYPE_STRING:
		return NOT_ASKED
	var text: String = value
	if text == YES or text == NO:
		return text
	return NOT_ASKED


func _answer_key(key: String, yes: bool) -> Error:
	var held := _held()
	var answer: String = YES if yes else NO
	held[key] = answer
	var failed := SavedJson.write(path, VERSION, held)
	# A no that could not be saved must not leave an older yes readable.
	if failed != OK and not yes:
		var removed := SavedJson.remove(path)
		if removed != OK:
			failed = removed
	# Counted once the file holds the answer: a reader on another thread that saw the count must not have read the old one.
	changes += 1
	return failed


## What the file holds, or {} when nothing in it can be trusted. A second file that is not a whole save of this version
## may hold a newer answer (a no) that cannot be read, so then nothing is read from the first file either.
func _held() -> Dictionary:
	var files := SavedJson.read_both(path)
	if FileAccess.file_exists(path + SavedJson.SECOND_SUFFIX):
		var second_only: Array[Dictionary] = [files[0].duplicate()]
		if SavedJson.of_version(second_only, VERSION).is_empty():
			return {}
	return SavedJson.of_version(files, VERSION)


func _saved_install(held: Dictionary) -> String:
	var value: Variant = held.get(INSTALL_KEY)
	if typeof(value) != TYPE_STRING:
		return NOT_ASKED
	var text: String = value
	if _is_id(text):
		return text
	return NOT_ASKED


static func _is_id(text: String) -> bool:
	return text.length() == ID_LENGTH and RegEx.create_from_string(ID_PATTERN).search(text) != null
