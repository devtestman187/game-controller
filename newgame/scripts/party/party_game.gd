## A game as the party's host knows it: whatever the kind, the host does only this with it. A kind's own script
## extends this one; the table of kinds names it.
extends RefCounted

const HostServer := preload("res://scripts/join/host_server.gd")
const Message := preload("res://scripts/join/message.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")


## Once, as the host is made: what the game needs of the link.
func open(_server: HostServer) -> void:
	pass


## The players with their seats, and the chance of this game. False, and nothing started, when it cannot be played.
## The party then passes it over, so a game that only needs more time says true and gets ready while under way.
func start(_players: Array[Player], _game_seed: int) -> bool:
	return false


## Started and not yet stopped: still so when it is over, as the big screen goes on showing it.
func under_way() -> bool:
	return false


func stop() -> void:
	pass


## One picture, in every phase; exact_s as HostRace.step takes it.
func step(_delta_ms: int, _exact_s: float) -> void:
	pass


## Whether the party is paused, and whether it is in the game: told after whatever may have changed either.
func hold(_paused: bool, _playing: bool) -> void:
	pass


## The party went on after a pause.
func go_on() -> void:
	pass


func input(_seat: int, _message: Message) -> void:
	pass


## A phone is at this seat, new or back.
func came(_seat: int, _number: int) -> void:
	pass


func gone(_seat: int) -> void:
	pass


## Asked after every picture of the game: null until it is decided, then the same every time, also while its ending
## still shows. A party that leaves during the ending counts it.
func result(_players: Array[Player]) -> Result:
	return null


## Whether the last asked result is there and the game's ending has been shown: the party then goes on to the results.
func is_over() -> bool:
	return false


## The host's choices for the next party's games.
func read_choices() -> void:
	pass


## The big screen's size and the part of it that is safe to draw in, in px, and whether it is a phone.
func on_screen(_view: Vector2, _safe: Rect2, _phone: bool) -> void:
	pass


## Who stands on which side, in player order: 0 Left, 1 Right. Told before ahead() and start().
func stand(_sides: PackedInt32Array, _together: bool) -> void:
	pass


## Called in every picture before the game, on its card: what takes long can be made early. `draw` gives a seed of the
## party's chance; call it only when something new is made.
func ahead(_players: Array[Player], _draw: Callable) -> void:
	pass


## What ahead() made is not wanted after all.
func drop_ahead() -> void:
	pass
