## A whole party of three games with everything on. It is about 15 s of pictures, which is why it takes long.
extends "res://tests/party_sounds_case.gd"


func test_with_everything_on() -> void:
	await _whole_party(60, 60, true)
	eq(_kinds_not_heard(), [] as Array[StringName], "every kind of sound")
	check(_engines_heard > 0, "engines")
	check(_music_heard > 0, "music")
	_both_games_lines()
