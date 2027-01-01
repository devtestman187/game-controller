## When the two hosts talk: on the screen that shows the game, while their switch is on. It reads the party every picture
## and lets each game's reader (the Rally's: hosts_rally.gd) tell the player of the lines. It only reads. A device that
## joined somebody is silent.
extends Node

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## Tests replace both, so that none reads the recordings.
static var default_loader: Callable = func() -> MusicLoader: return MusicLoader.new()
static var default_exists: Callable = func(path: String) -> bool: return ResourceLoader.exists(path)

var talk := Talk.new()

var _rally := Rally.new(talk)
## The host whose race is listened to, and whether this screen says anything of it.
var _heard: HostPage
var _listening := false
var _loading := false


func _init() -> void:
	name = "HostsGate"
	talk.takes.loader = default_loader.call()
	talk.takes.exists = default_exists
	add_child(talk)


## Call every picture. `joined`: this device is somebody else's controller. `voices`: the hosts are switched on. The
## recordings are asked for with the first party.
func follow(host: HostPage, joined: bool, voices: bool) -> void:
	talk.set_on(voices and not joined)
	var party: Party = null
	if host != null and host.party_host != null:
		party = host.party_host.party
	_listening = talk.is_on() and party != null
	if not _listening:
		_rally.leave()
		talk.forget()
		return
	if not _loading:
		_loading = true
		talk.load_ahead(Rally.slugs())
	talk.colorblind = PlayerColors.active() != PlayerColors.EVERYONE
	_listen_to(host)
	talk.hold(party.paused)
	if _raced(host):
		_hear_race()
	else:
		_rally.leave()


# The race is heard again right after each of the host's pictures, so that a number is called with the one it shows.
func _listen_to(host: HostPage) -> void:
	if host == _heard:
		return
	_heard = host
	host.party_host.race.happened.connect(_rally.hear)
	host.stepped.connect(_hear_race)


# From the results on party.kind() is the next game's, so there the last result says whose they are.
func _raced(host: HostPage) -> bool:
	var party := host.party_host.party
	if host.party_host.race.session == null:
		return false
	if party.phase == Party.Phase.RESULTS:
		return party.last_result != null and party.last_result.kind == Result.Game.RALLY
	return party.phase == Party.Phase.GAME and party.kind() == Result.Game.RALLY


func _hear_race() -> void:
	if not _listening or not is_instance_valid(_heard) or not _raced(_heard):
		return
	var party_host := _heard.party_host
	talk.hold(party_host.party.paused)
	_rally.picture(party_host.race.session, party_host.resume_left_ms)
