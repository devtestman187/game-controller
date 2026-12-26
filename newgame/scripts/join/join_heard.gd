## What the host has said about the party, for the join client's readers: the last of each message and its signal.
## The client that extends this hands it each one; nothing here sends or changes the connection.
extends Node

const Message := preload("res://scripts/join/message.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")

## Where the party is, who holds which color, and what this phone's player has won.
signal party_received(message: Message)
signal looks_received(message: Message)
signal lot_received(message: Message)
## This phone's hand in a Shape Race.
signal hand_received(message: Message)

var _party := JoinParty.new()
var _hand: Message


## The host's last word on this phone's hand, or null. It says one only when something changed.
func hand() -> Message:
	return _hand


func _keep_hand(message: Message) -> void:
	_hand = message
	hand_received.emit(message)


## What one connection was told of the hand says nothing on the next.
func _forget_hand() -> void:
	_hand = null


## The host's last word on the party, or null.
func party() -> Message:
	return _party.last


func looks() -> Message:
	return _party.looks


## This player's rewards: how many, and the newest few. Null while the host has said none.
func lot() -> Message:
	return _party.lot


## The name said, in its wire form, or "" before one is set.
func wire_name() -> String:
	return _party.wire_name


## A party, looks or lot message from the host.
func _keep_heard(message: Message) -> void:
	_party.keep(message)
	match message.type:
		Message.LOOKS:
			looks_received.emit(message)
		Message.LOT:
			lot_received.emit(message)
		_:
			party_received.emit(message)
