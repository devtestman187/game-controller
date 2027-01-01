## When a phone uses the host's player color set and when its own again. It follows from the host's first party message
## until it is out of the party; a line that is only lost and being looked for keeps the host's. A change that comes
## during a game waits for the next page, so no race changes its colors under the player.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const ColorHelp := preload("res://scripts/party/color_help.gd")

## The states in which the phone is out of the party it was in: it left or started on another host, a code is wanted
## anew, it waits outside a party, or it gave up or was turned away.
const OUT: Array[JoinClient.State] = [
	JoinClient.State.IDLE, JoinClient.State.NEEDS_CODE, JoinClient.State.WAITING, JoinClient.State.FAILED,
]

## Whether a party message was taken on this line, so that a page painted in the host's set is up.
var _told := false


## Called on every state the client goes to.
func state(next: JoinClient.State) -> void:
	if next != JoinClient.State.PLAYING:
		_told = false
	if OUT.has(next):
		ColorHelp.follow_own()


## A party message from the host. True when the set in use changed.
func told(message: Message) -> bool:
	if _told and message.phase == Message.PARTY_GAME:
		return false
	_told = true
	var before := PlayerColors.active()
	ColorHelp.follow_host(message.colors)
	return PlayerColors.active() != before
