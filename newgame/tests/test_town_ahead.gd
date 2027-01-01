## The town's queue: one small piece a picture, and done said once for each wait, whoever ends it.
extends "res://tests/case.gd"

const Ahead := preload("res://scripts/town/town_ahead.gd")
const Step := preload("res://scripts/town/town_step.gd")

const SCREEN := Vector2i(1280, 720)


func test_one_piece_a_picture_and_done_said_once() -> void:
	var ahead := Ahead.new()
	await mount(ahead, SCREEN)
	var ran: Array[int] = []
	var said: Array[int] = []
	ahead.done.connect(func() -> void: said.append(ran.size()))
	var steps: Array[Step] = []
	for i in 3:
		steps.append(Step.new("x", func() -> void: ran.append(i)))
	ahead.build(steps)
	eq(ran.size(), 0, "nothing at once")
	await tree.process_frame
	await tree.process_frame
	check(ran.size() >= 1 and ran.size() <= 2, "one a picture: %d" % ran.size())
	await settle()
	await settle()
	eq(ran, [0, 1, 2], "all, in order")
	eq(said, [3], "said once, after the last")


func test_a_piece_that_waits_for_another_thread_is_not_run_before_it_can_be() -> void:
	var ahead := Ahead.new()
	await mount(ahead, SCREEN)
	var ran: Array[int] = []
	var there: Array[bool] = [false]
	var waiting := Step.new("code", func() -> void: ran.append(1))
	waiting.waits_for = func() -> bool: return there[0]
	ahead.build([waiting])
	await settle()
	eq([ran.size(), ahead.left()], [0, 1], "ran and left while it waits")
	there[0] = true
	await settle()
	eq([ran.size(), ahead.left()], [1, 0], "ran and left after")


func test_a_list_that_replaces_another_runs_alone_and_says_done_once() -> void:
	var ahead := Ahead.new()
	await mount(ahead, SCREEN)
	var ran: Array[String] = []
	var said: Array[int] = []
	ahead.done.connect(func() -> void: said.append(ran.size()))
	ahead.build([_note(ran, "old"), _note(ran, "old")] as Array[Step])
	ahead.build([_note(ran, "new")] as Array[Step])
	await settle()
	await settle()
	eq(ran, ["new"] as Array[String], "pieces run")
	eq(said, [1] as Array[int], "done, after the new list")


# A piece that writes down that it ran.
func _note(ran: Array[String], what: String) -> Step:
	return Step.new("x", func() -> void: ran.append(what))


func test_cancel_says_done_once_and_only_when_something_waited() -> void:
	var ahead := Ahead.new()
	await mount(ahead, SCREEN)
	var said: Array[int] = []
	ahead.done.connect(func() -> void: said.append(1))
	ahead.cancel()
	eq(said.size(), 0, "nothing waited")
	ahead.build([Step.new("x", func() -> void: pass)] as Array[Step])
	ahead.cancel()
	eq(said.size(), 1, "a waiting list")
	ahead.cancel()
	await settle()
	eq(said.size(), 1, "and no more")


func _wait_for_done(ahead: Ahead, ran: Array[String], woke: Array[int]) -> void:
	await ahead.done
	woke.append(ran.size())


func test_who_waits_for_done_wakes_when_a_list_run_at_once_takes_over_and_finds_it_done() -> void:
	var ahead := Ahead.new()
	await mount(ahead, SCREEN)
	var ran: Array[String] = []
	var woke: Array[int] = []
	var said: Array[int] = []
	ahead.done.connect(func() -> void: said.append(1))
	ahead.build([_note(ran, "old")] as Array[Step])
	_wait_for_done(ahead, ran, woke)
	ahead.run_now([_note(ran, "new"), _note(ran, "new")] as Array[Step])
	eq(ran, ["new", "new"] as Array[String], "the new list ran at once, the old one never")
	eq(woke, [2] as Array[int], "woken, with both new pieces done")
	await settle()
	eq(said.size(), 1, "done once")


func test_a_step_that_ends_its_own_list_says_done_once() -> void:
	var nothing: Array[Step] = []
	for end: String in ["cancel", "run_now"]:
		var ahead := Ahead.new()
		await mount(ahead, SCREEN)
		var said: Array[String] = []
		ahead.done.connect(func() -> void: said.append(end))
		ahead.build([Step.new("x", ahead.cancel if end == "cancel" else ahead.run_now.bind(nothing))] as Array[Step])
		await settle()
		eq(said, [end] as Array[String], "done")
