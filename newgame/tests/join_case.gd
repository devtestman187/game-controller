## Base of the host rule tests: a fixed random source, packets in, and the events written out as one short line each.
extends "res://tests/case.gd"

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const HostEvent := preload("res://scripts/join/host_event.gd")
const HostRules := preload("res://scripts/join/host_rules.gd")

## The numbers the source hands out for codes, two bytes each, high byte first.
var draws: Array[int] = [1234, 5678, 4321, 8765]
## Secret n is 16 bytes of value n, so the first is "01" 16 times.
var secrets_given := 0
var host: HostRules


func _random(count: int) -> PackedByteArray:
	var out := PackedByteArray()
	if count == 2:
		var drawn: int = draws.pop_front() if not draws.is_empty() else 1111
		out.append(drawn >> 8)
		out.append(drawn & 255)
		return out
	secrets_given += 1
	out.resize(count)
	out.fill(secrets_given)
	return out


func start() -> void:
	host = HostRules.new(_random)


func send(connection: int, message: Message) -> Array[String]:
	return say(connection, Codec.encode(message))


func say(connection: int, text: String) -> Array[String]:
	return lines(host.receive(connection, text.to_utf8_buffer()))


## Each connection is a phone of its own unless a test names the address.
func open(connection: int, address := "") -> Array[String]:
	return lines(host.open(connection, address if address != "" else "phone%d" % connection))


## Opens the connection and joins with the code on screen.
func join(connection: int, address := "") -> Array[String]:
	open(connection, address)
	return send(connection, Message.join_with_code(host.code()))


func rejoin(connection: int, secret: String, address := "") -> Array[String]:
	open(connection, address)
	return send(connection, Message.join_with_secret(secret))


func pass_ms(delta_ms: int) -> Array[String]:
	return lines(host.step(delta_ms))


## Lets the time pass in steps of 4 s, each connection listed saying something each step so none falls silent.
func wait_ms(total_ms: int, talkers: Array[int]) -> void:
	var left := total_ms
	while left > 0:
		var part := mini(left, 4000)
		host.step(part)
		for talker in talkers:
			send(talker, Message.ping(0, true))
		left -= part


func lines(events: Array[HostEvent]) -> Array[String]:
	var out: Array[String] = []
	for event in events:
		match event.kind:
			HostEvent.Kind.SEND:
				out.append("send %d %s" % [event.connection, Codec.encode(event.message)])
			HostEvent.Kind.CLOSE:
				out.append("close %d" % event.connection)
			HostEvent.Kind.JOINED:
				out.append("joined %d on %d" % [event.seat, event.connection])
			HostEvent.Kind.GONE:
				out.append("gone %d on %d" % [event.seat, event.connection])
			HostEvent.Kind.INPUT:
				out.append("input %d seq %d" % [event.seat, event.message.seq])
	return out


## The two events of a seat given out; `secret_byte` is the two hex digits the secret repeats.
func welcomed(connection: int, seat: int, secret_byte: String) -> Array[String]:
	return [
		'send %d {"v":4,"t":"welcome","seat":%d,"secret":"%s"}' % [connection, seat, secret_byte.repeat(16)],
		"joined %d on %d" % [seat, connection],
	]


func refusal(connection: int, reason: String) -> String:
	return 'send %d {"v":4,"t":"refused","reason":"%s"}' % [connection, reason]


## Turned away and shut.
func turned_away(connection: int, reason: String) -> Array[String]:
	return [refusal(connection, reason), "close %d" % connection]
