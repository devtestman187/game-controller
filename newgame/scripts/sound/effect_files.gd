## The sound effects' files: asked for ahead on a thread, taken as they come, and a file that cannot be read is left out.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const SoundFiles := preload("res://scripts/sound/sound_files.gd")
const RawSound := preload("res://scripts/sound/engine_loop.gd")

var loader: MusicLoader:
	get:
		return _files.loader
	set(value):
		_files.loader = value

var _files := SoundFiles.new(_keep)
var _streams: Dictionary[String, AudioStream] = {}
## By path, the files being made into raw samples: an Ogg file's decoder is set up anew at each start, which takes 0.45 ms
## on the PC and many times that on a TV, and a race of four starts three sounds a second.
var _making: Dictionary[String, RawSound] = {}


## Asks for every file, a few a picture; collect(), once a picture, goes on and takes them as they come.
func ask() -> void:
	var wanted: Array[String] = []
	for kind: StringName in List.FILES:
		for path in List.paths(kind):
			if not _streams.has(path) and not _making.has(path) and not _files.is_coming(path):
				wanted.append(path)
	_files.ask(wanted)


func collect() -> void:
	_take_made()
	_files.next_picture()


## Null while the file is not there.
func stream(path: String) -> AudioStream:
	return _streams.get(path)


## How many files are being made into raw samples.
func making() -> int:
	return _making.size()


## The player goes: waits for what is being made.
func finish() -> void:
	for path: String in _making:
		_streams[path] = _making[path].take()
	_making.clear()


# A file that can start while cars drive is turned into raw samples beside the pictures.
func _keep(path: String, taken: AudioStream) -> void:
	var goes_round := path in List.paths(List.GRAVEL)
	if taken is AudioStreamOggVorbis and List.starts_while_driving(path):
		_making[path] = RawSound.new(taken, goes_round)
		return
	if goes_round:
		loop_from(taken, 0.0)
	_streams[path] = taken


func _take_made() -> void:
	if _making.is_empty():
		return
	for path: String in _making.keys():
		if _making[path].done():
			_streams[path] = _making[path].take()
			_making.erase(path)


## On and on: the whole of it, then from `at_s` to its end.
static func loop_from(stream_to_loop: AudioStream, at_s: float) -> void:
	var ogg := stream_to_loop as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
		ogg.loop_offset = at_s
	var wave := stream_to_loop as AudioStreamWAV
	if wave != null:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_begin = roundi(at_s * wave.mix_rate)
		wave.loop_end = roundi(wave.get_length() * wave.mix_rate)
