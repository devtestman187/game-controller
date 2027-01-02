## When which sound effect plays: it reads the party, its games and the points pages every picture and tells the
## player. It only reads, so a race is the same with and without it. A device that joined somebody, and one whose
## sounds are off, plays none.
extends Node

const Player := preload("res://scripts/sound/effects_player.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Told := preload("res://scripts/party/party_told.gd")
const PointsGate := preload("res://scripts/party/screens/points_gate.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const RaceSounds := preload("res://scripts/party/screens/race_sounds_gate.gd")
const RaceEar := preload("res://scripts/party/screens/race_ear.gd")
const RaceEngines := preload("res://scripts/party/screens/race_engines.gd")
const Engines := preload("res://scripts/sound/engine_sounds.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RocketEar := preload("res://scripts/party/screens/rocket_ear.gd")
const ShapeEnd := preload("res://scripts/party/screens/shape_page_end.gd")

## How long a moment's sound takes to go once its page is left.
const MOMENT_FADE_S := 0.3
## The sounds that belong to what is on the screen.
const MOMENTS: Array[StringName] = [List.FINISH, List.FIREWORK, List.CRACKLE,
	List.RAIN, List.FINALE, List.TROPHY, List.CROWN]

## Tests replace it, so that none reads the sound files.
static var default_loader: Callable = func() -> MusicLoader: return MusicLoader.new()

var player := Player.new()
var engines := Engines.new()

var _loading := false
## The loudness last followed, -1 before the first picture, and whether its sample is still to sound.
var _loudness := -1
var _sample_due := false
var _race := RaceSounds.new(player)
var _ear := RaceEar.new(_race.hear, _hear_race)
var _race_engines := RaceEngines.new(engines)
var _rockets := RocketEar.new(player.play)
## The host whose podium's sky is heard.
var _sky_host: HostPage
## Whether this screen plays anything of the party.
var _listening := false
var _finger := false
## The part of the party on the screen: its phase, a game's results counting as the game.
var _scene := Party.Phase.LOBBY
## What has had its sound: a Shape Race's match, a Rally's result, a moment's result and a party's end.
var _cheered_match: Match
var _cheered_result: Result
## The race that had an ending: its fireworks are the ending's, heard or not, and none follows at the results.
var _ended_race: RaceSession
var _prized: Result
var _ending: Party
var _crowned := false


func _init() -> void:
	name = "EffectsGate"
	player.loader = default_loader.call()
	add_child(player)
	engines.loader = default_loader.call()
	add_child(engines)


## Call every picture. `joined`: this device is somebody else's controller. `finger`: this screen can be touched.
## `volume`: the sounds', in percent. The files are asked for with the first party or the first new loudness, never
## while the title comes up. `pages`: where the moment after a game and the party's end are on the screen.
func follow(host: HostPage, joined: bool, finger: bool, volume: int, pages: PointsGate = null) -> void:
	player.set_volume(0 if joined else volume)
	engines.set_volume(0 if joined else volume)
	var party: Party = null
	if host != null and host.party_host != null:
		party = host.party_host.party
	var was_listening := _listening
	_listening = not joined and party != null
	# Once, as the party is left: Settings' sample on the title goes on.
	if was_listening and not _listening:
		_race.leave()
		player.stop_all()
		player.pause_short(false)
		_race_engines.stop_all()
		_cheered_match = null
		_ended_race = null
		_rockets.forget()
	_sample(joined, volume)
	if not _listening:
		return
	if volume > 0 and not _loading:
		# The engines of who is here come first. A big screen's party starts empty, but all are asked for within its
		# first half second, before anybody can join.
		var animals: Array[String] = []
		for one in party.players:
			animals.append(one.look.animal)
		_load(animals)
	_finger = finger
	_listen_for_sky(host)
	player.pause_short(party.paused)
	_leave_scene(party.phase)
	if _ear.follow(host):
		player.hold(party.paused or host.party_host.race.paused)
	else:
		player.hold(party.paused)
		_race.leave()
		_race_engines.leave()
	_follow_winners(host, party)
	_follow_moment(party, pages)
	_follow_end(party, pages)


func _load(animals: Array[String] = []) -> void:
	if not _loading:
		_loading = true
		player.load_ahead()
		engines.load_ahead(animals)


# One short sound at each new loudness, so that it is heard as it is picked; it waits for its file.
func _sample(joined: bool, loudness: int) -> void:
	if loudness != _loudness:
		_sample_due = _loudness >= 0 and loudness > 0 and not joined
		_loudness = loudness
	if _sample_due:
		_load()
		_sample_due = not player.play(List.BOLT)


func _listen_for_sky(host: HostPage) -> void:
	if _sky_host == host:
		return
	_sky_host = host
	# A host that comes back is still connected.
	if not host.podium_sky.is_connected(_hear_sky):
		host.podium_sky.connect(_hear_sky)


# The ending's rockets are heard as they are seen, whoever won.
func _hear_sky(view: int, t_s: float) -> void:
	if _listening and not player.held():
		_rockets.podium(view, t_s)


func _hear_race(host: HostPage) -> void:
	if not _listening:
		return
	var party := host.party_host.party
	var race := host.party_host.race
	player.hold(party.paused or race.paused)
	player.pause_short(party.paused)
	var for_one := host.draws_race_for_one(_finger)
	_race.picture(race.session, for_one, host.party_host.resume_left_ms)
	_race_engines.follow(race.session, for_one, host.party_host.resume_left_ms, party.paused)


# Before this picture's sounds start, so that only the page left behind loses its own.
func _leave_scene(phase: Party.Phase) -> void:
	var scene := Party.Phase.GAME if phase == Party.Phase.RESULTS else phase
	if scene == _scene:
		return
	_scene = scene
	for kind in MOMENTS:
		player.fade_out(kind, MOMENT_FADE_S)


# A game's fireworks: rocket by rocket where a picture shows them (the Rally's ending, a celebrated Shape Race), else
# one as a Shape Race's match is won or as a Rally's results show the winner.
func _follow_winners(host: HostPage, party: Party) -> void:
	var session := host.party_host.race.session
	# "Play here" has no Shape Race at all.
	var shape := host.party_host.shape
	var game_match: Match = null if shape == null else shape.game_match
	# Both are kept only while their game stands, so that no finished game stays in memory.
	if host.party_host.podium != null:
		_ended_race = session
	elif session != _ended_race:
		_ended_race = null
	if game_match != _cheered_match:
		_cheered_match = null
	if player.held():
		return
	# party.kind() is the next game's from the results on.
	var shaping := party.phase == Party.Phase.GAME and party.kind() == Result.Game.SHAPE_RACE and game_match != null
	# After a skip no time is left and nothing new starts.
	if shaping and ShapeEnd.celebrates(game_match) and shape.ending_left_ms > 0:
		_rockets.shape(game_match.get_instance_id(), ShapeEnd.clock_s(shape.ending_left_ms))
	else:
		_rockets.shape_unseen()
	if shaping and game_match != _cheered_match and not ShapeEnd.celebrates(game_match) \
			and game_match.phase == Match.Phase.OVER \
			and (game_match.winner != Match.NOBODY or game_match.why == Match.Why.FULL_BOARD):
		_cheered_match = game_match
		player.play(List.FIREWORK)
	var result := party.last_result
	if party.phase == Party.Phase.RESULTS and session != null and session != _ended_race and result != null \
			and result != _cheered_result and result.kind == Result.Game.RALLY and _names_a_winner(party, result):
		_cheered_result = result
		player.play(List.FIREWORK)


# As the results page says who won: nobody where a computer car did.
static func _names_a_winner(party: Party, result: Result) -> bool:
	if result.teams != Result.Teams.NONE:
		return result.winner != Result.DRAW
	var placed := Told.finisher_indexes(result)
	return not placed.is_empty() and party.player(result.places[placed[0]]) != null


func _follow_moment(party: Party, pages: PointsGate) -> void:
	if party.phase != Party.Phase.REWARD or pages == null or pages.reward == null:
		return
	if pages.reward.prize_landed and party.last_result != _prized:
		_prized = party.last_result
		player.play(List.TROPHY)


# Once for a party's end, however often its page is opened.
func _follow_end(party: Party, pages: PointsGate) -> void:
	if party.phase != Party.Phase.END or party != _ending:
		_ending = party
		_crowned = false
		_rockets.end_over()
	if party.phase != Party.Phase.END or pages == null or pages.ending == null:
		_rockets.end_unseen()
		return
	if pages.ending.crown_seen and not _crowned:
		_crowned = true
		player.play(List.CROWN)
	if pages.ending.fireworks_seen:
		_rockets.party_end(party.get_instance_id(), pages.ending.fireworks_s)
	else:
		_rockets.end_unseen()


## The hosts' switch, and 1 while somebody talks (0 when not): the sounds and engines make room.
func under_voices(on: bool, talk_share: float) -> void:
	player.under_voices(on, talk_share)
	engines.under_talk(talk_share)


## One sound of `kind` (effects_list.gd), for the moments away from the race. Nothing where effects are off.
func play(kind: StringName) -> void:
	player.play(kind)
