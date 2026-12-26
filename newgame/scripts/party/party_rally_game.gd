## The Rally as a game in the party: the race on the screen, its count after a pause and More's choices for it.
extends "res://scripts/party/party_game.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const PartyRally := preload("res://scripts/party/party_rally.gd")

const KIND := Result.Game.RALLY
## The 3-2-1 before a race goes on after a pause.
const RESUME_MS := 3000

## The Rally on the screen: its session is there in the game and, for the places, in the results.
var race: HostRace
## What the next race is run with; its track is always set to the party's.
var options := Options.new()
## Where More keeps the race's choices. Null leaves `options` as they are.
var race_file: RaceFile
## What is left of the 3-2-1 that holds the race after going on, for the page; 0 with no count.
var resume_left_ms := 0

var _rally := PartyRally.new()
var _result: Result


func open(server: HostServer) -> void:
	race = HostRace.new(server.send_race)


func start(players: Array[Player], game_seed: int) -> bool:
	_result = null
	return _rally.start(race, options, game_seed, players)


func under_way() -> bool:
	return race.session != null


func stop() -> void:
	race.stop()
	_result = null


# The count goes down after the race's picture, so that the whole of it is held: the race runs again in the picture
# after its last.
func step(delta_ms: int, exact_s: float) -> void:
	race.step(delta_ms, exact_s)
	if resume_left_ms == 0:
		return
	resume_left_ms = maxi(0, resume_left_ms - delta_ms)
	race.paused = resume_left_ms > 0


func hold(paused: bool, playing: bool) -> void:
	if paused or not playing:
		resume_left_ms = 0
	race.paused = paused or resume_left_ms > 0


# The players get a count again before the cars go. A race still in its start countdown begins that one anew, so that
# there is never a second count after it; one whose cars are driving is held for a count first.
func go_on() -> void:
	if race.session == null:
		return
	if race.session.countdown_left_s() > 0.0:
		race.session.restart_countdown()
	else:
		resume_left_ms = RESUME_MS


func input(seat: int, message: Message) -> void:
	race.input(seat, message.x)


func came(seat: int, number: int) -> void:
	race.joined(seat, number)


func gone(seat: int) -> void:
	race.gone(seat)


func result(players: Array[Player]) -> Result:
	if race.session != null:
		_result = _rally.read(race.session, players)
	return _result


func is_over() -> bool:
	return _result != null


func read_choices() -> void:
	if race_file == null:
		return
	var saved := Sliders.load_from(race_file)
	options.laps = saved.laps
	options.car_speed = saved.car_speed
	options.help = saved.help
