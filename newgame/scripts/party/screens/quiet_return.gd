## One try at the host the kept secret is for, made by itself when the phone's page opens, so that a player whose app
## was closed is back without the code. Anything but a seat ends it at once, leaving today's join page with no words.
extends Node

const PlayerPage := preload("res://scripts/join/player_page.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")

## The states of a try that is still going.
const TRYING: Array[JoinClient.State] = [JoinClient.State.CONNECTING, JoinClient.State.JOINING]

var _player: PlayerPage


## Call once the page is in the tree. It is added under the page, after whose listeners it hears the client, so that
## ending the try here leaves them on the closed state.
static func try_once(player: PlayerPage) -> void:
	var host := player.client.secret_file.host()
	if host == null:
		return
	var watch := new()
	watch._player = player
	player.add_child(watch)
	player.client.state_changed.connect(watch._on_state)
	player.return_to(host)


func _on_state(state: JoinClient.State) -> void:
	if state in TRYING:
		return
	_player.client.state_changed.disconnect(_on_state)
	queue_free()
	# Seated, or already closed by the player, is left as it is. A close keeps the secret.
	if state not in [JoinClient.State.PLAYING, JoinClient.State.IDLE]:
		_player.client.close()
