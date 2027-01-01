## Plays the sound effects on the "Effects" bus. It is told what to play and which cars drift; it knows nothing of the
## game. The files load ahead on a thread, and a sound that is not there yet is left out.
extends Node

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const Bag := preload("res://scripts/sound/sound_bag.gd")

const BUS := "Effects"
## At most this many cars are heard drifting at once.
const TIRES_MOST := 2
## A tire sound's fade, and the cross-fade into the next one of a long drift.
const TIRE_FADE_S := 0.12
const GRAVEL_FADE_S := 0.2
## How far the music goes down under fireworks and crowds, and how long it takes to come back.
const DIP_DB := -4.0
const DIP_BACK_S := 0.5
## Float slack for sums of picture times.
const SLACK := 0.0001


class Voice:
	var node: AudioStreamPlayer
	var kind: StringName
	## The drifting car whose sound this is; "" for none, and once the sound is on its way out.
	var car := ""
	var share := 1.0
	## The change of `share` in a second.
	var change := 0.0
	var age_s := 0.0


## A sound started, with its file.
signal started(kind: StringName, path: String)

var loader := MusicLoader.new()

var _streams: Dictionary[String, AudioStream] = {}
var _waiting: Array[String] = []
var _bags: Dictionary[StringName, Bag] = {}
var _voices: Array[Voice] = []
var _rng := RandomNumberGenerator.new()
var _dip := 0.0
var _volume := 0
var _held := false
var _away := false


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		set_away(true)
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		set_away(false)


func _ready() -> void:
	_set_bus()


func _process(delta: float) -> void:
	step(delta)


## Asks for every file; step() collects them as they come.
func load_ahead() -> void:
	for kind: StringName in List.FILES:
		for path in List.paths(kind):
			if not _streams.has(path) and not _waiting.has(path):
				_waiting.append(path)
				loader.start(path)


## One sound of `kind`, once.
func play(kind: StringName) -> void:
	_start(kind)


## The cars stand or are gone: the tires and the gravel fade out, a crowd or fireworks go on.
func rest() -> void:
	for voice in _voices:
		if voice.car != "":
			_let_go(voice, TIRE_FADE_S)
	gravel(false)


## The screen has left the game: nothing goes on.
func stop_all() -> void:
	for voice: Voice in _voices.duplicate():
		_drop(voice)


func held() -> bool:
	return _held


func fade_out(kind: StringName, fade_s: float) -> void:
	for voice in _voices:
		if voice.kind == kind:
			voice.change = -1.0 / fade_s


## Call as often as wanted: a car that drifts on keeps its sound.
func drift(car: String, on: bool) -> void:
	# No list is made here: the gate calls this for every car in every picture.
	var mine := false
	for voice in _voices:
		if voice.car == car:
			mine = true
			if not on:
				_let_go(voice, TIRE_FADE_S)
	if on and not mine and not _held and _drifting() < TIRES_MOST:
		var voice := _start(List.TIRE)
		if voice != null:
			voice.car = car


## One loop for the whole screen.
func gravel(on: bool) -> void:
	var loop: Voice = null
	for voice in _voices:
		if voice.kind == List.GRAVEL:
			loop = voice
	if not on:
		if loop != null:
			loop.change = -1.0 / GRAVEL_FADE_S
		return
	if _held:
		return
	if loop == null:
		loop = _start(List.GRAVEL)
		if loop == null:
			return
		loop.share = 0.0
		_show(loop)
	loop.change = 1.0 / GRAVEL_FADE_S


## A paused game: the tires and the gravel stop.
func hold(paused: bool) -> void:
	_held = paused
	if paused:
		for voice: Voice in _voices.duplicate():
			if not List.dips_music(voice.kind):
				_drop(voice)


func set_away(away: bool) -> void:
	if away == _away:
		return
	_away = away
	_set_bus()
	for voice in _voices:
		voice.node.stream_paused = away


## The music's loudness in percent: at 0 the effects are off too.
func set_volume(percent: int) -> void:
	if percent == _volume:
		return
	_volume = percent
	if percent == 0:
		for voice: Voice in _voices.duplicate():
			_drop(voice)


func sounding(kind: StringName) -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for voice in _voices:
		if voice.kind == kind:
			out.append(voice.node)
	return out


## What the music is to be turned by.
func duck_db() -> float:
	return DIP_DB * _dip


func step(delta_s: float) -> void:
	_collect()
	if _away:
		return
	var loud := _voices.any(func(v: Voice) -> bool: return List.dips_music(v.kind))
	_dip = 1.0 if loud else maxf(0.0, _dip - delta_s / DIP_BACK_S)
	for voice: Voice in _voices.duplicate():
		_advance(voice, delta_s)


func _advance(voice: Voice, delta_s: float) -> void:
	voice.age_s += delta_s
	voice.share = clampf(voice.share + voice.change * delta_s, 0.0, 1.0)
	var length := voice.node.stream.get_length()
	var over := voice.kind != List.GRAVEL and voice.age_s >= length - SLACK
	if over or (voice.change < 0.0 and voice.share <= SLACK):
		_drop(voice)
		return
	_show(voice)
	if voice.car != "" and voice.age_s >= length - TIRE_FADE_S:
		_cross(voice)


# A long drift goes on with another sound, over the end of this one.
func _cross(voice: Voice) -> void:
	var car := voice.car
	var next := _start(List.TIRE)
	if next == null:
		return
	_let_go(voice, TIRE_FADE_S)
	next.car = car
	next.share = 0.0
	next.change = 1.0 / TIRE_FADE_S
	_show(next)


func _let_go(voice: Voice, fade_s: float) -> void:
	voice.car = ""
	voice.change = -1.0 / fade_s


func _drifting() -> int:
	var count := 0
	for voice in _voices:
		count += int(voice.car != "")
	return count


## Null where nothing starts: off, or the file is not there.
func _start(kind: StringName) -> Voice:
	if _volume == 0:
		return null
	var paths := List.paths(kind)
	if not _bags.has(kind):
		_bags[kind] = Bag.new(paths.size(), _rng)
	var path := paths[_bags[kind].next()]
	if not _streams.has(path):
		return null
	var voice := Voice.new()
	voice.kind = kind
	voice.node = AudioStreamPlayer.new()
	voice.node.stream = _streams[path]
	voice.node.bus = BUS
	add_child(voice.node)
	_show(voice)
	voice.node.play()
	voice.node.stream_paused = _away
	_voices.append(voice)
	started.emit(kind, path)
	return voice


func _show(voice: Voice) -> void:
	voice.node.volume_linear = voice.share * db_to_linear(List.LEVELS_DB[voice.kind])


func _drop(voice: Voice) -> void:
	_voices.erase(voice)
	voice.node.stop()
	remove_child(voice.node)
	voice.node.queue_free()


func _collect() -> void:
	for path: String in _waiting.duplicate():
		var state := loader.state(path)
		if state == MusicLoader.State.LOADING:
			continue
		_waiting.erase(path)
		if state == MusicLoader.State.FAILED:
			push_warning("cannot load the sound " + path)
			continue
		var stream := loader.take(path)
		if path.get_file().begins_with(String(List.GRAVEL)):
			_loop(stream)
		_streams[path] = stream


static func _loop(stream: AudioStream) -> void:
	var ogg := stream as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
	var wave := stream as AudioStreamWAV
	if wave != null:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = roundi(wave.get_length() * wave.mix_rate)


func _set_bus() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, BUS)
		AudioServer.set_bus_send(bus, "Master")
	AudioServer.set_bus_volume_linear(bus, List.BUS_SHARE)
	AudioServer.set_bus_mute(bus, _away)
