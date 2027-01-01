## The list of found hosts is drawn when something about it changed, not in every picture, and each thing it is made of
## still shows in the next picture.
extends "res://tests/join_player_case.gd"

const FakeFinder := preload("res://scripts/join/fake_finder.gd")
const HostList := preload("res://scripts/join/host_list.gd")

const PICTURES := 20


func _finder() -> FakeFinder:
	return joiner.finder as FakeFinder


func _say(last: int, kind := "TV") -> void:
	_finder().say({"address": "10.1.2.%d" % last, "port": 47810, "name": kind})


func _still(pictures := PICTURES) -> int:
	var before := joiner.found_view.drawn
	for i in pictures:
		joiner.picture(PICTURE_MS)
	return joiner.found_view.drawn - before


func _line() -> String:
	return joiner.found_view.line.text


func test_a_list_that_stays_is_not_drawn_again() -> void:
	await open_finding(0)
	_say(11)
	_say(12)
	joiner.picture(PICTURE_MS)
	eq(_line(), "Pick one", "two hosts")
	eq(_still(), 0, "drawn in still pictures")
	# The same hosts heard again are no news.
	_say(11)
	_say(12)
	eq(_still(), 0, "drawn when they are heard again")


func test_one_host_with_a_code_half_typed_is_not_drawn_again() -> void:
	await open_finding(0)
	_say(11)
	joiner.picture(PICTURE_MS)
	eq(_line(), "Found TV 11", "one host")
	joiner.found_view.code.text = "04"
	_still(1)
	eq(_still(), 0, "drawn in still pictures")
	eq(joiner.found_view.code.text, "04", "the code is kept")


func test_each_change_shows_in_the_next_picture() -> void:
	await open_finding(0)
	_say(11)
	joiner.picture(PICTURE_MS)
	_say(11, "Phone")
	joiner.picture(PICTURE_MS)
	eq(_line(), "Found Phone 11", "another name")
	_say(12)
	joiner.picture(PICTURE_MS)
	eq(_line(), "Pick one", "a second host")
	_finder().gone("10.1.2.11")
	joiner.picture(PICTURE_MS)
	eq(_line(), "Found TV 12", "the first one gone")
	_finder().gone("10.1.2.12")
	joiner.picture(PICTURE_MS)
	eq(_line(), "Looking...", "both gone while it searches")
	_finder().over = true
	joiner.picture(PICTURE_MS)
	eq(_line(), "No game found", "both gone and the search over")


func test_a_code_taken_back_gives_the_list_again() -> void:
	await open_finding(0)
	_say(11)
	joiner.picture(PICTURE_MS)
	joiner.found_view.code.text = "04"
	_say(12)
	joiner.picture(PICTURE_MS)
	eq(_line(), "Found TV 11", "the host the code is for stays")
	joiner.found_view.code.text = ""
	joiner.picture(PICTURE_MS)
	eq(_line(), "Pick one", "the list")


func test_a_host_too_many_shows_the_list_and_its_end_too() -> void:
	await open_finding(0)
	_say(11)
	joiner.picture(PICTURE_MS)
	for last in range(12, 12 + HostList.MAX_HOSTS):
		_say(last)
	joiner.picture(PICTURE_MS)
	eq(_line(), "Pick one", "a list")
	joiner.picture(HostList.EXPIRE_MS)
	eq(_line(), "Looking...", "all of them too long ago")
