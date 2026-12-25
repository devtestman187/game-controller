## The ending in the game: the reveal owns the board from the finished picture until Back, Again or a new pick, on the
## end card too; a press skips it only after 1.2 s. Steps are 0.0625 s: 8 are 0.5 s, 24 are 1.5 s, 96 are the 6 s.
extends "res://tests/celebration_case.gd"


func test_the_ending_shows_the_windmill_and_the_card_keeps_it() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	player.wait(96)
	eq(scene.flow.screen, Flow.Screen.END, "on the card")
	var reveal := scene.celebration.reveal
	check(reveal != null and reveal.model != null and reveal.model.visible, "the windmill shows")
	_no_flat_piece(scene, "card")
	if reveal == null or reveal.model == null:
		return
	var angle := reveal.model.sail_angle
	player.wait(8)
	check(reveal.model.sail_angle != angle, "the sails turn on: %s" % angle)
	_no_flat_piece(scene, "later")


func test_a_picture_without_a_model_keeps_its_thick_pieces_on_the_card() -> void:
	# The boat has a finished model now. This test needs a picture without one, so its model job is given no data
	# (set before the pick, so nothing is loaded for it).
	var player := await _playing("boat", func() -> Object: return null)
	player.finish()
	eq(player.scene.flow.screen, Flow.Screen.ENDING, "in the ending")
	var scene := player.scene
	player.wait(96)
	eq(scene.flow.screen, Flow.Screen.END, "on the card")
	var reveal := scene.celebration.reveal
	check(reveal != null, "the reveal stays")
	_no_flat_piece(scene, "card")
	if reveal == null:
		return
	check(reveal.model == null, "no model")
	eq(reveal.pieces.filter(func(node: MeshInstance3D) -> bool: return node.visible).size(), 8, "thick pieces")


func test_a_tap_at_half_a_second_does_nothing_and_is_used_up() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	player.wait(8)
	_tap(scene)
	eq(scene.flow.screen, Flow.Screen.ENDING, "still in the ending")
	eq(_reached, 0, "the press went no further")
	player.button(JOY_BUTTON_Y, true)
	eq(scene.flow.screen, Flow.Screen.ENDING, "a pad button does nothing either")


func test_a_tap_at_one_and_a_half_seconds_shows_the_card() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	var day := _light(scene)
	player.wait(24)
	_tap(scene)
	eq(scene.flow.screen, Flow.Screen.END, "the card")
	check(scene.ending.visible, "card shown")
	_no_flat_piece(scene, "after the skip")
	# The way back to day takes 1.6 s, 26 steps.
	player.wait(28)
	eq(_light(scene), day, "the day is back behind the card")


func test_the_ending_ends_by_itself_after_six_seconds() -> void:
	var player := await _ending("windmill")
	player.wait(95)
	eq(player.scene.flow.screen, Flow.Screen.ENDING, "a step before 6 s")
	player.wait(1)
	eq(player.scene.flow.screen, Flow.Screen.END, "at 6 s")


func test_a_long_stall_does_not_skip_the_ending() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	scene._process(30.0)
	eq(scene.flow.screen, Flow.Screen.ENDING, "still in the ending")
	check(scene.celebration.reveal != null and scene.view.pieces.size() > 0, "the reveal is there")
	_no_flat_piece(scene, "after the stall")


func test_the_evening_falls_in_the_ending() -> void:
	var player := await _ending("windmill")
	var day := _light(player.scene)
	player.wait(48)
	check(_light(player.scene) != day, "dusk at 3 s")
	check(player.scene.view.board.mesh != _lined, "the target lines are gone")


func test_back_at_half_a_second_leaves_nothing_behind() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	var day := _day
	player.wait(8)
	check(scene.celebration.reveal != null, "a reveal to drop")
	check(scene.go_back(), "Back is used")
	await settle()
	eq(scene.flow.screen, Flow.Screen.CHOOSE, "choice")
	_nothing_left(scene, day)


func test_back_on_the_card_leaves_nothing_behind() -> void:
	var player := await _ending("boat")
	var scene := player.scene
	player.wait(96)
	check(scene.celebration.reveal != null, "a reveal to drop")
	scene.go_back()
	await settle()
	_nothing_left(scene, _day)


func test_again_starts_with_a_clean_board_and_todays_light() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	player.wait(48)
	_tap(scene)
	player.wait(1)
	check(_light(scene) != _day, "still dusk when Again is pressed")
	scene.ending.again_pressed.emit()
	await settle()
	eq(scene.flow.screen, Flow.Screen.COUNT, "counting")
	_nothing_left(scene, _day)
	check(scene.view.board.mesh != null and scene.view.tray.visible, "board and tray")
	eq(scene.view.board.mesh.get_surface_count(), 1, "one board")
	eq(scene.view.board.mesh, scene.view._lined, "the target lines are back")
	eq(scene.view.pieces.filter(func(node: MeshInstance3D) -> bool: return node.visible).size(),
		scene.view.pieces.size(), "every flat piece shows")


func test_a_resize_keeps_the_fireworks_on_the_screen() -> void:
	var player := await _ending("windmill")
	var scene := player.scene
	# 3 s: the bursts are up and the view is closest.
	player.wait(48)
	for size: Vector2i in [Vector2i(956, 440), Vector2i(1920, 1080)]:
		(scene.get_viewport() as SubViewport).size = size
		await settle()
		scene._layout()
		_fireworks_on_the_screen(scene, str(size))


func test_time_up_has_no_celebration() -> void:
	var player := await _playing("windmill")
	var scene := player.scene
	scene.game.time_left_s = Player.DT
	player.wait(1)
	eq(scene.flow.screen, Flow.Screen.END, "card")
	check(scene.celebration.reveal == null and scene.view.pieces[0].visible, "the pieces lie where they lay")
