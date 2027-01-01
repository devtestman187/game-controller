extends "res://tests/case.gd"
## Planted for test_runner.gd: each test leaves something behind, and the one after it must not find it. The runner
## takes the tests in the order they stand here.


## Fails as it leaves the tree.
class Faulty extends Node:
	func _exit_tree() -> void:
		push_error("planted at the exit")


## Fails as it is freed, which is at the end of a picture.
class FaultyEnd extends Node:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			push_error("planted at the end")


func test_1_changes_the_engine() -> void:
	check(tree.root.size != Vector2i(123, 77), "another size at first")
	tree.root.size = Vector2i(123, 77)
	Engine.time_scale = 10.0
	InputMap.action_add_event("ui_accept", _pad_a())


func test_2_finds_it_as_it_was() -> void:
	check(tree.root.size != Vector2i(123, 77), "the window's size")
	eq(Engine.time_scale, 1.0, "the time's pace")
	check(not InputMap.event_is_action(_pad_a(), "ui_accept"), "a pad's A is no OK")
	check(InputMap.action_get_events("ui_accept").size() > 0, "OK has its keys")


func test_3_fails_at_the_exit() -> void:
	await mount(Faulty.new(), Vector2i(10, 10))
	check(true, "fine")


func test_4_is_not_blamed() -> void:
	check(true, "fine")


func test_5_fails_at_the_end() -> void:
	await mount(FaultyEnd.new(), Vector2i(10, 10))
	check(true, "fine")


func test_6_is_not_blamed_either() -> void:
	await settle()
	check(true, "fine")


func test_7_cannot_look() -> void:
	skip("planted")


func test_8_fails_before_it_cannot_look() -> void:
	check(false, "planted fault")
	skip("planted")


func test_9_measures() -> void:
	var goes: Array[Array] = [[9.0, 1.0], [2.5, 1.25]]
	var go := func() -> Array[float]:
		var took: Array[float] = []
		took.assign(goes.pop_front())
		return took
	eq(await smallest(go, 8.0), [2.5, 1.0] as Array[float], "the smallest")


func _pad_a() -> InputEventJoypadButton:
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.device = -1
	return a
