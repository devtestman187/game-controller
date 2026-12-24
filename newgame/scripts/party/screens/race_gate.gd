## A game's pages over the shell: the get-ready card, the race and the results over the finished race, opened and
## closed as the party's phase says.
extends RefCounted

## The card's or the race's "Pause".
signal pause
## The results' "Next game", with the turn they showed.
signal next_chosen(turn: int)
## A page was added and needs its place.
signal added

const Party := preload("res://scripts/party/party.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const ResultsPage := preload("res://scripts/party/screens/results_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const ShapeGate := preload("res://scripts/party/screens/shape_gate.gd")

## The other game, which takes the race's place.
var shapes: ShapeGate
## Each null unless it is on the screen.
var card: CardPage
var rally: RallyPage
var results: ResultsPage
## Set before follow: the picture choices of the race, and whether a finger can press this screen.
var graphics: Graphics
var finger := false
## Replaces the Shape Race's safe area in tests and pictures.
var safe: Variant = null

var _shell: Control


func _init(shell: Control) -> void:
	_shell = shell
	shapes = ShapeGate.new(shell)
	shapes.pause.connect(pause.emit)


## The game, a race or a Shape Race, takes the pages' place and stays under the results.
func follow_race(host: HostPage) -> void:
	shapes.follow(host, graphics, finger, safe)
	var phase: Party.Phase = host.party_host.party.phase
	var racing := host.party_host.race.session != null \
		and (phase == Party.Phase.GAME or (rally != null and phase == Party.Phase.RESULTS))
	if racing == (rally != null):
		return
	if not racing:
		_shell.remove_child(rally)
		rally.queue_free()
		rally = null
		return
	rally = RallyPage.new()
	rally.graphics = graphics
	rally.finger = finger
	rally.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rally.pause.connect(pause.emit)
	_shell.add_child(rally)
	added.emit()
	rally.show_host(host)


func follow_results(host: HostPage) -> void:
	var shown := (rally != null or shapes.scene != null) and host.party_host.party.phase == Party.Phase.RESULTS
	if shown == (results != null):
		return
	if not shown:
		_shell.remove_child(results)
		results.queue_free()
		results = null
		return
	results = ResultsPage.new()
	results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results.next_chosen.connect(next_chosen.emit)
	_shell.add_child(results)
	added.emit()
	results.show_host(host)


func follow_card(host: HostPage) -> void:
	var shown := host.party_host.party.phase == Party.Phase.CARD
	if shown == (card != null):
		return
	if not shown:
		_shell.remove_child(card)
		card.queue_free()
		card = null
		return
	card = CardPage.new()
	card.finger = finger
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.pause.connect(pause.emit)
	_shell.add_child(card)
	added.emit()
	card.show_host(host)


## Back on a game or its card asks for Pause, as the page's button does. False where there is neither.
func ask_pause() -> bool:
	if rally != null:
		rally.pause.emit()
	elif card != null:
		card.pause.emit()
	elif shapes.scene != null:
		pause.emit()
	else:
		return false
	return true


## While Pause is over them, the pages are not refreshed.
func cover(covered: bool) -> void:
	if card != null:
		card.covered = covered
	if rally != null:
		rally.covered = covered
	if results != null:
		results.covered = covered
	shapes.cover(covered)


func lay_out(area: Rect2) -> void:
	if rally != null:
		rally.lay_out(area)
	if results != null:
		var corner: Button = rally.corner if rally != null else shapes.scene.back
		results.lay_out(area, corner.get_rect().end.y if finger else 0.0)
	if card != null:
		card.lay_out(area)
