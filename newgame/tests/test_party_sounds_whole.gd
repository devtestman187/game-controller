## A whole party of three games with everything on, and the same party with "Sounds" at nothing. Each party is about
## 15 s of pictures, which is why these take long.
extends "res://tests/party_sounds_case.gd"


func test_with_everything_on() -> void:
	await _whole_party(60, 60, true)
	eq(_kinds_not_heard(), [] as Array[StringName], "every kind of sound")
	check(_engines_heard > 0, "engines")
	check(_music_heard > 0, "music")
	_both_games_lines()


func test_with_sounds_at_nothing() -> void:
	await _whole_party(0, 60, true)
	eq([_sounds.size(), _engines_heard], [0, 0], "no sound and no engine")
	check(_music_heard > 0, "music")
	_both_games_lines()
