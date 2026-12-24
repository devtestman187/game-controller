## The player's side of the join connection: joins a host by its code, keeps the line alive, notices a silent or gone
## host and comes back to the same seat with the secret. Call step() with each frame's time. The host is another
## device, so everything from it goes through the codec. Nothing here is logged: the code and the secret pass through.
extends Node

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const Link := preload("res://scripts/join/host_link.gd")

enum State { IDLE, CONNECTING, NEEDS_CODE, JOINING, PLAYING, RECONNECTING, FAILED }

## problem() after the last retry; every other problem is one of the host's Message.REASONS.
const LOST := "lost"
## A host that sends nothing for longer than this is gone; it answers every ping. Also how long one attempt may take.
const SILENCE_MS := 4000
## Well inside the host's own 4000 ms limit.
const PING_MS := 1000
## The waits of today's app. Each try past the list waits as long as the last one.
const RETRY_DELAYS_MS: Array[int] = [250, 500, 1000, 2000, 3000]
## About half a minute of trying, then the player is told.
const MAX_RETRIES := 8
## Room for the states that pile up while the game stalls; a longer message than this ends the connection.
const INBOUND_BYTES := 4096
const QUEUED_PACKETS := 64
const MAX_PORT := 65535
## After one of these the host still waits for a code; any other refusal is final.
const ASK_AGAIN: Array[String] = [
	Message.WRONG_CODE, Message.TOO_MANY_ATTEMPTS, Message.UNKNOWN_SECRET, Message.WAIT,
]

signal state_changed(state: State)
signal state_received(seq: int, ack: int)
## The host's word on the party race, while seated.
signal race_received(message: Message)

var _socket: WebSocketPeer
var _state := State.IDLE
var _url := ""
var _code := ""
## Kept in memory only, and only for the host that gave it.
var _secret := ""
var _seat := 0
var _problem := ""
var _quiet_ms := 0
var _ping_ms := 0
var _ping_id := 0
var _wait_ms := 0
var _retries := 0
var _input_seq := 0
var _state_seq := 0
var _opened := false
## In the background, from pause() to resume().
var _away := false
var _stale_time := false


func state() -> State:
	return _state


## The seat while playing, else 0.
func seat() -> int:
	return _seat if _state == State.PLAYING else 0


## Why the last join or connection did not work: a Message.REASONS value, LOST, or empty.
func problem() -> String:
	return _problem


## `address` is an IP address. Without a code, and without a seat on this host from before, the state becomes
## NEEDS_CODE once connected.
func start(address: String, port: int, code := "") -> Error:
	if not _is_target(address, port):
		return ERR_INVALID_PARAMETER
	close()
	_point_at(address, port)
	_code = code
	_problem = ""
	_retries = 0
	_open()
	return OK


## Sends the try being waited for to another address: a typed number may mean a host on another network. The tries
## already used stay used. False when no try is waiting or the address is none.
func redirect(address: String, port: int) -> bool:
	if _state != State.RECONNECTING or not _is_target(address, port):
		return false
	_point_at(address, port)
	return true


static func _is_target(address: String, port: int) -> bool:
	return address.is_valid_ip_address() and port >= 1 and port <= MAX_PORT


## A secret goes only to the host that gave it.
func _point_at(address: String, port: int) -> void:
	var url := "ws://%s:%d" % ["[%s]" % address if address.contains(":") else address, port]
	if url != _url:
		_secret = ""
	_url = url


## The code the player typed. False when it is not a code, or none is wanted now.
func submit_code(code: String) -> bool:
	var packet := Codec.encode(Message.join_with_code(code)).to_utf8_buffer()
	if Codec.decode(packet).message == null or _state in [State.IDLE, State.JOINING, State.PLAYING]:
		return false
	_code = code
	_secret = ""
	_problem = ""
	_retries = 0
	if _socket == null:
		_open()
	elif _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_join()
	else:
		_set_state(State.CONNECTING)
	return true


## Sticks are -1 to 1. Returns the number the input was sent with, which a state's ack answers, or 0 when nothing was
## sent: not playing, or the line is too far behind to take more.
func send_input(x: float, y: float, buttons: int) -> int:
	if _state != State.PLAYING:
		return 0
	_input_seq += 1
	return _input_seq if _send(Message.input(_input_seq, _axis(x), _axis(y), buttons & Codec.MAX_BUTTONS)) else 0


func step(delta_ms: int) -> void:
	if _away:
		return
	if _stale_time:
		_stale_time = false
		delta_ms = 0
	if _state == State.RECONNECTING:
		_wait_ms -= delta_ms
		if _wait_ms <= 0:
			_open()
		return
	if _socket == null:
		return
	_quiet_ms += delta_ms
	_poll()
	if _socket == null:
		return
	if _quiet_ms > SILENCE_MS:
		_drop()
	elif _opened:
		_keep_alive(delta_ms)


## The app went to the background: a locked phone runs rarely or not at all, so no time counts and no try is used.
func pause() -> void:
	_away = true


## The app is back, or has the focus again. A line that was waiting or given up starts over at once; so does one from
## before the app left, since the host has probably dropped it. The host gives the seat back for the secret.
func resume() -> void:
	var was_away := _away
	_away = false
	# The first step's time may include the whole time away.
	_stale_time = was_away
	var waiting := _state == State.RECONNECTING or (_state == State.FAILED and _problem == LOST)
	if waiting or (was_away and _socket != null):
		_start_over()


