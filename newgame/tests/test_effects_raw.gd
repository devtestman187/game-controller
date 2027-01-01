## A race's effects start from raw samples: an Ogg file's decoder is set up anew at every start, 0.45 ms on the
## PC and about three times a second in a race of four. They must sound as the files do, and the long crowds stay packed.
extends "res://tests/case.gd"

const Player := preload("res://scripts/sound/effects_player.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")

## What starts while cars drive.
const DRIVING: Array[StringName] = [&"bump", &"hedge", &"takeoff", &"landing", &"boost", &"bolt", &"count", &"go",
	&"tire", &"gravel"]
## A sample of 16 bits is this close to the decoder's own, and a bit for rounding.
const NEAR := 2.0 / 32767.0
const MIXED_FRAMES := 4000
const MOST_PICTURES := 900


## Gives the game's own files, loaded at once.
class FileLoader extends MusicLoader:
	func start(_path: String) -> void:
		pass

	func state(_path: String) -> State:
		return State.READY

	func take(path: String) -> AudioStream:
		return load(path)


func _player() -> Player:
	var out := Player.new()
	out.loader = FileLoader.new()
	tree.root.add_child(out)
	out.set_process(false)
	out.set_volume(60)
	out.load_ahead()
	return out


# Every kind's first file, once nothing is being made any more.
func _ready_streams(player: Player) -> Dictionary[StringName, AudioStream]:
	var out: Dictionary[StringName, AudioStream] = {}
	for picture in MOST_PICTURES:
		player.step(0.0)
		for kind: StringName in List.FILES:
			var stream := player._files.stream(List.paths(kind)[0])
			if stream != null:
				out[kind] = stream
		if out.size() == List.FILES.size():
			break
		await tree.process_frame
	return out


func test_what_sounds_while_cars_drive_is_raw_and_the_long_ones_stay_packed() -> void:
	var player := _player()
	var streams := await _ready_streams(player)
	for kind: StringName in List.FILES:
		var stream: AudioStream = streams.get(kind)
		eq(stream is AudioStreamWAV, kind in DRIVING, "%s is raw (%s)" % [kind, stream])
	check(player.play(&"bolt"), "a bolt starts")
	eq(player.sounding(&"bolt")[0].stream is AudioStreamWAV, true, "and sounds from raw samples")
	player.free()


# The file's own decoder says what is to be heard.
func test_a_raw_sound_is_the_file_s_to_the_last_bit() -> void:
	var player := _player()
	var streams := await _ready_streams(player)
	for kind in DRIVING:
		var file := (load(List.paths(kind)[0]) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		file.loop = false
		check(absf(streams[kind].get_length() - file.get_length()) < 0.001, "%s is as long" % kind)
		var want := _mixed(file)
		var got := _mixed(streams[kind])
		var off := 0.0
		var loud := 0.0
		for i in want.size():
			off = maxf(off, maxf(absf(want[i].x - got[i].x), absf(want[i].y - got[i].y)))
			loud = maxf(loud, absf(want[i].x))
		check(loud > 0.005, "%s is heard: %f" % [kind, loud])
		check(off <= NEAR, "%s: off by %f" % [kind, off])
	player.free()


func test_gravel_goes_round_and_the_others_end() -> void:
	var player := _player()
	var streams := await _ready_streams(player)
	for kind in DRIVING:
		var wave := streams[kind] as AudioStreamWAV
		check(wave != null, "%s is raw" % kind)
		if wave != null:
			eq(wave.loop_mode == AudioStreamWAV.LOOP_FORWARD, kind == &"gravel", "%s goes round" % kind)
	player.free()


# The files are made beside the pictures; whoever leaves the tree waits for the ones in the making.
func test_nothing_is_left_in_the_making_when_the_player_goes() -> void:
	var player := _player()
	for picture in 3:
		player.step(0.0)
	tree.root.remove_child(player)
	eq(player.making(), 0, "in the making")
	player.free()


func _mixed(stream: AudioStream) -> PackedVector2Array:
	var playback := stream.instantiate_playback() as AudioStreamPlaybackResampled
	playback.start()
	return playback.mix_audio(1.0, MIXED_FRAMES)
