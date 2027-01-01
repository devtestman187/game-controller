## The player's side of the join connection: joins a host by its code, keeps the line alive, notices a silent or gone
## host and comes back to the same seat with the secret, and asks again by itself while a party is on. Call step() with
## each frame's time. The host is another device, so everything from it goes through the codec. Nothing here is logged:
## the code, the secret and names pass through.
extends "res://scripts/join/join_heard.gd"

const Codec := preload("res://scripts/join/codec.gd")
const JoinLine := preload("res://scripts/join/join_line.gd")
const JoinClaim := preload("res://scripts/join/join_claim.gd")
const JoinRetries := preload("res://scripts/join/join_retries.gd")
const SecretFile := preload("res://scripts/join/secret_file.gd")
const Names := preload("res://scripts/party/party_names.gd")

enum State { IDLE, CONNECTING, NEEDS_CODE, JOINING, PLAYING, RECONNECTING, FAILED, WAITING }

## problem() once a lost host is given up; every other problem is one of the host's Message.REASONS or BYE_REASONS.
const LOST := "lost"
const MAX_PORT := preload("res://scripts/join/found_host.gd").MAX_PORT
## After one of these the host still waits for a code; any other refusal is final.
const ASK_AGAIN: Array[String] = [
	Message.WRONG_CODE, Message.TOO_MANY_ATTEMPTS, Message.UNKNOWN_SECRET, Message.WAIT,
]

signal state_changed(state: State)
signal state_received(seq: int, ack: int)
## The host's word on the party race, while seated.
signal race_received(message: Message)

## Tests swap this, so none touches the device's own file.
static var default_secret_file := func() -> SecretFile: return SecretFile.new()

## Where the seat's secret outlives the app. Made at first use, not in _init: a client built before the tests swap the
## maker must not hold the device's own file.
var secret_file: SecretFile:
	get:
		if _claim.file == null:
			_claim.file = default_secret_file.call()
		return _claim.file
	set(value):
		_claim.file = value

## The host's count of the inputs it got, as of the newest state.
var inputs_got := 0

var _line := JoinLine.new()
var _claim := JoinClaim.new()
var _retries := JoinRetries.new()
var _state := State.IDLE
var _seat := 0
var _problem := ""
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
	_line.opened.connect(_on_open)
	_line.text_read.connect(_receive)
	_line.binary_read.connect(_fail.bind(Message.BAD_MESSAGE))
	_line.closed.connect(_on_closed)
	_line.went_silent.connect(_drop)


func state() -> State:
	return _state


## The seat while playing, else 0.
func seat() -> int:
	return _seat if _state == State.PLAYING else 0


## Why the last join or connection ended: a value of Message.REASONS or BYE_REASONS, LOST, or empty.
func problem() -> String:
	return _problem


## The name said to the host after every welcome, and at once when it changes while seated. None is said before one
## is set; an empty one is none. False for a name the rules refuse, which changes nothing.
func set_player_name(text: String) -> bool:
	var before := wire_name()
	if not _party.rename(text):
		return false
	if _state == State.PLAYING and wire_name() != before:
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
	return _state == State.PLAYING and message != null and _send(message)


## The look wished: kept, said after every welcome and at once while seated. See JoinParty.wish.
func wish_look(color: int, hat: String, animal := "", face := "") -> Error:
	return _party.wish(color, hat, _send if _state == State.PLAYING else Callable(), animal, face)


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
	# The claim reads the file here, the first use of it.
	_claim.file = secret_file
	_claim.point_at(address, port)
	if _claim.url != before:
		_party.forget()
		_forget_hand()


static func _is_target(address: String, port: int) -> bool:
	return address.is_valid_ip_address() and port >= 1 and port <= MAX_PORT


## The code the player typed. False when it is not a code, or none is wanted now.
func submit_code(code: String) -> bool:
	var packet := Codec.encode(Message.join_with_code(code)).to_utf8_buffer()
	if Codec.decode(packet).message == null or _state in [State.IDLE, State.JOINING, State.PLAYING]:
		return false
	_claim.type_code(code)
	if _state == State.WAITING:
		_hang_up()
	_problem = ""
	_retries.reset()
	if not _line.exists():
		_open()
	elif _line.is_open():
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
	# Counted before the line is read: a loss found on this step starts at 0, and a welcome on it ends the looking.
	_retries.pass_look(delta_ms)
	if _state == State.RECONNECTING or (_state == State.WAITING and not _line.exists()):
		if _retries.pass_time(delta_ms):
			_open()
	else:
		_line.step(delta_ms)
	# The secret stays, so a later join to this host gets the seat.
	if _retries.is_given_up():
		_fail(LOST)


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
	var waiting := _state in [State.RECONNECTING, State.WAITING] or (_state == State.FAILED and _problem == LOST)
	if waiting or (was_away and _line.exists()):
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
	_retries.reset()
	_claim.code = ""
	_set_state(State.IDLE)


