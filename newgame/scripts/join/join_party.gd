## The phone's side of the party: the name it says, what it asks, and the host's last word on the party. The client
## sends and receives; this keeps the name and the last message. A name is never logged.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Names := preload("res://scripts/party/party_names.gd")

## The host's last word on the party; null before the first one since the welcome.
var last: Message
## The name in its wire form; empty until the caller sets one.
var wire_name := ""


## False for a name the rules refuse, which changes nothing.
func rename(text: String) -> bool:
	var wire := Names.to_wire(text)
	if wire == "":
		return false
	wire_name = wire
	return true


## Null for an ask the host could not read: it would take that for a bad message and drop the player.
static func ask(what: String, turn: int) -> Message:
	if not Message.WHATS.has(what) or turn < 0 or turn > Codec.MAX_COUNT:
		return null
	return Message.ask(what, turn)
