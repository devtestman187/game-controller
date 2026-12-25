## What party_phones keeps of one player's phone. Data only.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")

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
## The plain name behind sent.who.
var sent_who := ""
## When a message was last tried, taken or not.
var tried_ms := 0
