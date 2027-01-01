## Plays the sound effects on the "Effects" bus. It is told what to play and which cars drift; it knows nothing of the
## game. The files load ahead on a thread, and a sound that is not there yet is left out.
extends "res://scripts/sound/sound_player.gd"

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const Bag := preload("res://scripts/sound/sound_bag.gd")
const Files := preload("res://scripts/sound/effect_files.gd")
const ShortLimit := preload("res://scripts/sound/short_limit.gd")
const Voice := preload("res://scripts/sound/effect_voice.gd")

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


## A sound started, with its file.
signal started(kind: StringName, path: String)

## What reads the files; a test puts one of its own in before load_ahead().
var loader: MusicLoader:
	get:
		return _files.loader
	set(value):
		_files.loader = value

var _files := Files.new()
var _limit := ShortLimit.new()
var _short_held := false
var _bags: Dictionary[StringName, Bag] = {}
var _voices: Array[Voice] = []
var _rng := RandomNumberGenerator.new()
var _dip := 0.0
var _voices_on := false
var _talk := 0.0
var _volume := 0
var _held := false
var _away := false
var _crowded := false


func _ready() -> void:
	_set_bus()


func _exit_tree() -> void:
	_files.finish()


## Asks for every file; step() collects them as they come.
func load_ahead() -> void:
	_files.ask()


## Null while the file is not there.
func file_of(path: String) -> AudioStream:
	return _files.stream(path)


## How many files are being made into raw samples.
func making() -> int:
	return _files.making()


## Whether more people than one look at the same picture.
func crowd(many: bool) -> void:
	_crowded = many


## One sound of `kind`, once. False where none started: off, too soon, or its file is not there yet.
func play(kind: StringName) -> bool:
	return _start(kind) != null


## The cars stand or are gone: the tires and the gravel fade out, a crowd or fireworks go on.
func rest() -> void:
	for voice in _voices:
		if voice.car != "":
			_let_go(voice, TIRE_FADE_S)
	_limit.drifts_over()
	gravel(false)


## The screen has left the game: nothing goes on.
func stop_all() -> void:
	_limit.drifts_over()
	for voice: Voice in _voices.duplicate():
		_drop(voice)


func held() -> bool:
	return _held


## A paused party: the short sounds stop and none starts. A race that only counts before it goes on keeps them.
func pause_short(paused: bool) -> void:
	_short_held = paused
	if paused:
		cut_short()


func short_paused() -> bool:
	return _short_held


## The race they belong to is gone.
func cut_short() -> void:
	for voice: Voice in _voices.duplicate():
		if voice.kind in List.SHORT:
			_drop(voice)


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
	if not on:
		_limit.drift_over(car)
	elif not mine and not _held and _limit.tires_may(car) and _drifting() < TIRES_MOST:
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
		_limit.drifts_over()
		for voice: Voice in _voices.duplicate():
			if List.moves_with_cars(voice.kind):
				_drop(voice)


func set_away(away: bool) -> void:
	if away == _away:
		return
	_away = away
	_set_bus()
	# A short one would be stale by the time the app is back.
	if away:
		cut_short()
	for voice in _voices:
		voice.node.stream_paused = away


## The sounds' loudness in percent, which the bus stands at; at 0 the effects are off.
func set_volume(percent: int) -> void:
	if percent == _volume:
		return
	_volume = percent
	_set_bus()
	if percent == 0:
		for voice: Voice in _voices.duplicate():
			_drop(voice)


func sounding(kind: StringName) -> Array[AudioStreamPlayer]:
	var out: Array[AudioStreamPlayer] = []
	for voice in _voices:
		if voice.kind == kind:
			out.append(voice.node)
	return out


## While the voices are on the count's beeps are lower, and under a sentence everything else too (`talk_share` 0 to 1).
func under_voices(on: bool, talk_share: float) -> void:
	_voices_on = on
	_talk = talk_share


## What the music is to be turned by.
func duck_db() -> float:
	return DIP_DB * _dip


func step(delta_s: float) -> void:
	_files.collect()
	if _away:
		return
	_limit.pass_time(delta_s)
	var loud := false
	for voice in _voices:
		loud = loud or List.dips_music(voice.kind)
	_dip = 1.0 if loud else maxf(0.0, _dip - delta_s / DIP_BACK_S)
	# One that starts on the way is put at the end, and has its first picture in the next.
	var at := 0
	var count := _voices.size()
	while at < count:
		if _advance(_voices[at], delta_s):
			at += 1
		else:
			count -= 1


## False when its sound is over and it is let go.
func _advance(voice: Voice, delta_s: float) -> bool:
	voice.age_s += delta_s
	voice.share = clampf(voice.share + voice.change * delta_s, 0.0, 1.0)
	var length := voice.node.stream.get_length()
	var over := voice.kind != List.GRAVEL and voice.age_s >= length - SLACK
	if over or (voice.change < 0.0 and voice.share <= SLACK):
		_drop(voice)
		return false
	_show(voice)
	if voice.car != "" and voice.age_s >= length - TIRE_FADE_S:
		_cross(voice)
	return true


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
	if voice.car != "":
		_limit.tires_faded(voice.car)
	voice.car = ""
	voice.change = -1.0 / fade_s


func _drifting() -> int:
	var count := 0
	for voice in _voices:
		count += int(voice.car != "")
	return count


## Null where nothing starts: off, the app in the background (it would be heard late, on the way back), or the file is
## not there.
func _start(kind: StringName) -> Voice:
	if _volume == 0 or _away or (kind in List.SHORT and not _may_start_short(kind)):
		return null
	var paths := List.paths(kind)
	if not _bags.has(kind):
		_bags[kind] = Bag.new(paths.size(), _rng)
	var path := paths[_bags[kind].next()]
	var stream := _files.stream(path)
	if stream == null:
		return null
	var voice := Voice.new()
	voice.kind = kind
	voice.node = AudioStreamPlayer.new()
	voice.node.stream = stream
	voice.node.bus = BUS
	voice.level_db = List.level_db(kind, _crowded)
	add_child(voice.node)
	_show(voice)
	voice.node.play()
	_voices.append(voice)
	if kind in List.SHORT:
		_limit.took(kind)
	started.emit(kind, path)
	return voice


func _may_start_short(kind: StringName) -> bool:
	if _short_held:
		return false
	var of_kind := 0
	var in_all := 0
	for voice in _voices:
		of_kind += int(voice.kind == kind)
		in_all += int(voice.kind in List.SHORT)
	return _limit.allows(kind, of_kind, in_all, _crowded)


## The engine is told of a volume only when it is a new one.
func _show(voice: Voice) -> void:
	var db := voice.level_db + List.voices_db(voice.kind, _voices_on, _talk)
	var volume := voice.share * db_to_linear(db)
	if volume != voice.shown:
		voice.shown = volume
		voice.node.volume_linear = volume


func _drop(voice: Voice) -> void:
	_voices.erase(voice)
	free_voice(voice.node)


func _set_bus() -> void:
	var bus := bus_of(BUS)
	AudioServer.set_bus_volume_linear(bus, _volume / 100.0)
	AudioServer.set_bus_mute(bus, _away)
