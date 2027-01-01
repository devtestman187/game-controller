## The host's sockets: listens, carries packets to the rules and carries out what they answer, in order. Call step()
## with each frame's time. Nothing here is logged, since codes and secrets pass through.
extends Node

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const HostEvent := preload("res://scripts/join/host_event.gd")
const HostRules := preload("res://scripts/join/host_rules.gd")
const Link := preload("res://scripts/join/host_link.gd")
const Answerer := preload("res://scripts/join/host_answerer.gd")
const Player := preload("res://scripts/join/seat_player.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HostStats := preload("res://scripts/stats/host_stats.gd")

## The port the game's host listens on, so a player types the address alone. Unprivileged and not in common use.
const DEFAULT_PORT := 47810
## Connections still in their handshake; a phone on the same network needs well under a second.
const MAX_PENDING := Codec.SEATS
const HANDSHAKE_MS := 3000
## All connections together: as many as seats in each of seated, waiting to join, in handshake and on their way out.
const MAX_LINKS := 4 * Codec.SEATS
const MAX_ACCEPTS_PER_STEP := 8
## A phone sends one input a frame; more than this waits, so one sender cannot hold up the others.
const MAX_PACKETS_PER_STEP := 8
const INBOUND_BYTES := Link.INBOUND_BYTES

signal player_joined(seat: int)
## The game releases everything the player held.
signal player_gone(seat: int)
signal player_input(seat: int, message: Message)
## A seated phone's hello, ask and look, by player number: requests only, for the page to judge. A name is never logged.
signal player_named(player: int, name: String)
signal player_asked(player: int, what: String, turn: int)
signal player_looked(player: int, look: PlayerLook)
## A state was not sent: the phone is too far behind.
signal state_skipped(seat: int)
## A packet from the seat's phone was thrown away for its size.
signal packet_dropped(seat: int)

## Tells phones on the network where this host is; its counters are for the trial log.
var answerer := Answerer.new()
## What the phones said about their play: stats.of(player) gives one player's.
var stats := HostStats.new()
var _listener := TCPServer.new()
var _crypto := Crypto.new()
var _rules: HostRules
var _links: Dictionary[int, Link] = {}
## The connection of each seat that has its player.
var _seats: Dictionary[int, int] = {}
## The last hand each connection was sent.
var _hands: Dictionary[int, Message] = {}
## Never goes back, so a late event cannot reach a newer connection.
var _next_connection := 0
var _stepped := false


## `port` 0 takes any free one; port() then tells which. Each start makes a new code.
func start(bind_address: String, port_wanted: int) -> Error:
	if _listener.is_listening():
		return ERR_ALREADY_IN_USE
	var error := _listener.listen(port_wanted, bind_address)
	if error == OK:
		_rules = HostRules.new(_crypto.generate_random_bytes)
		_stepped = false
		# Hosting goes on without it: a phone can still join by typing the address. The answerer keeps the error.
		answerer.open(bind_address, port())
		stats.clear()
	return error


func port() -> int:
	return _listener.get_local_port() if _listener.is_listening() else 0


## The code to show on the host.
func code() -> String:
	return _rules.code() if _listener.is_listening() else ""


## Connections still in their handshake.
func pending() -> int:
	var count := 0
	for link: Link in _links.values():
		if not link.opened and not link.closing:
			count += 1
	return count


## What the party asks of the rules (see host_rules.gd), from set_cap() to restore(). All are harmless before start(),
## which makes new rules, so nothing set earlier stays.
func set_cap(players: int) -> void:
	if _listener.is_listening():
		_rules.set_cap(players)


func close_joining(numbers: Array[int]) -> void:
	if _listener.is_listening():
		_rules.close_joining(numbers)


func keep_only(numbers: Array[int]) -> void:
	if _listener.is_listening():
		_rules.keep_only(numbers)


func open_joining() -> void:
	if _listener.is_listening():
		_rules.open_joining()


func saved_players() -> Array[Player]:
	if not _listener.is_listening():
		return []
	return _rules.saved_players()


func numbered() -> int:
	return _rules.numbered() if _listener.is_listening() else 0


## Only right after start(), before the first step, so that no phone is heard first. False when it cannot be.
func restore(players: Array[Player], highest_number: int) -> bool:
	return _listener.is_listening() and not _stepped and _rules.restore(players, highest_number)


## The seat's connection number, or -1 when nobody is on it.
func connection_of(seat: int) -> int:
	return _seats.get(seat, -1)


func step(delta_ms: int) -> void:
	if not _listener.is_listening():
		return
	_stepped = true
	answerer.step(delta_ms)
	_accept()
	for connection: int in _links.keys():
		# A signal's receiver may have closed the host.
		if _links.has(connection):
			_serve(connection, _links[connection], delta_ms)
	_apply(_rules.step(delta_ms))


## False when the seat has no player or their connection is too far behind to take more.
func send_state(seat: int, seq: int, ack: int) -> bool:
	var link: Link = _links.get(connection_of(seat))
	if link == null:
		return false
	if link.backed_up():
		state_skipped.emit(seat)
		return false
	return link.send(Codec.encode(Message.state(seq, ack, _rules.inputs_of(connection_of(seat)))))


## As send_state, for a race message; false leaves nothing waiting.
func send_race(seat: int, message: Message) -> bool:
	var link: Link = _links.get(connection_of(seat))
	return link != null and link.send(Codec.encode(message))


## A hand goes only when it differs from the last one this seat's connection was sent, so call it as often as wanted,
## with the same object if that is easier; a phone that comes back is told again. True when it went now.
func send_hand(seat: int, message: Message) -> bool:
	var connection := connection_of(seat)
	var link: Link = _links.get(connection)
	if link == null or link.backed_up():
		return false
	var last: Message = _hands.get(connection)
	if last != null and last.same_hand(message):
		return false
	if not link.send(Codec.encode(message)):
		return false
	_hands[connection] = _copy_of_hand(message)
	return true


## A copy, since the caller may change its own object afterwards.
static func _copy_of_hand(message: Message) -> Message:
	var copy := Message.hand()
	copy.phase = message.phase
	copy.holding = message.holding
	copy.side = message.side
	copy.rgb = message.rgb
	copy.heavy = message.heavy
	return copy


## The number of the player on this seat, which stays theirs when they come back; 0 for an empty seat.
func player_of(seat: int) -> int:
	return _rules.player_of(connection_of(seat)) if _listener.is_listening() else 0


## A party message for the player of this number. False when they have no phone here, or it is too far behind.
func send_party(player: int, message: Message) -> bool:
	for seat: int in _seats:
		if player_of(seat) == player:
			return send_race(seat, message)
	return false


## A bye is said on purpose only: `reason` is Message.BYE_CLOSING when the host leaves, or BYE_ENDED when the page ends
## the party, and every seated phone is told first. With none, a phone takes the close for a lost line and looks again.
func close(reason := "") -> void:
	if not _listener.is_listening():
		return
	_listener.stop()
	answerer.close()
	var seated: Array[Link] = []
	if reason != "":
		for connection: int in _seats.values():
			seated.append(_links[connection])
	for link in seated:
		link.send(Codec.encode(Message.bye(reason)))
		link.socket.poll()
	# The engine's client drops a message it reads together with the close (see host_link.gd), and this node may be
	# leaving the tree with no further step, so the wait is here: once, and only with a phone to tell.
	if not seated.is_empty():
		OS.delay_msec(Link.LINGER_MS)
	_apply(_rules.shut_down())
	# After the rules' closes, which carry no reason: a phone that loses the message still reads it with the close.
	for link in seated:
		link.begin_close(reason)
	for link: Link in _links.values():
		link.shut()
	_links.clear()
	_seats.clear()
	_hands.clear()


func _exit_tree() -> void:
	close(Message.BYE_CLOSING)


func _accept() -> void:
	for i in MAX_ACCEPTS_PER_STEP:
		if not _listener.is_connection_available():
			return
		var stream := _listener.take_connection()
		var link := Link.new()
		if pending() >= MAX_PENDING or _links.size() >= MAX_LINKS or link.accept(stream) != OK:
			stream.disconnect_from_host()
			continue
		_links[_next_connection] = link
		_next_connection += 1


func _serve(connection: int, link: Link, delta_ms: int) -> void:
	link.age_ms += delta_ms
	link.socket.poll()
	var state := link.socket.get_ready_state()
	if link.closing:
		if link.finish_close():
			_links.erase(connection)
	elif state == WebSocketPeer.STATE_OPEN:
		if not link.opened:
			link.opened = true
			_apply(_rules.open(connection, link.address))
		_read(connection, link)
	elif state == WebSocketPeer.STATE_CLOSED or (not link.opened and link.age_ms >= HANDSHAKE_MS):
		# The socket itself ends a connection whose message is over its limit.
		if state == WebSocketPeer.STATE_CLOSED and link.socket.get_close_code() == Link.CLOSE_TOO_BIG:
			_report_drop(connection)
		_links.erase(connection)
		_apply(_rules.closed(connection))


func _read(connection: int, link: Link) -> void:
	for i in MAX_PACKETS_PER_STEP:
		if link.closing or not _links.has(connection) or link.socket.get_available_packet_count() == 0:
			return
		var packet := link.socket.get_packet()
		if packet.size() > Codec.MAX_BYTES:
			_report_drop(connection)
		# Messages are text; a binary frame is turned away whatever it holds.
		if link.socket.was_string_packet():
			_apply(_rules.receive(connection, packet))
		else:
			_apply(_rules.reject(connection))


## Only a seated phone's drops are counted: the numbers are per player.
func _report_drop(connection: int) -> void:
	var seat: Variant = _seats.find_key(connection)
	if seat != null:
		packet_dropped.emit(seat)


func _apply(events: Array[HostEvent]) -> void:
	var refusals: Dictionary[int, String] = {}
	for event in events:
		var link: Link = _links.get(event.connection)
		match event.kind:
			HostEvent.Kind.SEND when link != null:
				link.send(Codec.encode(event.message))
				if event.message.type == Message.REFUSED:
					refusals[event.connection] = event.message.reason
			HostEvent.Kind.CLOSE when link != null:
				link.begin_close(refusals.get(event.connection, ""))
			HostEvent.Kind.JOINED:
				_seats[event.seat] = event.connection
				player_joined.emit(event.seat)
			HostEvent.Kind.GONE:
				_hands.erase(event.connection)
				_seats.erase(event.seat)
				player_gone.emit(event.seat)
			HostEvent.Kind.INPUT:
				player_input.emit(event.seat, event.message)
			HostEvent.Kind.HELLO:
				player_named.emit(event.number, event.name)
			HostEvent.Kind.ASK:
				player_asked.emit(event.number, event.message.what, event.message.turn)
			HostEvent.Kind.LOOK:
				player_looked.emit(event.number, event.message.own_look())
			HostEvent.Kind.STATS:
				stats.take(event.number, event.message)
