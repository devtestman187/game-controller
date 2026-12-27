## Random taps on a party alone with both games, started under a Pause over the Shape Race's ending
## (party_random_case.gd says what must hold).
extends "res://tests/party_random_case.gd"

const Result := preload("res://scripts/party/party_result.gd")

## 4 s, past the Shape Race's own count of 3 s.
const SHAPE_COUNT_PICTURES := 80
## 0.5 s into the ending, before a press may skip it.
const ENDING_PICTURES := 11

var _endings_paused := 0


func test_random_taps_alone_pause_the_shape_races_ending() -> void:
	NameFile.new().keep("Mia")
	big = await _page(Page.Kind.PHONE, PHONE_SIZE)
	await press(big, "Play")
	await press(big, "Done")
	await press(big, "Start")
	big.host.set_process(false)
	big.host.party_host.options.laps = 1
	big.host.party_host.options.car_speed = 5.0
	await press(big, "Short")
	await press(big, "Start")
	# Shape Race first: the taps then start from a Pause over its ending.
	var first: Array[int] = [Result.Game.SHAPE_RACE, Result.Game.RALLY]
	party().kinds = first
	await to_phase(Party.Phase.GAME)
	await _pause_an_ending()
	eq(_endings_paused, 1, "Pause was hit during a Shape Race's ending")
	await _random_taps(1225)
	await _to_the_end()


## No button solves a puzzle, so the round is set finished, and Pause is hit in its ending.
func _pause_an_ending() -> void:
	check(big.shape != null, "the Shape Race")
	if big.shape == null:
		return
	# Past its own count.
	_shape_frames(SHAPE_COUNT_PICTURES)
	eq(big.shape.flow.screen, Flow.Screen.PLAY, "playing")
	big.shape.game.phase = Round.Phase.FINISHED
	_shape_frames(ENDING_PICTURES)
	eq(big.shape.flow.screen, Flow.Screen.ENDING, "in the ending")
	# No Pause button shows over the ending, so the device's own Back opens it.
	check(seen(big, "BackFromPuzzle") == null, "no button over the ending")
	big.go_back()
	await settle()
	check(big.pause != null, "Pause is open over the ending")
	_endings_paused += 1
