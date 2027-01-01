## What the hosts say of Left and Right: level again after a lead, and a lead that has lasted. One for each round; with
## one board nothing is said.
extends RefCounted

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Words := preload("res://scripts/party/screens/hosts_shape_words.gd")
const Board := preload("res://scripts/shape/shape_board.gd")

const LEAD_HELD_S := 1.0
## Neither a tie nor a lead is told of a board with fewer pieces.
const LEAST := 2
## Float slack for sums of picture times.
const SLACK_S := 0.001
const NOBODY := -1

var _talk: Talk
var _boards: Array[Board]
## Whether anybody has led since the boards were last level.
var _led := false
var _leader := NOBODY
var _leader_since_s := 0.0
## The leader last counted as one.
var _known := NOBODY


func _init(talk: Talk, boards: Array[Board]) -> void:
	_talk = talk
	_boards = boards


## One picture. Followed while hushed too, but then nothing is told.
func follow(now_s: float, hushed: bool) -> void:
	if _boards.size() < 2:
		return
	var left := _boards[0].placed_order.size()
	var right := _boards[1].placed_order.size()
	if left == right:
		_leader = NOBODY
		_known = NOBODY
		if _led and left >= LEAST:
			_led = false
			if not hushed:
				_tell_tied()
		return
	_led = true
	# The first piece of the round takes no lead: the second a lead lasts counts from its second piece.
	if maxi(left, right) < LEAST:
		return
	var ahead := 0 if left > right else 1
	if ahead != _leader:
		_leader = ahead
		_leader_since_s = now_s
	var lasted := now_s - _leader_since_s >= LEAD_HELD_S - SLACK_S
	if ahead == _known or not lasted:
		return
	_known = ahead
	if not hushed:
		_tell_lead(ahead)


func _tell_lead(ahead: int) -> void:
	var moment := Moment.new(Line.new(Words.LEADS % Words.SIDES[ahead]), Moment.Rank.NEWS)
	moment.still = func() -> bool:
		return _boards[ahead].placed_order.size() > _boards[1 - ahead].placed_order.size()
	_talk.say(moment)


func _tell_tied() -> void:
	var moment := Moment.new(Line.new(Words.TIED), Moment.Rank.NEWS)
	moment.still = func() -> bool: return _boards[0].placed_order.size() == _boards[1].placed_order.size()
	_talk.say(moment)
