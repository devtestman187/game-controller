## When the two hosts talk: on the screen that shows the game, while their switch is on. It reads the party every picture
## and lets each game's reader (hosts_rally.gd, hosts_shape.gd) tell the player of the lines. It only reads. A device
## that joined somebody is silent.
extends Node

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const RaceEar := preload("res://scripts/party/screens/race_ear.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Shape := preload("res://scripts/party/screens/hosts_shape.gd")
const ShapeGate := preload("res://scripts/party/screens/shape_gate.gd")
const Match := preload("res://scripts/shape/shape_match.gd")

## Tests replace both, so that none reads the recordings.
static var default_loader: Callable = func() -> MusicLoader: return MusicLoader.new()
static var default_exists: Callable = func(path: String) -> bool: return ResourceLoader.exists(path)

var talk := Talk.new()

var _rally := Rally.new(talk)
var _ear := RaceEar.new(_rally.hear, _hear_race)
## Whether this screen says anything of the party.
var _listening := false
var _loading := false
var _shape := Shape.new(talk)
var _shape_loading := false
## The match whose players' colors are held, in its players' order.
var _colored: Match
var _colors: Array[int] = []


func _init() -> void:
	name = "HostsGate"
	talk.takes.loader = default_loader.call()
	talk.takes.exists = default_exists
	add_child(talk)


## Call every picture. `joined`: this device is somebody else's controller. `voices`: the hosts are switched on. The
## recordings are asked for with the first party, the Shape Race's as its sides are picked or its card stands.
## `shapes`: the shell's Shape Race pages.
func follow(host: HostPage, joined: bool, voices: bool, shapes: ShapeGate = null) -> void:
	talk.set_on(voices and not joined)
	if not talk.is_on():
		# Off, they were let go.
		_loading = false
		_shape_loading = false
	var party: Party = null
	if host != null and host.party_host != null:
		party = host.party_host.party
	_listening = talk.is_on() and party != null
	if not _listening:
		_rally.leave()
		_shape.leave()
		_colored = null
		talk.forget()
		return
	if not _loading:
		_loading = true
		talk.load_ahead(Rally.slugs())
	talk.colorblind = PlayerColors.active() != PlayerColors.EVERYONE
	talk.hold(party.paused)
	if not _ear.follow(host):
		_rally.leave()
	_follow_shape(host, party, shapes)


# The Shape Race is read while its page is on the screen, also under the results: the ending is told over them.
func _follow_shape(host: HostPage, party: Party, shapes: ShapeGate) -> void:
	var up := shapes != null and shapes.up()
	if not _shape_loading and (up or _shape_near(party)):
		_shape_loading = true
		talk.load_ahead(Shape.slugs())
	if not up:
		_shape.leave()
		_colored = null
		return
	var scene := shapes.scene
	if scene != null:
		if scene.game != null:
			_shape.picture_alone(scene.game, scene.player_look.color)
		return
	var game := host.party_host.shape
	if game == null or game.game_match == null:
		return
	if game.game_match != _colored:
		_colored = game.game_match
		_colors.clear()
		for i in mini(party.players.size(), _colored.player_count()):
			_colors.append(party.players[i].look.color)
	_shape.picture(_colored, _colors)


static func _shape_near(party: Party) -> bool:
	return (party.phase == Party.Phase.TEAMS or party.phase == Party.Phase.CARD) \
		and party.kind() == Result.Game.SHAPE_RACE


func _hear_race(host: HostPage) -> void:
	if not _listening:
		return
	talk.hold(host.party_host.party.paused)
	_rally.picture(host.party_host.race.session, host.party_host.resume_left_ms)
