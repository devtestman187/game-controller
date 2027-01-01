## The host of a party: it puts the server, the party, the party's side of the phones and the games together, and knows
## a game only as party_game.gd. Nothing is drawn here: the page gives it the started server and each picture's time,
## and reads `party` and `race` from it.
## It must hear of every phone from the start of hosting: call open_party() before the server's first step.
extends Node

const HostServer := preload("res://scripts/join/host_server.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const Message := preload("res://scripts/join/message.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Phones := preload("res://scripts/party/party_phones.gd")
const Acks := preload("res://scripts/party/party_acks.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")
const Games := preload("res://scripts/party/party_games.gd")
const PartySave := preload("res://scripts/party/party_save.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Saved := preload("res://scripts/party/party_saved.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const Limits := preload("res://scripts/limits.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const ColorHelp := preload("res://scripts/party/color_help.gd")
const ShapeGame := preload("res://scripts/party/party_shape_game.gd")
const ShapeDevice := preload("res://scripts/shape/shape_device.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const PodiumClock := preload("res://scripts/race/race_podium_clock.gd")

## The plan's "at most 4 players for now": a party's Rally has that many cars.
const CAP := Limits.PARTY_PLAYERS

## A write or removal of the save failed. Only the error's name, never anything of a player.
signal save_failed(error_name: String)

## Where the party is saved (the plan's "Saving").
var save_path := "user://party.json"
## The host's choices for the next party.
var setup := SetupFile.new()

## Null until a party is opened.
var party: Party
## The Rally's race, choices and count, as party_rally_game.gd holds them, for its pages. `race_file` is set before a
## party is opened.
var race: HostRace:
	get:
		return _games.rally.race
var options: Options:
	get:
		return _games.rally.options
var race_file: RaceFile:
	get:
		return _games.rally.race_file
	set(value):
		_games.rally.race_file = value
var resume_left_ms: int:
	get:
		return _games.rally.resume_left_ms
## How long the Rally's ending runs before the party gets the result; 0 gives it none (a host with no screen).
var podium_ms: int:
	set(value):
		_games.rally.podium_ms = value
## The ending's clock, from the race being over until the next race or the race is left; else null.
var podium: PodiumClock:
	get:
		return _games.rally.podium
## The Shape Race as the host runs it, for the big screen's page; null where a page plays it.
var shape: ShapeGame:
	get:
		return _games.shape
## The big screen's size in px, and whether it is a phone's: a kind can ask for a least screen. Tests replace both.
var screen_px: Callable = _window_px
var is_phone: Callable = ShapeDevice.here
## The part of that screen that rounded corners and a home bar leave free. Tests replace it.
var safe_px: Callable = _window_safe
## Gives the player color set the phones are told: the big screen's own. Tests replace it, as they run host and phone
## in one process.
var color_set: Callable = ColorHelp.own

var _server: HostServer
var _rng: RandomNumberGenerator
var _phones: Phones
var _acks: Acks
var _games: Games
var _joining_closed := false
## Set by the party's save_due, which comes before joining is closed; written afterwards.
var _save_due := false
## Whether the party stood at an early end when last followed.
var _ended_early := false
## Whether it stood at its end, so that leaving it is the next party.
var _was_over := false


## `rng` is the chance for the party, its names and each game.
func _init(server: HostServer, rng: RandomNumberGenerator) -> void:
	_server = server
	_rng = rng
	_acks = Acks.new(server)
	_games = Games.new(server, rng, _page_played())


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
	_games.close()


# The big screen's app left the front: nobody can see a game, so it waits. The system may close it there, so a game
# that is over and still showing its ending gets its points, and is saved, first.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_PAUSED or party == null:
		return
	party.count_ending()
	var under_way := party.phase != Party.Phase.LOBBY and party.phase != Party.Phase.END
	if under_way and not party.paused:
		party.pause(Party.NOBODY)
		_follow_party()


## A new party in an open lobby.
func open_party() -> void:
	_server.set_cap(CAP)
	_server.open_joining()
	_joining_closed = false
	_take(Party.new(_offered(), _rng))
	# So that a Start by a phone plays the last choice too.
	party.set_length(setup.length())


## The big screen's choice of how many games, in the lobby only; kept for the next party.
func set_length(games: int) -> bool:
	if not party.set_length(games):
		return false
	_report(setup.set_length(games))
	return true


## Takes More's rows for every game. Called as a party begins and as More saves, never during a party's games, so a
## change then counts from the next party.
func read_choices() -> void:
	_games.read_choices()
	_read_games_choice()


func _read_games_choice() -> void:
	party.allowed = Kinds.chosen(setup.game_choice())
	party.one_team = setup.one_team()


# As a request comes that begins a party: More writes its files and tells nobody of its new rows. No other request reads
# a file, as it may come in any picture of a game. At a party's end only the list of the next one is taken here.
func _read_for_start(actor: int, what: Asks.What, turn: int) -> void:
	if not Asks.begins_party(party, actor, what, turn):
		return
	if party.phase == Party.Phase.LOBBY:
		read_choices()
	else:
		party.allowed = Kinds.chosen(setup.game_choice())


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
	if not _server.restore(Saved.seats_of(saved), saved.highest_number):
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


## One picture: the phones are heard, the party and then the games move on, a finished game gives its result, and only
## then are the phones told.
func step(delta_ms: int, exact_s := HostRace.AS_WHOLE_MS) -> void:
	_server.step(delta_ms)
	party.step(delta_ms)
	_follow_party()
	_games.step(delta_ms, exact_s)
	if _games.give_result(party):
		_follow_party()
	_phones.colors = color_set.call()
	_phones.step(delta_ms)
	_acks.step(delta_ms)


## The big screen's request, in the turn it shows; true when done.
func ask(what: Asks.What, turn: int) -> bool:
	var was_paused := party.paused
	_read_for_start(Party.SCREEN, what, turn)
	var done := Asks.take(party, Party.SCREEN, what, turn)
	_games.go_on(party, was_paused)
	_follow_party()
	return done


# The window, not this node's viewport: the party's pages may draw smaller views of their own.
func _window_px() -> Vector2i:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.size


func _window_safe() -> Rect2:
	var tree := Engine.get_main_loop() as SceneTree
	return SafeArea.of(tree.root, null)


## The kinds with a game of their own in the table that this host leaves to its page.
func _page_played() -> Array[int]:
	return []


## The kinds this host can run: with phones, those the table lets phones play on a screen like this one.
func _offered() -> Array[int]:
	return Kinds.on_screen(Kinds.offered(true), screen_px.call(), is_phone.call())


func _take(next: Party) -> void:
	party = next
	# A saved party holds its list of games; "Play again" picks a new one from all this host can run.
	party.offered = _offered()
	_save_due = false
	_ended_early = false
	_was_over = false
	# Every start on this screen shows the goal first; a saved party goes on past its start.
	party.goal_length_ms = Party.GOAL_MS
	var px: Vector2i = screen_px.call()
	_games.on_screen(Vector2(px), safe_px.call(), is_phone.call())
	read_choices()
	party.save_due.connect(_on_save_due)
	_phones = Phones.new(party, _server.send_party, _server.stats.new_party)


# Called after whatever may have changed the party, so that joining and the game are never a picture behind it.
func _follow_party() -> void:
	_follow_joining()
	_follow_next_party()
	_games.follow(party)
	if _save_due:
		_write()
	_follow_early_end()


# Play again or New party: the end is left.
func _follow_next_party() -> void:
	var over := party.phase == Party.Phase.END
	if _was_over and not over:
		read_choices()
	_was_over = over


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


func _read_saved() -> Party:
	return Saved.read(save_path, _rng, _offered())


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


func _on_save_due() -> void:
	_save_due = true


func _on_joined(seat: int) -> void:
	var number := _server.player_of(seat)
	_games.came(seat, number)
	_phones.came(seat, number)
	_acks.came(seat)


func _on_gone(seat: int) -> void:
	_games.gone(seat)
	_phones.gone(seat)
	_acks.gone(seat)


func _on_input(seat: int, message: Message) -> void:
	_games.input(seat, message)
	_acks.applied(seat, message.seq)


func _on_named(player: int, wire_name: String) -> void:
	_phones.named(player, wire_name)


# A look changes neither the phase nor who may join, so there is nothing to follow.
func _on_looked(player: int, look: PlayerLook) -> void:
	_phones.looked(player, look.color, look.hat, look.animal, look.face)


# Followed at once: the next packet of the same picture may be a join, which a start has to turn away.
func _on_asked(player: int, what: String, turn: int) -> void:
	var was_paused := party.paused
	# An unknown word has no place among them; party_phones.gd drops it.
	var at := Message.WHATS.find(what)
	if at >= 0:
		_read_for_start(player, at as Asks.What, turn)
	_phones.asked(player, what, turn)
	_games.go_on(party, was_paused)
	_follow_party()
