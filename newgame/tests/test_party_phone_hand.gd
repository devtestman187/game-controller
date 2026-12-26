## The phone's hand in a Shape Race: the stick and Grab of Shape Race alone, Turn while a piece is held, your color
## and side, inputs at most 30 times a second and a button at once, and everything let go under Pause or a lost line.
extends "res://tests/case.gd"

const Stage := preload("res://tests/party_phone_stage.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HandInput := preload("res://scripts/join/hand_input.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const Settings := preload("res://scripts/party/screens/settings_gate.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const Readability := preload("res://tests/readability.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

const SCREENS: Array = [
	[Vector2i(640, 356), Rect2(0, 0, 640, 356)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
]
const MIN_HIGH := 48.0
const MIN_GAP := 8.0
const NEAR := 0.5

var stage: Stage
var vp: SubViewport


func unmount() -> void:
	super()
	if stage != null:
		stage.free_parts()
		stage = null


func _enter(screen: Array = SCREENS[1], kind := "shape") -> void:
	stage = Stage.new()
	vp = await mount(stage.page, screen[0])
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	vp.add_child(paper)
	vp.move_child(paper, 0)
	stage.enter(screen[1])
	_tell(kind)
	await settle()


## The game's page: this phone is color 1 and color 0 is on the other side, unless `picks` says otherwise.
func _tell(kind := "shape", paused := false, picks := "10------") -> void:
	var said := Message.party()
	said.phase = "game"
	said.kind = kind
	said.paused = paused
	stage.client.said = said
	stage.client.seen = Message.looks(PlayerLook.new(1, "cap"), "--------", picks)
	stage.page.show_told(said)


## What the host says of this phone's hand.
func _hand(holding: bool, side := 0) -> void:
	var hand := Message.hand()
	hand.phase = Message.PHASE_RACE
	hand.holding = holding
	hand.side = side
	stage.client.held = hand
	stage.client.hand_received.emit(hand)


func _node(node_name: String) -> Control:
	return stage.page.shape.find_child(node_name, true, false) as Control


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	vp.push_input(event)


func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	vp.push_input(event)


func _middle(node_name: String) -> Vector2:
	return _node(node_name).get_global_rect().get_center()


func _grab_word() -> String:
	var label: Label = _node("GrabButton").get("label")
	return label.text


## Where a thumb lands to steer, on an 844 x 390 phone.
func _rest() -> Vector2:
	return stage.page.shape.pad.idle_at


## The taps of Grab the host would count from everything sent.
func _taps_heard() -> int:
	var heard := HandInput.new()
	for input: Array in stage.client.inputs:
		heard.hear(input[0], input[1], input[2])
	return heard.take_taps()


func test_a_shape_race_shows_grab_and_no_turn() -> void:
	await _enter()
	check(stage.page.shape.visible, "the hand's controls")
	eq(_grab_word(), "Grab", "the button")
	check(not _node("TurnLeft").visible and not _node("TurnRight").visible, "nothing held, nothing to turn")
	check((stage.page.game.find_child("PausePhone", true, false) as Control).is_visible_in_tree(), "Pause stays")
	check(not stage.page.racing(), "not the race's controls")


func test_a_rally_keeps_the_race_controls_alone() -> void:
	await _enter(SCREENS[1], "rally")
	check(not stage.page.shape.visible, "no hand")
	check(stage.page.racing(), "the race's page")


func test_a_held_piece_turns_grab_into_drop_and_brings_turn() -> void:
	await _enter()
	_hand(true)
	eq(_grab_word(), "Drop", "holding")
	check(_node("TurnLeft").visible and _node("TurnRight").visible, "Turn while holding")
	_hand(false)
	eq(_grab_word(), "Grab", "empty again")
	check(not _node("TurnLeft").visible, "Turn gone")


func test_the_stick_sends_x_and_y() -> void:
	await _enter()
	stage.picture(16)
	var at := _rest()
	_touch(0, at, true)
	_drag(0, at + Vector2(200, 200))
	stage.picture(100)
	var last: Array = stage.client.inputs.back()
	check(last[0] > 0.5 and last[1] > 0.5, "right and down: %s" % [last])


func test_a_finger_that_slides_off_the_stick_keeps_it() -> void:
	await _enter()
	var at := _rest()
	_touch(0, at, true)
	# Far past the ring, over the Grab button.
	_drag(0, _middle("GrabButton"))
	stage.picture(100)
	var last: Array = stage.client.inputs.back()
	check(last[0] > 0.9, "still the stick: %s" % [last])
	eq(HandInput.held_in(last[2]), 0, "and no Grab")


func test_a_button_is_sent_at_once_and_two_quick_taps_count_twice() -> void:
	await _enter()
	stage.picture(16)
	var before := stage.client.inputs.size()
	var grab := _middle("GrabButton")
	_touch(0, grab, true)
	eq(stage.client.inputs.size(), before + 1, "without waiting for a picture")
	_touch(0, grab, false)
	_touch(0, grab, true)
	_touch(0, grab, false)
	eq(_taps_heard(), 2, "two taps")
	eq(HandInput.held_in(stage.client.inputs.back()[2]), 0, "let go")


func test_turn_buttons_are_sent_while_holding() -> void:
	await _enter()
	_hand(true)
	_touch(0, _middle("TurnLeft"), true)
	eq(HandInput.held_in(stage.client.inputs.back()[2]), HandInput.TURN_LEFT, "left")
	_touch(1, _middle("TurnRight"), true)
	eq(HandInput.held_in(stage.client.inputs.back()[2]), HandInput.TURN_LEFT | HandInput.TURN_RIGHT, "both")


func test_a_moving_stick_is_sent_at_most_30_times_a_second() -> void:
	await _enter()
	stage.picture(16)
	var at := _rest()
	_touch(0, at, true)
	var before := stage.client.inputs.size()
	# One second of 100 pictures, the thumb somewhere new in each.
	for i in 100:
		_drag(0, at + Vector2(20 + i % 40, 0))
		stage.picture(10)
	var sent := stage.client.inputs.size() - before
	check(sent >= 28 and sent <= 31, "about 30: %d" % sent)


func test_pause_lets_go_of_stick_and_buttons() -> void:
	await _enter()
	var at := _rest()
	_touch(0, at, true)
	_drag(0, at + Vector2(200, 0))
	_touch(1, _middle("GrabButton"), true)
	_tell("shape", true)
	check(not stage.page.shape.visible and stage.page.pause.visible, "Pause lies over it")
	var last: Array = stage.client.inputs.back()
	eq([last[0], last[1], HandInput.held_in(last[2])], [0.0, 0.0, 0], "let go")
	var sent := stage.client.inputs.size()
	_drag(0, at + Vector2(-200, 0))
	_touch(2, _middle("GrabButton"), true)
	eq(stage.client.inputs.size(), sent, "nothing under Pause")
	for i in 100:
		stage.picture(10)
	eq(_taps_heard(), 1, "the one Grab is not counted again")
	_tell("shape")
	check(not stage.page.shape.pad.touch.stick_held(), "no finger is remembered")


func test_a_lost_line_lets_go() -> void:
	await _enter()
	_touch(0, _middle("GrabButton"), true)
	# The reconnecting page covers the party's pages.
	stage.page.visible = false
	eq(HandInput.held_in(stage.client.inputs.back()[2]), 0, "let go")


func test_your_color_and_side_are_shown() -> void:
	await _enter()
	_hand(false, 1)
	eq((_node("MySide") as Label).text, "Right", "the side")
	check(_node("MyHead") != null and _node("MyHead").is_visible_in_tree(), "your head")
	_hand(false, 0)
	eq((_node("MySide") as Label).text, "Left", "the other side")


func test_with_one_board_no_side_is_named() -> void:
	await _enter()
	_tell("shape", false, "00------")
	_hand(false, 0)
	check(not _node("MySide").visible, "one board")


func test_the_stick_is_the_one_chosen_in_settings() -> void:
	await _enter()
	var floating_radius: float = stage.page.shape.pad.touch.stick_radius_px
	check(stage.page.shape.pad.touch.floating, "floating unless chosen")
	unmount()
	var tuning := Tuning.new()
	tuning.floating_stick = false
	tuning.stick_size = 1.0
	GraphicsFile.new(Settings.default_tuning_path).write(tuning.to_text())
	await _enter()
	check(not stage.page.shape.pad.touch.floating, "fixed")
	# The unchosen size is 200 %, this one 100 %.
	check(stage.page.shape.pad.touch.stick_radius_px < floating_radius * 0.75, "smaller ring")


func test_the_hand_fits_every_screen() -> void:
	for screen: Array in SCREENS:
		await _enter(screen)
		_hand(true, 1)
		await settle()
		var safe: Rect2 = screen[1]
		var what := str(screen[0])
		var buttons: Dictionary[String, Rect2] = {}
		for node_name: String in ["GrabButton", "TurnLeft", "TurnRight", "MyCard"]:
			buttons[node_name] = _node(node_name).get_global_rect()
		buttons["Pause"] = (stage.page.game.find_child("PausePhone", true, false) as Control).get_global_rect()
		for a: String in buttons:
			check(safe.grow(NEAR).encloses(buttons[a]), "%s: %s %s out of %s" % [what, a, buttons[a], safe])
			check(buttons[a].size.y >= MIN_HIGH or a == "MyCard", "%s: %s is %s high" % [what, a, buttons[a].size.y])
			for b: String in buttons:
				if a < b:
					var half := MIN_GAP / 2.0 - 0.01
					check(not buttons[a].grow(half).intersects(buttons[b].grow(half)),
						"%s: %s %s and %s %s are under 8 apart" % [what, a, buttons[a], b, buttons[b]])
		var found: Dictionary = Readability.check(vp, Vector2(screen[0]))
		eq(found.faults, [] as Array[String], what)
		unmount()
