## Hosting over the shell: the host, the lobby, setup and its More. It opens and closes them; the shell says which of
## them shows and hears what the party was asked here.
extends RefCounted

## The party changed here, or a page over the lobby closed: the pages have to follow.
signal changed
## The lobby's Back.
signal back_chosen
## A page was added and needs its place.
signal added

const Asks := preload("res://scripts/party/party_asks.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Lobby := preload("res://scripts/party/screens/lobby_page.gd")
const Setup := preload("res://scripts/party/screens/setup_page.gd")
const More := preload("res://scripts/party/screens/more_page.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")

## Null until open().
var host: HostPage
var lobby: Lobby
## Null unless open.
var setup: Setup
var more: More
## Where More keeps the race's choices.
var race_file: RaceFile

var _shell: Control


func _init(shell: Control) -> void:
	_shell = shell


## Hosts a new party and opens its lobby.
func open(tv: bool) -> void:
	_open_host(HostPage.new())
	_open_lobby(tv)


## One step back: More, then setup, then hosting itself. False when that last step was taken.
func go_back() -> bool:
	if more != null:
		_close_more()
		return true
	if setup != null:
		_leave_setup()
		return true
	_shell.remove_child(lobby)
	lobby.queue_free()
	lobby = null
	_close_host()
	return false


## Says whether another page stands where the lobby is; `rally` is the race on the screen, or null.
func stand_behind(covered: bool, _rally: RallyPage) -> void:
	if lobby.visible == covered:
		lobby.visible = not covered
		if not covered:
			lobby.focus_start()


func close_setup() -> void:
	if more != null:
		_close_more()
	_shell.remove_child(setup)
	setup.queue_free()
	setup = null


func lay_out(area: Rect2) -> void:
	if lobby != null:
		lobby.lay_out(area)
	if setup != null:
		setup.lay_out(area)
	if more != null:
		more.lay_out(area)


func _open_lobby(tv: bool) -> void:
	lobby = Lobby.new()
	lobby.tv = tv
	lobby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby.back_chosen.connect(back_chosen.emit)
	lobby.start_chosen.connect(_on_start)
	_shell.add_child(lobby)
	added.emit()
	lobby.show_host(host)


func _open_host(page: HostPage) -> void:
	host = page
	host.race_file = race_file
	_shell.add_child(host)
	# A saved party is not offered yet, so every party is a new one.
	if host.start():
		host.open_party()


# Out of the tree at once, so the phones are told and the port is free before anything else happens.
func _close_host() -> void:
	_shell.remove_child(host)
	host.queue_free()
	host = null


## The lobby's Start: how many games, before the party starts.
func _on_start(_turn: int) -> void:
	lobby.visible = false
	_open_setup()


func _open_setup() -> void:
	setup = Setup.new()
	setup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup.back_chosen.connect(_leave_setup)
	setup.length_chosen.connect(_on_length)
	setup.start_chosen.connect(_on_setup_start)
	setup.more_chosen.connect(_open_more)
	_shell.add_child(setup)
	added.emit()
	setup.show_host(host)


## Back from setup, to the lobby as it was.
func _leave_setup() -> void:
	close_setup()
	changed.emit()


func _on_length(games: int) -> void:
	host.party_host.set_length(games)
	setup.refresh()


func _on_setup_start(turn: int) -> void:
	host.party_host.ask(Asks.What.START, turn)
	changed.emit()


## Whether one plays on this device, with no phones: More then offers the puzzle rows.
func _plays_alone() -> bool:
	return false


## Setup's More.
func _open_more() -> void:
	setup.visible = false
	more = More.new()
	more.alone = _plays_alone()
	more.race_file = race_file
	more.setup_file = SetupFile.new()
	more.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	more.back_chosen.connect(_close_more)
	more.race_saved.connect(host.party_host.read_choices)
	_shell.add_child(more)
	added.emit()
	more.show_page()


func _close_more() -> void:
	_shell.remove_child(more)
	more.queue_free()
	more = null
	setup.visible = true
	setup.focus_more()
