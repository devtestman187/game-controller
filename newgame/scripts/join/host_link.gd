## One phone's connection as the host's sockets see it: the TCP stream and the WebSocket on it, from the handshake
## to the last close. Who the player is belongs to the rules.
extends RefCounted

## The socket's own limit, far over any real message: a longer one ends the connection before it is read. It is
## above the codec's limit, so a message only a little too long still gets a reason.
const INBOUND_BYTES := 1024
const OUTBOUND_BYTES := 4096
## States replace each other, so none is added while this much still waits to be sent.
const BACKLOG_BYTES := 1024
## Messages the socket holds each way. Incoming ones past this wait unread. Outgoing ones past it would fail with an
## engine error, so it must hold more than BACKLOG_BYTES of the shortest message (over 32 bytes).
const QUEUED_PACKETS := 64
## The engine's client loses a message that is read in the same poll as the close, so the close waits this long.
const LINGER_MS := 250
## A close that is not finished by then is cut.
const CLOSE_MS := 1000
const CLOSE_NORMAL := 1000
const CLOSE_GOING_AWAY := 1001
const CLOSE_TOO_BIG := 1009

var socket := WebSocketPeer.new()
## Where the phone is, as taken with the connection.
var address := ""
## True from the end of the handshake.
var opened := false
var closing := false
## Since the connection was taken, and from zero again once it is closing.
var age_ms := 0
var _stream: StreamPeerTCP
var _reason := ""


func accept(stream: StreamPeerTCP) -> Error:
	_stream = stream
	address = stream.get_connected_host()
	_stream.set_no_delay(true)
	socket.inbound_buffer_size = INBOUND_BYTES
	socket.outbound_buffer_size = OUTBOUND_BYTES
	socket.max_queued_packets = QUEUED_PACKETS
	return socket.accept_stream(stream)


## False when the text was not queued.
func send(text: String) -> bool:
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	if backed_up():
		return false
	return socket.send_text(text) == OK


## Too much still waits to be sent for another message to be added.
func backed_up() -> bool:
	return socket.get_current_outbound_buffered_amount() >= BACKLOG_BYTES


## `reason` goes out with the close, so the other side has it even if it missed the message before.
func begin_close(reason: String) -> void:
	closing = true
	age_ms = 0
	_reason = reason


## True once a closing connection is over and can be forgotten.
func finish_close() -> bool:
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_CLOSED:
		return true
	if age_ms >= CLOSE_MS or not opened:
		_stream.disconnect_from_host()
		return true
	var sent := socket.get_current_outbound_buffered_amount() == 0
	if state == WebSocketPeer.STATE_OPEN and age_ms >= LINGER_MS and sent:
		socket.close(CLOSE_NORMAL, _reason)
	return false


## Ends it at once, for when the host stops.
func shut() -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.close(CLOSE_GOING_AWAY, _reason)
		socket.poll()
	_stream.disconnect_from_host()
