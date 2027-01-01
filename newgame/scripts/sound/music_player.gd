## Plays one piece of music at a time on the "Music" bus: a new one loads on a thread, then the two cross-fade, and the
## old one is let go. It is told what is wanted and how loud; it knows nothing of the game.
extends Node

const MusicLoader := preload("res://scripts/sound/music_loader.gd")

const BUS := "Music"
const FADE_S := 0.6
## The share of the chosen loudness while the game is paused.
const QUIET_SHARE := 0.3
const PERCENT := 100.0
## A piece left less than this ago goes on where it was when it is wanted again.
const RESUME_S := 30.0
## On a voice: its piece, and where in it it was started, in seconds.
const PATH_META := "path"
const FROM_META := "from_s"

var loader := MusicLoader.new()
## Where a playing voice stands in its piece, in seconds; tests replace it.
var position_of: Callable = func(voice: AudioStreamPlayer) -> float: return voice.get_playback_position()

## The piece asked for and where it loops from; "" for silence.
var _wanted := ""
var _loop_at_s := 0.0
## The piece playing or fading in, and the one being loaded.
var _current := ""
var _loading := ""
## Requests no longer wanted, still to be collected.
var _stale: Array[String] = []
var _front: AudioStreamPlayer
var _back: AudioStreamPlayer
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


func want(path: String, loop_at_s: float = 0.0) -> void:
	_wanted = path
	_loop_at_s = loop_at_s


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
	_fade(delta_s)


## Starts loading `target`, or fades to silence.
func _ask(target: String) -> void:
	if _loading != "" and _loading != target:
		_stale.append(_loading)
		_loading = ""
	if target == _current or (target != "" and target == _loading):
		return
	if target == "":
		_turn_over(null)
		_current = ""
		return
	_loading = target
	if _stale.has(target):
		_stale.erase(target)
	else:
		loader.start(target)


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
	if state == MusicLoader.State.LOADING:
		return
	_current = _loading
	_loading = ""
	if state == MusicLoader.State.FAILED:
		push_warning("cannot load the music " + _current)
		_turn_over(null)
		return
	_turn_over(_voice(loader.take(_current)))


## The front piece becomes the one fading out and `next` (or nothing) takes its place.
func _turn_over(next: AudioStreamPlayer) -> void:
	_keep_place(_front)
	_drop(_back)
	_back = _front
	_back_from = 0.0 if _back == null else _back.volume_linear
	_front = next
	_fade_s = 0.0


func _voice(stream: AudioStream) -> AudioStreamPlayer:
	var ogg := stream as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
		ogg.loop_offset = _loop_at_s
	var wave := stream as AudioStreamWAV
	if wave != null:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_begin = roundi(_loop_at_s * wave.mix_rate)
		wave.loop_end = roundi(wave.get_length() * wave.mix_rate)
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.bus = BUS
	voice.volume_linear = 0.0
	add_child(voice)
	var from_s := 0.0
	var left: Vector2 = _left.get(_current, Vector2.ZERO)
	if _left.has(_current) and _time_s - left.y <= RESUME_S:
		from_s = left.x
	voice.set_meta(PATH_META, _current)
	voice.set_meta(FROM_META, from_s)
	voice.play(from_s)
	voice.stream_paused = _away
	return voice


## Where `voice`'s piece stands, for when it is wanted again.
func _keep_place(voice: AudioStreamPlayer) -> void:
	if voice != null:
		_left[voice.get_meta(PATH_META)] = Vector2(position_of.call(voice), _time_s)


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
