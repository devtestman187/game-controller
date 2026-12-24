## The player's side of the join connection: joins a host by its code, keeps the line alive, notices a silent or gone
## host and comes back to the same seat with the secret. Call step() with each frame's time. The host is another
## device, so everything from it goes through the codec. Nothing here is logged: the code, the secret and names pass
## through.
extends Node

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const Link := preload("res://scripts/join/host_link.gd")
const JoinSocket := preload("res://scripts/join/join_socket.gd")
const JoinClaim := preload("res://scripts/join/join_claim.gd")
const JoinRetries := preload("res://scripts/join/join_retries.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const SecretFile := preload("res://scripts/join/secret_file.gd")

enum State { IDLE, CONNECTING, NEEDS_CODE, JOINING, PLAYING, RECONNECTING, FAILED }

## problem() after the last retry; every other problem is one of the host's Message.REASONS.
const LOST := "lost"
const MAX_PORT := 65535
## After one of these the host still waits for a code; any other refusal is final.
const ASK_AGAIN: Array[String] = [
	Message.WRONG_CODE, Message.TOO_MANY_ATTEMPTS, Message.UNKNOWN_SECRET, Message.WAIT,
]

signal state_changed(state: State)
signal state_received(seq: int, ack: int)
## The host's word on the party race, while seated.
signal race_received(message: Message)
## Where the party is, while seated.
signal party_received(message: Message)

## Tests swap this, so none touches the device's own file.
static var default_secret_file := func() -> SecretFile: return SecretFile.new()

## Where the seat's secret outlives the app.
var secret_file: SecretFile:
	get:
		return _claim.file
	set(value):
		_claim.file = value

var _socket: JoinSocket
var _claim := JoinClaim.new()
var _party := JoinParty.new()
var _retries := JoinRetries.new()
var _state := State.IDLE
var _seat := 0
var _problem := ""
var _ping_id := 0
var _input_seq := 0
var _state_seq := 0
## The claim's secret under the client's own name: a test reads it, to prove it is never printed.
var _secret: String:
	get:
		return _claim.secret
## In the background, from pause() to resume().
var _away := false
var _stale_time := false


func _init() -> void:
	_claim.file = default_secret_file.call()


func state() -> State:
	return _state


## The seat while playing, else 0.
func seat() -> int:
	return _seat if _state == State.PLAYING else 0


## Why the last join or connection did not work: a Message.REASONS value, LOST, or empty.
func problem() -> String:
	return _problem


## The name said to the host after every welcome, and at once when it changes while seated. None is said before one
## is set. False for a name the rules refuse, which changes nothing.
func set_player_name(text: String) -> bool:
	var before := _party.wire_name
	if not _party.rename(text):
		return false
	if _state == State.PLAYING and _party.wire_name != before:
		_say_hello()
	return true


## A request in the party's turn, one of Message.WHATS. False when nothing was sent.
func ask(what: String, turn: int) -> bool:
	var message := JoinParty.ask(what, turn)
	return _state == State.PLAYING and message != null and _send(message)


## The host's last word on the party, or null.
func party() -> Message:
	return _party.last


## `address` is an IP address. Without a code, and without a seat on this host from before, the state becomes
## NEEDS_CODE once connected.
func start(address: String, port: int, code := "") -> Error:
	if not _is_target(address, port):
		return ERR_INVALID_PARAMETER
	close()
	_point_at(address, port)
	_claim.code = code
	_problem = ""
	_retries.reset()
	_open()
	return OK


## Sends the try being waited for to another address: a typed number may mean a host on another network. The tries
## already used stay used. False when no try is waiting or the address is none.
func redirect(address: String, port: int) -> bool:
	if _state != State.RECONNECTING or not _is_target(address, port):
		return false
	_point_at(address, port)
	return true


## What one host said about its party is nothing to another.
func _point_at(address: String, port: int) -> void:
	var before := _claim.url
	_claim.point_at(address, port)
	if _claim.url != before:
		_party.last = null


static func _is_target(address: String, port: int) -> bool:
	return address.is_valid_ip_address() and port >= 1 and port <= MAX_PORT


## The code the player typed. False when it is not a code, or none is wanted now.
func submit_code(code: String) -> bool:
	var packet := Codec.encode(Message.join_with_code(code)).to_utf8_buffer()
	if Codec.decode(packet).message == null or _state in [State.IDLE, State.JOINING, State.PLAYING]:
		return false
	_claim.type_code(code)
	_problem = ""
	_retries.reset()
	if _socket == null:
		_open()
	elif _socket.peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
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
		if _retries.pass_time(delta_ms):
			_open()
		return
	if _socket == null:
		return
	_socket.pass_time(delta_ms)
	_poll()
	if _socket == null:
		return
	if _socket.is_silent():
		_drop()
	elif _socket.opened:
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
	_retries.reset()
	_open()


## Leaves the host. The secret stays, so starting on the same host again gets the same seat.
func close() -> void:
	_hang_up()
	_claim.code = ""
	_set_state(State.IDLE)


func _exit_tree() -> void:
	close()


func _open() -> void:
	_socket = JoinSocket.new()
	if _socket.peer.connect_to_url(_claim.url) != OK:
		_drop()
		return
	_set_state(State.CONNECTING)


## Packets are read after every poll, the last one too: the engine drops unread ones on close.
func _poll() -> void:
	var socket := _socket
	var peer := socket.peer
	peer.poll()
	var ready := peer.get_ready_state()
	if ready == WebSocketPeer.STATE_OPEN and not socket.opened:
		_on_open()
	# A message or a signal's receiver may end this socket.
	while _socket == socket and peer.get_available_packet_count() > 0:
		var packet := peer.get_packet()
		if peer.was_string_packet():
			_receive(packet)
		else:
			_fail(Message.BAD_MESSAGE)
	if _socket != socket or ready != WebSocketPeer.STATE_CLOSED:
		return
	# A message read together with the close is lost, so the host names the reason in the close too.
	var reason := peer.get_close_reason()
	if Message.REASONS.has(reason):
		_refused(reason)
	else:
		_drop()


func _on_open() -> void:
	_socket.opened_now()
	if _claim.has_join():
		_join()
	else:
		_set_state(State.NEEDS_CODE)


func _join() -> void:
	_send(_claim.join())
	_set_state(State.JOINING)


func _receive(packet: PackedByteArray) -> void:
	_socket.heard()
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
		Message.PARTY:
			if _state == State.PLAYING:
				_party.last = message
				party_received.emit(message)
		# A bye changes nothing yet: the close that follows it is taken as a lost line.
		Message.PING, Message.BYE:
			pass
		_:
			# A message only a player sends, or one nobody asked for.
			_fail(Message.BAD_MESSAGE)


func _welcome(message: Message) -> void:
	_seat = message.seat
	_claim.welcomed(message.secret)
	_problem = ""
	_retries.reset()
	_state_seq = 0
	# The host says where the party is after every welcome.
	_party.last = null
	# Ahead of the signal, so an ask made on it reaches a host that knows the name.
	_say_hello()
	_set_state(State.PLAYING)


func _say_hello() -> void:
	if _party.wire_name != "":
		_send(Message.hello(_party.wire_name))


func _refused(reason: String) -> void:
	if not ASK_AGAIN.has(reason):
		_fail(reason)
		return
	_problem = reason
	_claim.code = ""
	if reason == Message.UNKNOWN_SECRET:
		# The host keeps this connection open for the code.
		_claim.forget()
	else:
		_hang_up()
	_set_state(State.NEEDS_CODE)


func _keep_alive(delta_ms: int) -> void:
	if not _socket.ping_due(delta_ms):
		return
	_ping_id = (_ping_id + 1) % Codec.MAX_COUNT
	_send(Message.ping(_ping_id, false))


## The connection is lost: try again after a wait, a bounded number of times.
func _drop() -> void:
	_hang_up()
	if not _retries.take():
		_problem = LOST
		_set_state(State.FAILED)
		return
	_set_state(State.RECONNECTING)


func _fail(reason: String) -> void:
	_hang_up()
	_problem = reason
	_set_state(State.FAILED)


func _hang_up() -> void:
	if _socket == null:
		return
	_socket.hang_up()
	_socket = null


func _send(message: Message) -> bool:
	return _socket != null and _socket.send(message)


static func _axis(value: float) -> float:
	return clampf(value, -1.0, 1.0) if is_finite(value) else 0.0


func _set_state(next: State) -> void:
	if next == _state:
		return
	_state = next
	state_changed.emit(next)
