## What the Rally's reader tells the player of the lines, and what was said of late: no line comes twice within a
## while, what is told again holds off after other news, and a long quiet is noticed. Its times are the race's, handed in.
extends RefCounted

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")

## The same line is not said again before this long.
const SAME_LINE_S := 20.0
## What is told again holds off this long after other news, which by then has started or been dropped.
const HOLD_S := Moment.LATE_S + 0.1
## A small thing (a bump, two side by side, one coming up) is told only this long after the last sentence began: the
## news and its answer need the room.
const SMALL_AFTER_S := 6.0
const NEVER := -1000.0

## When the last sentence started, or the race was taken up.
var last_s := NEVER
var _talk: Talk
var _hold_until_s := NEVER
var _spoke_s := NEVER
## By slug: when it last started.
var _at: Dictionary[String, float] = {}


func _init(talk: Talk) -> void:
	_talk = talk


func start_over(now_s: float) -> void:
	_at.clear()
	_hold_until_s = NEVER
	_spoke_s = NEVER
	last_s = now_s


func note(slug: String, now_s: float) -> void:
	_at[slug] = now_s
	last_s = now_s
	_spoke_s = now_s


## Whether the line may be said again.
func fresh(line: Line, now_s: float) -> bool:
	return now_s - _at.get(line.slug(), NEVER) >= SAME_LINE_S


## Whether there is room for a small thing.
func room_for_small(now_s: float) -> bool:
	return now_s - _spoke_s >= SMALL_AFTER_S


## Whether other news still has its turn.
func held_off(now_s: float) -> bool:
	return now_s < _hold_until_s


## Tells news once, unless its line was said lately.
func tell(moment: Moment, now_s: float) -> void:
	if fresh(moment.lead, now_s):
		_hold_until_s = now_s + HOLD_S
		_talk.say(moment)


## Tells what is still true once more, unless its line was said lately; the caller sees to held_off().
func again(moment: Moment, now_s: float) -> void:
	if fresh(moment.lead, now_s):
		_talk.say(moment)
