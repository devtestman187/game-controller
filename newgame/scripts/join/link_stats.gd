## A player's link numbers. Note every input sent and every ack a state brings, each with its time, and call step()
## as time passes: it gives one LINK line every 10 s, and finish() gives the LINK-FINAL line for the whole run. They
## are printed only with `prints` set.
## The host applies every input it gets, in order, so an ack answers its own input and all the older ones. An input
## is lost when nothing has answered it within LinkTally.LOST_AFTER_MS, or when cut() says its connection ended;
## until then it is in flight. An ack alone cannot show what never arrived, so a state also carries the host's count of
## the inputs it got. What the host skipped or threw away it keeps as its own numbers, with host_side set. The lines
## hold numbers only, never a code, a secret or an address.
extends RefCounted

const LinkTally := preload("res://scripts/join/link_tally.gd")

const WINDOW_MS := 10000
## 10 s of inputs at 60 a second; past it the oldest are given up, so a long silence cannot fill memory.
const MAX_FLYING := 600
## For a count or a time that is not there.
const NOT_COUNTED := -1

## The whole run so far.
var run := LinkTally.new()

var _window := LinkTally.new()
## The inputs in flight, oldest first: their numbers and when each was sent.
var _seqs: Array[int] = []
var _times: Array[int] = []
var _last_seq := 0
## The host's count at the last state.
var _counted := 0
var _started_ms := -1
var _window_start_ms := -1


func _init(seat_now: int) -> void:
	seat = seat_now


## True for the host's numbers about one player: its lines hold only what the host skipped and dropped.
var host_side := false
## Whether the lines are printed: on the trial's "Host and join" page only.
var prints := false
## The player's seat now.
var seat: int


## A state the host did not send, since the phone was behind.
func skipped_state() -> void:
	run.skipped += 1
	_window.skipped += 1


## A packet the host threw away for its size.
func dropped_packet() -> void:
	run.dropped += 1
	_window.dropped += 1


## What send_input returned: 0, for an input that was not sent, is not counted.
func sent(seq: int, now_ms: int) -> void:
	_begin(now_ms)
	if seq <= _last_seq:
		return
	_last_seq = seq
	_seqs.append(seq)
	_times.append(now_ms)
	run.sent += 1
	_window.sent += 1
	if _seqs.size() > MAX_FLYING:
		_lose_oldest()


## The ack of a state, and the host's count of the inputs it got where the state has one. An old, repeated or never
## sent number changes nothing. What the ack passes beyond the count never arrived; which ones cannot be told, so the
## oldest are taken. With a count the trip is the acked input's own: the older ones only waited for the state.
func answered(ack: int, now_ms: int, counted := NOT_COUNTED) -> void:
	_expire(now_ms)
	if ack > _last_seq:
		return
	var passed := 0
	while passed < _seqs.size() and _seqs[passed] <= ack:
		passed += 1
	var arrived := passed
	var acked_ms := NOT_COUNTED
	if counted != NOT_COUNTED:
		arrived = clampi(counted - _counted, 0, passed)
		_counted = maxi(_counted, counted)
		if passed > 0:
			acked_ms = _times[passed - 1]
	for i in passed - arrived:
		_lose_oldest()
	for i in arrived:
		var sent_ms: int = _times.pop_front()
		_seqs.pop_front()
		var took := now_ms - (sent_ms if acked_ms == NOT_COUNTED else acked_ms)
		run.add_round_trip(took)
		_window.add_round_trip(took)


## The connection ended: the next one's acks say nothing about what was sent down this one, and its count is new.
func cut() -> void:
	while not _seqs.is_empty():
		_lose_oldest()
	_counted = 0


func flying() -> int:
	return _seqs.size()


## Returns the LINK line when a 10 s window is over, else "".
func step(now_ms: int) -> String:
	_begin(now_ms)
	_expire(now_ms)
	if now_ms - _window_start_ms < WINDOW_MS:
		return ""
	var line := _report("LINK", _window, now_ms - _window_start_ms)
	_window = LinkTally.new()
	_window_start_ms = now_ms
	return line


func finish(now_ms: int) -> String:
	_begin(now_ms)
	_expire(now_ms)
	return _report("LINK-FINAL", run, now_ms - _started_ms)


func _begin(now_ms: int) -> void:
	if _started_ms < 0:
		_started_ms = now_ms
		_window_start_ms = now_ms


func _expire(now_ms: int) -> void:
	while not _times.is_empty() and now_ms - _times[0] > LinkTally.LOST_AFTER_MS:
		_lose_oldest()


func _lose_oldest() -> void:
	_seqs.pop_front()
	_times.pop_front()
	run.lost += 1
	_window.lost += 1


## The one place a link line is printed.
func _report(prefix: String, tally: LinkTally, span_ms: int) -> String:
	var line := ""
	if host_side:
		line = "%s side=host seat=%d seconds=%.1f skipped=%d dropped=%d" % [
			prefix, seat, span_ms / 1000.0, tally.skipped, tally.dropped]
	else:
		line = "%s seat=%d seconds=%.1f sent=%d received=%d lost=%d flying=%d avg_ms=%.1f p95_ms=%d max_ms=%d" % [
			prefix, seat, span_ms / 1000.0, tally.sent, tally.received, tally.lost, flying(), tally.avg_ms(),
			tally.p95_ms(), tally.max_ms]
	if prints:
		print(line)
	return line
