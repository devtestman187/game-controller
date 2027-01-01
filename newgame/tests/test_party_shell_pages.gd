## The one way a gate opens a page over the shell and closes it.
extends "res://tests/case.gd"

const Pages := preload("res://scripts/party/screens/shell_pages.gd")
const SCREENS := "res://scripts/party/screens"


func test_an_opened_page_lies_over_the_others_as_large_as_the_screen() -> void:
	var shell := Control.new()
	await mount(shell, SIZES[0])
	shell.size = SIZES[0]
	shell.add_child(Control.new())
	var page := Control.new()
	Pages.open(shell, page)
	eq(page.get_parent(), shell, "over the shell")
	eq(page.get_index(), 1, "after the other")
	eq(page.size, Vector2(SIZES[0]), "size")


func test_a_closed_page_is_out_of_the_tree_at_once_and_then_freed() -> void:
	var shell := Control.new()
	await mount(shell, SIZES[0])
	var page := Control.new()
	shell.add_child(page)
	Pages.close(page)
	check(page.get_parent() == null, "off the shell at once")
	check(page.is_queued_for_deletion(), "to be freed")


func test_no_gate_takes_a_page_off_the_shell_by_hand() -> void:
	var by_hand: Array[String] = []
	for file in DirAccess.get_files_at(SCREENS):
		# The title's world is the street's own and no page.
		if file.ends_with("_gate.gd") and file != "title_gate.gd" \
				and FileAccess.get_file_as_string(SCREENS.path_join(file)).contains("_shell.remove_child("):
			by_hand.append(file)
	eq(by_hand, [] as Array[String], "gates that do")
