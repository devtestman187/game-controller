## The sound effects' files: asked for ahead on a thread, taken as they come, and a file that cannot be read is left out.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const SoundFiles := preload("res://scripts/sound/sound_files.gd")

var loader: MusicLoader:
	get:
		return _files.loader
	set(value):
		_files.loader = value

var _files := SoundFiles.new(_keep)
var _streams: Dictionary[String, AudioStream] = {}


## Asks for every file, a few a picture; collect(), once a picture, goes on and takes them as they come.
func ask() -> void:
	var wanted: Array[String] = []
	for kind: StringName in List.FILES:
		for path in List.paths(kind):
			if not _streams.has(path) and not _files.is_coming(path):
				wanted.append(path)
	_files.ask(wanted)


func collect() -> void:
	_files.next_picture()


## Null while the file is not there.
func stream(path: String) -> AudioStream:
	return _streams.get(path)


func _keep(path: String, taken: AudioStream) -> void:
	if path in List.paths(List.GRAVEL):
		loop_from(taken, 0.0)
	_streams[path] = taken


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
