## The title's piece from the title's first picture on, held until the party's page takes this player over as its own
## (music_gate.gd): one player, so that there is no gap and no second start. The title front reads this file on a thread
## once the title stands.
extends "res://scripts/sound/music_player.gd"

const Choices := preload("res://scripts/sound/music_choices.gd")
const MasterLimit := preload("res://scripts/sound/master_limit.gd")

## Tests replace it, so that none needs the music files.
static var default_loader: Callable = func() -> MusicLoader: return MusicLoader.new()


func _init() -> void:
	name = "TitleMusic"
	loader = default_loader.call()


## Wants the pages' piece, in the player's own loudness. The limit is the party page's too: none of it comes later.
func _ready() -> void:
	super()
	MasterLimit.ensure()
	set_volume(Choices.current().volume)
	var list := MusicList.shared()
	var piece := list.by_file(MusicList.PAGE_FILE)
	if piece != null:
		want(list.path_of(piece), piece.loop_at_s)
