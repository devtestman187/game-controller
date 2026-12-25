## Base of the party phones' tests: a party whose phones come in through party_phones, and what each was sent.
extends "res://tests/party_case.gd"

const Phones := preload("res://scripts/party/party_phones.gd")
const Message := preload("res://scripts/join/message.gd")
## The plan's "at most ten a second to a phone".
const GAP_MS := 100

var party: Party
var phones: Phones
## While off, the link takes nothing.
var taking := true
var sent: Array[Message] = []
var sent_to: Array[int] = []
## The looks messages, kept apart: `sent` holds the party messages.
var looked: Array[Message] = []
var looked_to: Array[int] = []
## The lots, kept apart too.
var lots: Array[Message] = []
var lots_to: Array[int] = []


func _send(number: int, message: Message) -> bool:
	if taking and message.type == Message.LOT:
		lots_to.append(number)
		lots.append(message)
	elif taking and message.type == Message.LOOKS:
		looked_to.append(number)
		looked.append(message)
	elif taking:
		sent_to.append(number)
		sent.append(message)
	return taking


## An empty lobby of the shortest length, and then `count` phones at seats and numbers 1, 2, 3...
func _room(count: int, chance_seed: int = 1) -> void:
	party = _party(0, [RALLY], chance_seed)
	party.set_length(3)
	phones = Phones.new(party, _send)
	for i in count:
		phones.came(i + 1, i + 1)


## One picture, long enough for every phone to be told again.
func _tick() -> void:
	phones.step(GAP_MS)


## What this phone was told last; an untouched message when it was told nothing.
func _told(number: int) -> Message:
	var at := sent_to.rfind(number)
	return Message.party() if at < 0 else sent[at]


func _count(number: int) -> int:
	return sent_to.count(number)


func _name(number: int) -> String:
	var player := party.player(number)
	return "" if player == null else player.name
