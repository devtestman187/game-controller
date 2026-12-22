## A socket with no network. A send to an address in `answering` brings that host's answer on a later read.
extends "res://scripts/join/udp_socket.gd"

const Words := preload("res://scripts/join/finder_words.gd")

var opened := 0
var closed := 0
var open_result := OK
## What every send answers; a failed send reaches nobody.
var send_result := OK
var answering: Array[String] = []
var sent: Array[String] = []
var sent_ports: Array[int] = []
var sent_packets: Array[PackedByteArray] = []
var taken := 0
var is_open := false
## Times a socket was opened while one was open already.
var overlaps := 0

var _waiting: Array[PackedByteArray] = []
var _senders: Array[String] = []
var _sender := ""


func push_answer(address: String) -> void:
	_waiting.append(Words.make_answer(47810, "TV"))
	_senders.append(address)


func open() -> Error:
	opened += 1
	overlaps += int(is_open)
	is_open = open_result == OK
	return open_result


func send(address: String, port: int, packet: PackedByteArray) -> Error:
	sent.append(address)
	sent_ports.append(port)
	sent_packets.append(packet)
	if send_result == OK and answering.has(address):
		push_answer(address)
	return send_result


func has_packet() -> bool:
	return not _waiting.is_empty()


func take_packet() -> PackedByteArray:
	taken += 1
	_sender = _senders.pop_front()
	return _waiting.pop_front()


func sender() -> String:
	return _sender


## What was still waiting is lost with the socket.
func close() -> void:
	closed += 1
	is_open = false
	_waiting.clear()
	_senders.clear()
