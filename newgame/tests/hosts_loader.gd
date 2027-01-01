## The hosts' recordings made up: tones of the length a test gives each line, 1 s where it gives none.
extends "res://tests/fake_music_loader.gd"

## By slug, in seconds.
var lengths: Dictionary[String, float] = {}


func take(path: String) -> AudioStream:
	var tone := super(path) as AudioStreamWAV
	var slug := path.get_file().get_basename().rsplit("-", true, 1)[0]
	var data := PackedByteArray()
	data.resize(roundi(lengths.get(slug, 1.0) * RATE_HZ) * 2)
	tone.data = data
	return tone
