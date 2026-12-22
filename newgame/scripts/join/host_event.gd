## One thing the host's rules ask of the sockets or tell the game. Holds no text, so nothing of it can be logged by
## accident; a secret travels only inside the welcome message of a SEND.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")

enum Kind {
	## Send `message` on `connection`.
	SEND,
	## Close `connection`, after what was to be sent on it. The rules have already forgotten it.
	CLOSE,
	## The player of `seat` is here, on `connection`.
	JOINED,
	## The player of `seat` is not: the game releases everything they held.
	GONE,
	## `message` is a newer input of the player of `seat`.
	INPUT,
}

var kind := Kind.SEND
var connection := 0
## 1 to 8 for JOINED, GONE and INPUT; 0 otherwise.
var seat := 0
## Null for CLOSE, JOINED and GONE.
var message: Message
