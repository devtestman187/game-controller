## Pause over a game alone: everything flat on the game lies under it, and comes back with "Keep playing".
##
## A Control under a Node3D is drawn in the order it entered the tree, whatever its node's place says, so node
## indexes and rects prove nothing here. The engine picks the control under a pointer in the order it draws them, so
## the test asks which control is on top at a spot.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const RaceInput := preload("res://scripts/race/race_input.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")

var SAVE := run_path("pause_dim.json")
var NAME := run_path("pause_dim_name.json")
var CHOICES := run_path("pause_dim_setup.json")
const MOST_PICTURES := 200
const FRAME_MS := 100
const FRAME_S := 0.05
## 3 s of count and 1 s more.
const COUNT_AND_MORE_S := 4.0
## A second finger, beside the one that presses the buttons.
const OTHER_FINGER := 1
const MARK_PX := 4.0
const SCREEN :=[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)]

## A spot on a part of the game.
class Spot:
	var what := ""
	var part: Control
	var at := Vector2.ZERO


var page: Page
var _save := ""
var _name := ""
var _choices := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_save_path = _save
		NameFile.default_path = _name
		SetupFile.default_path = _choices
		page = null


func _title() -> void:
	_save = HostPage.default_save_path
	_name = NameFile.default_path
	_choices = SetupFile.default_path
	HostPage.default_save_path = SAVE
	NameFile.default_path = NAME
	SetupFile.default_path = CHOICES
	DirAccess.remove_absolute(CHOICES)
	NameFile.new().keep("Mia")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = SCREEN[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	page.race_file = FakeRaceFile.new()
	await mount(page, SCREEN[0])


func _press(on: Control, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null and button.is_visible_in_tree(), "a button " + node_name)
	if button != null:
		var taken: Array[bool] = [false]
		var note := func() -> void: taken[0] = true
		button.pressed.connect(note)
		await _finger_tap(button.get_global_rect().get_center())
		check(taken[0], node_name + " takes a press on its place")
		if is_instance_valid(button) and button.pressed.is_connected(note):
			button.pressed.disconnect(note)
	await settle()


func _finger_tap(at: Vector2) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.position = at
		mouse.global_position = at
		mouse.pressed = down
		page.get_viewport().push_input(mouse)
		_touch(at, down)
	await settle()


func _touch(at: Vector2, down: bool, finger := 0) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = at
	touch.pressed = down
	page.get_viewport().push_input(touch)


## The control on top at a spot, as a pointer there finds it.
func _top_at(at: Vector2) -> Control:
	var motion := InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.position = at
	motion.global_position = at
	page.get_viewport().push_input(motion)
	return page.get_viewport().gui_get_hovered_control()


## A spot on each flat part of the Shape Race that shows now.
func _spots() -> Array[Spot]:
	var spots: Array[Spot] = [_middle_of("the corner button", _shape().back)]
	if _shape().flow.screen == Flow.Screen.COUNT:
		spots.append(_middle_of("the count", _shape().count))
		return spots
	var pad := _shape().pad
	spots.append(_middle_of("Grab", pad.grab))
	spots.append(_middle_of("the clock", _shape().clock))
	spots.append(_spot("the stick", pad, pad.idle_at))
	return spots


func _middle_of(what: String, part: Control) -> Spot:
	return _spot(what, part, part.get_global_rect().get_center())


## Puts a mark on the part at this spot: it is drawn with the part, so the pointer finds it where the part is seen. It
## draws nothing and passes a press on to the part.
func _spot(what: String, part: Control, at: Vector2) -> Spot:
	var mark := Control.new()
	mark.mouse_filter = Control.MOUSE_FILTER_PASS
	mark.size = Vector2.ONE * MARK_PX
	part.add_child(mark)
	mark.global_position = at - mark.size / 2.0
	var spot := Spot.new()
	spot.what = what
	spot.part = part
	spot.at = at
	return spot


static func _is_in(top: Control, part: Control) -> bool:
	return top != null and (top == part or part.is_ancestor_of(top))


## Each spot is the part's own before Pause (so that the question can tell), and Pause's after.
func _pause_covers(spots: Array[Spot], pause_button: Button) -> void:
	for spot: Spot in spots:
		check(_is_in(_top_at(spot.at), spot.part), spot.what + " is found before Pause")
	await _finger_tap(pause_button.get_global_rect().get_center())
	check(page.pause != null, "Pause is up")
	if page.pause == null:
		return
	for spot: Spot in spots:
		check(_is_in(_top_at(spot.at), page.pause), spot.what + " lies under Pause")


func _shape() -> ShapeScene:
	var held: Variant = page.get("shape")
	return held if held is ShapeScene else null


func _frames(seconds: float) -> void:
	for i in roundi(seconds / FRAME_S):
		_shape()._process(FRAME_S)


## From the title past the card into the first game of the party, which is this one.
func _to_game(first: Result.Game, second: Result.Game) -> void:
	await _press(page.title, "Play")
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	page.host.set_process(false)
	await _press(page.setup, "Start")
	past_goal(page.host.party_host.party)
	var kinds: Array[int] = [first, second]
	page.host.party_host.party.kinds = kinds
	page.host.picture(FRAME_MS)
	await settle()
	for i in MOST_PICTURES:
		if page.host.party_host.party.phase != Party.Phase.CARD:
			break
		page.host.picture(FRAME_MS)
	await settle()


## The Shape Race on the screen, counting.
func _to_shape() -> bool:
	await _title()
	await _to_game(Result.Game.SHAPE_RACE, Result.Game.RALLY)
	check(_shape() != null, "the Shape Race is on the screen")
	if _shape() != null:
		_shape().set_process(false)
	return _shape() != null


func _to_playing() -> bool:
	if not await _to_shape():
		return false
	_frames(COUNT_AND_MORE_S)
	eq(_shape().flow.screen, Flow.Screen.PLAY, "playing")
	return true


func test_pause_lies_over_the_stick_grab_the_clock_and_the_corner_button() -> void:
	if not await _to_playing():
		return
	await _pause_covers(_spots(), _shape().back)


func test_pause_lies_over_the_count() -> void:
	if not await _to_shape():
		return
	eq(_shape().flow.screen, Flow.Screen.COUNT, "counting")
	await _pause_covers(_spots(), _shape().back)


func test_the_corner_button_takes_no_press_while_paused() -> void:
	if not await _to_playing():
		return
	var at := _shape().back.get_global_rect().get_center()
	await _finger_tap(at)
	var asked: Array[int] = [0]
	_shape().pause_asked.connect(func() -> void: asked[0] += 1)
	await _finger_tap(at)
	eq(asked[0], 0, "presses on Pause's dimming that reach the corner button")


func test_after_keep_playing_all_is_back_and_a_finger_never_lifted_grabs_nothing() -> void:
	if not await _to_playing():
		return
	var board := _shape().game.board
	board.pointer = board.lies[0].pos
	await _finger_tap(_shape().back.get_global_rect().get_center())
	var grab_at := _shape().pad.grab.get_global_rect().get_center()
	_touch(grab_at, true, OTHER_FINGER)
	_frames(1.0)
	await _press(page.pause, "Keep")
	eq(page.pause, null, "Pause is gone")
	_frames(1.0)
	eq(board.held, -1, "nothing grabbed by the finger still down")
	check(_shape().pad.is_visible_in_tree() and _shape().back.is_visible_in_tree(), "the controls are back")
	var back := _shape().back
	eq(_top_at(back.get_global_rect().get_center()), back, "the corner button is on top again")
	_touch(grab_at, false, OTHER_FINGER)
	_touch(grab_at, true, OTHER_FINGER)
	_frames(FRAME_S)
	eq(board.held, 0, "a new press grabs")


func test_rallys_arrows_lie_under_pause_and_a_finger_never_lifted_does_not_steer() -> void:
	await _title()
	await _to_game(Result.Game.RALLY, Result.Game.SHAPE_RACE)
	check(page.rally != null and page.rally.race_hud != null, "the race for one is on the screen")
	if page.rally == null or page.rally.race_hud == null:
		return
	var arrows := page.rally.race_hud.arrows
	var spots: Array[Spot] = []
	for side: Steer.Kind in [Steer.Kind.LEFT, Steer.Kind.RIGHT]:
		spots.append(_spot("arrow %d" % side, arrows, arrows.arrow_rect(side).get_center()))
	await _pause_covers(spots, page.rally.corner)
	var left := arrows.arrow_rect(Steer.Kind.LEFT).get_center()
	_touch(left, true, OTHER_FINGER)
	page.host.picture(FRAME_MS)
	await _press(page.pause, "Keep")
	page.host.picture(FRAME_MS)
	var input: RaceInput = page.host.get("input")
	eq(input.steer(), Steer.Kind.NONE, "the finger still down")
	_touch(left, false, OTHER_FINGER)
	_touch(left, true, OTHER_FINGER)
	eq(input.steer(), Steer.Kind.LEFT, "a new press")
