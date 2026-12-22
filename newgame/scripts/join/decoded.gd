## What the codec made of one packet: the message, or the name of what was wrong with it.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")

## Null when the packet was refused.
var message: Message
## Empty when the packet was accepted.
var bad_field := ""
