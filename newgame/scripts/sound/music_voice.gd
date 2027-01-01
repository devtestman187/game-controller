## One piece as it plays, looping, with its busier version's drum layer beside it where it has one: the two start
## together and stay together sample by sample, the layer unheard until asked for. It comes in, and goes, on a beat.
extends AudioStreamPlayer

const MusicList := preload("res://scripts/sound/music_list.gd")

## The layer's level while unheard, the lowest the engine's mix of two takes.
const SILENT_DB := -60.0
## This long before a beat the change is made, so that it is in the mix as the beat's drum begins.
const LEAD_S := 0.05

## The piece's path, and where in it this voice was started, in seconds.
var path := ""
var from_s := 0.0
## Whether the busier version is heard.
var _busy := false
var _layer: MusicList.Layer


## `drums` and `layer` are null for a piece without a busier version.
func _init(piece: AudioStream, loop_at_s: float, drums: AudioStream = null, layer: MusicList.Layer = null) -> void:
	_loop(piece, loop_at_s)
	stream = piece
	if drums == null or layer == null:
		return
	_layer = layer
	_loop(drums, loop_at_s)
	var both := AudioStreamSynchronized.new()
	both.stream_count = 2
	both.set_sync_stream(0, piece)
	both.set_sync_stream(1, drums)
	both.set_sync_stream_volume(1, SILENT_DB)
	stream = both


## Call every step with where the piece stands: `wanted` takes effect on the next beat.
func hear_busy(wanted: bool, at_s: float) -> void:
	if wanted == _busy or _layer == null or _layer.to_next_beat_s(at_s) > LEAD_S:
		return
	_busy = wanted
	var both: AudioStreamSynchronized = stream
	both.set_sync_stream_volume(0, _layer.tune_db if _busy else 0.0)
	both.set_sync_stream_volume(1, 0.0 if _busy else SILENT_DB)


static func _loop(piece: AudioStream, loop_at_s: float) -> void:
	var ogg := piece as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
		ogg.loop_offset = loop_at_s
	var wave := piece as AudioStreamWAV
	if wave != null:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_begin = roundi(loop_at_s * wave.mix_rate)
		wave.loop_end = roundi(wave.get_length() * wave.mix_rate)
