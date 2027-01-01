## The sound effects' files: asked for ahead on a thread, taken as they come, and a file that cannot be read is left out.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const List := preload("res://scripts/sound/effects_list.gd")

var loader := MusicLoader.new()

var _streams: Dictionary[String, AudioStream] = {}
var _waiting: Array[String] = []


## Asks for every file; collect() takes them as they come.
func ask() -> void:
	for kind: StringName in List.FILES:
		for path in List.paths(kind):
			if not _streams.has(path) and not _waiting.has(path):
				_waiting.append(path)
				loader.start(path)


func collect() -> void:
	for path: String in _waiting.duplicate():
		var state := loader.state(path)
		if state == MusicLoader.State.LOADING:
			continue
		_waiting.erase(path)
		if state == MusicLoader.State.FAILED:
			push_warning("cannot load the sound " + path)
			continue
		var taken := loader.take(path)
		if path.get_file().begins_with(String(List.GRAVEL)):
			loop_whole(taken)
		_streams[path] = taken


## Null while the file is not there.
func stream(path: String) -> AudioStream:
	return _streams.get(path)


## The whole of it, on and on.
static func loop_whole(stream_to_loop: AudioStream) -> void:
	var ogg := stream_to_loop as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
	var wave := stream_to_loop as AudioStreamWAV
	if wave != null:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = roundi(wave.get_length() * wave.mix_rate)
