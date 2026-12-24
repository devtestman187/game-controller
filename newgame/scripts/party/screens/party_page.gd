## The party's shell (a scene of start.gd's contract): the paper and the pages on it. It knows what kind of device this
## is, tells which way in was chosen, and hosts for the "host" choice. A hidden page is not refreshed.
extends Control

signal finished
signal back_requested
## &"host", &"join" or &"play".
signal asked(choice: StringName)

const Flags := preload("res://scripts/flags.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Device := preload("res://scripts/device.gd")
const ShapeDevice := preload("res://scripts/shape/shape_device.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Lobby := preload("res://scripts/party/screens/lobby_page.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Setup := preload("res://scripts/party/screens/setup_page.gd")
const Party := preload("res://scripts/party/party.gd")
const More := preload("res://scripts/party/screens/more_page.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const ResultsPage := preload("res://scripts/party/screens/results_page.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const EndPage := preload("res://scripts/party/screens/end_page.gd")
const PausePage := preload("res://scripts/party/screens/pause_page.gd")
const PauseGate := preload("res://scripts/party/screens/pause_gate.gd")

enum Kind { PHONE, BIG, TV }

## The title's main button and the row above it, per kind of device. A TV only hosts.
const MAIN_WAY: Dictionary[Kind, StringName] = {Kind.PHONE: &"join", Kind.BIG: &"host", Kind.TV: &"host"}
const OTHER_WAYS: Dictionary[Kind, Array] = {
	Kind.PHONE: [&"play", &"host"], Kind.BIG: [&"join", &"play"], Kind.TV: []}

var flags: Flags
## Set before adding to the tree to replace the safe area (safe_area.gd).
var safe: Variant = null
## Set before adding to the tree to stand for another device (tests, pictures).
var kind: Kind = device_kind()
var title: Title = Title.new()
## The party being hosted; null on the title.
var host: HostPage
## The page on the party being hosted; null on the title.
var lobby: Lobby
## The page before a party starts, over the lobby; null unless open.
var setup: Setup
## Setup's More, over it; null unless open.
var more: More
## Where More keeps the race's choices; set before adding to the tree to replace it (tests).
var race_file: RaceFile = RaceFile.new()
## The race, in place of the pages; null unless one is on the screen.
var rally: RallyPage
## The get-ready card, in place of the pages before a game; null unless the party is on it.
var card: CardPage
## The results, over the finished race; null unless the party is on them.
var results: ResultsPage
## The points between two games, in place of the lobby; null unless the party is on it.
var board: BoardPage
## Who won the party, in place of the lobby; null unless the party is over.
var ending: EndPage
## Pause, over everything; null unless the party waits.
var pause: PausePage:
	get:
		return _pause.page
## The picture choices of the race; start.gd sets the game's own.
var graphics: Graphics
## Whether this big screen has a touch screen; a test replaces it.
var has_touch: Callable = func() -> bool: return DisplayServer.is_touchscreen_available()

var _paper := Parts.paper()
var _pause := PauseGate.new(self)
## The party's turn as the pages show it.
var _shown_turn := 0


static func device_kind() -> Kind:
	if Device.is_tv():
		return Kind.TV
	return Kind.PHONE if ShapeDevice.here() else Kind.BIG


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_paper)
	var others: Array[StringName] = []
	others.assign(OTHER_WAYS[kind])
	title.build(MAIN_WAY[kind], others)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.chosen.connect(asked.emit)
	title.test_pages.connect(back_requested.emit)
	title.visibility_changed.connect(_layout)
	asked.connect(_on_asked)
	add_child(title)
	_pause.asked.connect(_ask)
	resized.connect(_layout)
	_layout()
	title.main.grab_focus()
	# A TV is the big screen: it goes straight to the lobby, and the title waits behind it.
	if kind == Kind.TV:
		asked.emit(&"host")


## For start.gd's Back: from the lobby to the title. False on the title, which has no step to go back to.
func go_back() -> bool:
	if host == null:
		return false
	# Back in Pause keeps playing. From the card to the board it asks for Pause, as the corner button does; it never
	# leaves the party from there.
	if pause != null:
		pause.keep_playing()
		return true
	if rally != null:
		rally.pause.emit()
		return true
	if card != null:
		card.pause.emit()
		return true
	if board != null:
		board.pause.emit()
		return true
	if more != null:
		_close_more()
		return true
	if setup != null:
		_leave_setup()
		return true
	remove_child(lobby)
	lobby.queue_free()
	lobby = null
	# Out of the tree at once, so the phones are told and the port is free before anything else happens.
	remove_child(host)
	host.queue_free()
	host = null
	title.visible = true
	title.main.grab_focus()
	return true


func _on_asked(choice: StringName) -> void:
	if choice != &"host" or host != null:
		return
	title.visible = false
	host = HostPage.new()
	add_child(host)
	# A saved party is not offered yet, so every party is a new one.
	if host.start():
		host.open_party()
	_open_lobby()
	host.stepped.connect(_follow)


## Puts the pages of the party's phase on the screen, whoever changed it: the card before a game, the race in it, the
## results over the finished race, the board between games, the end, else the lobby. A covered page is hidden and not
## refreshed.
func _follow() -> void:
	var phase: Party.Phase = host.party_host.party.phase
	# A party that left the lobby, from here or by a phone, has no use for setup.
	if setup != null and phase != Party.Phase.LOBBY:
		_close_setup()
	_follow_race(phase)
	_follow_results(phase)
	_follow_board(phase)
	_follow_end(phase)
	_follow_card(phase)
	var covered := setup != null or card != null or rally != null or board != null or ending != null
	if lobby.visible == covered:
		lobby.visible = not covered
		if not covered:
			lobby.focus_start()
	_paper.visible = rally == null
	_shown_turn = host.party_host.party.turn
	var behind: Button = null
	if results != null:
		behind = results.next
	elif board != null:
		behind = board.next
	_pause.follow(host, behind)


## A finger's "Pause" or Back.
func _on_pause() -> void:
	_ask(_shown_turn, Asks.What.PAUSE)


## The race takes the pages' place in the game and stays under the results.
func _follow_race(phase: Party.Phase) -> void:
	var racing := host.party_host.race.session != null \
		and (phase == Party.Phase.GAME or (rally != null and phase == Party.Phase.RESULTS))
	if racing == (rally != null):
		return
	if racing:
		_open_race()
	else:
		_close_race()


func _follow_results(phase: Party.Phase) -> void:
	var shown := rally != null and phase == Party.Phase.RESULTS
	if shown == (results != null):
		return
	if not shown:
		remove_child(results)
		results.queue_free()
		results = null
		return
	results = ResultsPage.new()
	results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results.next_chosen.connect(_on_next)
	add_child(results)
	_layout()
	results.show_host(host)


func _follow_board(phase: Party.Phase) -> void:
	var shown := phase == Party.Phase.BOARD
	if shown == (board != null):
		return
	if not shown:
		remove_child(board)
		board.queue_free()
		board = null
		return
	board = BoardPage.new()
	board.finger = _finger()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.next_chosen.connect(_on_next)
	board.pause.connect(_on_pause)
	add_child(board)
	_layout()
	board.show_host(host)


func _follow_end(phase: Party.Phase) -> void:
	var shown := phase == Party.Phase.END
	if shown == (ending != null):
		return
	if not shown:
		remove_child(ending)
		ending.queue_free()
		ending = null
		return
	ending = EndPage.new()
	ending.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ending.again_chosen.connect(_ask.bind(Asks.What.AGAIN))
	ending.fresh_chosen.connect(_ask.bind(Asks.What.FRESH))
	add_child(ending)
	_layout()
	ending.show_host(host)


func _follow_card(phase: Party.Phase) -> void:
	var shown := phase == Party.Phase.CARD
	if shown == (card != null):
		return
	if not shown:
		remove_child(card)
		card.queue_free()
		card = null
		return
	card = CardPage.new()
	card.finger = _finger()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.pause.connect(_on_pause)
	add_child(card)
	_layout()
	card.show_host(host)


func _on_next(turn: int) -> void:
	_ask(turn, Asks.What.NEXT)


## A page's button, asked with the turn that page showed.
func _ask(turn: int, what: Asks.What) -> void:
	host.party_host.ask(what, turn)
	_follow()


func _finger() -> bool:
	return kind != Kind.TV and has_touch.call()


func _open_race() -> void:
	if graphics == null:
		graphics = Graphics.new()
	rally = RallyPage.new()
	rally.graphics = graphics
	rally.finger = _finger()
	rally.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rally.pause.connect(_on_pause)
	add_child(rally)
	_layout()
	rally.show_host(host)


func _close_race() -> void:
	remove_child(rally)
	rally.queue_free()
	rally = null


func _open_lobby() -> void:
	lobby = Lobby.new()
	lobby.tv = kind == Kind.TV
	lobby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby.back_chosen.connect(go_back)
	lobby.start_chosen.connect(_on_start)
	add_child(lobby)
	_layout()
	lobby.show_host(host)


## The lobby's Start: how many games, before the party starts.
func _on_start(_turn: int) -> void:
	lobby.visible = false
	setup = Setup.new()
	setup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup.back_chosen.connect(_leave_setup)
	setup.length_chosen.connect(_on_length)
	setup.start_chosen.connect(_on_setup_start)
	setup.more_chosen.connect(_open_more)
	add_child(setup)
	_layout()
	setup.show_host(host)


## Back from setup, to the lobby as it was.
func _leave_setup() -> void:
	_close_setup()
	_follow()


func _on_length(games: int) -> void:
	host.party_host.set_length(games)
	setup.refresh()


func _on_setup_start(turn: int) -> void:
	host.party_host.ask(Asks.What.START, turn)
	_follow()


## Setup's More, for a party with phones: no puzzle rows.
func _open_more() -> void:
	setup.visible = false
	more = More.new()
	more.race_file = race_file
	more.setup_file = SetupFile.new()
	more.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	more.back_chosen.connect(_close_more)
	add_child(more)
	_layout()
	more.show_page()


func _close_more() -> void:
	remove_child(more)
	more.queue_free()
	more = null
	setup.visible = true
	setup.focus_more()


func _close_setup() -> void:
	if more != null:
		_close_more()
	remove_child(setup)
	setup.queue_free()
	setup = null


func _layout() -> void:
	_paper.size = get_viewport_rect().size
	var area := SafeArea.of(get_viewport(), safe)
	if title.visible:
		title.refresh(area)
	if lobby != null:
		lobby.lay_out(area)
	if setup != null:
		setup.lay_out(area)
	if more != null:
		more.lay_out(area)
	if rally != null:
		rally.lay_out(area)
	if results != null:
		results.lay_out(area, rally.corner.get_rect().end.y if rally.finger else 0.0)
	if card != null:
		card.lay_out(area)
	if board != null:
		board.lay_out(area)
	if ending != null:
		ending.lay_out(area)
	_pause.lay_out(area)
