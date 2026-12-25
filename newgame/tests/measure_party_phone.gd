## One scripted phone of measure_party.gd: a real join client that steers its car as a computer driver would, sends
## its side when the pace wants it as the phone page does, and counts what goes each way.
extends RefCounted

const JoinClient := preload("res://scripts/join/join_client.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const SendPace := preload("res://scripts/join/send_pace.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const TimedRace := preload("res://tests/measure_party_race.gd")

## A WebSocket frame's header for a short message: from a client it also carries a 4 byte mask.
const HEAD_UP_BYTES := 6
const HEAD_DOWN_BYTES := 2

var client := JoinClient.new()
## From a change of side to the rules step that used it.
var delays_ms: Array[float] = []

var _pace := SendPace.new()
var _driver: RallyDriver
var _x := 0
var _counting := false
var _from_ms := 0
var _seconds := 0.0
var _up := 0
var _down := 0
var _up_count := 0
var _down_race := 0


func _init() -> void:
	client.state_received.connect(func(seq: int, ack: int) -> void: _got(Message.state(seq, ack)))
	client.race_received.connect(func(message: Message) -> void:
		_down_race += int(_counting)
		_got(message))


func step(delta_ms: int, race: TimedRace) -> void:
	client.step(delta_ms)
	var steering := race.session != null and not race.session.race_over()
	if steering:
		_steer(race)
	if not _pace.wants(delta_ms, _x, steering) or client.state() != JoinClient.State.PLAYING:
		return
	var seq := client.send_input(_x, 0.0, 0)
	if seq > 0:
		_pace.sent(_x)
	if seq > 0 and _counting:
		_up += Codec.encode(Message.input(seq, _x, 0.0, 0)).length() + HEAD_UP_BYTES
		_up_count += 1


func start_counting() -> void:
	_counting = true
	_from_ms = Time.get_ticks_msec()


func stop_counting() -> void:
	_counting = false
	_seconds = (Time.get_ticks_msec() - _from_ms) / 1000.0


## The pings and their answers, one a second each, are left out: they are not seen here.
func bytes_line() -> String:
	return "up_bytes_s=%.0f down_bytes_s=%.0f inputs_s=%.1f race_messages_s=%.1f seconds=%.1f" % [_up / _seconds,
		_down / _seconds, _up_count / _seconds, _down_race / _seconds, _seconds]


func close() -> void:
	client.close()
	client.free()


func _steer(race: TimedRace) -> void:
	var id := "s%d" % client.seat()
	if _driver == null:
		_driver = RallyDriver.new(id, 1.0, client.seat())
	var next := Steer.sign_of(_driver.steer(race.session.sim))
	if next != _x:
		_x = next
		race.pressed(id, Steer.from_dx(next), delays_ms)


func _got(message: Message) -> void:
	if _counting:
		_down += Codec.encode(message).length() + HEAD_DOWN_BYTES
