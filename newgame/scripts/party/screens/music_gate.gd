## Which piece plays on this device: the title's, the lobby's, the town's, the winners' or the running game's chosen
## one, and while a music row is chosen that row's game's, so that it is heard as it is picked. A device that joined
## somebody plays none.
extends Node

const MusicPlayer := preload("res://scripts/sound/music_player.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const MusicList := preload("res://scripts/sound/music_list.gd")
const Choices := preload("res://scripts/sound/music_choices.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const MusicRow := preload("res://scripts/party/screens/music_row.gd")
const EffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const HostsGate := preload("res://scripts/party/screens/hosts_gate.gd")
const PointsGate := preload("res://scripts/party/screens/points_gate.gd")
const ShapeGate := preload("res://scripts/party/screens/shape_gate.gd")

## The title and the get-ready card; the lobby, the teams and Settings; the goal, the results and the board; the
## winners' moment and the party's end.
const PAGE_FILE := "dance-c.ogg"
const CALM_FILE := "calm-1.ogg"
const TOWN_FILE := "town-1.ogg"
const WIN_FILE := "pop-a.ogg"

## Tests replace it, so that none needs the music files.
static var default_loader: Callable = func() -> MusicLoader: return MusicLoader.new()

var player := MusicPlayer.new()
## The sound effects' gate, which follows the "Sounds" loudness.
var effects := EffectsGate.new()
## The two who talk during the games: on or off by their own choice.
var hosts := HostsGate.new()


func _init() -> void:
	name = "MusicGate"
	player.loader = default_loader.call()
	add_child(player)
	add_child(effects)
	add_child(hosts)


## Call every picture. `joined`: this device is somebody else's controller. `finger`: this screen can be touched.
## `pages`: the points pages, for the effects. `shapes`: the Shape Race's pages, for the hosts.
## `settings_open`: Settings or one of its pages is up.
func follow(host: HostPage, joined: bool, finger := false, pages: PointsGate = null,
		shapes: ShapeGate = null, settings_open := false) -> void:
	var party: Party = null
	if host != null and host.party_host != null:
		party = host.party_host.party
	var choices := Choices.current()
	var list := MusicList.shared()
	var piece: MusicList.Piece = null
	var row := _chosen_row()
	if not joined:
		piece = piece_of(party, choices, list, settings_open) if row == "" else choices.piece_for(row, list)
	hosts.follow(host, joined, choices.voices, shapes)
	effects.under_voices(hosts.talk.is_on(), hosts.talk.duck_share())
	effects.follow(host, joined, finger, choices.sounds, pages)
	player.set_volume(choices.volume)
	# Quieter in a pause, but not while a piece is being picked there.
	player.set_quiet(party != null and party.paused and row == "")
	# The deeper of the two: under a crowd and a sentence at once the music does not go down twice.
	player.set_duck(minf(effects.player.duck_db(), hosts.talk.music_duck_db()))
	if piece == null:
		player.want("")
	else:
		player.want(list.path_of(piece), piece.loop_at_s)


## `party` is null before there is one. In a game Settings keeps the game's piece, so that a choice is heard live.
static func piece_of(party: Party, choices: Choices, list: MusicList, settings_open := false) -> MusicList.Piece:
	if party == null:
		return list.by_file(CALM_FILE if settings_open else PAGE_FILE)
	match party.phase:
		Party.Phase.GAME:
			var game := "shape" if party.kind() == Result.Game.SHAPE_RACE else "rally"
			return choices.piece_for(game, list)
		Party.Phase.LOBBY, Party.Phase.TEAMS:
			return list.by_file(CALM_FILE)
		Party.Phase.GOAL, Party.Phase.RESULTS, Party.Phase.BOARD:
			return list.by_file(TOWN_FILE)
		Party.Phase.REWARD, Party.Phase.END:
			return list.by_file(WIN_FILE)
	return list.by_file(PAGE_FILE)


## The game of the music row that has the focus; "" for none, and for the loudness row.
func _chosen_row() -> String:
	var focus := get_viewport().gui_get_focus_owner()
	if focus == null or not focus.has_meta(MusicRow.GAME_META):
		return ""
	return focus.get_meta(MusicRow.GAME_META)
