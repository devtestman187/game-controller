## Opens and closes the Pause over the shell's pages as the party says, whoever paused, and gives the focus back to the
## page behind when it closes.
extends RefCounted

## A button of the Pause, with the turn it showed.
signal asked(turn: int, what: Asks.What)

const Asks := preload("res://scripts/party/party_asks.gd")
const Party := preload("res://scripts/party/party.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const PausePage := preload("res://scripts/party/screens/pause_page.gd")

## Null unless the party waits.
var page: PausePage

var _shell: Control
var _area := Rect2()
## The party's turn as the pages show it.
var _turn := 0


func _init(shell: Control) -> void:
	_shell = shell


## A finger's "Pause" or Back on a page under it.
func press() -> void:
	asked.emit(_turn, Asks.What.PAUSE)


func lay_out(area: Rect2) -> void:
	_area = area
	if page != null:
		page.lay_out(area)


## Call after the pages of the phase are in place, so that the Pause goes over them. `behind` takes the focus when the
## Pause closes; null where the page behind has no button for it.
func follow(host: HostPage, behind: Button) -> void:
	var party: Party = host.party_host.party
	_turn = party.turn
	var shown := party.paused and party.phase != Party.Phase.LOBBY and party.phase != Party.Phase.END
	if shown == (page != null):
		return
	if shown:
		_open(host)
		return
	_shell.remove_child(page)
	page.queue_free()
	page = null
	if behind != null:
		behind.grab_focus()


func _open(host: HostPage) -> void:
	page = PausePage.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.go_on_chosen.connect(_ask.bind(Asks.What.GO_ON))
	page.skip_chosen.connect(_ask.bind(Asks.What.SKIP))
	page.end_chosen.connect(_ask.bind(Asks.What.END))
	_shell.add_child(page)
	page.lay_out(_area)
	page.show_host(host)


func _ask(turn: int, what: Asks.What) -> void:
	asked.emit(turn, what)
