## What the party race keeps of one player's phone.
extends RefCounted

const Steer := preload("res://scripts/rally/steer.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Limits := preload("res://scripts/limits.gd")

## A time so long ago that whatever it stamps counts as old.
const NEVER_MS := -1000000

var seat := 0:
	set(value):
		seat = value
		wait_color = PlayerLook.of_seat(value).color % Limits.RACE_CARS
## What a phone without a car is told as its color: it follows from the seat, and is asked for in every picture.
var wait_color := 0
var connected := true
## The host dropped the connection and no input has come since: the computer drives.
var away := false
## The car's id, or "" for a phone that waits for the next race.
var car := ""
var color := 0
## The look the roster of this race named; null without a roster, when it follows from the seat.
var look: PlayerLook
## The newest input, when it came, and whether a step has yet to take its time.
var held := Steer.Kind.NONE
var heard_ms := NEVER_MS
var fresh := false
## The last race message the link took, when it took it, and when one was last offered.
var sent: Message
var sent_ms := NEVER_MS
var tried_ms := NEVER_MS


## A new connection knows nothing: no input of the old one holds, and it is told everything at once.
func forget_link() -> void:
	held = Steer.Kind.NONE
	heard_ms = NEVER_MS
	fresh = false
	sent = null
	tried_ms = NEVER_MS
