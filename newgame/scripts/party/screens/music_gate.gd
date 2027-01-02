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
const MasterLimit := preload("res://scripts/sound/master_limit.gd")
const SettingsGate := preload("res://scripts/party/screens/settings_gate.gd")

## The title and the get-ready card; the lobby, the teams and Settings; the goal, the results and the board; the
## winners' moment and the party's end.
const PAGE_FILE := MusicList.PAGE_FILE
const CALM_FILE := "calm-1.ogg"
const TOWN_FILE := "town-1.ogg"
const WIN_FILE := "pop-a.ogg"
## A Shape Race puzzle's last seconds, which play the busier version.
const BUSY_LAST_S := 10.0

## Tests replace it, so that none needs the music files.
static var default_loader: Callable = func() -> MusicLoader: return MusicLoader.new()

var player := MusicPlayer.new()
## The sound effects' gate, which follows the "Sounds" loudness.
var effects := EffectsGate.new()
## The two who talk during the games: on or off by their own choice.
var hosts := HostsGate.new()
## Settings, whose pages have their own piece before a game.
var _settings: SettingsGate

## How often the piece was looked up: only when the page, the game or a choice changed.
var lookups := 0

## The piece wanted (null for none), its file's path and its drum layer's ("" for none).
var _piece: MusicList.Piece
var _path := ""
var _drums := ""
## What it was looked up for.
var _party: Party
var _turn := 0
var _joined := false
var _row := ""
var _at_settings := false
var _choices: Choices
var _picks := 0
var _list: MusicList


func _init(settings: SettingsGate) -> void:
	_settings = settings
	name = "MusicGate"
	MasterLimit.ensure()
	player.loader = default_loader.call()
	add_child(player)
	add_child(effects)
	add_child(hosts)


## The title's player goes on as this gate's own, where it hangs: taken out of the tree it would stop.
func take_over(held: MusicPlayer) -> void:
	player.free()
	player = held
	# The player just freed had set the bus silent as it came up.
	held.set_bus_again()


func _exit_tree() -> void:
	if player.get_parent() != self:
		player.queue_free()


## Call every picture. `joined`: this device is somebody else's controller. `finger`: this screen can be touched.
## `pages`: the points pages, for the effects. `shapes`: the Shape Race's pages, for the hosts.
func follow(host: HostPage, joined: bool, finger := false, pages: PointsGate = null,
		shapes: ShapeGate = null) -> void:
	var party: Party = null
	if host != null and host.party_host != null:
		party = host.party_host.party
	var choices := Choices.current()
	var row := _chosen_row()
	if _is_other_page(party, joined, row) or _is_other_choice(choices):
		_look_up(party, choices, joined, row)
	hosts.follow(host, joined, choices.voices, shapes)
	effects.under_voices(hosts.talk.is_on(), hosts.talk.duck_share())
	effects.follow(host, joined, finger, choices.sounds, pages)
	player.set_volume(choices.volume)
	# Quieter in a pause, but not while a piece is being picked there.
	player.set_quiet(party != null and party.paused and row == "")
	# The deeper of the two: under a crowd and a sentence at once the music does not go down twice.
	player.set_duck(minf(effects.player.duck_db(), hosts.talk.music_duck_db()))
	player.set_busy(_shape_ending(host, party, shapes))
	if _piece == null:
		player.want("")
	else:
		# A game's piece starts at its beginning; the pages' pieces go on where they were.
		var from_start := _piece.game == "rally" or _piece.game == "shape"
		player.want(_path, _piece.loop_at_s, _drums, _piece.layer, from_start)


## Whether another page or game shows than at the last look: the party's turn goes up with each of its pages.
func _is_other_page(party: Party, joined: bool, row: String) -> bool:
	return party != _party or (party != null and party.turn != _turn) or joined != _joined or row != _row \
			or (_settings.page != null) != _at_settings


## Whether another piece was chosen, or the choices or the list are other ones.
func _is_other_choice(choices: Choices) -> bool:
	return choices != _choices or choices.picks != _picks or MusicList.shared() != _list


func _look_up(party: Party, choices: Choices, joined: bool, row: String) -> void:
	lookups += 1
	var list := MusicList.shared()
	_party = party
	_turn = 0 if party == null else party.turn
	_joined = joined
	_row = row
	_at_settings = _settings.page != null
	_choices = choices
	_picks = choices.picks
	_list = list
	_piece = null
	if not joined:
		_piece = piece_of(party, choices, list, _at_settings) if row == "" else choices.piece_for(row, list)
	_path = "" if _piece == null else list.path_of(_piece)
	_drums = "" if _piece == null or _piece.layer == null else list.folder.path_join(_piece.layer.file)


## `party` is null before there is one. In a game Settings keeps the game's piece, so that a choice is heard live.
static func piece_of(party: Party, choices: Choices, list: MusicList, at_settings := false) -> MusicList.Piece:
	if party == null:
		return list.by_file(CALM_FILE if at_settings else PAGE_FILE)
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


static func is_last_seconds(time_left_s: float) -> bool:
	return time_left_s <= BUSY_LAST_S


## Whether the Shape Race on the screen is in its puzzle's last seconds. A puzzle done early never gets there, and the
## next one has its whole time again.
static func _shape_ending(host: HostPage, party: Party, shapes: ShapeGate) -> bool:
	if shapes == null or party == null or party.phase != Party.Phase.GAME or party.kind() != Result.Game.SHAPE_RACE:
		return false
	if shapes.scene != null:
		return shapes.scene.game != null and is_last_seconds(shapes.scene.game.time_left_s)
	var game := host.party_host.shape
	return game != null and game.game_match != null and is_last_seconds(game.game_match.time_left_s)


## The game of the music row that has the focus; "" for none, and for the loudness row.
func _chosen_row() -> String:
	var focus := get_viewport().gui_get_focus_owner()
	if focus == null or not focus.has_meta(MusicRow.GAME_META):
		return ""
	return focus.get_meta(MusicRow.GAME_META)
