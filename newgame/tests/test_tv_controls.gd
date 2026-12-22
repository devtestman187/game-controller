extends "res://tests/case.gd"
## On a TV the controls only a finger can use are hidden: the race's arrows and Back, Shape Race's stick and its Back
## in a running puzzle. The remote's Back still works, and what says what the remote does stays.

const RaceScene := preload("res://scripts/race/race_scene.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const RaceFile := preload("res://tests/fake_race_file.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")

const SIZE := Vector2i(1280, 800)
## One step of Shape Race, exact in binary: 48 of them are the 3 s count.
const STEP_S := 0.0625
const COUNT_STEPS := 48


func _race(tv: bool) -> RaceScene:
	var scene: RaceScene = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	scene.tv = tv
	scene.graphics = NetGraphics.new(FakeFile.new())
	scene.race_file = RaceFile.new()
	await mount(scene, SIZE)
	scene.set_process(false)
	scene.start_race()
	scene.advance(0.1)
	return scene


func _shape(tv: bool) -> ShapeScene:
	var scene: ShapeScene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.tv = tv
	scene.phone = false
	scene.graphics = NetGraphics.new(FakeFile.new())
	scene.tuning_file = FakeFile.new()
	await mount(scene, SIZE)
	scene.set_process(false)
	scene.pick("house")
	return scene


func _play(scene: ShapeScene) -> void:
	for i in COUNT_STEPS:
		scene._process(STEP_S)
	eq(scene.flow.screen, Flow.Screen.PLAY, "playing")


func test_a_race_on_a_tv_shows_no_arrows_and_no_back() -> void:
	var scene := await _race(true)
	check(not scene.hud.arrows.is_visible_in_tree(), "no arrows")
	check(not scene.back.is_visible_in_tree(), "no Back")


func test_a_race_elsewhere_shows_arrows_and_back() -> void:
	var scene := await _race(false)
	check(scene.hud.arrows.is_visible_in_tree(), "arrows")
	check(scene.back.is_visible_in_tree(), "Back")


func test_the_remotes_back_leaves_a_race_on_a_tv_for_a_card_with_its_back() -> void:
	var scene := await _race(true)
	check(scene.go_back(), "the remote's Back is used")
	eq(scene.phase, RaceScene.Phase.CARD, "the start card")
	var shown := 0
	for node: Node in scene.start_card.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == "Back" and button.is_visible_in_tree():
			shown += 1
	eq(shown, 1, "the card's Back, shown on a TV too")


func test_a_puzzle_on_a_tv_shows_no_back_and_no_stick_but_grab_and_turn() -> void:
	var scene := await _shape(true)
	check(not scene.back.is_visible_in_tree(), "no Back in the count")
	_play(scene)
	check(not scene.back.is_visible_in_tree(), "no Back in the play")
	check(not scene.pad.stick_shown(), "no stick")
	check(scene.pad.grab.is_visible_in_tree(), "Grab says what OK does")
	scene.game.board.lies[0].state = Lie.State.HELD
	scene.game.board.held = 0
	scene.show_state()
	check(scene.pad.turn_cw.is_visible_in_tree() and scene.pad.turn_ccw.is_visible_in_tree(), "Turn")


func test_a_puzzle_elsewhere_shows_back_and_the_stick() -> void:
	var scene := await _shape(false)
	check(scene.back.is_visible_in_tree(), "Back in the count")
	_play(scene)
	check(scene.back.is_visible_in_tree(), "Back in the play")
	check(scene.pad.stick_shown(), "the stick")


func test_the_remotes_back_leaves_a_puzzle_on_a_tv_for_a_choice_with_its_back() -> void:
	var scene := await _shape(true)
	_play(scene)
	check(scene.go_back(), "the remote's Back is used")
	eq(scene.flow.screen, Flow.Screen.CHOOSE, "the choice")
	check(scene.choice.back.is_visible_in_tree(), "the choice's Back shows on a TV too")
