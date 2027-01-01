## The queue behind everything that is built a piece a picture: order, what a running piece may do to it, waiting for a
## thread, a time limit, and letting go.
extends "res://tests/case.gd"

const StepQueue := preload("res://scripts/step_queue.gd")
const Step := preload("res://scripts/town/town_step.gd")

var _queue := StepQueue.new()
var _ran: Array[String] = []
var _now := 0


## A piece that notes its name.
func _piece(name: String) -> Callable:
	return func() -> void: _ran.append(name)


func _all() -> void:
	for i in 20:
		_queue.step()


func test_one_piece_each_time_from_the_front() -> void:
	_queue.add(_piece("a"))
	_queue.add_all([_piece("b"), _piece("c")])
	_queue.add_steps([Step.new("kind", _piece("d"))])
	eq(_ran, [] as Array[String], "nothing runs as it is queued")
	eq(_queue.left(), 4, "left")
	check(_queue.step(), "one ran")
	eq(_ran, ["a"] as Array[String], "the first")
	eq(_queue.left(), 3, "left after one")
	_all()
	eq(_ran, ["a", "b", "c", "d"] as Array[String], "all, in order")


func test_an_empty_queue_does_nothing() -> void:
	check(not _queue.step(), "no piece")
	eq(_queue.left(), 0, "left")
	check(_queue.is_empty(), "empty")
	_queue.clear()
	_queue.add_first([])
	eq(_queue.left(), 0, "left after nothing was added")


func test_what_a_piece_puts_first_comes_next_in_its_order() -> void:
	_queue.add(func() -> void: _queue.add_first([_piece("own 1"), _piece("own 2")]))
	_queue.add(_piece("after"))
	_queue.step()
	eq(_queue.left(), 3, "its two and the one behind")
	_all()
	eq(_ran, ["own 1", "own 2", "after"] as Array[String], "order")


func test_what_a_piece_adds_comes_last() -> void:
	_queue.add(func() -> void: _queue.add(_piece("more")))
	_queue.add(_piece("after"))
	_all()
	eq(_ran, ["after", "more"] as Array[String], "order")


func test_a_piece_may_empty_the_queue_and_fill_it_anew() -> void:
	_queue.add(func() -> void:
		_queue.clear()
		_queue.add(_piece("new")))
	_queue.add(_piece("old"))
	_all()
	eq(_ran, ["new"] as Array[String], "only what came after")


func test_a_piece_that_waits_for_a_thread_holds_up_all_behind_it() -> void:
	var there: Array[bool] = [false]
	var waiting := Step.new("code", _piece("waited"))
	waiting.waits_for = func() -> bool: return there[0]
	_queue.add_steps([waiting])
	_queue.add(_piece("after"))
	check(not _queue.step(), "none ran")
	_queue.step_for(1000, _clock)
	eq([_ran.size(), _queue.left()], [0, 2], "ran and left")
	there[0] = true
	check(_queue.step(), "now it ran")
	_all()
	eq(_ran, ["waited", "after"] as Array[String], "order")


## Each look at the clock is 10 later than the last.
func _clock() -> int:
	_now += 10
	return _now


func test_a_time_limit_ends_after_the_piece_that_reached_it() -> void:
	for i in 5:
		_queue.add(_piece(str(i)))
	# The clock says 10 before the first, then 20, 30 and 40 after each: 30 have passed after the third.
	_queue.step_for(30, _clock)
	eq(_ran, ["0", "1", "2"] as Array[String], "within 30")
	_queue.step_for(0, _clock)
	eq(_ran.size(), 4, "always one")
	_queue.step_for(1000, _clock)
	eq(_ran.size(), 5, "until all are done")


func test_letting_go_tells_only_those_that_have_not_run() -> void:
	var told: Array[String] = []
	var steps: Array[Step] = []
	for name: String in ["ran", "waits", "silent"]:
		var step := Step.new(name, _piece(name))
		if name != "silent":
			step.dropped = func() -> void: told.append("%s, %d left" % [name, _queue.left()])
		steps.append(step)
	_queue.add_steps(steps)
	_queue.step()
	_queue.clear()
	# The queue is empty by the time they hear it: who is told may queue anew.
	eq(told, ["waits, 0 left"] as Array[String], "told")
	_all()
	eq(_ran, ["ran"] as Array[String], "nothing runs any more")


func test_the_list_handed_in_stays_its_owners() -> void:
	var mine: Array[Step] = [Step.new("a", _piece("a"))]
	_queue.add_steps(mine)
	_all()
	eq(mine.size(), 1, "the owner's list")
