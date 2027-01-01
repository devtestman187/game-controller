## The whole party of test_party_sounds_whole.gd with the music at nothing, and with the voices off. Each party is
## about 15 s of pictures, which is why these take long.
extends "res://tests/party_sounds_case.gd"


func test_with_music_at_nothing() -> void:
	await _whole_party(60, 0, true)
	eq(_music_heard, 0, "no music")
	eq(_kinds_not_heard(), [] as Array[StringName], "every kind of sound")
	check(_engines_heard > 0, "engines")
	_both_games_lines()


func test_with_the_voices_off() -> void:
	await _whole_party(60, 60, false)
	eq(_said, [] as Array[String], "not a word")
	eq(_kinds_not_heard(), [] as Array[StringName], "every kind of sound")
	check(_engines_heard > 0, "engines")
