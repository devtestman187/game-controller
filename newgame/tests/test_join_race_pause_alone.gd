## The pause of the race played alone: no time passes for the race.
extends "res://tests/case.gd"

const RaceScene := preload("res://scripts/race/race_scene.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const RaceState := preload("res://tests/race_state.gd")

const SEED := 3
## A picture of three of the rules' steps.
const STEP_S := 0.05
## More than any race of one short lap takes.
const MOST_PICTURES := 3000
const PAUSES := 10
## Up to 3 s.
const LONGEST_PAUSE := 60
const KEYS: Array[Key] = [KEY_LEFT, KEY_NONE, KEY_RIGHT]


## The race page with its own clock off: the tests move the race.
func _open() -> RaceScene:
	var scene := RaceScene.new()
	scene.graphics = Graphics.new(FakeGraphicsFile.new())
	scene.race_file = FakeRaceFile.new()
	await mount(scene, Vector2i(844, 390))
	scene.set_process(false)
	return scene


func _start(scene: RaceScene) -> void:
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	scene.session = RaceSession.new(options, SEED)
	scene.start_race()


## Exactly that key is down; KEY_NONE for none.
func _hold(scene: RaceScene, code: Key) -> void:
	scene.input.release_all()
	if code != KEY_NONE:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = true
		scene.input.take(key, 844.0)


## One whole race by a script of the player's keys. `pauses` holds, by race picture, how many pictures the race is
## paused before it; the keys move as they like meanwhile. Returns the number of race pictures.
func _whole_race(scene: RaceScene, pauses: Dictionary[int, int]) -> int:
	_start(scene)
	var fingers := RandomNumberGenerator.new()
	fingers.seed = 11
	var meanwhile := RandomNumberGenerator.new()
	meanwhile.seed = 12
	var held := KEY_NONE
	for k in MOST_PICTURES:
		if scene.session.race_over():
			return k
		if fingers.randi_range(0, 7) == 0:
			held = KEYS[fingers.randi_range(0, 2)]
		scene.paused = true
		for i: int in pauses.get(k, 0):
			_hold(scene, KEYS[meanwhile.randi_range(0, 2)])
			scene.advance(STEP_S)
		scene.paused = false
		_hold(scene, held)
		scene.advance(STEP_S)
	return MOST_PICTURES


func test_the_race_alone_ends_the_same_after_ten_pauses() -> void:
	var scene := await _open()
	var pictures := _whole_race(scene, {})
	check(scene.session.race_over() and pictures > 100, "a whole race ran: %d pictures" % pictures)
	var plain := RaceState.of(scene.session)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var pauses: Dictionary[int, int] = {}
	while pauses.size() < PAUSES:
		pauses[rng.randi_range(0, pictures - 1)] = rng.randi_range(1, LONGEST_PAUSE)
	_whole_race(scene, pauses)
	check(RaceState.of(scene.session) == plain, "the same race")
	eq(scene.phase, RaceScene.Phase.PLACES, "the places show")


func test_no_time_passes_in_the_countdown_or_the_race() -> void:
	var scene := await _open()
	_start(scene)
	for pictures: int in [10, 100]:
		for i in pictures:
			scene.advance(STEP_S)
		var before := RaceState.of(scene.session)
		scene.paused = true
		# 30 s.
		for i in 600:
			scene.advance(STEP_S)
		check(RaceState.of(scene.session) == before, "after %d pictures: nothing moved" % pictures)
		scene.paused = false
		scene.advance(STEP_S)
		check(RaceState.of(scene.session) != before, "after %d pictures: it goes on" % pictures)


func test_leaving_a_paused_race_leaves_the_next_one_running() -> void:
	var scene := await _open()
	_start(scene)
	scene.paused = true
	eq(scene.go_back(), true, "left")
	eq(scene.paused, false, "not paused")
