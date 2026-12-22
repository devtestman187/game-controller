## Base of the join client tests: the real host and any number of clients on loopback, or a hostile stand-in host,
## all fed the same step time.
extends "res://tests/join_net_case.gd"

const JoinClient := preload("res://scripts/join/join_client.gd")


## A host that says whatever the test tells it to.
class FakeHost:
	var listener := TCPServer.new()
	var socket: WebSocketPeer
	var accepted := 0
	var heard: Array[String] = []

	func poll() -> void:
		if listener.is_connection_available():
			socket = WebSocketPeer.new()
			socket.accept_stream(listener.take_connection())
			accepted += 1
		if socket == null:
			return
		socket.poll()
		while socket.get_available_packet_count() > 0:
			heard.append(socket.get_packet().get_string_from_ascii())

	func say(message: Message) -> void:
		socket.send_text(Codec.encode(message))


var players: Array[JoinClient] = []
var fake: FakeHost
## "seq/ack" of every state a client passed on.
var states: Array[String] = []


func unmount() -> void:
	for player in players:
		player.close()
		player.free()
	if fake != null:
		fake.listener.stop()
	super()


func tick(delta_ms: int) -> void:
	if server != null:
		server.step(delta_ms)
	if fake != null:
		fake.poll()
	for player in players:
		player.step(delta_ms)
	OS.delay_msec(1)


func new_player() -> JoinClient:
	var player := JoinClient.new()
	player.state_received.connect(func(seq: int, ack: int) -> void: states.append("%d/%d" % [seq, ack]))
	players.append(player)
	return player


func reaches(player: JoinClient, wanted: JoinClient.State) -> bool:
	return until(func() -> bool: return player.state() == wanted)


## A client that has its seat on the real host.
func seated() -> JoinClient:
	var player := new_player()
	eq(player.start(LOOPBACK, server.port(), server.code()), OK, "client started")
	check(reaches(player, JoinClient.State.PLAYING), "seated: state %d" % player.state())
	return player


## A client connected to the fake host: waiting for its join's answer with a code, or for a code without one.
func facing_fake(code: String = "1234") -> JoinClient:
	fake = FakeHost.new()
	eq(fake.listener.listen(0, LOOPBACK), OK, "fake host listens")
	var player := new_player()
	eq(player.start(LOOPBACK, fake.listener.get_local_port(), code), OK, "client started")
	var wanted := JoinClient.State.NEEDS_CODE if code == "" else JoinClient.State.JOINING
	check(reaches(player, wanted), "connected to the fake host: state %d" % player.state())
	if code != "":
		check(until(func() -> bool: return fake.heard.size() >= 1), "join reached the fake host")
	return player


func secret_text() -> String:
	return "0123456789abcdef".repeat(2)


func wrong_code() -> String:
	return "%04d" % ((server.code().to_int() + 1) % 10000)
