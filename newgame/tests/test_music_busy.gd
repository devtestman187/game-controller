## The busier version in a puzzle's last 10 seconds: the drum layer plays with its piece from the start, unheard, comes
## in on the next beat with the piece turned down to keep the loudness, and is gone with the next puzzle.
extends "res://tests/music_case.gd"

const Player := preload("res://scripts/sound/music_player.gd")
const Match := preload("res://scripts/shape/shape_match.gd")

## The piece's beats as in PIECES: every 0.5 s from 0, turned down by 1.5 dB under the layer.
const TUNE_DB := -1.5
## The search for a match runs on a worker thread.
const MOST_WAITS := 400
## Beats every 0.5 s from 1 s, every 0.4 s from 3.2 s.
const TWO_RUNS := """[
 {"file": "a.ogg", "busy": {"file": "a-drums.ogg", "tune_db": -1.5, "beats": [[1.0, 0.5], [3.2, 0.4]]}},
 {"file": "b.ogg"}
]"""

var _player: Player
var _loader: FakeLoader
## Where the fake position says the front voice stands, in seconds.
var _at_s := 0.2


func unmount() -> void:
	super()
	_player = null


## Beat i of a section stands at its start + i beats, and the next section starts the count anew.
func test_the_next_beat_counts_from_each_section_s_start() -> void:
	var list := MusicList.from_text(TWO_RUNS, "res://x")
	var layer := list.by_file("a.ogg").layer
	check(layer != null, "a layer")
	check(list.by_file("b.ogg").layer == null, "none without")
	if layer == null:
		return
	eq([layer.file, layer.tune_db], ["a-drums.ogg", -1.5], "what is read")
	# 1.0 - 0.2; on a beat; 1.5 - 1.2; 3.2 (the next section) - 3.05; 3.6 - 3.3.
	var wanted: Dictionary = {0.2: 0.8, 1.0: 0.0, 1.2: 0.3, 3.05: 0.15, 3.3: 0.3}
	for at: float in wanted:
		var got := layer.to_next_beat_s(at)
		check(absf(got - wanted[at]) < 0.001, "at %f: got %f, want %f" % [at, got, wanted[at]])


func test_the_layer_plays_with_its_piece_unheard_and_loops_with_it() -> void:
	await _play_with_layer()
	var both := _sync()
	if both == null:
		return
	eq(both.stream_count, 2, "piece and layer")
	eq([both.get_sync_stream_volume(0), both.get_sync_stream_volume(1)], [0.0, -60.0], "unheard")
	for i in 2:
		var tone := both.get_sync_stream(i) as AudioStreamWAV
		eq([tone.loop_mode, tone.loop_begin, tone.loop_end], [AudioStreamWAV.LOOP_FORWARD, 2000, 8000], "loop %d" % i)
	eq(_loader.asked, ["tone_a", "tone_a_drums"] as Array[String], "both are loaded")


## The next beat is at 0.5 s: at 0.2 it is 0.3 s off, at 0.47 only 0.03 s.
func test_busy_comes_in_and_goes_on_the_next_beat() -> void:
	await _play_with_layer()
	var both := _sync()
	if both == null:
		return
	_player.set_busy(true)
	_pass(0.2)
	eq(both.get_sync_stream_volume(1), -60.0, "not between beats")
	_at_s = 0.47
	_pass(0.1)
	eq([both.get_sync_stream_volume(0), both.get_sync_stream_volume(1)], [TUNE_DB, 0.0], "on the beat")
	_at_s = 0.7
	_player.set_busy(false)
	_pass(0.1)
	eq(both.get_sync_stream_volume(1), 0.0, "goes on to the beat")
	_at_s = 0.97
	_pass(0.1)
	eq([both.get_sync_stream_volume(0), both.get_sync_stream_volume(1)], [0.0, -60.0], "back to normal")


## The piece itself is there at once; only its layer is still on its way.
func test_the_piece_waits_until_its_layer_is_loaded() -> void:
	await _make_player()
	_loader.held = ["tone_a_drums"]
	_player.want("tone_a", 0.25, "tone_a_drums", _layer())
	_pass(1.0)
	eq(_player.playing_path(), "", "still loading")
	_loader.held.clear()
	_pass(0.1)
	eq(_player.playing_path(), "tone_a", "then it plays")


