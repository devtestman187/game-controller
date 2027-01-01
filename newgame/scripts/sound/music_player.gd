## Plays one piece of music at a time on the "Music" bus: a new one loads on a thread, then the two cross-fade, and the
## old one is let go. It is told what is wanted and how loud; it knows nothing of the game.
extends Node

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const MusicList := preload("res://scripts/sound/music_list.gd")
const Voice := preload("res://scripts/sound/music_voice.gd")

const BUS := "Music"
const FADE_S := 0.6
## The share of the chosen loudness while the game is paused.
const QUIET_SHARE := 0.3
const PERCENT := 100.0
## A piece left less than this ago goes on where it was when it is wanted again.
const RESUME_S := 30.0

var loader := MusicLoader.new()
## Where a playing voice stands in its piece, in seconds; tests replace it.
var position_of: Callable = func(voice: AudioStreamPlayer) -> float: return voice.get_playback_position()

## The piece asked for and where it loops from; "" for silence. Its drum layer's file and beats, where it has one.
var _wanted := ""
var _loop_at_s := 0.0
var _wanted_drums := ""
var _wanted_layer: MusicList.Layer
var _busy := false
## The piece playing or fading in, and the one being loaded with its drum layer.
var _current := ""
var _loading := ""
var _loading_drums := ""
## Requests no longer wanted, still to be collected.
var _stale: Array[String] = []
var _front: Voice
var _back: Voice
var _fade_s := 0.0
var _back_from := 1.0
var _volume := 0
var _quiet := false
var _duck_db := 0.0
var _away := false
## The time stepped so far, and by path where each piece left stood (x) and when it was left (y), both in seconds.
var _time_s := 0.0
var _left: Dictionary[String, Vector2] = {}


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		set_away(true)
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		set_away(false)


func _ready() -> void:
	_set_bus()


func _process(delta: float) -> void:
	step(delta)


## `drums` is the path of the piece's drum layer and `layer` its beats; "" and null without a busier version.
func want(path: String, loop_at_s: float = 0.0, drums := "", layer: MusicList.Layer = null) -> void:
	_wanted = path
	_loop_at_s = loop_at_s
	_wanted_drums = drums
	_wanted_layer = layer


## Whether the busier version is to be heard; it comes and goes on the piece's next beat.
func set_busy(busy: bool) -> void:
	_busy = busy


func set_volume(percent: int) -> void:
	if percent != _volume:
		_volume = percent
		_set_bus()


func set_quiet(quiet: bool) -> void:
	if quiet != _quiet:
		_quiet = quiet
		_set_bus()


func set_away(away: bool) -> void:
	if away == _away:
		return
	_away = away
	_set_bus()
	for voice: AudioStreamPlayer in [_front, _back]:
		if voice != null:
			voice.stream_paused = away


## How far the sound effects turn the music down, in dB; 0 for not at all.
func set_duck(db: float) -> void:
	if db != _duck_db:
		_duck_db = db
		_set_bus()


func playing_path() -> String:
	return _current


func step(delta_s: float) -> void:
	_time_s += delta_s
	var target := _wanted if _volume > 0 else ""
	if _volume == 0:
		_keep_place(_front)
		_drop(_back)
		_back = null
		_drop(_front)
		_front = null
		_current = ""
	_ask(target)
	_collect(target)
	if _front != null:
		_front.hear_busy(_busy, position_of.call(_front))
	_fade(delta_s)


## Starts loading `target`, or fades to silence.
func _ask(target: String) -> void:
	if _loading != "" and _loading != target:
		for path: String in [_loading, _loading_drums]:
			if path != "":
				_stale.append(path)
		_loading = ""
	if target == _current or (target != "" and target == _loading):
		return
	if target == "":
		_turn_over(null)
		_current = ""
		return
	_loading = target
	_loading_drums = _wanted_drums
	_start(target)
	if _loading_drums != "":
		_start(_loading_drums)


## A request still on its way is taken up again.
func _start(path: String) -> void:
	if _stale.has(path):
		_stale.erase(path)
	else:
		loader.start(path)


func _collect(target: String) -> void:
	for path: String in _stale.duplicate():
		var state := loader.state(path)
		if state != MusicLoader.State.LOADING:
			_stale.erase(path)
			if state == MusicLoader.State.READY:
				loader.take(path)
	if _loading == "" or _loading != target:
		return
	var state := loader.state(_loading)
	var drums_state := MusicLoader.State.READY if _loading_drums == "" else loader.state(_loading_drums)
	if state == MusicLoader.State.LOADING or drums_state == MusicLoader.State.LOADING:
		return
	_current = _loading
	_loading = ""
	var drums: AudioStream = null
	if _loading_drums != "" and drums_state == MusicLoader.State.READY:
		drums = loader.take(_loading_drums)
	elif _loading_drums != "":
		push_warning("cannot load the music " + _loading_drums)
	if state == MusicLoader.State.FAILED:
		push_warning("cannot load the music " + _current)
		_turn_over(null)
		return
	_turn_over(_voice(loader.take(_current), drums))


## The front piece becomes the one fading out and `next` (or nothing) takes its place.
func _turn_over(next: Voice) -> void:
	_keep_place(_front)
	_drop(_back)
	_back = _front
	_back_from = 0.0 if _back == null else _back.volume_linear
	_front = next
	_fade_s = 0.0


func _voice(piece: AudioStream, drums: AudioStream) -> Voice:
	var voice := Voice.new(piece, _loop_at_s, drums, _wanted_layer)
	voice.bus = BUS
	voice.volume_linear = 0.0
	voice.path = _current
	var left: Vector2 = _left.get(_current, Vector2.ZERO)
	if _left.has(_current) and _time_s - left.y <= RESUME_S:
		voice.from_s = left.x
	add_child(voice)
	voice.play(voice.from_s)
	voice.stream_paused = _away
	return voice


## Where `voice`'s piece stands, for when it is wanted again.
func _keep_place(voice: Voice) -> void:
	if voice != null:
		_left[voice.path] = Vector2(position_of.call(voice), _time_s)


func _fade(delta_s: float) -> void:
	_fade_s = minf(_fade_s + delta_s, FADE_S)
	var share := _fade_s / FADE_S
	if _front != null:
		_front.volume_linear = share
	if _back != null:
		_back.volume_linear = _back_from * (1.0 - share)
		# Within a hair of the end, which steps of a picture's length reach only roughly.
		if is_equal_approx(share, 1.0):
			_drop(_back)
			_back = null


func _drop(voice: AudioStreamPlayer) -> void:
	if voice == null:
		return
	voice.stop()
	remove_child(voice)
	voice.queue_free()


func _set_bus() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
		AudioServer.set_bus_send(bus, "Master")
	var share := QUIET_SHARE if _quiet else 1.0
	AudioServer.set_bus_volume_linear(bus, _volume / PERCENT * share * db_to_linear(_duck_db))
	AudioServer.set_bus_mute(bus, _away)
