## The wish on the device, read and written where the title can reach it: the file's path follows the join layer's
## default_look_path, and a wish written is read back as it was.
extends "res://tests/case.gd"

const JoinParty := preload("res://scripts/join/join_party.gd")
const SavedLook := preload("res://scripts/join/saved_look.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


func test_setting_the_join_layer_s_look_path_moves_the_saved_look_s_path() -> void:
	JoinParty.default_look_path = run_path("moved_look.json")
	eq(SavedLook.path, run_path("moved_look.json"), "the saved look's path follows the join layer's")


func test_no_file_gives_no_wish() -> void:
	SavedLook.path = run_path("no_such_look.json")
	eq(SavedLook.read() == null, true, "no file, no wish")


func test_a_negative_color_is_no_wish() -> void:
	SavedLook.path = run_path("negative_color.json")
	eq(SavedLook.write(-1, "none", PlayerLook.new(-1, "none", "", "")), OK, "written")
	eq(SavedLook.read() == null, true, "a color below zero is no wish")


func test_a_written_wish_is_read_back_as_written() -> void:
	SavedLook.path = run_path("written_look.json")
	var look := PlayerLook.new(3, "cap", "lion", "star")
	eq(SavedLook.write(3, "cap", look), OK, "written")
	var wish := SavedLook.read()
	eq(wish != null, true, "a wish was read back")
	if wish == null:
		return
	var back: PlayerLook = wish.own_look()
	eq([back.color, back.hat, back.animal, back.face], [3, "cap", "lion", "star"], "read back as written")