## A request the thread was given is always collected, the layer's too.
func test_a_piece_no_longer_wanted_takes_its_layer_with_it() -> void:
	await _make_player()
	_loader.holding = true
	_player.want("tone_a", 0.25, "tone_a_drums", _layer())
	_pass(0.1)
	_player.want("tone_b")
	_pass(0.1)
	_loader.holding = false
	_pass(0.1)
	check(_loader.taken.has("tone_a") and _loader.taken.has("tone_a_drums"), "collected: %s" % [_loader.taken])
	eq(_player.playing_path(), "tone_b", "the other one plays")


func test_the_last_10_seconds_are_busy() -> void:
	eq([MusicGate.is_last_seconds(10.01), MusicGate.is_last_seconds(10.0), MusicGate.is_last_seconds(0.0)],
			[false, true, true], "10 s and less")


func test_a_shape_race_is_busy_in_its_last_seconds_and_in_a_pause() -> void:
	await _to_shape_race()
	_gate().player.position_of = func(_voice: AudioStreamPlayer) -> float: return 0.47
	var game: Match = page.host.party_host.shape.game_match
	game.time_left_s = 30.0
	await _pictures(2)
	eq(_layer_db(), -60.0, "30 s left")
	game.time_left_s = 9.0
	await _pictures(2)
	eq(_layer_db(), 0.0, "9 s left")
	if not await _paused_by(Party.SCREEN):
		return
	eq(_layer_db(), 0.0, "a pause keeps its place")
	# A piece picked in the pause plays busier as well, from its next beat.
	await _tap("music_shape_plus")
	await _pictures(2)
	eq(await _plays(), "shape-2.ogg", "the other piece")
	eq(_layer_db(), 0.0, "busier too")


## The next puzzle has its whole time again.
func test_the_next_puzzle_is_back_to_normal() -> void:
	await _to_shape_race()
	_gate().player.position_of = func(_voice: AudioStreamPlayer) -> float: return 0.47
	var game: Match = page.host.party_host.shape.game_match
	game.time_left_s = 9.0
	await _pictures(2)
	eq(_layer_db(), 0.0, "busy")
	game.time_left_s = game.limit_s
	await _pictures(2)
	eq(_layer_db(), -60.0, "normal again")


func _to_shape_race() -> void:
	await _to_card()
	_party().kinds = [Result.Game.SHAPE_RACE] as Array[int]
	await _to_phase(Party.Phase.GAME)
	for i in MOST_WAITS:
		if page.host.party_host.shape.game_match != null:
			break
		# wait: a worker makes the match; the loop ends as soon as it is there.
		OS.delay_msec(5)
		page.host.picture(FRAME_MS)
	check(page.host.party_host.shape.game_match != null, "the match is there")
	await _pictures(1)


## The layer's loudness on the newest voice; NAN where it has no layer.
func _layer_db() -> float:
	var both := _sync(_gate().player)
	return NAN if both == null else both.get_sync_stream_volume(1)


func _sync(player: Player = null) -> AudioStreamSynchronized:
	var from: Player = _player if player == null else player
	var voice: AudioStreamPlayer = null
	for child: Node in from.get_children():
		if child is AudioStreamPlayer and not child.is_queued_for_deletion():
			voice = child
	var both := null if voice == null else voice.stream as AudioStreamSynchronized
	check(both != null, "a piece with its layer plays")
	return both


func _make_player() -> void:
	_player = Player.new()
	_loader = FakeLoader.new()
	_player.loader = _loader
	_player.position_of = func(_voice: AudioStreamPlayer) -> float: return _at_s
	_at_s = 0.2
	await mount(_player, Vector2i(100, 100))
	_player.set_process(false)
	_player.set_volume(60)


func _play_with_layer() -> void:
	await _make_player()
	_player.want("tone_a", 0.25, "tone_a_drums", _layer())
	_pass(1.0)


static func _layer() -> MusicList.Layer:
	var layer := MusicList.Layer.new()
	layer.tune_db = TUNE_DB
	layer.beats = [Vector2(0.0, 0.5)] as Array[Vector2]
	return layer


## Steps the player, a tenth of a second at a time.
func _pass(seconds: float) -> void:
	for i in roundi(seconds * 10):
		_player.step(0.1)
