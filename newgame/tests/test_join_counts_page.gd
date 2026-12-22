## The Host page's counts: under each seat once something was skipped or dropped, and in the host's link lines.
extends "res://tests/join_page_case.gd"


## Keeps every line the engine is asked to print.
class Printed extends Logger:
	var lines: PackedStringArray = []

	func _log_message(message: String, _error: bool) -> void:
		lines.append(message.strip_edges())


func _shown(node_name: String) -> String:
	var label := host.view.find_child(node_name, true, false) as Label
	return label.text if label != null and label.visible else ""


func test_a_drop_shows_under_its_seat() -> void:
	await open_host()
	var client := player()
	host.picture(0)
	eq(_shown("Link1"), "", "nothing to show at first")
	eq(text_of("Count"), "1 of 8 players", "count alone")
	client.socket.send_text("x".repeat(2000))
	check(shut(client), "ended")
	host.picture(0)
	eq(_shown("Link1"), "0/1", "skipped/dropped")
	eq(_shown("Link2"), "", "other seats stay clean")
	eq(text_of("Count"), "0 of 8 players. Below: skipped/dropped", "says what the numbers are")


func test_the_host_prints_each_players_line_when_it_closes() -> void:
	await settle()
	var printed := Printed.new()
	OS.add_logger(printed)
	await open_host()
	var client := player()
	client.socket.send_text("x".repeat(300))
	check(shut(client), "ended")
	for i in 11:
		host.picture(1000)
	page.get_parent().remove_child(page)
	page.free()
	host = null
	OS.remove_logger(printed)
	var all := "\n".join(printed.lines)
	# The seat was taken during the join's short turns, so the times are a little over the 10 and 11 s stepped here.
	var window := RegEx.create_from_string("(?m)^LINK side=host seat=1 seconds=1[01]\\.\\d skipped=0 dropped=1$")
	var whole := RegEx.create_from_string("(?m)^LINK-FINAL side=host seat=1 seconds=1[12]\\.\\d skipped=0 dropped=1$")
	check(window.search(all) != null, "window line: %s" % all)
	check(whole.search(all) != null, "final line: %s" % all)


## 1999 is 1 whole thousand; 123456 is past the 99 shown.
func test_long_runs_are_cut_short() -> void:
	await open_host()
	host.view.show_link(1, 1000, 1999)
	eq(_shown("Link1"), "1k/1k", "whole thousands")
	host.view.show_link(2, 123456, 0)
	eq(_shown("Link2"), "99k/0", "no more than 99k")


func test_8_seats_of_big_counts_are_readable_at_three_sizes() -> void:
	for size: Vector2i in SIZES:
		await open_host(size)
		# The widest a seat's numbers get below 100 000.
		for seat in range(1, 9):
			host.view.show_link(seat, 999, 999)
		await settle()
		eq(_shown("Link8"), "999/999", "exact below a thousand")
		var r: Dictionary = Readability.check(page, Vector2(size))
		eq(r.faults, [] as Array[String], "faults at %s" % size)
		eq(r.seen, 25, "the 17 texts and 8 counts")
		var texts: Array[Control] = []
		for node in page.find_children("*", "Control", true, false):
			var c := node as Control
			if (c is Label or c is Button) and c.is_visible_in_tree():
				texts.append(c)
		for i in texts.size():
			for j in range(i + 1, texts.size()):
				check(not texts[i].get_global_rect().intersects(texts[j].get_global_rect()),
					"%s covers %s at %s: %s %s" % [texts[i].name, texts[j].name, size, texts[i].get_global_rect(),
						texts[j].get_global_rect()])