## The player's own "try again" after giving up.
func retry() -> void:
	if _state == State.FAILED:
		_start_over()


func _start_over() -> void:
	_hang_up()
	_problem = ""
	_retries = 0
	_open()


## Leaves the host. The secret stays, so starting on the same host again gets the same seat.
func close() -> void:
	_hang_up()
	_code = ""
	_set_state(State.IDLE)


func _exit_tree() -> void:
	close()


func _open() -> void:
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = INBOUND_BYTES
	_socket.outbound_buffer_size = Link.OUTBOUND_BYTES
	_socket.max_queued_packets = QUEUED_PACKETS
	_opened = false
	_quiet_ms = 0
	_ping_ms = 0
	if _socket.connect_to_url(_url) != OK:
		_drop()
		return
	_set_state(State.CONNECTING)


## Packets are read after every poll, the last one too: the engine drops unread ones on close.
func _poll() -> void:
	var socket := _socket
	socket.poll()
	var ready := socket.get_ready_state()
	if ready == WebSocketPeer.STATE_OPEN and not _opened:
		_on_open()
	# A message or a signal's receiver may end this socket.
	while _socket == socket and socket.get_available_packet_count() > 0:
		var packet := socket.get_packet()
		if socket.was_string_packet():
			_receive(packet)
		else:
			_fail(Message.BAD_MESSAGE)
	if _socket != socket or ready != WebSocketPeer.STATE_CLOSED:
		return
	# A message read together with the close is lost, so the host names the reason in the close too.
	var reason := socket.get_close_reason()
	if Message.REASONS.has(reason):
		_refused(reason)
	else:
		_drop()


func _on_open() -> void:
	_opened = true
	_quiet_ms = 0
	_socket.set_no_delay(true)
	if _secret != "" or _code != "":
		_join()
	else:
		_set_state(State.NEEDS_CODE)


func _join() -> void:
	var by_secret := _secret != ""
	_send(Message.join_with_secret(_secret) if by_secret else Message.join_with_code(_code))
	_set_state(State.JOINING)


func _receive(packet: PackedByteArray) -> void:
	_quiet_ms = 0
	var decoded := Codec.decode(packet)
	if decoded.message == null:
		_fail(Message.WRONG_VERSION if decoded.bad_field == "v" else Message.BAD_MESSAGE)
		return
	var message := decoded.message
	match message.type:
		Message.WELCOME when _state == State.JOINING:
			_welcome(message)
		Message.STATE when _state == State.PLAYING:
			if message.seq > _state_seq:
				_state_seq = message.seq
				state_received.emit(message.seq, message.ack)
		Message.REFUSED:
			_refused(message.reason)
		Message.RACE:
			# One that comes before the welcome changes nothing; the host says it again.
			if _state == State.PLAYING:
				race_received.emit(message)
		# A bye changes nothing yet: the close that follows it is taken as a lost line.
		Message.PING, Message.BYE:
			pass
		_:
			# A message only a player sends, or one nobody asked for.
			_fail(Message.BAD_MESSAGE)


func _welcome(message: Message) -> void:
	_seat = message.seat
	_secret = message.secret
	_code = ""
	_problem = ""
	_retries = 0
	_state_seq = 0
	_set_state(State.PLAYING)


func _refused(reason: String) -> void:
	if not ASK_AGAIN.has(reason):
		_fail(reason)
		return
	_problem = reason
	_code = ""
	if reason == Message.UNKNOWN_SECRET:
		# The host keeps this connection open for the code.
		_secret = ""
	else:
		_hang_up()
	_set_state(State.NEEDS_CODE)


func _keep_alive(delta_ms: int) -> void:
	_ping_ms += delta_ms
	if _ping_ms < PING_MS:
		return
	_ping_ms = 0
	_ping_id = (_ping_id + 1) % Codec.MAX_COUNT
	_send(Message.ping(_ping_id, false))


## The connection is lost: try again after a wait, a bounded number of times.
func _drop() -> void:
	_hang_up()
	if _retries >= MAX_RETRIES:
		_problem = LOST
		_set_state(State.FAILED)
		return
	_wait_ms = RETRY_DELAYS_MS[mini(_retries, RETRY_DELAYS_MS.size() - 1)]
	_retries += 1
	_set_state(State.RECONNECTING)


func _fail(reason: String) -> void:
	_hang_up()
	_problem = reason
	_set_state(State.FAILED)


func _hang_up() -> void:
	if _socket == null:
		return
	_socket.close(Link.CLOSE_NORMAL)
	_socket.poll()
	_socket = null


func _send(message: Message) -> bool:
	if _socket == null or _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	# A newer input replaces an older one, so none is added behind a backlog.
	if _socket.get_current_outbound_buffered_amount() >= Link.BACKLOG_BYTES:
		return false
	return _socket.send_text(Codec.encode(message)) == OK


static func _axis(value: float) -> float:
	return clampf(value, -1.0, 1.0) if is_finite(value) else 0.0


func _set_state(next: State) -> void:
	if next == _state:
		return
	_state = next
	state_changed.emit(next)
