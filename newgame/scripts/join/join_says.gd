## What this phone's player says to the host: the name, what they ask, the look they wish and the inputs. The client
## that extends this says whether there is a seat and sends.
extends "res://scripts/join/join_heard.gd"

const Codec := preload("res://scripts/join/codec.gd")
const Names := preload("res://scripts/party/party_names.gd")

var _input_seq := 0


## The seat while playing, else 0. The client's word.
func seat() -> int:
	return 0


## The client's line. False when nothing was sent.
func _send(_message: Message) -> bool:
	return false


## The name said to the host after every welcome, and at once when it changes while seated. None is said before one
## is set; an empty one is none. False for a name the rules refuse, which changes nothing.
func set_player_name(text: String) -> bool:
	var before := wire_name()
	if not _party.rename(text):
		return false
	if seat() > 0 and wire_name() != before:
		_send(Message.hello(wire_name()))
	return true


## The name this player is shown by, in its wire form: the one set, else the seat's number name. "" without either.
func wire_name() -> String:
	var said := super()
	return said if said != "" or seat() < 1 else _number_name(seat())


static func _number_name(number: int) -> String:
	return Names.to_wire(Names.nameless(number))


## A request in the party's turn, one of Message.WHATS. False when nothing was sent.
func ask(what: String, turn: int) -> bool:
	var message := JoinParty.ask(what, turn)
	return seat() > 0 and message != null and _send(message)


## The look wished: kept, said after every welcome and at once while seated. See JoinParty.wish.
func wish_look(color: int, hat: String, animal := "", face := "") -> Error:
	return _party.wish(color, hat, _send if seat() > 0 else Callable(), animal, face)


## Sticks are -1 to 1. Returns the number the input was sent with, which a state's ack answers, or 0 when nothing was
## sent: not playing, or the line is too far behind to take more.
func send_input(x: float, y: float, buttons: int) -> int:
	if seat() < 1:
		return 0
	_input_seq += 1
	return _input_seq if _send(Message.input(_input_seq, _axis(x), _axis(y), buttons & Codec.MAX_BUTTONS)) else 0


static func _axis(value: float) -> float:
	return clampf(value, -1.0, 1.0) if is_finite(value) else 0.0
