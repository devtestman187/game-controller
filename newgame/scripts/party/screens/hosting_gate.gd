## Hosting over the shell: the host, the lobby, setup and its More, and before them the question about a saved party.
## It opens and closes them; the shell says which of them shows and hears what the party was asked here.
extends RefCounted

## The party changed here, or a page over the lobby closed: the pages have to follow.
signal changed
## The lobby's Back.
signal back_chosen
## The lobby's Settings.
signal settings_chosen
## A page was added and needs its place.
signal added
## The lobby's town came onto the screen or left it.
signal town_changed

const Asks := preload("res://scripts/party/party_asks.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const StatsGate := preload("res://scripts/stats/stats_gate.gd")
const Lobby := preload("res://scripts/party/screens/lobby_page.gd")
const Setup := preload("res://scripts/party/screens/setup_page.gd")
const More := preload("res://scripts/party/screens/more_page.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const GoOnPage := preload("res://scripts/party/screens/go_on_page.gd")
const LookPage := preload("res://scripts/party/screens/look_page.gd")
const NamePage := preload("res://scripts/party/screens/name_page.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Pages := preload("res://scripts/party/screens/shell_pages.gd")

## The picking page and the name page over it, in "Play here" only; null unless open. The picking page keeps its own
## quick-tap guard, so the shell lets its time pass and asks it about Back.
var picking: LookPage
var namer: NamePage
## Null until open().
var host: HostPage
var lobby: Lobby
## The big screen's one town, from the lobby until hosting ends; null before that. Put away until a page shows it.
var town: TownGate
## Null unless a saved party is being asked about; there is then no lobby and no party yet.
var question: GoOnPage
## Null unless open.
var setup: Setup
var more: More
## Where More keeps the race's choices.
var race_file: RaceFile

var _shell: Control


func _init(shell: Control) -> void:
	_shell = shell


## Hosts a new party and opens its lobby; with a saved party it asks first.
func open(tv: bool) -> void:
	if StatsGate.current != null:
		StatsGate.current.set("tv", tv)
	_open_host(HostPage.new(), true)
	if host.problem() == "" and host.party_host.party == null:
		_open_question(tv)
	else:
		_open_lobby(tv)


## One step back: More, then setup, then hosting itself. False when that last step was taken.
func go_back() -> bool:
	if more != null:
		_close_more()
		return true
	if setup != null:
		_leave_setup()
		return true
	if question != null:
		_close_question()
		_close_host()
		return false
	Pages.close(lobby)
	lobby = null
	_close_host()
	return false


## The page a press would land on; null where none of these is seen, and on the picking page, which keeps its own watch.
func front_page() -> Control:
	return Pages.in_front([more, setup, question, lobby, namer])


## Says whether another page stands where the lobby is; `rally` is the race on the screen, or null.
func stand_behind(covered: bool, _rally: RallyPage) -> void:
	if lobby.visible == covered:
		lobby.visible = not covered
		if not covered:
			lobby.focus_start()


func close_setup() -> void:
	if more != null:
		_close_more()
	Pages.close(setup)
	setup = null


func lay_out(area: Rect2) -> void:
	if lobby != null:
		lobby.lay_out(area)
	if setup != null:
		setup.lay_out(area)
	if more != null:
		more.lay_out(area)
	if question != null:
		question.lay_out(area)


func _open_lobby(tv: bool) -> void:
	town = TownGate.new()
	town.set_shown(false)
	_shell.add_child(town)
	lobby = _new_lobby()
	lobby.tv = tv
	lobby.back_chosen.connect(back_chosen.emit)
	lobby.start_chosen.connect(_on_start)
	lobby.settings_chosen.connect(settings_chosen.emit)
	lobby.town_changed.connect(town_changed.emit)
	Pages.open(_shell, lobby)
	added.emit()
	lobby.show_host(host, town)


func _new_lobby() -> Lobby:
	return Lobby.new()


## With `ask`, a saved party is left to the question: the server takes its seats only before the first step.
func _open_host(page: HostPage, ask := false) -> void:
	host = page
	host.race_file = race_file
	_shell.add_child(host)
	var started := host.start()
	StatsGate.join(host)
	if started and not (ask and host.has_saved()):
		host.open_party()


func _open_question(tv: bool) -> void:
	question = GoOnPage.new()
	question.go_on_chosen.connect(_on_go_on.bind(tv))
	question.new_chosen.connect(_on_new_party.bind(tv))
	question.back_chosen.connect(back_chosen.emit)
	Pages.open(_shell, question)
	added.emit()
	question.focus_start()


func _close_question() -> void:
	Pages.close(question)
	question = null


## The question stays when going on failed and can be tried again.
func _on_go_on(tv: bool) -> void:
	if host.go_on():
		_close_question()
		_open_lobby(tv)
		changed.emit()
	elif host.problem() != "" or not host.has_saved():
		_start_new(tv)


func _on_new_party(tv: bool) -> void:
	host.party_host.forget_saved()
	_start_new(tv)


func _start_new(tv: bool) -> void:
	_close_question()
	host.open_party()
	_open_lobby(tv)


# Out of the tree at once, so the phones are told and the port is free before anything else happens.
func _close_host() -> void:
	Pages.close(host)
	host = null
	if town != null:
		Pages.close(town)
		town = null


## The lobby's Start: how many games, before the party starts.
func _on_start(_turn: int) -> void:
	lobby.visible = false
	_open_setup()


func _open_setup() -> void:
	setup = Setup.new()
	setup.back_chosen.connect(_leave_setup)
	setup.length_chosen.connect(_on_length)
	setup.start_chosen.connect(_on_setup_start)
	setup.more_chosen.connect(_open_more)
	Pages.open(_shell, setup)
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
	# With phones the rows about Shape Race are there where the host can run it; its list of kinds says so.
	more.phone_rows = host.party_host.party.offered.has(Result.Game.SHAPE_RACE)
	more.race_file = race_file
	more.setup_file = SetupFile.new()
	more.back_chosen.connect(_close_more)
	more.race_saved.connect(host.party_host.read_choices)
	Pages.open(_shell, more)
	added.emit()
	more.show_page()


func _close_more() -> void:
	Pages.close(more)
	more = null
	setup.visible = true
	setup.focus_more()
