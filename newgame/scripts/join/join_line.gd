## The join client's line to the host: one socket at a time, polled and pinged, saying what happens on it. The client
## decides what that means. Packets pass through here and are never logged.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const JoinSocket := preload("res://scripts/join/join_socket.gd")

signal opened
signal text_read(packet: PackedByteArray)
signal binary_read
## The line ended; `reason` is the close's own words, which may be none.
signal closed(reason: String)
signal went_silent

var _socket: JoinSocket
var _ping_id := 0
## The steps' time, and when the last ping went.
var _clock_ms := 0
var _ping_sent_ms := 0


## How long the answer to the last ping took; -1 for any other number.
func round_trip_ms(ping_id: int) -> int:
	return _clock_ms - _ping_sent_ms if ping_id == _ping_id else -1


## False when the address takes no connection attempt at all.
func open(url: String) -> bool:
	_socket = JoinSocket.new()
	return _socket.peer.connect_to_url(url) == OK


func exists() -> bool:
	return _socket != null


func is_open() -> bool:
	return _socket != null and _socket.peer.get_ready_state() == WebSocketPeer.STATE_OPEN


func step(delta_ms: int) -> void:
	if _socket == null:
		return
	_clock_ms += delta_ms
	_socket.pass_time(delta_ms)
	_poll()
	if _socket == null:
		return
	if _socket.is_silent():
		went_silent.emit()
	elif _socket.opened:
		_keep_alive(delta_ms)


func send(message: Message) -> bool:
	return _socket != null and _socket.send(message)


func hang_up() -> void:
	if _socket == null:
		return
	_socket.hang_up()
	_socket = null


## Packets are read after every poll, the last one too: the engine drops unread ones on close.
func _poll() -> void:
	var socket := _socket
	var peer := socket.peer
	peer.poll()
	var ready := peer.get_ready_state()
	if ready == WebSocketPeer.STATE_OPEN and not socket.opened:
		socket.opened_now()
		opened.emit()
	# A message or a signal's receiver may end this socket.
	while _socket == socket and peer.get_available_packet_count() > 0:
		var packet := peer.get_packet()
		if peer.was_string_packet():
			socket.heard()
			text_read.emit(packet)
		else:
			binary_read.emit()
	if _socket != socket or ready != WebSocketPeer.STATE_CLOSED:
		return
	closed.emit(peer.get_close_reason())


func _keep_alive(delta_ms: int) -> void:
	if not _socket.ping_due(delta_ms):
		return
	_ping_id = (_ping_id + 1) % Codec.MAX_COUNT
	_ping_sent_ms = _clock_ms
	send(Message.ping(_ping_id, false))
