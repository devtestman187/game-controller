## Opens and closes the Pause over the shell's pages as the party says, whoever paused, and gives the focus back to the
## page behind when it closes.
extends RefCounted

## A button of the Pause, with the turn it showed.
signal asked(turn: int, what: Asks.What)

const Asks := preload("res://scripts/party/party_asks.gd")
const Party := preload("res://scripts/party/party.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const PausePage := preload("res://scripts/party/screens/pause_page.gd")
const AwayHeads := preload("res://scripts/party/screens/away_heads.gd")
const Pages := preload("res://scripts/party/screens/shell_pages.gd")

## The share of the safe width that who is away may take over the Pause's card: left of the race's ranking, which is
## still seen through the shade.
const AWAY_WIDE := 0.83

## Null unless the party waits.
var page: PausePage

## Who is away, over the card, when the party paused itself; a child of the page, so it goes with it.
var _away: AwayHeads
var _shell: Control
var _area := Rect2()
## The party's turn as the pages show it.
var _turn := 0


func _init(shell: Control) -> void:
	_shell = shell


## A finger's "Pause" or Back on a page under it.
func press() -> void:
	asked.emit(_turn, Asks.What.PAUSE)


## The page a press would land on; null unless the party waits. "End this party?" is a page of its own, told apart by
## its "No".
func front_page() -> Control:
	return page.no if page != null and page.questioning else page


func lay_out(area: Rect2) -> void:
	_area = area
	if page != null:
		page.lay_out(area)
		_lay_out_away()


## Call after the pages of the phase are in place, so that the Pause goes over them. `behind` takes the focus when the
## Pause closes; null where the page behind has no button for it.
func follow(host: HostPage, behind: Button) -> void:
	var party: Party = host.party_host.party
	_turn = party.turn
	var shown := party.paused and party.phase != Party.Phase.LOBBY and party.phase != Party.Phase.END
	if shown and page == null:
		_open(host)
	if shown:
		# A pause somebody asked for says their name, not who is away.
		_away.visible = party.paused_by == Party.NOBODY
		_away.show_players(party.players)
	if shown or page == null:
		return
	Pages.close(page)
	page = null
	if behind != null:
		behind.grab_focus()


func _open(host: HostPage) -> void:
	page = PausePage.new()
	page.go_on_chosen.connect(_ask.bind(Asks.What.GO_ON))
	page.skip_chosen.connect(_ask.bind(Asks.What.SKIP))
	page.end_chosen.connect(_ask.bind(Asks.What.END))
	# The Shape Race's controls stand under a Node3D, so they are drawn and pressed by when they entered the tree, over
	# every page of the shell. As a top item of its own the Pause, the later one, lies over them.
	page.top_level = true
	Pages.open(_shell, page)
	page.lay_out(_area)
	page.show_host(host)
	_away = AwayHeads.new()
	page.add_child(_away)
	_lay_out_away()


func _lay_out_away() -> void:
	# Down to the card, which needs no margin of the screen's edge.
	var high := page.card.position.y - _area.position.y + AwayHeads.margin(_area) - _area.size.y * AwayHeads.GAP_HIGH
	_away.lay_out(AwayHeads.inside(_area, _area.size.x * AWAY_WIDE, high), _area.size.y, true)


func _ask(turn: int, what: Asks.What) -> void:
	asked.emit(turn, what)
