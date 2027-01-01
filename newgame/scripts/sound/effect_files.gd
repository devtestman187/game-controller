## The sound effects' files: asked for ahead on a thread, taken as they come, and a file that cannot be read is left out.
extends RefCounted

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const AskAhead := preload("res://scripts/sound/ask_ahead.gd")

var loader := MusicLoader.new()

var _streams: Dictionary[String, AudioStream] = {}
var _waiting: Array[String] = []
var _ahead: AskAhead


func _init() -> void:
	_ahead = AskAhead.new(_start)


## Asks for every file, a few a picture; collect(), once a picture, goes on and takes them as they come.
func ask() -> void:
	var wanted: Array[String] = []
	for kind: StringName in List.FILES:
		for path in List.paths(kind):
			if not _streams.has(path) and not _waiting.has(path):
				wanted.append(path)
	_ahead.add(wanted)


func _start(path: String) -> void:
	_waiting.append(path)
	loader.start(path)


func collect() -> void:
	_ahead.next_picture()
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
