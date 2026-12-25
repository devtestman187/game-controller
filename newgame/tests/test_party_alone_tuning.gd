## Settings on a tablet with a finger, then "Play here" alone: the game that runs has what was chosen there, the camera
## view and tilt in the race, the stick's size and floating in the Shape Race. What the running game holds is read, not
## only the saved file.
extends "res://tests/party_whole_case.gd"

const Result := preload("res://scripts/party/party_result.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")

## Tilt 60 degrees saved, one step of 5 up.
const TILT_AFTER_ONE_STEP_DEG := 65.0
## A new player's stick is 200%, a step is 10 points.
const STICK_AFTER_ONE_STEP_DOWN := 1.9


## A tablet's title, then Settings opened with a finger. 60 degrees of tilt are saved first, so that a step shows.
func _settings_of_a_tablet() -> void:
	big = await _page(Page.Kind.BIG, BIG_SIZE)
	var start := Options.new()
	start.camera_tilt_deg = 60.0
	Sliders.save(start, big.race_file)
	await press(big, "Settings")


## Back to the title, "Play here", the lobby's Start and setup's, the party's games in this order.
func _play_alone(first: Result.Game, second: Result.Game) -> void:
	await press(big, "Back")
	await press(big, "Play")
	await press(big, "Done")
	big.host.set_process(false)
	await press(big, "Start")
	await press(big, "Start")
	var games: Array[int] = [first, second]
	big.host.party_host.party.kinds = games


func test_the_race_played_alone_runs_with_the_camera_and_tilt_chosen_in_settings() -> void:
	await _settings_of_a_tablet()
	await press(big, "camera_view_2")
	await press(big, "camera_tilt_deg_plus")
	await _play_alone(Result.Game.RALLY, Result.Game.SHAPE_RACE)
	for i in MOST_PICTURES:
		if big.rally != null and big.rally.world != null:
			break
		pictures(1)
	var world: RaceWorld = big.rally.world if big.rally != null else null
	check(world != null, "the race alone is on the screen")
	if world == null:
		return
	eq(world.camera_view(), CameraAbove.View.BEHIND, "the running race's view is the one chosen")
	check(is_equal_approx(world.camera_tilt_deg(), TILT_AFTER_ONE_STEP_DEG),
		"the running race's tilt is 65 degrees: %s" % world.camera_tilt_deg())


func test_the_puzzle_played_alone_runs_with_the_stick_chosen_in_settings() -> void:
	await _settings_of_a_tablet()
	await press(big, "stick_size_minus")
	await press(big, "FloatingStick")
	await _play_alone(Result.Game.SHAPE_RACE, Result.Game.RALLY)
	for i in MOST_PICTURES:
		if big.shape != null and big.shape.game != null:
			break
		pictures(1)
	var puzzle: ShapeScene = big.shape
	check(puzzle != null and puzzle.game != null, "the puzzle alone is on the screen")
	if puzzle == null or puzzle.game == null:
		return
	var size := puzzle.game.board.tuning.stick_size
	check(is_equal_approx(size, STICK_AFTER_ONE_STEP_DOWN), "the running puzzle's stick is 190%%: %s" % size)
	eq(puzzle.pad.touch.floating, false, "the running puzzle's stick floats")
