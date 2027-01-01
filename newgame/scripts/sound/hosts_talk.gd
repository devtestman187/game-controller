## The player of the hosts' lines on the "Voices" bus. It is told of moments (hosts_moment.gd) and knows nothing of the
## game: one voice at a time and never cut, the answer after the lead if it still holds, what is too late left out, and
## quiet between. Off, held or in the background it says nothing and keeps nothing.
extends Node

const Takes := preload("res://scripts/sound/hosts_takes.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")

const BUS := "Voices"
const BUS_SHARE := 1.0
const ANSWER_AFTER_S := 0.35
## Between two exchanges, and the most they talk: TALK_SHARE of any WINDOW_S. Free moments are not bound by either.
const QUIET_S := 3.0
const WINDOW_S := 30.0
const TALK_SHARE := 1.0 / 3.0
## Where a lead is left out for its color and its answer stays, the answer comes after the time the lead would take.
const SILENT_LEAD_S := 1.0
## How far the music goes down while somebody talks, and how long it takes to come back.
const MUSIC_DOWN_DB := -5.0
const BACK_S := 0.5
const SLACK_S := Moment.SLACK_S

## A sentence started, by its line's slug.
signal started(slug: String)

var takes := Takes.new()
## The colors on the screen may then not match the spoken names: lines that name one are left out.
var colorblind := false

var _on := false
var _held := false
var _away := false
## The exchange running, its voice (none for a lead left out), the time its sentence still takes, then the time to the
## answer.
var _current: Moment
var _voice: AudioStreamPlayer
var _left_s := 0.0
var _gap_s := 0.0
var _answered := false
## What is still to be asked after the running sentence: the answer, then a third one.
var _next: Array[Callable] = []
var _pending: Moment
var _pending_age_s := 0.0
var _clock_s := 0.0
var _ended_s := -QUIET_S
## The lesser sentences of late, as (when each ends, how long it is).
var _spoken: Array[Vector2] = []
var _duck := 0.0


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		set_away(true)
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		set_away(false)


func _ready() -> void:
	_set_bus()


func _process(delta: float) -> void:
	step(delta)


## Turned off, the recordings are let go too: load_ahead() asks for them anew.
func set_on(on: bool) -> void:
	if _on and not on:
		takes.let_go()
	_on = on
	if not on:
		forget()


func is_on() -> bool:
	return _on


## Nothing is loaded while the voices are off.
func load_ahead(slugs: Array[String]) -> void:
	if _on:
		takes.ask(slugs)


func say(moment: Moment) -> void:
	if not _on or _held or _away or (_pending != null and _keeps_its_place(_pending, moment)):
		return
	_pending = moment
	_pending_age_s = 0.0
	_try_start()


# Against what is more important, and against its equal that has less time to wait.
func _keeps_its_place(waiting: Moment, next: Moment) -> bool:
	return next.rank < waiting.rank or (next.rank == waiting.rank and next.late_s < waiting.late_s)


func step(delta_s: float) -> void:
	takes.collect()
	if _on and not _held and not _away:
		_clock_s += delta_s
		if _pending != null and not (_pending.patient and _current != null):
			_pending_age_s += delta_s
			# Dropped at once: late news must not close the running exchange.
			if _pending.too_late(_pending_age_s):
				_pending = null
		_advance(delta_s)
		_try_start()
	_duck = 1.0 if _talks_on() else maxf(0.0, _duck - delta_s / BACK_S)


func hold(paused: bool) -> void:
	_held = paused
	if paused:
		forget()


func set_away(away: bool) -> void:
	_away = away
	if away:
		forget()


## The sentence stops, and what waits is forgotten.
func forget() -> void:
	_pending = null
	_drop_voice()
	_current = null
	_next.clear()
	_left_s = 0.0
	_gap_s = 0.0


## A lead not yet begun that ranks under `below` is left out; the running exchange goes on.
func drop_waiting(below: Moment.Rank) -> void:
	if _pending != null and _pending.rank < below:
		_pending = null


