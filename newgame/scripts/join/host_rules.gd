## The host's rules: who may join, which seat they get, and when a connection is closed. Knows nothing of sockets or
## clocks: connections are numbers the sockets give (never used twice), time comes in through step(), and each call
## returns what is to be done, in order. Everything received is from another device and goes through the codec.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const HostEvent := preload("res://scripts/join/host_event.gd")
const HostCode := preload("res://scripts/join/host_code.gd")
const HostGate := preload("res://scripts/join/host_gate.gd")
const Seats := preload("res://scripts/join/seats.gd")
const Player := preload("res://scripts/join/seat_player.gd")
const Peer := preload("res://scripts/join/host_peer.gd")
const Names := preload("res://scripts/party/party_names.gd")
const Limits := preload("res://scripts/limits.gd")

## How long a connection may stay open without joining: time to type the code.
const JOIN_MS := 300000
## Connections that have not joined yet, one for each seat; more would only be someone filling the host up.
const MAX_WAITING := Codec.SEATS
## Of those, the most one address may hold: a second page on one phone, and no more.
const MAX_WAITING_PER_ADDRESS := 2
## A connection over those limits may still join, since a returning player must get in: its join comes with its first
## packets, so this is ample.
const VISIT_MS := 2000
## Over the limit at once from one address, one for each seat; the oldest goes for a newer one.
const MAX_VISITS_PER_ADDRESS := Codec.SEATS
const SECRET_BYTES := 16

var _random: Callable
var _code: HostCode
var _gate := HostGate.new()
var _seats := Seats.new()
var _peers: Dictionary[int, Peer] = {}
var _now_ms := 0


## `random` is called with a byte count and returns that many bytes. The game passes a cryptographically secure one
## (Crypto.generate_random_bytes), since codes and secrets come from it.
func _init(random: Callable) -> void:
	_random = random
	_code = HostCode.new(random)


## The code to show on the host.
func code() -> String:
	return _code.value


## The number of the player on this connection, which stays theirs when they come back by secret; 0 for none.
func player_of(connection: int) -> int:
	return _seats.number_of(connection)


## How many inputs were taken from this connection; 0 for one that is gone.
func inputs_of(connection: int) -> int:
	return _peers[connection].inputs if _peers.has(connection) else 0


## How many players may hold a seat at once; 8 unless set.
func set_cap(players: int) -> void:
	_seats.cap = players


## Open is a lobby; closed is a party on, of the players with these numbers. See seats.gd for what each keeps.
func close_joining(numbers: Array[int]) -> void:
	_seats.close_joining(numbers)


func open_joining() -> void:
	_seats.open_joining()


## Back to the lobby from a party: the seats of players not in these numbers are let go at once (see seats.gd).
func keep_only(numbers: Array[int]) -> void:
	_seats.keep_only(numbers)


func is_closed() -> bool:
	return _seats.is_closed()


## For the save: the players who hold a seat, with number, seat and the secret's hash, never the secret.
func saved_players() -> Array[Player]:
	return _seats.saved_players(_now_ms)


func numbered() -> int:
	return _seats.numbered()


## Puts a saved party back into a new host, before any phone is heard. False when it cannot be.
func restore(players: Array[Player], highest_number: int) -> bool:
	return _seats.restore(players, highest_number, _now_ms)


## `address` is where the connection comes from: the limits on guessing and waiting are one for each.
func open(connection: int, address: String) -> Array[HostEvent]:
	var waiting := 0
	var here := 0
	var visits: Array[int] = []
	for other: int in _peers:
		var peer := _peers[other]
		if peer.seat != 0:
			continue
		if peer.visiting:
			if peer.address == address:
				visits.append(other)
			continue
		waiting += 1
		if peer.address == address:
			here += 1
	var fresh := Peer.new()
	fresh.address = address
	fresh.visiting = waiting >= MAX_WAITING or here >= MAX_WAITING_PER_ADDRESS
	fresh.opened_ms = _now_ms
	fresh.heard_ms = _now_ms
	_peers[connection] = fresh
	if fresh.visiting and visits.size() >= MAX_VISITS_PER_ADDRESS:
		return _turn_away(visits[0], Message.FULL)
	return []


## One packet. What arrives on a connection the rules have closed is dropped.
func receive(connection: int, packet: PackedByteArray) -> Array[HostEvent]:
	if not _peers.has(connection):
		return []
	var peer := _peers[connection]
	peer.heard_ms = _now_ms
	var decoded := Codec.decode(packet)
	if decoded.message == null:
		# A wrong or oversized share or tally is dropped: counting never costs anyone their seat.
		if Codec.is_stats(packet):
			return []
		return _turn_away(connection, Message.WRONG_VERSION if decoded.bad_field == "v" else Message.BAD_MESSAGE)
	var message := decoded.message
	match message.type:
		Message.JOIN when peer.seat == 0:
			return _join(connection, message)
		Message.INPUT:
			return _input(connection, peer, message)
		Message.HELLO, Message.ASK, Message.LOOK when peer.seat != 0:
			return [_request(connection, peer.seat, message)]
		Message.PING:
			if message.reply:
				return []
			return [_send(connection, Message.ping(message.id, true))]
		Message.SHARE, Message.TALLY:
			return _stats(connection, peer.seat, message)
	# A second join, a hello, ask or look before a seat, or a message only a host sends.
	return _turn_away(connection, Message.BAD_MESSAGE)


