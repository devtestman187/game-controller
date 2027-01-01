## One thing the host's rules ask of the sockets or tell the game. A secret travels only inside the welcome message of a
## SEND, and the one text held here is a HELLO's name: neither is ever logged.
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
	## The player of `number` says their name is `name`. A request only, as ASK is: the game judges it.
	HELLO,
	## The player of `number` asks for something: `message` holds what, and in which turn.
	ASK,
	## The player of `number` wishes a look: `message` holds the color and hat.
	LOOK,
	## `message` is a share or a tally of the player of `number`.
	STATS,
}

var kind := Kind.SEND
var connection := 0
## 1 to 8 for JOINED, GONE, INPUT, HELLO, ASK and LOOK; 0 otherwise.
var seat := 0
## The player number of a HELLO, ASK or LOOK, known from the connection alone; 0 otherwise.
var number := 0
## A HELLO's name, decoded and checked.
var name := ""
## Null for CLOSE, JOINED, GONE and HELLO.
var message: Message
