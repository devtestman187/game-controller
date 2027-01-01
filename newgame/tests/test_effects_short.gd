## The player's short sounds of the race: their files and levels, how often one may start and how many at once, and what
## a pause, the background and the music at nothing do to them. The files are made tones of 1 s.
extends "res://tests/case.gd"

const Effects := preload("res://tests/test_effects.gd")
const Player := preload("res://scripts/sound/effects_player.gd")
const List := preload("res://scripts/sound/effects_list.gd")

const SHORT: Array[StringName] = [&"bump", &"hedge", &"takeoff", &"landing", &"boost", &"bolt", &"count", &"go"]


func _player() -> Player:
	var out := Player.new()
	out.loader = Effects.FakeLoader.new()
	tree.root.add_child(out)
	out.set_process(false)
	out.set_volume(60)
	out.load_ahead()
	out.step(0.0)
	return out


func _end(player: Player) -> void:
	tree.root.remove_child(player)
	player.free()


func _on(player: Player, kind: StringName) -> int:
	return player.sounding(kind).size()


# The brief's first levels, beside the music at 60%, which is where the bus stands.
func test_each_short_kind_has_its_level_and_leaves_the_music() -> void:
	var wanted: Dictionary[StringName, float] = {&"bump": -8.0, &"hedge": -10.0, &"takeoff": -12.0,
		&"landing": -10.0, &"boost": -10.0, &"bolt": -14.0, &"count": -10.0, &"go": -8.0}
	for kind in wanted:
		var player := _player()
		player.play(kind)
		var voices := player.sounding(kind)
		eq(voices.size(), 1, str(kind) + " plays")
		if not voices.is_empty():
			check(absf(voices[0].volume_db - wanted[kind]) < 0.01, "%s: %f dB" % [kind, voices[0].volume_db])
		player.step(0.1)
		eq(player.duck_db(), 0.0, str(kind) + " does not dip")
		_end(player)


# 2 bumps, 1 hedge, take-off and landing, 2 boosts, 2 bolts, 1 count and 1 go: 11, beside the 26 from before.
func test_the_files_are_there_and_credited() -> void:
	var player := _player()
	var asked := (player.loader as Effects.FakeLoader).asked
	eq(asked.size(), 37, "files asked for")
	for path: String in asked:
		check(ResourceLoader.exists(path), path)
	_end(player)
	var text := FileAccess.get_file_as_string("res://assets/sounds/CREDITS.md")
	for words: String in ["boost sound 2", "the bolts", "the take-off", "the count and the start",
			"The bumps, the hedge, the landing and boost sound 1"]:
		check(text.contains(words), "credits name " + words)


# The same kind at most once in 0.15 s on the whole screen.
func test_one_kind_starts_once_in_150_ms() -> void:
	var player := _player()
	player.play(&"bump")
	player.step(0.14)
	player.play(&"bump")
	eq(_on(player, &"bump"), 1, "after 0.14 s")
	player.step(0.02)
	player.play(&"bump")
	eq(_on(player, &"bump"), 2, "after 0.16 s")
	_end(player)


# Bolts lie close together: 0.08 s.
func test_bolts_start_once_in_80_ms() -> void:
	var player := _player()
	player.play(&"bolt")
	player.step(0.07)
	player.play(&"bolt")
	eq(_on(player, &"bolt"), 1, "after 0.07 s")
	player.step(0.02)
	player.play(&"bolt")
	eq(_on(player, &"bolt"), 2, "after 0.09 s")
	_end(player)


# The third is left out and does not come later: the tones last 1 s, so at 1.1 s the first two are over.
func test_two_voices_of_a_kind_at_most_and_none_is_queued() -> void:
	var player := _player()
	for i in 3:
		player.play(&"boost")
		player.step(0.2)
	eq(_on(player, &"boost"), 2, "three asked")
	# 1.3 s: the second, started at 0.2 s, ended at 1.2 s.
	player.step(0.7)
	eq(_on(player, &"boost"), 0, "both over, nothing waited")
	_end(player)


func test_six_short_sounds_at_most_and_a_crowd_is_not_one_of_them() -> void:
	var player := _player()
	player.play(&"crowd_finish")
	# 0.7 s in all, and 0.3 s between two of one kind.
	for kind: StringName in [&"bump", &"hedge", &"boost", &"bump", &"takeoff", &"boost", &"landing"]:
		player.play(kind)
		player.step(0.1)
	var all := 0
	for kind in SHORT:
		all += _on(player, kind)
	eq([all, _on(player, &"landing")], [6, 0], "seven asked")
	eq(_on(player, &"crowd_finish"), 1, "the crowd plays")
	_end(player)


func test_a_paused_party_stops_them_and_starts_none() -> void:
	var player := _player()
	player.play(&"landing")
	player.play(&"crowd_finish")
	player.pause_short(true)
	eq(_on(player, &"landing"), 0, "stopped")
	eq(_on(player, &"crowd_finish"), 1, "a crowd goes on as before")
	player.play(&"hedge")
	eq(_on(player, &"hedge"), 0, "none starts")
	player.pause_short(false)
	player.play(&"hedge")
	eq(_on(player, &"hedge"), 1, "again after it")
	_end(player)


# A count held for the race's resume is a race that stands, not a paused party: the count still sounds.
func test_a_race_that_stands_keeps_its_short_sounds() -> void:
	var player := _player()
	player.hold(true)
	player.play(&"count")
	player.hold(true)
	eq(_on(player, &"count"), 1, "the count")
	_end(player)


func test_the_background_silences_them_for_good() -> void:
	var player := _player()
	player.play(&"go")
	player.set_away(true)
	eq(_on(player, &"go"), 0, "stopped")
	player.play(&"bump")
	eq(_on(player, &"bump"), 0, "none starts away")
	player.set_away(false)
	eq(_on(player, &"go") + _on(player, &"bump"), 0, "nothing comes back")
	_end(player)


# As the system says it: the whole tree is told, and no node may take a child out of it while it is. The runner fails a
# test on any engine error.
func test_the_apps_way_to_the_background_lets_a_short_one_go() -> void:
	var player := _player()
	player.play(&"go")
	var node := player.sounding(&"go")[0]
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	eq(_on(player, &"go"), 0, "stopped")
	check(not node.playing, "silent at once")
	await tree.process_frame
	check(not is_instance_valid(node), "freed with the picture")
	tree.root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_end(player)


func test_sounds_at_nothing_have_none() -> void:
	var player := _player()
	player.set_volume(0)
	for kind in SHORT:
		player.play(kind)
		eq(_on(player, kind), 0, str(kind))
	_end(player)
