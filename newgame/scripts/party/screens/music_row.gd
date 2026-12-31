## One row that chooses the music.
extends Panel

const GAME_META := &"music_game"


func _init(key: String) -> void:
	name = "music_" + key


func lay_out(_rect: Rect2, _area: Rect2) -> void:
	pass
