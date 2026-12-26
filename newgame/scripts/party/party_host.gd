## The host of a party: it puts the server, the party, the party's side of the phones and the Rally together. Nothing is
## drawn here: the page gives it the started server and each picture's time, and reads `party` and `race` from it.
## It must hear of every phone from the start of hosting: call open_party() before the server's first step.
extends Node

const HostServer := preload("res://scripts/join/host_server.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const Message := preload("res://scripts/join/message.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Phones := preload("res://scripts/party/party_phones.gd")
const Acks := preload("res://scripts/party/party_acks.gd")
const PartyRally := preload("res://scripts/party/party_rally.gd")
const Result := preload("res://scripts/party/party_result.gd")
const PartySave := preload("res://scripts/party/party_save.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Names := preload("res://scripts/party/party_names.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const SeatPlayer := preload("res://scripts/join/seat_player.gd")
const Limits := preload("res://scripts/limits.gd")
const ColorHelp := preload("res://scripts/party/color_help.gd")

## The plan's "at most 4 players for now": a party's Rally has that many cars.
const CAP := Limits.PARTY_PLAYERS
## The 3-2-1 before a race goes on after a pause.
const RESUME_MS := 3000

## A write or removal of the save failed. Only the error's name, never anything of a player.
signal save_failed(error_name: String)

## Where the party is saved (the plan's "Saving").
var save_path := "user://party.json"
## The host's choices for the next party.
var setup := SetupFile.new()

## Null until a party is opened.
var party: Party
## The Rally on the screen: its session is there in the game and, for the places, in the results.
var race: HostRace
## What the next race is run with; its track is always set to the party's.
var options := Options.new()
## Where More keeps the race's choices; set before a party is opened. Null leaves `options` as they are.
var race_file: RaceFile
## What is left of the 3-2-1 that holds the race after going on, for the page; 0 with no count.
var resume_left_ms := 0
## Gives the player color set the phones are told: the big screen's own. Tests replace it, as they run host and phone
## in one process.
var color_set: Callable = ColorHelp.own

var _server: HostServer
var _rng: RandomNumberGenerator
var _phones: Phones
var _acks: Acks
var _rally := PartyRally.new()
var _joining_closed := false
## Set by the party's save_due, which comes before joining is closed; written afterwards.
var _save_due := false
## Whether the party stood at an early end when last followed.
var _ended_early := false
## Whether it stood at its end, so that leaving it is the next party.
var _was_over := false


## `rng` is the chance for the party, its names and each race.
func _init(server: HostServer, rng: RandomNumberGenerator) -> void:
	_server = server
	_rng = rng
	race = HostRace.new(server.send_race)
	_acks = Acks.new(server)


func _enter_tree() -> void:
	_server.player_joined.connect(_on_joined)
	_server.player_gone.connect(_on_gone)
	_server.player_input.connect(_on_input)
	_server.player_named.connect(_on_named)
	_server.player_asked.connect(_on_asked)
	_server.player_looked.connect(_on_looked)


func _exit_tree() -> void:
	_server.player_joined.disconnect(_on_joined)
	_server.player_gone.disconnect(_on_gone)
	_server.player_input.disconnect(_on_input)
	_server.player_named.disconnect(_on_named)
	_server.player_asked.disconnect(_on_asked)
	_server.player_looked.disconnect(_on_looked)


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
	# So that a Start by a phone plays the last choice too.
	party.set_length(setup.length())


## The big screen's choice of how many games, in the lobby only; kept for the next party.
func set_length(games: int) -> bool:
	if not party.set_length(games):
		return false
	_report(setup.set_length(games))
	return true


## Takes More's three rows from the race's file. Called as a party begins and as More saves, never during a party's
## games, so a change then counts from the next party.
func read_choices() -> void:
	if race_file == null:
		return
	var saved := Sliders.load_from(race_file)
	options.laps = saved.laps
	options.car_speed = saved.car_speed
	options.help = saved.help


## Whether there is a party to go on with.
func has_saved() -> bool:
	return _read_saved() != null


## Goes on with the saved party, instead of open_party() and before the server's first step. False when there is no
## whole save or the server refuses its seats: then there is no party and the file stays.
func go_on_saved() -> bool:
	var saved := _read_saved()
	if saved == null:
		return false
	_server.set_cap(CAP)
	if not _server.restore(_seats_of(saved), saved.highest_number):
		return false
	# The seats come back with joining closed.
	_joining_closed = true
	_take(saved)
	saved.resume()
	_follow_party()
	return true


## The person says no to going on; also done for a New party and on leaving at the end.
func forget_saved() -> void:
	_report(SavedJson.remove(save_path))


## Leaves on purpose: the phones are told why. A party that is over is not kept.
func leave() -> void:
	var over := party != null and party.phase == Party.Phase.END
	if over:
		forget_saved()
	_server.close(Message.BYE_ENDED if over else Message.BYE_CLOSING)


## One picture: the phones are heard, the party and then the race move on, a finished race gives its result, and only
## then are the phones told.
func step(delta_ms: int, exact_s := HostRace.AS_WHOLE_MS) -> void:
	_server.step(delta_ms)
	party.step(delta_ms)
	_follow_party()
	race.step(delta_ms, exact_s)
	_count_down(delta_ms)
	_give_result()
	_phones.colors = color_set.call()
	_phones.step(delta_ms)
	_acks.step(delta_ms)


## The big screen's request, in the turn it shows; true when done.
func ask(what: Asks.What, turn: int) -> bool:
	var was_paused := party.paused
	var done := Asks.take(party, Party.SCREEN, what, turn)
	_follow_going_on(was_paused)
	_follow_party()
	return done


func _take(next: Party) -> void:
	party = next
	_save_due = false
	_ended_early = false
	_was_over = false
	# Every start on this screen shows the goal first; a saved party goes on past its start.
	party.goal_length_ms = Party.GOAL_MS
	read_choices()
	party.save_due.connect(_on_save_due)
	_phones = Phones.new(party, _server.send_party)


# Called after whatever may have changed the party, so that joining and the race are never a picture behind it.
func _follow_party() -> void:
	_follow_joining()
	_follow_next_party()
	if party.phase == Party.Phase.GAME:
		# Another game has no race under it.
		if race.session == null and party.kind() == Result.Game.RALLY:
			_rally.start(race, options, _rng.randi(), party.players)
	elif party.phase != Party.Phase.RESULTS and race.session != null:
		race.stop()
	if party.paused or party.phase != Party.Phase.GAME:
		resume_left_ms = 0
	race.paused = party.paused or resume_left_ms > 0
	if _save_due:
		_write()
	_follow_early_end()


# Play again or New party: the end is left.
func _follow_next_party() -> void:
	var over := party.phase == Party.Phase.END
	if _was_over and not over:
		read_choices()
	_was_over = over


# After a request: the players get a count again before the cars go. A race still in its start countdown begins that
# one anew, so that there is never a second count after it; one whose cars are driving is held for a count first.
func _follow_going_on(was_paused: bool) -> void:
	var went_on := was_paused and not party.paused and party.phase == Party.Phase.GAME
	if not went_on or race.session == null:
		return
	if race.session.countdown_left_s() > 0.0:
		race.session.restart_countdown()
	else:
		resume_left_ms = RESUME_MS


# After the race's picture, so that the whole count is held: the race runs again in the picture after its last.
func _count_down(delta_ms: int) -> void:
	if resume_left_ms == 0:
		return
	resume_left_ms = maxi(0, resume_left_ms - delta_ms)
	race.paused = resume_left_ms > 0


# A party ended before its last game is not to be gone on with, even if the system closes the app on the end page.
# Removed on reaching that end only, so a removal that fails is told once.
func _follow_early_end() -> void:
	var ended_early := party.phase == Party.Phase.END and party.games_played < party.length
	if ended_early and not _ended_early:
		forget_saved()
	_ended_early = ended_early


# Only from _follow_party, so that joining is closed: before that the server leaves out a listed player whose link has
# lapsed, and with them the secret's hash.
func _write() -> void:
	_save_due = false
	for seated in _server.saved_players():
		var player := party.player(seated.number)
		if player != null:
			player.secret_hash = seated.secret_hash
	_report(SavedJson.write(save_path, PartySave.VERSION, PartySave.to_data(party)))


func _report(error: Error) -> void:
	if error != OK:
		save_failed.emit(error_string(error))


## The saved party, or null. A name the rules refuse refuses it all, and so do more players than the Rally has cars
## and any game but the Rally: the reader takes both, but this host would stand in such a game with no race, or run a
## Rally and call it something else.
func _read_saved() -> Party:
	var saved := PartySave.from_data(SavedJson.read(save_path, PartySave.VERSION), _rng)
	if saved == null or saved.players.size() > CAP:
		return null
	if saved.kinds.any(func(kind: int) -> bool: return kind != Result.Game.RALLY):
		return null
	for player in saved.players:
		player.name = Names.clean(player.name)
		if player.name == "":
			return null
	return saved


func _seats_of(saved: Party) -> Array[SeatPlayer]:
	var seats: Array[SeatPlayer] = []
	for player in saved.players:
		var seat := SeatPlayer.new()
		seat.number = player.number
		seat.seat = player.seat
		seat.secret_hash = player.secret_hash
		seats.append(seat)
	return seats


# Open in the lobby; else only for the party's own numbers.
func _follow_joining() -> void:
	var closed := party.phase != Party.Phase.LOBBY
	if closed == _joining_closed:
		return
	_joining_closed = closed
	if not closed:
		# Back to the lobby from a party: that is New party, so the old one is not to be gone on with. The players
		# who are away are let go now, so their seats do not turn a newcomer away as full for 30 s.
		_server.keep_only(_party_numbers())
		_server.open_joining()
		forget_saved()
		# A party gone on with may have had another length than the last choice.
		party.set_length(setup.length())
		return
	_server.close_joining(_party_numbers())


func _party_numbers() -> Array[int]:
	var numbers: Array[int] = []
	for player in party.players:
		numbers.append(player.number)
	return numbers


# The party takes a result only in a game that is not paused, so it gets each race's once.
func _give_result() -> void:
	if party.phase != Party.Phase.GAME or race.session == null:
		return
	var result := _rally.read(race.session, party.players)
	if result != null:
		party.game_done(result)
		_follow_party()


func _on_save_due() -> void:
	_save_due = true


func _on_joined(seat: int) -> void:
	var number := _server.player_of(seat)
	race.joined(seat, number)
	_phones.came(seat, number)
	_acks.came(seat)


func _on_gone(seat: int) -> void:
	race.gone(seat)
	_phones.gone(seat)
	_acks.gone(seat)


func _on_input(seat: int, message: Message) -> void:
	race.input(seat, message.x)
	_acks.applied(seat, message.seq)


func _on_named(player: int, wire_name: String) -> void:
	_phones.named(player, wire_name)


# A look changes neither the phase nor who may join, so there is nothing to follow.
func _on_looked(player: int, color: int, hat: String) -> void:
	_phones.looked(player, color, hat)


# Followed at once: the next packet of the same picture may be a join, which a start has to turn away.
func _on_asked(player: int, what: String, turn: int) -> void:
	var was_paused := party.paused
	_phones.asked(player, what, turn)
	_follow_going_on(was_paused)
	_follow_party()
