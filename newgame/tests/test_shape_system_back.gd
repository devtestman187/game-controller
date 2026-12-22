extends "res://tests/case.gd"
## The system Back (Escape, Android, a remote) in Shape Race does what the screen's own Back does: from Settings,
## from a running puzzle and from the end card to the choice, and from the choice to the start page.

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Start := preload("res://scripts/start.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Player := preload("res://tests/shape_player.gd")

const WAYS: Array[String] = ["Escape", "the app's Back"]


## Shape Race as the start page opens it, on the choice.
func _open() -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	await mount(page, Vector2i(844, 390))
	page.open("shape")
	await settle()
	(page.current as Scene).set_process(false)
	return page


func _back(page: Start, way: String) -> void:
	if way == "Escape":
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = KEY_ESCAPE
			event.physical_keycode = KEY_ESCAPE
			event.pressed = down
			page.get_viewport().push_input(event)
	else:
		page.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle()


func _on_the_choice(page: Start, what: String) -> bool:
	var scene := page.current as Scene
	check(scene != null, what + ": Shape Race stays")
	if scene == null:
		return false
	eq(scene.flow.screen, Flow.Screen.CHOOSE, what + ": the choice")
	check(scene.choice.visible and not scene.tuning_page.visible and not scene.ending.visible,
		what + ": only the choice shows")
	return true


func test_back_in_settings_goes_to_the_choice_and_then_leaves() -> void:
	for way in WAYS:
		var page := await _open()
		var scene: Scene = page.current
		scene.choice.tune.pressed.emit()
		await settle()
		await _back(page, way)
		if not _on_the_choice(page, way):
			continue
		check(scene.choice.tune.has_focus(), way + ": focus where it left, as the page's own Back")
		await _back(page, way)
		eq(page.current, null, way + ": from the choice to the start page")
		unmount()


func test_back_on_the_end_card_goes_to_the_choice() -> void:
	for way in WAYS:
		var page := await _open()
		var scene: Scene = page.current
		scene.pick("house")
		# The 3 s count, then the clock runs out.
		for i in 48:
			scene._process(0.0625)
		scene.game.time_left_s = 0.01
		scene._process(0.0625)
		eq(scene.flow.screen, Flow.Screen.END, "on the end card")
		await _back(page, way)
		_on_the_choice(page, way)
		unmount()


## The short finishing animation is not play, but the system Back goes to the choice there too, as in play.
func test_back_during_the_ending_goes_to_the_choice_and_then_leaves() -> void:
	for way in WAYS:
		var page := await _open()
		var scene: Scene = page.current
		scene.pick("house")
		for i in 48:
			scene._process(0.0625)
		eq(scene.flow.screen, Flow.Screen.PLAY, "playing before the finish")
		scene.finale.length_s = 2.0
		Player.new(scene).finish()
		eq(scene.flow.screen, Flow.Screen.ENDING, "in the ending")
		await _back(page, way)
		_on_the_choice(page, way)
		# The ending's own timer and a skip must not bring the end card back once Back has left it.
		scene.finale.step(3.0)
		scene.finale.skip()
		await settle()
		_on_the_choice(page, way + " after the ending's timer and skip")
		eq(scene.flow.screen, Flow.Screen.CHOOSE, way + ": no end card after the skip")
		unmount()


func test_back_during_the_count_and_the_play_goes_to_the_choice_and_then_leaves() -> void:
	for way in WAYS:
		for steps: int in [0, 48]:
			var page := await _open()
			var scene: Scene = page.current
			scene.pick("house")
			for i in steps:
				scene._process(0.0625)
			eq(scene.flow.screen, Flow.Screen.COUNT if steps == 0 else Flow.Screen.PLAY, "screen after %d" % steps)
			await _back(page, way)
			if not _on_the_choice(page, "%s after %d steps" % [way, steps]):
				unmount()
				continue
			await _back(page, way)
			eq(page.current, null, way + ": from the choice to the start page")
			unmount()
