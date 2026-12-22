## One join message as typed data. Only the fields of its type mean anything; the codec decides which those are.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")

const JOIN := "join"
const WELCOME := "welcome"
const REFUSED := "refused"
const INPUT := "input"
const STATE := "state"
const PING := "ping"
const RACE := "race"

## The race phases a host can show a phone: waiting for the next race, the countdown, the race, the places.
const PHASE_WAIT := "wait"
const PHASE_COUNT := "count"
const PHASE_RACE := "race"
const PHASE_DONE := "done"
const PHASES: Array[String] = [PHASE_WAIT, PHASE_COUNT, PHASE_RACE, PHASE_DONE]

## Why a host turns a player away.
const WRONG_CODE := "wrong_code"
const TOO_MANY_ATTEMPTS := "too_many_attempts"
const WRONG_VERSION := "wrong_version"
const FULL := "full"
const UNKNOWN_SECRET := "unknown_secret"
const BAD_MESSAGE := "bad_message"
## This device typed too many wrong codes: its codes are not looked at for a while.
const WAIT := "wait"
const REASONS: Array[String] = [WRONG_CODE, TOO_MANY_ATTEMPTS, WRONG_VERSION, FULL, UNKNOWN_SECRET, BAD_MESSAGE, WAIT]

var type := ""
## A join carries one of these two: the host's code the first time, the seat's secret to come back.
var code := ""
var secret := ""
var seat := 0
var reason := ""
## Counts a player's inputs, or a host's states, from 1.
var seq := 0
## The last input the host applied; 0 before the first.
var ack := 0
var x := 0.0
var y := 0.0
## One bit a button.
var buttons := 0
var id := 0
## False asks for an answer, true is the answer.
var reply := false
## A race message: the phase, this phone's place of how many, its lap of how many laps, its bolts, its seat color.
var phase := ""
var place := 0
var of := 0
var lap := 0
var laps := 0
var bolts := 0
var color := 0


static func _of(kind: String) -> Message:
	var message := Message.new()
	message.type = kind
	return message


static func join_with_code(host_code: String) -> Message:
	var message := _of(JOIN)
	message.code = host_code
	return message


static func join_with_secret(seat_secret: String) -> Message:
	var message := _of(JOIN)
	message.secret = seat_secret
	return message


static func welcome(given_seat: int, seat_secret: String) -> Message:
	var message := _of(WELCOME)
	message.seat = given_seat
	message.secret = seat_secret
	return message


static func refused(why: String) -> Message:
	var message := _of(REFUSED)
	message.reason = why
	return message


static func input(number: int, axis_x: float, axis_y: float, pressed: int) -> Message:
	var message := _of(INPUT)
	message.seq = number
	message.x = axis_x
	message.y = axis_y
	message.buttons = pressed
	return message


static func state(number: int, applied: int) -> Message:
	var message := _of(STATE)
	message.seq = number
	message.ack = applied
	return message


static func ping(ping_id: int, is_reply: bool) -> Message:
	var message := _of(PING)
	message.id = ping_id
	message.reply = is_reply
	return message
