## The last host's address and the seat's secret outlive a write that is cut off, files of earlier versions are read
## as before, and nothing that is said about the secret's file holds the secret.
extends "res://tests/case.gd"

const LastHostFile := preload("res://scripts/join/last_host_file.gd")
const SecretFile := preload("res://scripts/join/secret_file.gd")
const TextFile := preload("res://scripts/text_file.gd")
const URL :="ws://192.168.1.2:5000"
const SECRET := "0123456789abcdef0123456789abcdef"
const NEXT_SECRET := "fedcba9876543210fedcba9876543210"


## All that is printed or reported.
class Heard extends Logger:
	var said: PackedStringArray = []

	func _log_message(message: String, _error: bool) -> void:
		said.append(message)

	# The engine fixes this override's 8 values, over the limit of 5 parameters.
	func _log_error(...what: Array) -> void:
		said.append(" ".join(what.slice(0, 5)))


func _fresh() -> String:
	var path := run_path("join_file.txt")
	for each: String in [path, path + ".new"]:
		DirAccess.remove_absolute(each)
	return path


## What is said while `work` runs with a folder where the second file goes, so that no new text can be stored. The
## runner takes an error for a failed test, so it does not listen meanwhile.
func _said_when_cut(path: String, work: Callable) -> String:
	DirAccess.make_dir_absolute(path + ".new")
	var heard := Heard.new()
	var runner: Logger = tree.get("_catcher")
	OS.remove_logger(runner)
	OS.add_logger(heard)
	work.call()
	OS.remove_logger(heard)
	OS.add_logger(runner)
	DirAccess.remove_absolute(path + ".new")
	return "\n".join(heard.said)


func test_a_cut_leaves_the_last_host() -> void:
	var file := LastHostFile.new(_fresh())
	file.write("192.168.1.9")
	var said := _said_when_cut(file.path, func() -> void: file.write("10.1.2.3"))
	eq(file.read(), "192.168.1.9", "the old address")
	check(said.contains("cannot save"), "the failure is told: '%s'" % said)


func test_a_cut_leaves_the_secret_and_the_error_does_not_hold_it() -> void:
	var file := SecretFile.new(_fresh())
	file.write(URL, SECRET)
	var said := _said_when_cut(file.path, func() -> void: file.write(URL, NEXT_SECRET))
	# Compared here, so that a failure does not print it either.
	check(file.read(URL) == SECRET, "the old secret")
	check(said.contains("cannot save the seat"), "the failure is told")
	check(not said.contains(SECRET) and not said.contains(NEXT_SECRET), "no secret is said")


func test_nothing_is_said_when_the_secret_is_saved_read_and_forgotten() -> void:
	var file := SecretFile.new(_fresh())
	var heard := Heard.new()
	OS.add_logger(heard)
	file.write(URL, SECRET)
	var kept := file.read(URL) == SECRET
	file.forget(URL)
	OS.remove_logger(heard)
	check(kept, "kept")
	eq(file.read(URL), "", "forgotten")
	eq(heard.said.size(), 0, "lines said")


## Written here as the versions before did: the bare text, in place.
func test_the_files_of_earlier_versions_are_read() -> void:
	var path := _fresh()
	_store(path, "192.168.1.9")
	eq(LastHostFile.new(path).read(), "192.168.1.9", "address")
	_store(path, URL + "\n" + SECRET)
	check(SecretFile.new(path).read(URL) == SECRET, "secret")
	eq(SecretFile.new(path).host().address, "192.168.1.2", "its host")


func test_half_a_second_file_is_neither_read_nor_left() -> void:
	var path := _fresh()
	SecretFile.new(path).write(URL, SECRET)
	_store(path + ".new", URL + "\n0123")
	check(SecretFile.new(path).read(URL) == SECRET, "the old secret")
	SecretFile.new(path).write(URL, NEXT_SECRET)
	check(SecretFile.new(path).read(URL) == NEXT_SECRET, "the next secret")
	eq(FileAccess.file_exists(path + ".new"), false, "no second file stays")


## The app closed after a secret was written beside the file and before it took its place.
func test_a_forgotten_secret_is_in_no_second_file_either() -> void:
	var other := "ws://192.168.1.3:5000"
	for first: String in ["", other + "\n" + NEXT_SECRET]:
		var path := _fresh()
		_store(path, first)
		_store(path + ".new", URL + "\n" + SECRET)
		SecretFile.new(path).forget(URL)
		eq(FileAccess.file_exists(path + ".new"), false, "a second file stays")
		check(FileAccess.get_file_as_string(path) == first, "another host's line is as it was")


## A folder with something in it stands where the file goes, so the text is written and cannot take its place.
func test_a_secret_that_cannot_take_its_place_is_not_left_beside_it() -> void:
	var path := _fresh()
	DirAccess.make_dir_recursive_absolute(path.path_join("inside"))
	eq(TextFile.new(path).put(URL + "\n" + SECRET) != OK, true, "the failure is told")
	eq(FileAccess.file_exists(path + ".new"), false, "a second file stays")
	DirAccess.remove_absolute(path.path_join("inside"))
	DirAccess.remove_absolute(path)


func _store(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
