## Random taps on a party with two phones (party_random_case.gd says what must hold).
extends "res://tests/party_random_case.gd"


func test_random_taps_on_both_sides_never_stick() -> void:
	await open_big()
	await add_phone("Mia")
	await add_phone("Leo")
	for phone in phones:
		await press(phone, "ImReady")
	await start_three_games()
	await _random_taps(1224)
	await _to_the_end()
