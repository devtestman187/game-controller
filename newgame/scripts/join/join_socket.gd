## One WebSocket to the host, from connecting to hanging up, with its clocks: how long the host has been silent and
## when the next ping is due. The join client makes a new one for every try.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const Link := preload("res://scripts/join/host_link.gd")

## A host that sends nothing for longer than this is gone; it answers every ping. Also how long one attempt may take.
const SILENCE_MS := 4000
## Well inside the host's own 4000 ms limit.
const PING_MS := 1000
## Room for the states that pile up while the game stalls; a longer message than this ends the connection.
const INBOUND_BYTES := 4096
const QUEUED_PACKETS := 64

var peer := WebSocketPeer.new()
## Set by opened_now(), once the client has seen the connection open.
var opened := false
var _quiet_ms := 0
var _ping_ms := 0


func _init() -> void:
	peer.inbound_buffer_size = INBOUND_BYTES
	peer.outbound_buffer_size = Link.OUTBOUND_BYTES
	peer.max_queued_packets = QUEUED_PACKETS


func opened_now() -> void:
	opened = true
	_quiet_ms = 0
	peer.set_no_delay(true)


func heard() -> void:
	_quiet_ms = 0


func pass_time(delta_ms: int) -> void:
	_quiet_ms += delta_ms


func is_silent() -> bool:
	return _quiet_ms > SILENCE_MS


## True when the time passed here makes a ping due.
func ping_due(delta_ms: int) -> bool:
	_ping_ms += delta_ms
	if _ping_ms < PING_MS:
		return false
	_ping_ms = 0
	return true


func send(message: Message) -> bool:
	if peer.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	# A newer input replaces an older one, so none is added behind a backlog.
	if peer.get_current_outbound_buffered_amount() >= Link.BACKLOG_BYTES:
		return false
	return peer.send_text(Codec.encode(message)) == OK


func hang_up() -> void:
	peer.close(Link.CLOSE_NORMAL)
	peer.poll()
