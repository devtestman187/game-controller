## Builds the record of each party from outside: it watches the host's party after every picture and changes nothing.
## A child of the host (attach), so that it runs after it. Main hands in what the host cannot know (allowed, install,
## device, set_player) and takes the record from `finished`: as the end page is left, or at once on hand_over().
extends Node

signal finished(record: Dictionary, allowed_at_start: bool)

const PartyHost := preload("res://scripts/party/party_host.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const Party := preload("res://scripts/party/party.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const MusicChoices := preload("res://scripts/sound/music_choices.gd")
const TextFile := preload("res://scripts/text_file.gd")
const Store := preload("res://scripts/stats/record_store.gd")
const Players := preload("res://scripts/stats/record_players.gd")
const Round := preload("res://scripts/stats/record_round.gd")
const SizeTrim := preload("res://scripts/stats/size_trim.gd")
const SharedPart := preload("res://scripts/stats/shared_part.gd")
const OpenPart := preload("res://scripts/stats/open_part.gd")
const PageTimes := preload("res://scripts/stats/page_times.gd")

const SCHEMA := 2
## After the pictures of everything else, the host's among them.
const AFTER_THE_HOST := 100
## The longest time since the last party that is told.
const MOST_AFTER_S := 600

## Tests replace the paths and the clock.
var folder := "user://stats"
var tuning_path := "user://shape_tuning.json"
var clock: Callable = Time.get_unix_time_from_system
## Handed in: -> bool, asked as a party starts. Without it, no.
var allowed: Callable
var install := ""
var device: Dictionary = {}
## "tv", "phone", "tablet" or "pc"; "" leaves it to the screen.
var host_type := ""
## Further keys of the record (pages, scenes, start, errors), put in as it is handed over.
var extra: Dictionary = {}
## The pages, scenes and start (main may hand in the app's own, made at app start).
var times: PageTimes = PageTimes.new()
## Handed in: -> int, the script errors of the host's device; missing = no key.
var errors: Callable

var _host: PartyHost
var _handed: Dictionary[int, Dictionary] = {}
var _record: Dictionary = {}
var _players := Players.new()
var _round: Round
## What the record needs that it does not hold itself: {seed, allowed, alone, closed, own}.
var _held: Dictionary = {}
var _party: Party
var _phase := Party.Phase.LOBBY
var _played := 0
var _at_ms := 0
var _loaded := false
## The record is the run before's and may still be continued: nothing is counted into it.
var _unmet := false
## `times` is the app's own, so a saved record's page times are not taken back into it.
var times_shared := false
## Handed in: called before the record is saved or handed over, to say what is known of the players.
var gather: Callable
## When the last party here ended, in memory only: without a yes it goes to no file.
var _ended_at := -1.0


## The one call that wires it in.
static func attach(host: PartyHost) -> Node:
	var out: Node = (load("res://scripts/stats/party_record.gd") as GDScript).new()
	out.set("_host", host)
	out.process_priority = AFTER_THE_HOST
	host.add_child(out)
	return out


## What is known of one player, added to what was said before: share, local, install, device, touch, join, errors,
## fun, ping, settings. Also after the party's end, until the record is handed over.
func set_player(number: int, handed: Dictionary) -> void:
	var held: Dictionary = _handed.get_or_add(number, {})
	held.merge(handed, true)


## The players the record at hand has seen.
func numbers() -> PackedInt32Array:
	return _players.numbers()


## Asks for what is known of the players now, before the host clears it.
func collect() -> void:
	if not _record.is_empty() and gather.is_valid():
		gather.call()


## The unfinished record is saved anew, as when a player takes their yes back.
func save_again() -> void:
	if not _record.is_empty() and not _unmet:
		_save()


## The record at hand is dropped, and nothing of it is handed over.
func forget() -> void:
	_record = {}
	_held = {}
	_handed.clear()
	_players = Players.new()
	_round = null
	_unmet = false
	_ended_at = -1.0


func _ready() -> void:
	if _host.race != null:
		_host.race.happened.connect(_on_happened)


func _process(delta: float) -> void:
	step(roundi(delta * 1000.0))


## The app is leaving the host: a party nobody is at is over; any other stays for the next start.
func _exit_tree() -> void:
	if _host.race != null and _host.race.happened.is_connected(_on_happened):
		_host.race.happened.disconnect(_on_happened)
	if _record.is_empty() or _unmet or _party == null:
		return
	if not _held["closed"] and not _party.anyone_here():
		_close("left")
	if _held["closed"]:
		hand_over()
	else:
		_save()


## One picture, after the host's.
func step(delta_ms: int) -> void:
	_load()
	var party := _host.party
	if party == null:
		# No party yet and no save to go on with: what was left unfinished is closed.
		if not _record.is_empty() and _party == null and not FileAccess.file_exists(_host.save_path):
			if not _held["closed"]:
				_close("closed")
			hand_over()
		return
	if party != _party or (_unmet and party.phase != Party.Phase.LOBBY):
		_meet(party)
	if _unmet:
		return
	times.picture(party, _host.podium, delta_ms)
	if _record.is_empty() or _held["closed"]:
		if party.phase == Party.Phase.END or party.phase == Party.Phase.LOBBY:
			if not _record.is_empty() and party.phase != Party.Phase.END:
				hand_over()
			return
		if not _record.is_empty():
			hand_over()
		_begin(party)
	_at_ms += delta_ms
	_players.step(party, delta_ms, _at_ms)
	if _round != null:
		_listen()
	if party.phase != _phase or party.games_played != _played:
		_changed(party)
	if _round != null and party.phase == Party.Phase.GAME and not party.paused:
		_round.step(_host, delta_ms)


## Gives the record away, closed or not yet handed over; once. Nothing to give does nothing.
func hand_over() -> void:
	if _record.is_empty():
		return
	if not _held["closed"]:
		_close("left")
	collect()
	var out := _record.duplicate(true)
	var own: Dictionary = _held["own"]
	out["players"] = _players.entries(_handed, _held["alone"], _held["allowed"], own)
	out["pages"] = times.take_pages()
	out["scenes"] = times.take_scenes()
	if errors.is_valid():
		out["errors"] = errors.call()
	var start := times.take_start()
	if not start.is_empty():
		out["start"] = start
	if install != "":
		out["install"] = install
	out.merge(extra, true)
	var yes: bool = _held["allowed"]
	_record = {}
	_handed.clear()
	Store.remove(folder, Store.OPEN)
	finished.emit(SizeTrim.trim(out), yes)


# The unfinished record of the run before.
func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not _yes_now():
		Store.remove(folder, Store.OPEN)
		Store.remove(folder, Store.LAST)
		return
	var saved := Store.read(folder, Store.OPEN)
	if not saved.has_all(["record", "held", "players", "handed", "at_ms", "played", "phase", "times"]):
		return
	_record = saved["record"]
	_held = saved["held"]
	_players.state = saved["players"]
	if not times_shared:
		times.set_state(saved["times"])
	var handed: Dictionary = saved["handed"]
	for key: String in handed:
		_handed[key.to_int()] = handed[key]
	_at_ms = saved["at_ms"]
	_played = saved["played"]
	_phase = saved["phase"]
	_unmet = not _held["closed"]


# Another party object than before, or the first, or the lobby before it was left: the record at hand goes on only if
# it is this party, saved.
func _meet(party: Party) -> void:
	var unmet := _unmet
	# A saved party never comes out of a lobby, so one seen there is a new one.
	var from_lobby := unmet and party == _party
	_unmet = false
	_party = party
	if _record.is_empty():
		return
	var same: bool = not from_lobby and party.party_seed == _held["seed"] and party.phase != Party.Phase.LOBBY
	if same and not _held["closed"]:
		var info: Dictionary = _record["party"]
		info["resumed"] = true
		_phase = party.phase
		_played = party.games_played
		return
	# Still to be continued while the save is there and no other party has begun.
	if unmet and party.phase == Party.Phase.LOBBY and FileAccess.file_exists(_host.save_path):
		_unmet = true
		return
	if not _held["closed"]:
		_close("closed" if unmet else "left")
	hand_over()


func _begin(party: Party) -> void:
	var yes: Variant = allowed.call() if allowed.is_valid() else false
	var alone: bool = _host.get_script() == PartyAlone
	_players = Players.new()
	_round = null
	_at_ms = 0
	_played = party.games_played
	_phase = Party.Phase.LOBBY
	_held = {
		"seed": party.party_seed, "allowed": typeof(yes) == TYPE_BOOL and yes == true, "alone": alone, "closed": false,
		"own": _own_settings(),
	}
	var phone: bool = _host.is_phone.call()
	var info := {
		"length": party.length, "played": party.games_played, "way": "alone" if alone else "phone" if phone else "screen",
		"players": party.players.size(), "settings": _settings(party),
	}
	var now: float = clock.call()
	var last := Store.read(folder, Store.LAST)
	var ended: float = last.get("ended", _ended_at)
	if ended >= 0.0:
		info["afterS"] = clampi(int(now - ended), 0, MOST_AFTER_S)
	var on := {"type": host_type if host_type != "" else "phone" if phone else "pc",
		"app": "new %s" % ProjectSettings.get_setting("application/config/version", "")}
	if not device.is_empty():
		on["device"] = device
	_record = {
		"schema": SCHEMA, "id": Crypto.new().generate_random_bytes(16).hex_encode(),
		"date": Time.get_date_string_from_unix_time(int(now)), "durationS": 0, "host": on,
		"party": info, "rounds": [],
	}


func _changed(party: Party) -> void:
	var before := _phase
	var games := _played
	_phase = party.phase
	_played = maxi(_played, party.games_played)
	var info: Dictionary = _record["party"]
	info["played"] = _played
	info["players"] = _players.numbers().size()
	if _round != null and party.phase != Party.Phase.GAME:
		var rounds: Array = _record["rounds"]
		rounds.append(_round.done(_host))
		_round = null
	if party.phase == Party.Phase.GAME and _round == null:
		_round = Round.new(_host, _players.numbers())
	if party.phase == Party.Phase.END:
		_close("end" if _played >= party.length else "left", before)
	elif party.phase == Party.Phase.LOBBY:
		_close("left", before)
		hand_over()
	elif _played != games:
		_save()


# `before`: the phase it ended from; LOBBY, which no party ends from, leaves the one last seen.
func _close(ended: String, before := Party.Phase.LOBBY) -> void:
	var from := before if before != Party.Phase.LOBBY else _phase
	_held["closed"] = true
	_round = null
	var info: Dictionary = _record["party"]
	info["ended"] = ended
	var name: String = Party.Phase.find_key(from)
	info["endedIn"] = name.to_lower()
	_record["durationS"] = snappedf(_at_ms / 1000.0, 0.01)
	_ended_at = clock.call()
	if _may_write():
		Store.write(folder, Store.LAST, {"ended": _ended_at})
	_save()


func _yes_now() -> bool:
	return allowed.is_valid() and SharedPart.is_yes(allowed.call())


## Disk only for a party that began with a yes and still has it.
func _may_write() -> bool:
	return SharedPart.is_yes(_held.get("allowed")) and _yes_now()


# Of a player without a yes nothing is written: no tally, nothing handed in, no entry in a round.
func _save() -> void:
	if not _may_write():
		return
	collect()
	var saved := OpenPart.of(_record, _players.state, _handed, _held["alone"])
	saved.merge({"held": _held, "at_ms": _at_ms, "played": _played, "phase": _phase, "times": times.state()})
	Store.write(folder, Store.OPEN, saved)


func _on_happened(events: Array[RallySimEvent]) -> void:
	if _round != null:
		_round.count.rally_events(events)


# The host clears the Shape Race's events in each of its pictures, so they are read in each.
func _listen() -> void:
	var shape := _host.shape
	if shape != null and not shape.events.is_empty():
		_round.count.shape_events(shape.events, shape.event_sides)


func _settings(party: Party) -> Dictionary:
	var setup := _host.setup
	var sound := MusicChoices.load_from(MusicChoices.default_path)
	var options := _host.options
	return {
		"laps": options.laps, "speed": snappedf(options.car_speed, 0.01),
		"bump": snappedf(options.bump_strength, 0.01), "puzzles": setup.puzzles(),
		"puzzleTimeS": setup.puzzle_time_s(), "games": setup.game_choice(), "oneTeam": party.one_team,
		"music": sound.volume, "sounds": sound.sounds, "voices": sound.voices,
	}


# The settings of the players on this device.
func _own_settings() -> Dictionary:
	var tuning := Tuning.from_text(TextFile.new(tuning_path).read())
	return {
		"camera": _host.options.camera_view, "tilt": snappedf(_host.options.camera_tilt_deg, 0.01),
		"stick": snappedf(tuning.stick_size, 0.01), "floating": tuning.floating_stick,
	}
