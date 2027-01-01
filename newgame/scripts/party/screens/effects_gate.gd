## When which sound effect plays: it reads the party and its race every picture and tells the player. It only reads,
## so a race is the same with and without it. A device that joined somebody, and one whose music is off, plays none.
extends Node

const Player := preload("res://scripts/sound/effects_player.gd")
const List := preload("res://scripts/sound/effects_list.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Drift := preload("res://scripts/race/race_drift.gd")

## How long the crowd of the start takes to go once the cars are off.
const OPENING_FADE_S := 0.3

## Tests replace it, so that none reads the sound files.
static var default_loader: Callable = func() -> MusicLoader: return MusicLoader.new()

var player := Player.new()

var _loading := false
## The race being heard, and which of its two crowds it has had.
var _session: RaceSession
var _opened := false
var _finished := false


func _init() -> void:
	name = "EffectsGate"
	player.loader = default_loader.call()
	add_child(player)


## Call every picture. `joined`: this device is somebody else's controller. `finger`: this screen can be touched.
## `volume`: the music's, in percent. The files are asked for with the first party, never while the title comes up.
func follow(host: HostPage, joined: bool, finger: bool, volume: int) -> void:
	player.set_volume(0 if joined else volume)
	var party: Party = null
	if host != null and host.party_host != null:
		party = host.party_host.party
	if joined or party == null:
		_session = null
		player.stop_all()
		return
	if not _loading and volume > 0:
		_loading = true
		player.load_ahead()
	var race := host.party_host.race
	var raced := race.session != null and party.kind() == Result.Game.RALLY \
		and (party.phase == Party.Phase.GAME or party.phase == Party.Phase.RESULTS)
	player.hold(party.paused or (raced and race.paused))
	if raced:
		follow_race(race.session, host.draws_race_for_one(finger))
	else:
		player.rest()
		player.fade_out(List.OPENING, OPENING_FADE_S)


## One picture of the race. `for_one`: the screen shows one player's own car, not the whole track.
func follow_race(session: RaceSession, for_one: bool) -> void:
	if session != _session:
		_session = session
		_opened = false
		# A race come upon with a car already home has had its cheer.
		_finished = not session.sim.finish_ticks.is_empty()
	if session.countdown_left_s() <= 0.0:
		player.fade_out(List.OPENING, OPENING_FADE_S)
	elif not _opened and not player.held():
		_opened = true
		player.play(List.OPENING)
	if not _finished and not session.sim.finish_ticks.is_empty():
		_finished = true
		player.play(List.FINISH)
	if session.race_over():
		player.rest()
	else:
		_follow_cars(session, for_one)


## One sound of `kind` (effects_list.gd), for the moments away from the race. Nothing where effects are off.
func play(kind: StringName) -> void:
	player.play(kind)


# Drifts are heard from the cars a person here watches: the players', or in the race for one its own. Not while the
# computer drives one: it ends a drift it did not want after one step, which would stutter. Gravel is heard from every
# car in sight, which in the race for one is taken to be its own.
func _follow_cars(session: RaceSession, for_one: bool) -> void:
	var gravel := false
	for i in session.players.size():
		if i == 0 or not for_one:
			var id := session.players[i].id
			player.drift(id, not session.is_away(id) and Drift.skids(session.sim.cars[id]))
	for id: String in session.sim.cars:
		if for_one and id != session.players[0].id:
			continue
		var car: RallyCar = session.sim.cars[id]
		gravel = gravel or (car.edges.on_grass() and not car.airborne())
	player.gravel(gravel)
