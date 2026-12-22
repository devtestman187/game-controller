## The host's side of being found: answers the finding question over UDP on the host's port number, only to private
## addresses and only so often. Time comes in with each step. Nothing is logged: the counters hold numbers only.
extends RefCounted

const Words := preload("res://scripts/join/finder_words.gd")
const AnswerLimit := preload("res://scripts/join/answer_limit.gd")
const LocalAddress := preload("res://scripts/join/local_address.gd")

## More than all phones send in a picture; a flood waits in the socket instead of holding the picture up.
const MAX_PACKETS_PER_STEP := 16

## Questions from senders that count, the answers sent, and the answers the limit held back.
var questions_heard := 0
var answers_sent := 0
var answers_held := 0
## What the last open() answered: not OK means no phone's question reaches this host.
var open_error := OK

var _socket := PacketPeerUDP.new()
var _limit := AnswerLimit.new()
var _now_ms := 0
var _port := 0
var _name := ""
var _loopback_ok := false


## The name on the air: the kind of device, from OS.get_name() and whether there is a touchscreen.
static func device_kind(os_name: String, touchscreen: bool) -> String:
	if os_name == "iOS":
		return "Phone"
	if os_name == "Android":
		return "Phone" if touchscreen else "TV"
	return "Computer"


## A packet from the device itself is answered only by a host that nobody else can reach.
static func loopback_allowed(bind_address: String) -> bool:
	return LocalAddress.is_loopback(bind_address)


## `port` is the one the host listens on: phones ask on that number, and the answer names it.
func open(bind_address: String, port: int) -> Error:
	open_error = _socket.bind(port, bind_address)
	if open_error == OK:
		_port = port
		_name = device_kind(OS.get_name(), DisplayServer.is_touchscreen_available())
		_loopback_ok = loopback_allowed(bind_address)
		_limit = AnswerLimit.new()
	return open_error


func is_open() -> bool:
	return _socket.is_bound()


## The bytes to send back, empty when this packet gets nothing.
func answer_for(packet: PackedByteArray, sender: String, now_ms: int) -> PackedByteArray:
	if not Words.is_question(packet) or not Words.is_private(sender, _loopback_ok):
		return PackedByteArray()
	questions_heard += 1
	if not _limit.allow(sender, now_ms):
		answers_held += 1
		return PackedByteArray()
	return Words.make_answer(_port, _name)


func step(delta_ms: int) -> void:
	if not is_open():
		return
	_now_ms += delta_ms
	for i in MAX_PACKETS_PER_STEP:
		if _socket.get_available_packet_count() == 0:
			return
		var packet := _socket.get_packet()
		# The sender is that of the packet just taken.
		var sender := _socket.get_packet_ip()
		var sender_port := _socket.get_packet_port()
		var answer := answer_for(packet, sender, _now_ms)
		if answer.is_empty():
			continue
		if _socket.set_dest_address(sender, sender_port) == OK and _socket.put_packet(answer) == OK:
			answers_sent += 1


func close() -> void:
	_socket.close()
