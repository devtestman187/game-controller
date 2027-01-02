## The phone's side of the play stats, fed by the join client: whether this player shares, said after joining and on
## every change, and at each game's end the tallies, only with the yes saved at that moment. The join's own numbers are
## kept until in and sent once. A message the line refused is tried again; a tally's number is never used twice in a run.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Wire := preload("res://scripts/stats/stats_wire.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const PingTimes := preload("res://scripts/stats/ping_times.gd")
const ShapeDevice := preload("res://scripts/shape/shape_device.gd")
const Device := preload("res://scripts/device.gd")
const ControlCounts := preload("res://scripts/stats/control_counts.gd")

## Between two tries of a refused message.
const RETRY_MS := 200

## The number of this app's own script errors so far; a later job sets it.
static var errors: Callable = func() -> int: return 0
## camera, tilt, stick, floating: the caller that may read the settings sets it.
static var settings: Callable = func() -> Dictionary: return {}
## The next tally's number, one count for every client of this run.
static var _next_n := 1

## Takes a Message and says whether the line took it.
var say: Callable
## The present game's TouchCount.result() by kind, set before the game ends.
var touch: Dictionary[String, Dictionary] = {}
## What this phone's controls feed while a game runs.
var counts := ControlCounts.new()

var _ping := PingTimes.new()
var _waiting: Array[Message] = []
var _retry_ms := 0
## SharingFile.changes when the share was last said: a cheap question for every picture.
var _answers_seen := 0
var _game := ""
var _paused := false
## In once since this join began; only what came before is the join's.
var _in := false
var _tries := 0
var _took_ms := 0
var _failed: Dictionary[String, int] = {}


## A start() of the client: another host's game and counts end here. A join that got in has been counted.
func new_join() -> void:
	_waiting.clear()
	touch.clear()
	counts.take()
	_game = ""
	if _in:
		_in = false
		_forget_join()


func tried() -> void:
	if not _in:
		_tries += 1


func failed(reason: String) -> void:
	if not _in:
		_failed[reason] = _failed.get(reason, 0) + 1


## After every welcome: a new connection has heard nothing.
func welcomed() -> void:
	_in = true
	_say_share(SharingFile.new().may_stats())


## `trying`: a join or a way back is going on.
func step(delta_ms: int, seated: bool, trying: bool) -> void:
	if not seated:
		if trying and not _in:
			_took_ms += delta_ms
		return
	if _answers_seen != SharingFile.changes:
		_say_share(SharingFile.new().may_stats())
	if _waiting.is_empty():
		return
	_retry_ms -= delta_ms
	if _retry_ms <= 0:
		_retry_ms = RETRY_MS
		_send_waiting(SharingFile.new().may_stats())


## A game runs from the party's first word of it to the first word of another phase.
func heard_party(message: Message) -> void:
	_paused = message.paused
	counts.paused = message.paused
	if message.phase == Message.PARTY_GAME and message.kind != "":
		# A count begun since the last game's end belongs to no game.
		if _game == "":
			counts.take()
		_game = message.kind
	elif _game != "":
		if counts.running():
			touch[_game] = counts.take()
		_game = ""
		_send_counts(0)
		touch.clear()


## The line's round trip; -1 for an answer to an older ping.
func ping_answered(ms: int) -> void:
	if ms >= 0 and _game != "" and not _paused:
		_ping.add(ms)


## "Was that fun?", 1 to 3, sent at once with a tally.
func say_fun(value: int) -> void:
	_send_counts(value)


## With `fun` only that and the errors go; without it, all that was counted.
func _send_counts(fun: int) -> void:
	var file := SharingFile.new()
	if not file.may_stats():
		return
	var facts := Wire.Facts.new()
	facts.share = true
	facts.errors = errors.call()
	facts.fun = fun
	if fun == 0:
		facts.touch = touch
		facts.device = _device(file)
		facts.ping = _ping.result()
		if _tries > 0:
			facts.join = {"tries": _tries, "tookS": _took_ms / 1000.0, "failed": _failed.duplicate()}
			_forget_join()
	var messages := Wire.messages(facts, _next_n)
	# The first is the share, which has no number.
	_next_n += messages.size() - 1
	_waiting.append_array(messages)
	_send_waiting(true)


func _say_share(yes: bool) -> void:
	_answers_seen = SharingFile.changes
	if not yes:
		_waiting.clear()
	_waiting.append(Message.share(yes))
	_send_waiting(yes)


## In order, up to the first the line refuses. Without the yes only the no may still go.
func _send_waiting(yes: bool) -> void:
	if not yes:
		_waiting.assign(_waiting.filter(func(m: Message) -> bool: return m.type == Message.SHARE and not m.yes))
	while not _waiting.is_empty() and say.call(_waiting[0]):
		_waiting.remove_at(0)


func _forget_join() -> void:
	_tries = 0
	_took_ms = 0
	_failed.clear()


static func _device(file: SharingFile) -> Dictionary[String, Variant]:
	var size := DisplayServer.screen_get_size()
	var kind := "pc"
	if Device.is_tv():
		kind = "tv"
	elif OS.has_feature("mobile"):
		kind = "phone" if ShapeDevice.here() else "tablet"
	var out: Dictionary[String, Variant] = {"kind": kind, "model": OS.get_model_name(),
		"os": ("%s %s" % [OS.get_name(), OS.get_version()]), "screen": "%dx%d" % [size.x, size.y],
		"install": file.install()}
	var chosen: Dictionary = settings.call()
	out.merge(chosen)
	return out
