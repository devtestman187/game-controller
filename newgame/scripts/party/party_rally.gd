## One Rally of the party: who is in it, and the result it gives back by player number. Car ids become player numbers
## here and nowhere else. It reads a RaceSession, so it works for a race with phones.
## No scene and no clock: read() is asked after every step of the race.
extends RefCounted

const HostRace := preload("res://scripts/join/host_race.gd")
const Entry := preload("res://scripts/join/host_race_entry.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceStart := preload("res://scripts/race/race_start.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")

## A party's cars start by points, which only the track with one car a row does.
const TRACK_ID := RaceStart.ONE_PER_ROW_TRACK_ID

## The player's number, by car id; a car that is not here is a computer's.
var _numbers: Dictionary[String, int] = {}
## Whether each player counts as away, by number, for those judged so far.
var _away: Dictionary[int, bool] = {}
var _result: Result


## Starts the race with the party's players, on the party's track, which is set in `options`. False, and no race, with
## no players or when the host race refuses.
func start(race: HostRace, options: Options, race_seed: int, players: Array[Player]) -> bool:
	var roster: Array[Entry] = []
	for player in players:
		roster.append(Entry.new(player.number, player.seat, player.points, player.look))
	options.track_id = TRACK_ID
	if roster.is_empty() or not race.start(options, race_seed, roster):
		return false
	_forget()
	for player in players:
		_numbers[race.car_of(player.number)] = player.number
	return true


## Null while the race runs; then its result, the same every time. A player is judged away or not once: when their car
## crosses the line, else when the race is over.
func read(session: RaceSession, players: Array[Player]) -> Result:
	if _result != null:
		return _result
	var over := session.race_over()
	for car_id: String in _numbers:
		var number := _numbers[car_id]
		var car: RallyCar = session.sim.cars[car_id]
		if not _away.has(number) and (over or car.finished):
			_away[number] = not _is_here(players, number)
	if over:
		_result = _result_of(session)
	return _result


## The car of each entry of a result's places: a player's own, and for each computer the next computer car in race
## order.
static func cars_of(race: HostRace, places: Array[int]) -> Array[String]:
	var computers: Array[String] = race.session.places()
	for number in places:
		if number != Player.COMPUTER:
			computers.erase(race.car_of(number))
	var out: Array[String] = []
	for number in places:
		out.append(computers.pop_front() if number == Player.COMPUTER else race.car_of(number))
	return out


func _forget() -> void:
	_numbers.clear()
	_away.clear()
	_result = null


func _result_of(session: RaceSession) -> Result:
	var result := Result.new()
	result.kind = Result.Game.RALLY
	for car_id in session.places():
		result.places.append(_numbers.get(car_id, Player.COMPUTER))
	for number: int in _away:
		if _away[number]:
			result.away.append(number)
	return result


static func _is_here(players: Array[Player], number: int) -> bool:
	return players.any(func(player: Player) -> bool: return player.number == number and player.here)
