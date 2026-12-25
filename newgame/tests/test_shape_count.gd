## Shape Race's own 3, 2, 1: the race's card in the middle of the whole screen, clear of Pause and of the clock, on
## the trial page and in a party. It says what it said before and takes as long.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Ink := preload("res://tests/count_ink.gd")
const Readability := preload("res://tests/readability.gd")

## Screen, safe area and whether it is a phone.
const SHOWN: Array = [
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080), false],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800), false],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419), true],
]
## A digit's ink is a third of the screen's height, 3 percent of that for the pixels' smoothing.
const DIGIT_HIGH := 1.0 / 3.0
const DIGIT_SLACK := 0.03
const CENTER_SLACK_PX := 2.0
## One second of the count.
const SECOND_STEPS := 16
const DT := 0.0625


# `party` names the puzzle of a party's Shape Race, which starts its count at once; "" is the trial page.
func _scene(shown: Array, party: String) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.safe = shown[1]
	scene.phone = shown[2]
	scene.tv = false
	scene.finger = true
	scene.party_puzzle = party
	scene.party_time_s = 60.0 if party != "" else 0.0
	await mount(scene, shown[0])
	scene.set_process(false)
	if party == "":
		scene.pick("boat")
	await settle()
	return scene


func _check_card(scene: Scene, shown: Array, what: String) -> void:
	var size: Vector2i = shown[0]
	var screen := Vector2(size)
	var safe: Rect2 = shown[1]
	var card := scene.count.get_global_rect()
	var ink := Ink.box(scene.count.label)
	check(card.get_center().distance_to(screen / 2.0) <= CENTER_SLACK_PX,
		"%s: card's middle %s, the screen's %s" % [what, card.get_center(), screen / 2.0])
	check(ink.get_center().distance_to(screen / 2.0) <= CENTER_SLACK_PX,
		"%s: ink's middle %s, the screen's %s" % [what, ink.get_center(), screen / 2.0])
	check(absf(ink.size.y / (screen.y * DIGIT_HIGH) - 1.0) <= DIGIT_SLACK,
		"%s: ink %.0f px high, want %.0f" % [what, ink.size.y, screen.y * DIGIT_HIGH])
	check(safe.encloses(card), "%s: card %s outside the safe area %s" % [what, card, safe])
	check(scene.back.visible, what + ": no Pause or Back")
	check(not card.intersects(scene.back.get_global_rect()),
		"%s: card %s on Pause %s" % [what, card, scene.back.get_global_rect()])
	# The clock comes with the play, at the place it already has.
	check(not card.intersects(scene.clock.get_global_rect()),
		"%s: card %s on the clock %s" % [what, card, scene.clock.get_global_rect()])
	var read: Dictionary = Readability.check(scene.count, screen)
	eq(read.faults, [] as Array[String], what + ": reads")
	eq(read.seen, 1, what + ": one text")


func _walk(party: String) -> void:
	for shown: Array in SHOWN:
		var scene := await _scene(shown, party)
		var what := "%s %s" % ["party" if party != "" else "trial", shown[0]]
		var said: Array[String] = []
		for second in 3:
			check(scene.count.visible, "%s: no count in second %d" % [what, second])
			said.append(scene.count.label.text)
			await settle()
			_check_card(scene, shown, "%s %s" % [what, scene.count.label.text])
			for step in SECOND_STEPS:
				scene._process(DT)
		eq(said, ["3", "2", "1"] as Array[String], what + ": the words")
		eq(scene.flow.screen, Flow.Screen.PLAY, what + ": plays after 3 s")
		check(not scene.count.visible, what + ": the card stays")
		unmount()


func test_the_trial_pages_count_is_in_the_middle() -> void:
	await _walk("")


func test_a_partys_count_is_in_the_middle() -> void:
	await _walk("boat")
