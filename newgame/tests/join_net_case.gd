## Base of the host socket tests: a host on a free loopback port, raw WebSocket clients, and waits that are bounded
## loops which feed the host its step time.
extends "res://tests/case.gd"

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const HostServer := preload("res://scripts/join/host_server.gd")

const LOOPBACK := "127.0.0.1"
## Step time fed on each turn of a wait, and how many turns a wait may take: 2 s of host time, under the silence limit.
const TICK_MS := 5
## One picture at 60 a second, the most often a page sends.
const PICTURE_MS := 17
const MAX_TICKS := 400
const LATE_TICKS := 4000
## Numbers tried for udp_holder(); another program holds few of the thousands there are.
const HOLDER_TRIES := 16


## A raw player's end of the line. Packets are read after every poll: the engine drops unread ones on close.
class Client:
	var socket := WebSocketPeer.new()
	var messages: Array[String] = []

	func poll() -> void:
		socket.poll()
		while socket.get_available_packet_count() > 0:
			messages.append(socket.get_packet().get_string_from_ascii())

	func state() -> WebSocketPeer.State:
		return socket.get_ready_state()


var server: HostServer
var events: Array[String] = []
var clients: Array[Client] = []


func start() -> void:
	server = HostServer.new()
	server.player_joined.connect(func(seat: int) -> void: events.append("joined %d" % seat))
	server.player_gone.connect(func(seat: int) -> void: events.append("gone %d" % seat))
	server.player_input.connect(
		func(seat: int, message: Message) -> void: events.append("input %d seq %d" % [seat, message.seq]))
	eq(server.start(LOOPBACK, 0), OK, "host started")


func unmount() -> void:
	for client in clients:
		client.socket.close(-1)
	if server != null:
		server.close()
		server.free()
	super()


func tick(delta_ms: int) -> void:
	server.step(delta_ms)
	for client in clients:
		client.poll()
	OS.delay_msec(1)


## True once `done` answers true; false after the bounded number of turns. A busy PC's line can be slower than the step
## time fed here, so the last turns let only the line go on.
func until(done: Callable) -> bool:
	for i in MAX_TICKS + LATE_TICKS:
		if done.call():
			return true
		tick(TICK_MS if i < MAX_TICKS else 0)
	return done.call()


## Lets the line go on, with no time passing at either end, until each of these phones that plays has been told the
## party's phase and turn: what a test gives the line in real time can be too short on a busy PC.
func until_told(phones: Array[NetClient], party: PartyRules) -> void:
	for i in MAX_TICKS:
		if phones.all(_is_told.bind(party)):
			return
		tick(0)


func _is_told(phone: NetClient, party: PartyRules) -> bool:
	var told := phone.party()
	return phone.state() != NetClient.State.PLAYING or told == null \
		or (told.turn == party.turn and told.phase == Message.PARTY_PHASES[party.phase])


## A client with its WebSocket handshake done.
func connect_client() -> Client:
	var client := Client.new()
	client.socket.connect_to_url("ws://%s:%d" % [LOOPBACK, server.port()])
	clients.append(client)
	check(until(func() -> bool: return client.state() == WebSocketPeer.STATE_OPEN), "client connected")
	return client


func got(client: Client, count: int) -> bool:
	return until(func() -> bool: return client.messages.size() >= count)


func shut(client: Client) -> bool:
	return until(func() -> bool: return client.state() == WebSocketPeer.STATE_CLOSED)


func join_text() -> String:
	return Codec.encode(Message.join_with_code(server.code()))


## Connects, joins with the code on screen and waits for the answer.
func player() -> Client:
	var client := connect_client()
	client.socket.send_text(join_text())
	check(got(client, 1), "join answered")
	return client


## A TCP connection that never speaks.
func raw_connect() -> StreamPeerTCP:
	var raw := StreamPeerTCP.new()
	eq(raw.connect_to_host(LOOPBACK, server.port()), OK, "raw connect")
	return raw


func raw_status(raw: StreamPeerTCP) -> StreamPeerTCP.Status:
	raw.poll()
	return raw.get_status()


func refused(reason: String) -> Array[String]:
	return ['{"v":7,"t":"refused","reason":"%s"}' % reason]


func port_is_free(port: int) -> bool:
	var probe := TCPServer.new()
	var error := probe.listen(port, LOOPBACK)
	probe.stop()
	return error == OK


## Holds a number for UDP only, so that a host can still listen on it. `first_try` 0 takes any.
func udp_holder(first_try := 0) -> PacketPeerUDP:
	var holder := PacketPeerUDP.new()
	for i in HOLDER_TRIES:
		# The system picks a UDP number without looking at TCP, where another program may hold it.
		var wanted := first_try if i == 0 else 0
		if holder.bind(wanted, LOOPBACK) == OK and port_is_free(holder.get_local_port()):
			return holder
		holder.close()
	check(false, "no number free for both UDP and TCP")
	return holder
