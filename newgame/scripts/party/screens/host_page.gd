## Hosting for the party shell: it holds the server and the party host, and steps them each picture. Nothing is drawn
## here: the pages read `party_host` and code(), and hear `stepped`. Add it to the tree, start(), then open_party() or
## go_on(): no step is taken before one of those, so a question may stand between. Taking it out of the tree leaves the
## party, and the phones are told why. Once per page: a new party after leaving takes a new one.
extends Node

const HostServer := preload("res://scripts/join/host_server.gd")
const HostView := preload("res://scripts/join/host_view.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const PodiumClock := preload("res://scripts/race/race_podium_clock.gd")
const PartyHost := preload("res://scripts/party/party_host.gd")
## Not `Party`: the subclass alone_host.gd declares that name itself.
const PartyRules := preload("res://scripts/party/party.gd")
const LocalAddress := preload("res://scripts/join/local_address.gd")
## The lobby asks for the addresses anew this often, in its picture time: Wi-Fi joined or changed while the lobby
## stands then shows within about 5 s, without asking the system every picture. Not asked in a game, its card or results.
const ADDRESSES_EVERY_MS := 5000
const RaceFile := preload("res://scripts/race/race_file.gd")
## The server's name for every network the device is on.
const ALL_INTERFACES := "*"

## The sky of the Rally's ending is drawn on the page over this host (race_podium_view.gd); the sounds listen.
signal podium_sky(view: int, t_s: float)

## After each picture's step, for a page that is shown to read what changed.
signal stepped

## What a new host page takes; tests replace all four, so none touches the network or the player's saved party.
static var default_bind := ALL_INTERFACES
static var default_port := HostServer.DEFAULT_PORT
static var default_save_path := "user://party.json"
static var default_addresses := func() -> PackedStringArray: return IP.get_local_addresses()

## Set before start().
## Returns the device's addresses as a PackedStringArray.
var addresses := default_addresses
var bind_address := default_bind
var port := default_port
var save_path := default_save_path
## Where the race's choices are kept; null runs races with the defaults.
var race_file: RaceFile
## The chance for the party, its names and its races.
var rng := RandomNumberGenerator.new()
var server := HostServer.new()
## Null until start() has succeeded.
var party_host: PartyHost
## The race time of the last picture, for a page that draws the race.
var passed_s := 0.0

var _problem := ""
var _join_number := ""
## The picture time since the addresses were last asked.
var _asked_ms := 0
## Whether the last picture was in a lobby; the first picture of a lobby asks at once.
var _was_in_lobby := false
## Frame time not yet handed on, under 1 ms.
var _owed_ms := 0.0


func _init() -> void:
	rng.randomize()


func _ready() -> void:
	set_process(false)
	add_child(server)


## Listens, with the party's side of the phones in place before the first step. False when hosting cannot start:
## problem() then says what the player reads.
func start() -> bool:
	if not _listen():
		return false
	party_host = PartyHost.new(server, rng)
	party_host.save_path = save_path
	party_host.race_file = race_file
	party_host.podium_ms = PodiumClock.LENGTH_MS
	party_host.save_failed.connect(_on_save_failed)
	add_child(party_host)
	# Children leave the tree last added first, so this comes while the server still listens: the bye gives the reason
	# of the party, not only that of a closing server.
	party_host.tree_exiting.connect(party_host.leave)
	_ask_addresses()
	return true


## A new party. A saved one stays in its file until this one is started.
func open_party() -> void:
	if party_host == null or _problem != "":
		return
	party_host.open_party()
	set_process(true)


func has_saved() -> bool:
	return party_host != null and party_host.has_saved()


## Goes on with the saved party. False when that cannot be: the server is then started anew, as before the try.
func go_on() -> bool:
	if party_host == null or _problem != "":
		return false
	if party_host.go_on_saved():
		set_process(true)
		return true
	server.close()
	_listen()
	return false


## Whether a party is open or gone on with: the host then steps pictures, and they are the pages' time. Not so where
## hosting cannot start, nor while a saved party is asked about.
func runs_party() -> bool:
	return party_host != null and party_host.party != null


## The code to show for joining; "" when not hosting.
func code() -> String:
	return server.code()


## The number a phone may type in place of the address; "" without one.
func join_number() -> String:
	return _join_number


## Whether this device's screen shows the race as the race for one does; `finger`: it can be touched. Not a screen
## the players' phones steer at: it shows the whole track to all of them.
func draws_race_for_one(_finger: bool) -> bool:
	return false


## "" while hosting can be done, else the words for the player.
func problem() -> String:
	return _problem


func _process(delta: float) -> void:
	picture(take_ms(delta), delta)


## The whole milliseconds of the time so far; the rest waits, so the host's time limits don't run slow.
func take_ms(delta_s: float) -> int:
	_owed_ms += delta_s * 1000.0
	var whole := int(_owed_ms)
	_owed_ms -= whole
	return whole


## One picture's work, once a party is open. `exact_s` is the picture's time for the race, which steps unevenly on
## whole milliseconds.
func picture(delta_ms: int, exact_s := HostRace.AS_WHOLE_MS) -> void:
	party_host.step(delta_ms, exact_s)
	passed_s = HostRace.seconds_of(delta_ms, exact_s)
	_ask_addresses_in_lobby(delta_ms)
	stepped.emit()


## Asked in the lobby only: every ADDRESSES_EVERY_MS of its picture time, and at once on its first picture, so a new
## lobby shows the current addresses. A game, its card and its results ask nothing.
func _ask_addresses_in_lobby(delta_ms: int) -> void:
	if party_host.party.phase != PartyRules.Phase.LOBBY:
		_was_in_lobby = false
		return
	_asked_ms += delta_ms
	if not _was_in_lobby or _asked_ms >= ADDRESSES_EVERY_MS:
		_ask_addresses()
	_was_in_lobby = true


func _ask_addresses() -> void:
	_asked_ms = 0
	_join_number = LocalAddress.join_number(LocalAddress.pick(addresses.call()))


func _listen() -> bool:
	_problem = "" if server.start(bind_address, port) == OK else HostView.CANT_HOST
	return _problem == ""


## The party goes on without its save; the log keeps the error's name.
func _on_save_failed(error_name: String) -> void:
	push_warning("Party save failed: " + error_name)
