## An engine's loop as raw 16-bit samples, made once as it loads. Every time a loop comes in, it and its neighbor start
## in the middle: an Ogg file takes about 1.3 ms to find that spot, raw samples take none. All 48 are under 8 MB.
## Making one takes about 10 ms on the PC, so one of these does it on a worker thread; whoever makes one takes it.
extends RefCounted

## The files' own rate.
const RATE_HZ := 48000
## The mixer's resampler gives this many silent frames before the first of the file.
const LEAD_FRAMES := 2

var _made: AudioStream
var _task: int


func _init(stream: AudioStream) -> void:
	_task = WorkerThreadPool.add_task(func() -> void: _made = raw(stream))


## How long a loop is before it comes round again; a raw loop's data is one frame longer.
static func seconds(loop: AudioStream) -> float:
	var wave := loop as AudioStreamWAV
	return loop.get_length() if wave == null else float(wave.loop_end) / wave.mix_rate


func done() -> bool:
	return WorkerThreadPool.is_task_completed(_task)


## The loop, waited for if it is not done; to be asked for once.
func take() -> AudioStream:
	WorkerThreadPool.wait_for_task_completion(_task)
	return _made


## A loop from a file comes back as samples; one that is samples already stays.
static func raw(stream: AudioStream) -> AudioStream:
	var packed := stream as AudioStreamOggVorbis
	if packed == null:
		return stream
	packed.loop = true
	var playback := packed.instantiate_playback()
	var frames := roundi(packed.get_length() * RATE_HZ)
	playback.start()
	# At this rate scale, one frame out is one frame of the file.
	var mixed := playback.mix_audio(AudioServer.get_mix_rate() / RATE_HZ, frames + LEAD_FRAMES)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in frames:
		bytes.encode_s16(i * 2, roundi(clampf(mixed[i + LEAD_FRAMES].x, -1.0, 1.0) * 32767.0))
	# The mixer reads one frame past the loop's end at the seam: the first frame stands there once more, or it clicks.
	bytes.append_array(bytes.slice(0, 2))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = RATE_HZ
	out.data = bytes
	out.loop_mode = AudioStreamWAV.LOOP_FORWARD
	out.loop_end = frames
	return out
