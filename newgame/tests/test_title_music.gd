## The title has its piece from its first picture on, and the party's page goes on with the very same player.
extends "res://tests/title_front_case.gd"

const TitleMusic := preload("res://scripts/title/title_music.gd")
const MusicGate := preload("res://scripts/party/screens/music_gate.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const MusicPlayer := preload("res://scripts/sound/music_player.gd")
const Choices := preload("res://scripts/sound/music_choices.gd")

## Every loader made, the title's first.
var loaders: Array[LongTones] = []


## Tones of a minute, so that a position only goes up while the test looks.
class LongTones extends "res://tests/fake_music_loader.gd":
	func take(path: String) -> AudioStream:
		var tone := super(path) as AudioStreamWAV
		var data := PackedByteArray()
		data.resize(RATE_HZ * 2 * 60)
		tone.data = data
		return tone


func _init() -> void:
	super()
	NetMusicList.default_folder = "res://assets/music"
	var make := func() -> MusicLoader:
		loaders.append(LongTones.new())
		return loaders.back()
	TitleMusic.default_loader = make
	MusicGate.default_loader = make


func unmount() -> void:
	super()
	Choices.current().volume = Choices.FIRST_VOLUME
	TitleMusic.default_loader = func() -> MusicLoader: return MusicLoader.new()
	MusicGate.default_loader = func() -> MusicLoader: return MusicLoader.new()


func test_the_piece_is_wanted_within_half_a_second_of_the_title_and_not_before() -> void:
	TitleFront.make_world = func() -> TitleWorld:
		world = MadeWorld.new()
		return world
	TitleFront.make_reader = func() -> CodeAhead: return held
	TitleFront.make_title = func() -> Title: return MadeTitle.new()
	TitleFront.default_kind = func() -> TitleFront.Kind: return TitleFront.Kind.PHONE
	var page := start()
	var early := 0
	while page.front == null or page.front.get("reader") == null:
		early += _players(page).size()
		await tree.process_frame
	eq(early, 0, "no player under the loading faces")
	var stood := Time.get_ticks_msec()
	await until(func() -> bool: return not _asked().is_empty())
	var after := Time.get_ticks_msec() - stood
	check(after <= 500, "wanted %d ms after the title stood" % after)
	eq(_asked(), ["res://assets/music/dance-c.ogg"] as Array[String], "the pages' piece")
	await settle()
	eq(_playing(page), 1, "one voice")


func test_the_party_page_goes_on_with_the_same_player_and_voice() -> void:
	var page := await _titled(TitleFront.Kind.PHONE)
	if page == null:
		return
	var player := _players(page)[0]
	var voice := player.get_child(0) as AudioStreamPlayer
	await until(func() -> bool: return voice.get_playback_position() > 0.0)
	var at := voice.get_playback_position()
	var level := _level()
	await _hand_over(page)
	eq(_players(page), [player] as Array[MusicPlayer], "one player, the title's")
	eq(_gate().player, player, "the gate has it")
	eq(player.get_children(), [voice] as Array[Node], "the same voice, alone")
	check(voice.playing and not voice.stream_paused, "still playing")
	check(at > 0.0 and voice.get_playback_position() >= at, "from %s to %s" % [at, voice.get_playback_position()])
	eq(_asked().size(), 1, "no second start")
	check(is_equal_approx(level, 0.6) and is_equal_approx(_level(), 0.6), "loudness %s, then %s" % [level, _level()])


func test_loudness_off_stays_silent() -> void:
	Choices.current().volume = 0
	var page := await _titled(TitleFront.Kind.PHONE, false)
	if page == null:
		return
	for i in 6:
		await tree.process_frame
	eq(_players(page).size(), 1, "the player is there")
	eq(_asked(), [] as Array[String], "nothing read")
	await _hand_over(page)
	eq(_asked(), [] as Array[String], "nothing read by the party's page")
	eq(_playing(page), 0, "no voice")


func test_away_during_the_show_stops_it_and_back_goes_on() -> void:
	var page := await _titled(TitleFront.Kind.PHONE)
	if page == null:
		return
	var voice := _players(page)[0].get_child(0) as AudioStreamPlayer
	page.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(voice.stream_paused and _muted(), "away: paused and muted")
	page.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not voice.stream_paused and voice.playing and not _muted(), "back: it goes on")


