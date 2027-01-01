## Stands in for music_loader.gd: every piece is a short tone made here, and the test says when it has loaded.
extends "res://scripts/sound/music_loader.gd"

const RATE_HZ := 8000
## One second of 16-bit mono samples.
const TONE_BYTES := RATE_HZ * 2

## The paths asked for, in order, and the ones taken.
var asked: Array[String] = []
var taken: Array[String] = []
## While true every piece is still loading.
var holding := false
## The paths still loading while all others are there.
var held: Array[String] = []
## Paths that fail to load.
var broken: Array[String] = []


func start(path: String) -> void:
	asked.append(path)


func state(path: String) -> State:
	if holding or held.has(path):
		return State.LOADING
	return State.FAILED if broken.has(path) else State.READY


func take(path: String) -> AudioStream:
	taken.append(path)
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = RATE_HZ
	var data := PackedByteArray()
	data.resize(TONE_BYTES)
	tone.data = data
	return tone
