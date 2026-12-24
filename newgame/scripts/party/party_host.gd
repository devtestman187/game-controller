## The host of a party: it puts the server, the party, the party's side of the phones and the Rally together. Nothing is
## drawn here: the page gives it the started server and each picture's time, and reads `party` and `race` from it.
## It must hear of every phone from the start of hosting: call open_party() before the server's first step.
extends Node

const HostServer := preload("res://scripts/join/host_server.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const Message := preload("res://scripts/join/message.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Phones := preload("res://scripts/party/party_phones.gd")
const PartyRally := preload("res://scripts/party/party_rally.gd")
const Result := preload("res://scripts/party/party_result.gd")

## The plan's "at most 4 players for now": a party's Rally has that many cars.
const CAP := 4

## Null until a party is opened.
var party: Party
## The Rally on the screen: its session is there in the game and, for the places, in the results.
var race: HostRace
## What the next race is run with; its track is always set to the party's.
var options := Options.new()

var _server: HostServer
var _rng: RandomNumberGenerator
var _phones: Phones
var _rally := PartyRally.new()
var _joining_closed := false


## `rng` is the chance for the party, its names and each race.
func _init(server: HostServer, rng: RandomNumberGenerator) -> void:
	_server = server
	_rng = rng
	race = HostRace.new(server.send_race)


func _enter_tree() -> void:
	_server.player_joined.connect(_on_joined)
	_server.player_gone.connect(_on_gone)
	_server.player_input.connect(_on_input)
	_server.player_named.connect(_on_named)
	_server.player_asked.connect(_on_asked)


func _exit_tree() -> void:
	_server.player_joined.disconnect(_on_joined)
	_server.player_gone.disconnect(_on_gone)
	_server.player_input.disconnect(_on_input)
	_server.player_named.disconnect(_on_named)
	_server.player_asked.disconnect(_on_asked)


# The big screen's app left the front: nobody can see a game, so it waits.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_PAUSED or party == null:
		return
	var under_way := party.phase != Party.Phase.LOBBY and party.phase != Party.Phase.END
	if under_way and not party.paused:
		party.pause(Party.NOBODY)
		_follow_party()


## A new party in an open lobby.
func open_party() -> void:
	_server.set_cap(CAP)
	_server.open_joining()
	_joining_closed = false
	var offered: Array[int] = [Result.Game.RALLY]
	_take(Party.new(offered, _rng))


## One picture: the phones are heard, the party and then the race move on, a finished race gives its result, and only
## then are the phones told.
func step(delta_ms: int, exact_s := HostRace.AS_WHOLE_MS) -> void:
	_server.step(delta_ms)
	party.step(delta_ms)
	_follow_party()
	race.step(delta_ms, exact_s)
	_give_result()
	_phones.step(delta_ms)


## The big screen's request, in the turn it shows; true when done.
func ask(what: Asks.What, turn: int) -> bool:
	var done := Asks.take(party, Party.SCREEN, what, turn)
	_follow_party()
	return done


func _take(next: Party) -> void:
	party = next
	_phones = Phones.new(party, _server.send_party)


# Called after whatever may have changed the party, so that joining and the race are never a picture behind it.
func _follow_party() -> void:
	_follow_joining()
	if party.phase == Party.Phase.GAME:
		if race.session == null:
			_rally.start(race, options, _rng.randi(), party.players)
	elif party.phase != Party.Phase.RESULTS and race.session != null:
		race.stop()
	race.paused = party.paused


# Open in the lobby; else only for the party's own numbers.
func _follow_joining() -> void:
	var closed := party.phase != Party.Phase.LOBBY
	if closed == _joining_closed:
		return
	_joining_closed = closed
	if not closed:
		_server.open_joining()
		return
	var numbers: Array[int] = []
	for player in party.players:
		numbers.append(player.number)
	_server.close_joining(numbers)


# The party takes a result only in a game that is not paused, so it gets each race's once.
func _give_result() -> void:
	if party.phase != Party.Phase.GAME or race.session == null:
		return
	var result := _rally.read(race.session, party.players)
	if result != null:
		party.game_done(result)


func _on_joined(seat: int) -> void:
	var number := _server.player_of(seat)
	race.joined(seat, number)
	_phones.came(seat, number)


func _on_gone(seat: int) -> void:
	race.gone(seat)
	_phones.gone(seat)


func _on_input(seat: int, message: Message) -> void:
	race.input(seat, message.x)


func _on_named(player: int, wire_name: String) -> void:
	_phones.named(player, wire_name)


# Followed at once: the next packet of the same picture may be a join, which a start has to turn away.
func _on_asked(player: int, what: String, turn: int) -> void:
	_phones.asked(player, what, turn)
	_follow_party()
