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
## Whether the link took looks since the last welcome. A look that comes before is the one the phone remembers, said
## right after the welcome: a pick is made from the heads it was told.
var told_looks := false
## How many rewards the last lot the link took counted; 0 after a welcome, since a phone takes no word for none.
## A lot only grows or is emptied, so the count says whether it changed.
var lot_count := 0
## The plain name behind sent.who.
var sent_who := ""
## When a message was last tried, taken or not.
var tried_ms := 0