func test_a_player_made_while_the_app_is_away_is_silent() -> void:
	TitleFront.make_world = func() -> TitleWorld:
		world = MadeWorld.new()
		return world
	TitleFront.make_reader = func() -> CodeAhead: return held
	TitleFront.make_title = func() -> Title: return MadeTitle.new()
	TitleFront.default_kind = func() -> TitleFront.Kind: return TitleFront.Kind.PHONE
	var page := start()
	await until(func() -> bool: return page.front != null)
	page.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await until(func() -> bool: return _playing(page) == 1)
	check(_muted(), "muted")
	page.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not _muted(), "and heard once back")


func test_a_tv_takes_the_same_player_to_the_lobby() -> void:
	var page := await _titled(TitleFront.Kind.TV)
	if page == null:
		return
	var player := _players(page)[0]
	world.over = true
	await _hand_over(page)
	eq(_players(page), [player] as Array[MusicPlayer], "one player")
	await until(func() -> bool: return player.playing_path().ends_with("calm-1.ogg") and _playing(page) == 1)
	eq(player.playing_path().get_file(), "calm-1.ogg", "the lobby's piece, faded over by the same player")
	eq(_playing(page), 1, "one voice")


func test_test_pages_chosen_on_the_title_stops_it() -> void:
	var page := await _titled(TitleFront.Kind.PHONE)
	if page == null:
		return
	button(page, "TestPages").pressed.emit()
	let_in()
	await until(func() -> bool: return page.front == null)
	await settle()
	eq(_players(page).size(), 0, "no player on the test pages")
	page.go_back()
	await until(func() -> bool: return _playing(page) == 1)
	eq(_players(page).size(), 1, "back on the title: one player")
	eq(_playing(page), 1, "one voice")


func test_leaving_the_party_page_lets_the_player_go() -> void:
	var page := await _titled(TitleFront.Kind.PHONE)
	if page == null:
		return
	await _hand_over(page)
	page.close()
	await settle()
	eq(_players(page).size(), 0, "no player left")


## The title with its player made, playing its voice unless `heard` is false.
func _titled(kind: TitleFront.Kind, heard := true) -> Start:
	var page := await app(kind)
	await until(func() -> bool: return _playing(page) == 1 if heard else not _players(page).is_empty())
	check(not _players(page).is_empty(), "the title has a player")
	if _players(page).is_empty():
		return null
	return page


## The code comes in and a calm picture lets the party's page take over.
func _hand_over(page: Start) -> void:
	world.calm = true
	let_in()
	await until(func() -> bool: return page.front == null)
	await until(func() -> bool: return page.get_node_or_null("UnderPaper") == null)
	for i in 4:
		await tree.process_frame


func _gate() -> MusicGate:
	return parties[0].find_child("MusicGate", false, false) as MusicGate


## Every music player of the app, wherever it hangs.
func _players(page: Start) -> Array[MusicPlayer]:
	var out: Array[MusicPlayer] = []
	var left: Array[Node] = [page]
	while not left.is_empty():
		var node: Node = left.pop_back()
		left.append_array(node.get_children(true))
		if node is MusicPlayer and not node.is_queued_for_deletion():
			out.append(node as MusicPlayer)
	return out


func _playing(page: Start) -> int:
	var count := 0
	for player in _players(page):
		for voice: Node in player.get_children():
			count += int((voice as AudioStreamPlayer).playing and not voice.is_queued_for_deletion())
	return count


## What the title's and the gate's loaders were asked for, in order.
func _asked() -> Array[String]:
	var out: Array[String] = []
	for loader in loaders:
		out.append_array(loader.asked)
	return out


func _level() -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music"))


func _muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index("Music"))
