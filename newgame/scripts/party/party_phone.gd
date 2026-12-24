## What party_phones keeps of one player's phone. Data only.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")

## The link's seat, which is all the link names when a phone goes.
var seat := 0
var connected := false
## The last message the link took; null after a welcome, so that the phone is told whatever it was told before.
var sent: Message
## The plain name behind sent.who.
var sent_who := ""
## When a message was last tried, taken or not.
var tried_ms := 0
