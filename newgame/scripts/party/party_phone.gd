## What party_phones keeps of one player's phone.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")

## No party has a turn below 0.
const NOT_SEEN := Vector3i(-1, -1, -1)

## The link's seat, which is all the link names when a phone goes.
var seat := 0
var connected := false
## The last message the link took; null after a welcome, so that the phone is told whatever it was told before.
var sent: Message
## The last looks the link took; null when the phone is owed one: after a welcome, its wish or a return to the lobby.
var looks: Message
## What the last lot the link took said, as one text; "" for an empty one and after a welcome, since a phone takes no
## word for nothing.
var lot_text := ""
## The party's turn and the numbers of rewards and entries when the phone was last up to date with its lot: they change
## only through the party, which raises its turn, so until one differs there is no text to build. NOT_SEEN after a
## welcome.
var lot_seen := NOT_SEEN
## Whether the link took looks since the last welcome. A look that comes before is the one the phone remembers, said
## right after the welcome: a pick is made from the heads it was told.
var told_looks := false
## The plain name behind sent.who.
var sent_who := ""
## When a message was last tried, taken or not.
var tried_ms := 0
## The party's news (party_phones.gd counts it) at which this phone had nothing left to be told; -1 for never.
var settled := -1


## A new connection knows nothing, so it is owed everything.
func welcome(at_seat: int) -> void:
	seat = at_seat
	connected = true
	sent = null
	looks = null
	lot_text = ""
	lot_seen = NOT_SEEN
	told_looks = false
