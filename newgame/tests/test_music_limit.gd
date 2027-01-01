## Nothing the game plays goes over -1 dB on the way out, however much sounds at once.
extends "res://tests/case.gd"

const Limit := preload("res://scripts/sound/master_limit.gd")
const MusicGate := preload("res://scripts/party/screens/music_gate.gd")

const RATE_HZ := 48000
const TONE_HZ := 440.0
## Three full-scale tones together: far over the top.
const TONES := 3
const LISTEN_MS := 400
## -1 dB as a factor: 10 to the power of -1/20.
const CEILING := 0.8913


func _tone() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE_HZ * 2)
	for i in RATE_HZ:
		data.encode_s16(i * 2, roundi(sin(TAU * TONE_HZ * i / RATE_HZ) * 32767.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = RATE_HZ
	out.data = data
	return out


func _limiters() -> int:
	var count := 0
	for i in AudioServer.get_bus_effect_count(0):
		count += int(AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter)
	return count


func test_a_mix_far_over_the_top_comes_out_at_most_at_minus_1_db() -> void:
	var gate := MusicGate.new(null)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0, capture)
	var players: Array[AudioStreamPlayer] = []
	for i in TONES:
		var player := AudioStreamPlayer.new()
		player.stream = _tone()
		tree.root.add_child(player)
		player.play()
		players.append(player)
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < LISTEN_MS:
		await tree.process_frame
	var heard := capture.get_buffer(capture.get_frames_available())
	var top := 0.0
	for frame in heard:
		top = maxf(top, maxf(absf(frame.x), absf(frame.y)))
	check(top > 0.5 and top <= CEILING, "the loudest sample: %.3f of %d" % [top, heard.size()])
	for player in players:
		player.stop()
		tree.root.remove_child(player)
		player.free()
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	gate.free()


func test_the_limiter_is_put_on_once() -> void:
	Limit.ensure()
	Limit.ensure()
	eq(_limiters(), 1, "limiters on the master bus")
