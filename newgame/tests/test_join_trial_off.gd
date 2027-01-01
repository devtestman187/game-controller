## The trial's FIND and LINK lines come out on the "Host and join" page only: a party's phone prints none of them.
extends "res://tests/join_player_case.gd"

const TrialLog := preload("res://scripts/join/trial_log.gd")
const LinkStats := preload("res://scripts/join/link_stats.gd")
const FakeFinder := preload("res://scripts/join/fake_finder.gd")


class Printed extends Logger:
	var lines: Array[String] = []

	func _log_message(message: String, _error: bool) -> void:
		if message.begins_with("FIND") or message.begins_with("LINK"):
			lines.append(message.get_slice(" ", 0).strip_edges())


var printed := Printed.new()


func unmount() -> void:
	OS.remove_logger(printed)
	super()


func test_a_log_nobody_turned_on_prints_nothing_and_counts_no_hosts() -> void:
	var finder := FakeFinder.new()
	var trial_log := TrialLog.new()
	OS.add_logger(printed)
	finder.start()
	trial_log.begin(finder)
	trial_log.watch(finder)
	eq(trial_log.end_try(finder), "", "no line")
	eq(printed.lines, [] as Array[String], "printed")


func test_link_numbers_nobody_turned_on_are_counted_and_not_printed() -> void:
	var stats := LinkStats.new(1)
	OS.add_logger(printed)
	stats.step(0)
	stats.sent(1, 0)
	check(stats.step(10000) != "", "the window's line is still made")
	stats.finish(11000)
	eq(stats.run.sent, 1, "counted")
	eq(printed.lines, [] as Array[String], "printed")


# The page as the party's phone has it: the scene of the trial turned its log on.
func test_a_phone_with_the_log_off_plays_and_leaves_in_silence() -> void:
	OS.add_logger(printed)
	start()
	await open_join(server.port())
	printed.lines.clear()
	joiner.trial_log.on = false
	seat_me()
	for i in 11:
		tick(1000)
	scene.get_parent().remove_child(scene)
	joiner = null
	scene.free()
	eq(printed.lines, [] as Array[String], "printed")