## Something that cannot be a message at all, such as a binary frame.
func reject(connection: int) -> Array[HostEvent]:
	if not _peers.has(connection):
		return []
	return _turn_away(connection, Message.BAD_MESSAGE)


## The socket ended. Also how the rules forget a connection they close.
func closed(connection: int) -> Array[HostEvent]:
	if not _peers.has(connection):
		return []
	var seat := _peers[connection].seat
	_peers.erase(connection)
	if seat == 0:
		return []
	_seats.leave(connection, _now_ms)
	return [_event(HostEvent.Kind.GONE, connection, seat)]


func step(delta_ms: int) -> Array[HostEvent]:
	_now_ms += delta_ms
	var events: Array[HostEvent] = []
	for connection: int in _peers.keys():
		var peer := _peers[connection]
		var open_ms := _now_ms - peer.opened_ms
		if peer.seat == 0 and peer.visiting and open_ms > VISIT_MS:
			events.append_array(_turn_away(connection, Message.FULL))
		elif (peer.seat == 0 and open_ms > JOIN_MS) or _now_ms - peer.heard_ms > Limits.SILENCE_MS:
			events.append_array(_end(connection))
	return events


## Closes every connection, for when the host stops.
func shut_down() -> Array[HostEvent]:
	var events: Array[HostEvent] = []
	for connection: int in _peers.keys():
		events.append_array(_end(connection))
	return events


func _join(connection: int, message: Message) -> Array[HostEvent]:
	if message.secret != "":
		return _come_back(connection, message.secret)
	var address := _peers[connection].address
	if _gate.waits(address, _now_ms):
		# Not judged, so it neither tells anything about the code nor counts towards a new one.
		return _turn_away(connection, Message.WAIT)
	var reason := _code.judge(message.code)
	if reason != "":
		_gate.wrong(address, _now_ms)
		return _turn_away(connection, reason)
	_gate.right(address)
	# Only after the code is judged: who cannot type it learns nothing of the party.
	if _seats.is_closed():
		return _turn_away(connection, Message.PARTY_ON)
	var bytes: PackedByteArray = _random.call(SECRET_BYTES)
	var secret := bytes.hex_encode()
	var seat := _seats.take(connection, _now_ms, secret)
	if seat == 0:
		return _turn_away(connection, Message.FULL)
	return _welcome(connection, seat, secret)


## An unknown secret leaves the connection open, so the code can be typed instead, unless there is no place to wait in.
## A secret that is connected already replaces the older connection, which is usually half-open after a Wi-Fi drop.
func _come_back(connection: int, secret: String) -> Array[HostEvent]:
	if not _seats.knows(secret):
		if _peers[connection].visiting:
			return _turn_away(connection, Message.FULL)
		return [_send(connection, Message.refused(Message.UNKNOWN_SECRET))]
	var events: Array[HostEvent] = []
	var older := _seats.connection_of(secret)
	if older != Player.NOWHERE:
		events = _end(older)
	var seat := _seats.come_back(secret, connection, _now_ms)
	if seat == 0:
		return _turn_away(connection, Message.FULL)
	events.append_array(_welcome(connection, seat, secret))
	return events


func _welcome(connection: int, seat: int, secret: String) -> Array[HostEvent]:
	_peers[connection].seat = seat
	return [_send(connection, Message.welcome(seat, secret)), _event(HostEvent.Kind.JOINED, connection, seat)]


## Input before joining, and input no newer than the last, is dropped.
func _input(connection: int, peer: Peer, message: Message) -> Array[HostEvent]:
	if peer.seat == 0 or message.seq <= peer.seq:
		return []
	peer.seq = message.seq
	peer.inputs += 1
	var event := _event(HostEvent.Kind.INPUT, connection, peer.seat)
	event.message = message
	return [event]


## A seated phone's hello, ask or look, handed up unjudged. Who sent it comes from the connection alone.
func _request(connection: int, seat: int, message: Message) -> HostEvent:
	var kind := HostEvent.Kind.ASK
	if message.type == Message.HELLO:
		kind = HostEvent.Kind.HELLO
	elif message.type == Message.LOOK:
		kind = HostEvent.Kind.LOOK
	var event := _event(kind, connection, seat)
	event.number = _seats.number_of(connection)
	if kind == HostEvent.Kind.HELLO:
		event.name = Names.from_wire(message.name)
	else:
		event.message = message
	return event


## One that comes before a seat is nobody's and is dropped.
func _stats(connection: int, seat: int, message: Message) -> Array[HostEvent]:
	if seat == 0:
		return []
	var event := _event(HostEvent.Kind.STATS, connection, seat)
	event.number = _seats.number_of(connection)
	event.message = message
	return [event]


func _turn_away(connection: int, reason: String) -> Array[HostEvent]:
	var events: Array[HostEvent] = [_send(connection, Message.refused(reason))]
	events.append_array(_end(connection))
	return events


## Closes from the host's side.
func _end(connection: int) -> Array[HostEvent]:
	var events: Array[HostEvent] = [_event(HostEvent.Kind.CLOSE, connection)]
	events.append_array(closed(connection))
	return events


func _event(kind: HostEvent.Kind, connection: int, seat := 0) -> HostEvent:
	var event := HostEvent.new()
	event.kind = kind
	event.connection = connection
	event.seat = seat
	return event


func _send(connection: int, message: Message) -> HostEvent:
	var event := _event(HostEvent.Kind.SEND, connection)
	event.message = message
	return event
