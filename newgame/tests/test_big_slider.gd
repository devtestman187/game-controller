## The slider with a minus and a plus button and a list of choices, as the race's panel uses it.
extends "res://tests/case.gd"

const BigSlider := preload("res://scripts/big_slider.gd")


func _row() -> BigSlider:
	var row := BigSlider.new(true)
	row.setup_choices("Word", PackedStringArray(["low", "middle", "high"]))
	return row


func test_minus_and_plus_step_through_the_choices_and_stop_at_the_ends() -> void:
	var row := _row()
	# A Range tells of changes only inside the tree.
	await mount(row, Vector2i(844, 390))
	var heard: Array[float] = []
	row.value_changed.connect(func(number: float) -> void: heard.append(number))
	eq(row.shown_text(), "low", "the first choice")
	row.minus.pressed.emit()
	eq([row.value, row.shown_text()], [0.0, "low"], "stays at the least")
	row.plus.pressed.emit()
	eq([row.value, row.shown_text()], [1.0, "middle"], "one step")
	for i in 5:
		row.plus.pressed.emit()
	eq([row.value, row.shown_text()], [2.0, "high"], "stays at the most")
	eq(heard, [1.0, 2.0] as Array[float], "told of each change")


func test_putting_a_value_shows_it_without_telling() -> void:
	var row := _row()
	await mount(row, Vector2i(844, 390))
	var heard := [0]
	row.value_changed.connect(func(_number: float) -> void: heard[0] += 1)
	row.put(2)
	eq([row.shown_text(), heard[0]], ["high", 0], "shown, not told")


func test_with_buttons_the_buttons_take_the_focus_and_the_finger() -> void:
	var row := _row()
	eq([row.minus.focus_mode, row.plus.focus_mode], [Control.FOCUS_ALL, Control.FOCUS_ALL], "the buttons")
	eq([row.focus_mode, row.mouse_filter], [Control.FOCUS_NONE, Control.MOUSE_FILTER_IGNORE], "the row")
	row.free()


# Values 0 to 10 in steps of 1, from 5. 0.5 is where a push begins; 0.45 is under it but not at rest, 0.0 is at rest.
func test_one_push_of_a_stick_moves_a_bar_one_step() -> void:
	var bar := BigSlider.new()
	bar.max_value = 10
	bar.step = 1
	bar.setup("Word", "")
	bar.put(5)
	var view: SubViewport = await mount(bar, Vector2i(844, 390))
	bar.grab_focus()
	var seen: Array[float] = []
	for value: float in [0.6, 0.8, 1.0, 0.45, 0.55, 0.0, 1.0, -1.0, -0.8]:
		var event := InputEventJoypadMotion.new()
		event.axis = JOY_AXIS_LEFT_X
		event.axis_value = value
		view.push_input(event)
		await settle()
		seen.append(bar.value)
	eq(seen, [6.0, 6.0, 6.0, 6.0, 6.0, 6.0, 7.0, 6.0, 6.0] as Array[float], "one step a push")
	eq(view.gui_get_focus_owner(), bar as Control, "focus stays on the bar")


func test_one_line_holds_the_word_minus_the_value_and_plus() -> void:
	var row := _row()
	await mount(row, Vector2i(844, 390))
	row.size = Vector2(400, 48)
	row.lay_line(80, Vector2(72, 48), 8)
	# Plus ends at the right: 400 - 72. The value: 328 - 8 - 80. Minus: 240 - 8 - 72.
	eq([row.minus.position.x, row.number_label.position.x, row.plus.position.x], [160.0, 240.0, 328.0], "places")
	eq(row.word_label.position.x, 0.0, "the word at the left")
	eq([row.minus.size, row.plus.size], [Vector2(72, 48), Vector2(72, 48)], "buttons")
