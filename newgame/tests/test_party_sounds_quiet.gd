## The whole party of test_party_sounds_whole.gd with "Sounds" at nothing. It is about 15 s of pictures, which is why it
## takes long.
extends "res://tests/party_sounds_case.gd"


func test_with_sounds_at_nothing() -> void:
	await _whole_party(0, 60, true)
	eq([_sounds.size(), _engines_heard], [0, 0], "no sound and no engine")
	check(_music_heard > 0, "music")
	_both_games_lines()