## Another game: what was said in the last one counts no more.
func new_game() -> void:
	forget()
	_spoken.clear()
	_ended_s = _clock_s - QUIET_S


## Whether a pause holds it: what is told now is forgotten.
func is_held() -> bool:
	return _held


func talking() -> bool:
	return _voice != null


## 1 while somebody talks, back to 0 in BACK_S after.
func duck_share() -> float:
	return _duck


func music_duck_db() -> float:
	return MUSIC_DOWN_DB * _duck


# Also through the short gap before an answer, so that nothing swells between the two.
func _talks_on() -> bool:
	return _voice != null or (_gap_s > 0.0 and _current != null and (_answered or not _silent(_current.lead)))


func _advance(delta_s: float) -> void:
	if _current == null:
		return
	if _left_s > 0.0:
		_left_s -= delta_s
		if _left_s <= SLACK_S:
			_end_sentence()
	elif _gap_s > 0.0:
		_gap_s -= delta_s
		if _gap_s <= SLACK_S:
			_answer()


func _end_sentence() -> void:
	_drop_voice()
	_left_s = 0.0
	if _next.is_empty() or _outranked():
		_close()
	else:
		_gap_s = ANSWER_AFTER_S


func _outranked() -> bool:
	return _pending != null and _pending.rank > _current.rank


# The next sentence of the exchange that holds and can be played: one left out does not take the rest along.
func _answer() -> void:
	_gap_s = 0.0
	while not _next.is_empty() and not _outranked():
		if _current.answer_ready.is_valid() and not _current.answer_ready.call():
			_gap_s = SLACK_S
			return
		var ask: Callable = _next.pop_front()
		var line: Line = ask.call()
		if line == null or _silent(line):
			continue
		var stream: AudioStream = takes.take(line.slug())
		if stream == null or not (_current.free or _has_room(stream.get_length())):
			continue
		_answered = true
		_speak(line.slug(), stream)
		return
	_close()


func _close() -> void:
	_current = null
	_left_s = 0.0
	_gap_s = 0.0
	_ended_s = _clock_s


func _try_start() -> void:
	if _pending == null or _current != null:
		return
	if not _pending.free and _clock_s < _ended_s + QUIET_S - SLACK_S:
		return
	var moment := _pending
	_pending = null
	_begin(moment)


func _begin(moment: Moment) -> void:
	if not moment.holds():
		return
	var stream: AudioStream = null
	if _silent(moment.lead):
		if not moment.reply.is_valid():
			return
	else:
		stream = takes.take(moment.lead.slug())
		if stream == null or not (moment.free or _has_room(stream.get_length())):
			return
	_current = moment
	_answered = false
	_next.assign([moment.reply, moment.then].filter(func(ask: Callable) -> bool: return ask.is_valid()))
	if moment.said.is_valid():
		moment.said.call()
	if stream == null:
		_left_s = SILENT_LEAD_S
	else:
		_speak(moment.lead.slug(), stream)


func _silent(line: Line) -> bool:
	return colorblind and line.names_a_color()


func _has_room(length_s: float) -> bool:
	var used := 0.0
	for i in range(_spoken.size() - 1, -1, -1):
		if _spoken[i].x <= _clock_s - WINDOW_S:
			_spoken.remove_at(i)
		else:
			used += _spoken[i].y
	return used + length_s <= WINDOW_S * TALK_SHARE + SLACK_S


func _speak(slug: String, stream: AudioStream) -> void:
	_voice = AudioStreamPlayer.new()
	_voice.stream = stream
	_voice.bus = BUS
	add_child(_voice)
	_voice.play()
	_left_s = stream.get_length()
	if not _current.free:
		_spoken.append(Vector2(_clock_s + _left_s, _left_s))
	started.emit(slug)


func _drop_voice() -> void:
	if _voice == null:
		return
	_voice.stop()
	remove_child(_voice)
	_voice.queue_free()
	_voice = null


func _set_bus() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
		AudioServer.set_bus_send(bus, "Master")
	AudioServer.set_bus_volume_linear(bus, BUS_SHARE)
