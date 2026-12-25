## The choice page leaves out a puzzle whose file is missing or broken, and shows the others; with none it shows no picture.
extends "res://tests/case.gd"

const Choice := preload("res://scripts/shape/shape_choice.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const FILES := "res://tests/shape_files/"


func test_a_missing_or_broken_puzzle_has_no_button() -> void:
	var loader := Loader.new()
	loader.data_dir = FILES
	var choice := Choice.new(loader)
	# house is broken and boat is missing; windmill is the only good file in the folder.
	eq(choice.buttons.size(), 1, "one button")
	eq(str(choice.buttons[0].name), "Puzzle_windmill", "the button is windmill")
	choice.free()


func test_no_puzzle_file_gives_no_button_and_no_crash() -> void:
	var loader := Loader.new()
	loader.data_dir = FILES + "none/"
	var choice := Choice.new(loader)
	eq(choice.buttons.size(), 0, "no buttons")
	choice.free()