func _exit_tree() -> void:
	close()


func _open() -> void:
	if not _line.open(_claim.url):
		_drop()
		return
	_show_try(State.CONNECTING)


## While a party is on, the asks go on under WAITING, so a page is not redrawn every 3 s.
func _show_try(next: State) -> void:
	if _problem != Message.PARTY_ON:
		_set_state(next)


## A message read together with the close is lost, so the host names the reason in the close too, a bye's also.
func _on_closed(reason: String) -> void:
	if Message.REASONS.has(reason):
		_refused(reason)
	elif _state == State.PLAYING and Message.BYE_REASONS.has(reason):
		_fail(reason)
	else:
		_drop()


func _on_open() -> void:
	if _claim.has_join():
		_join()
	else:
		_retries.reset()
		_set_state(State.NEEDS_CODE)


func _join() -> void:
	_send(_claim.join())
	_show_try(State.JOINING)


func _receive(packet: PackedByteArray) -> void:
	var decoded := Codec.decode(packet)
	if decoded.message == null:
		_fail(Message.WRONG_VERSION if decoded.bad_field == "v" else Message.BAD_MESSAGE)
		return
	var message := decoded.message
	match message.type:
		Message.WELCOME when _state in [State.JOINING, State.WAITING]:
			_welcome(message)
		Message.STATE when _state == State.PLAYING:
			if message.seq > _state_seq:
				_state_seq = message.seq
				inputs_got = message.got
				state_received.emit(message.seq, message.ack)
		Message.REFUSED:
			_refused(message.reason)
		Message.RACE:
			# One that comes before the welcome changes nothing; the host says it again.
			if _state == State.PLAYING:
				race_received.emit(message)
		Message.PARTY, Message.LOOKS, Message.LOT:
			if _state == State.PLAYING:
				_keep_heard(message)
		Message.HAND:
			if _state == State.PLAYING:
				_keep_hand(message)
		# The host ends the party on purpose, so there is nothing to look for.
		Message.BYE when _state == State.PLAYING:
			_fail(message.reason)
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
	_forget_hand()
	# Ahead of the signal, so an ask made on it reaches a host that knows the name.
	_party.welcomed(_send, _number_name(_seat))
	_set_state(State.PLAYING)


func _refused(reason: String) -> void:
	if reason == Message.PARTY_ON:
		_wait_for_the_party()
		return
	if not ASK_AGAIN.has(reason):
		_fail(reason)
		return
	_retries.reset()
	if reason == Message.UNKNOWN_SECRET:
		# The host keeps this connection open for the code.
		_claim.forget()
		if _claim.code != "":
			_send_the_typed_code()
			return
	else:
		_hang_up()
	_problem = reason
	_claim.code = ""
	_set_state(State.NEEDS_CODE)


## The code stays, to be sent again on a new connection.
func _wait_for_the_party() -> void:
	_hang_up()
	_retries.next_ask()
	_problem = Message.PARTY_ON
	_set_state(State.WAITING)


## The player typed it for this join, so they are not asked again. A host with no place to wait in has closed.
func _send_the_typed_code() -> void:
	if _line.is_open():
		_join()
		return
	_hang_up()
	_open()


## The connection is lost: try again after a wait, for as long as step() allows.
func _drop() -> void:
	_hang_up()
	_problem = ""
	_retries.next_try()
	_set_state(State.RECONNECTING)


func _fail(reason: String) -> void:
	_hang_up()
	_retries.reset()
	_problem = reason
	_set_state(State.FAILED)


func _hang_up() -> void:
	_line.hang_up()


func _send(message: Message) -> bool:
	return _line.send(message)


static func _axis(value: float) -> float:
	return clampf(value, -1.0, 1.0) if is_finite(value) else 0.0


func _set_state(next: State) -> void:
	if next == _state:
		return
	_state = next
	state_changed.emit(next)
