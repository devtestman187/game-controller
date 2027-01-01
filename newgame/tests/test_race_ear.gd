## What the two sound gates hear of the hosted race: the same at its results whichever game comes next, and each of the
## host's pictures once.
extends "res://tests/music_case.gd"

const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const RaceSounds := preload("res://scripts/party/screens/race_sounds_gate.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const HostsRally := preload("res://scripts/party/screens/hosts_rally.gd")
const OnScreen := preload("res://scripts/party/game_on_screen.gd")
const RUNNING_PICTURES := 20


class CountedSounds extends RaceSounds:
	var pictures := 0

	func picture(session: RaceSession, for_one: bool, resume_left_ms: int) -> void:
		pictures += 1
		super(session, for_one, resume_left_ms)


class CountedTalk extends HostsRally:
	var pictures := 0

	func picture(session: RaceSession, resume_left_ms: int) -> void:
		pictures += 1
		super(session, resume_left_ms)


func _init() -> void:
	super()
	EffectsGate.default_loader = func() -> MusicLoader: return FakeLoader.new()


func _effects() -> EffectsGate:
	return _gate().effects


## A Rally of two people with `next` to follow, a bolt sounding as its result comes.
func _rally_over(next: Result.Game) -> void:
	players = 2
	await _to_card()
	_party().kinds = [Result.Game.RALLY, next] as Array[int]
	await _to_phase(Party.Phase.GAME)
	await _to_driving()
	_effects().player.step(2.0)
	check(_effects().player.play(&"bolt"), "a bolt sounds")
	var result := Result.new()
	result.kind = Result.Game.RALLY
	result.places = [1, 2] as Array[int]
	check(_party().game_done(result), "the game is taken")
	await _pictures(2)
	eq([_party().phase, _party().kind()], [Party.Phase.RESULTS, next], "at the results, the next game counted")


## Two people on one screen: bolts start once in 350 ms (test_effects_crowd.gd), so the second of two 340 ms apart is
## kept back. Without a crowd both sound.
func _check_race_still_heard() -> void:
	var player := _effects().player
	eq(player.sounding(&"bolt").size(), 1, "the bolt was not cut")
	player.cut_short()
	player.step(2.0)
	player.play(&"bolt")
	player.step(0.34)
	player.play(&"bolt")
	eq(player.sounding(&"bolt").size(), 1, "still a crowd's screen")


func test_a_rally_s_results_are_heard_with_a_rally_next() -> void:
	await _rally_over(Result.Game.RALLY)
	_check_race_still_heard()


func test_a_rally_s_results_are_heard_the_same_with_a_shape_race_next() -> void:
	await _rally_over(Result.Game.SHAPE_RACE)
	_check_race_still_heard()


func test_each_of_the_host_s_pictures_is_heard_once_by_each_gate() -> void:
	await _to_card()
	await _to_phase(Party.Phase.GAME)
	await _to_driving()
	# Put in by hand: the count of these calls is the rule.
	var sounds := CountedSounds.new(_effects().player)
	_effects()._race = sounds
	var talk := CountedTalk.new(_gate().hosts.talk)
	_gate().hosts._rally = talk
	page.host.set_process(true)
	# The first running picture after a stand may be heard twice.
	await tree.process_frame
	await tree.process_frame
	sounds.pictures = 0
	talk.pictures = 0
	for i in RUNNING_PICTURES:
		await tree.process_frame
	page.host.set_process(false)
	eq(_party().phase, Party.Phase.GAME, "still racing")
	eq([sounds.pictures, talk.pictures], [RUNNING_PICTURES, RUNNING_PICTURES], "effects, hosts")


## By the rule: the game's own kind while it is played, the last result's under the results, none elsewhere.
func test_the_game_on_the_screen() -> void:
	var party := Party.new([Result.Game.RALLY, Result.Game.SHAPE_RACE], RandomNumberGenerator.new())
	party.phase = Party.Phase.CARD
	eq(OnScreen.kind(party), OnScreen.NONE, "on the card")
	party.phase = Party.Phase.GAME
	eq(OnScreen.kind(party), Result.Game.RALLY, "in the first game")
	party.phase = Party.Phase.RESULTS
	party.games_played = 1
	eq(OnScreen.kind(party), OnScreen.NONE, "results without a result")
	party.last_result = Result.new()
	party.last_result.kind = Result.Game.RALLY
	eq(OnScreen.kind(party), Result.Game.RALLY, "its results, a Shape Race next")
	party.phase = Party.Phase.BOARD
	eq(OnScreen.kind(party), OnScreen.NONE, "on the board")
