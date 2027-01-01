## A game's pages over the shell: the sides' page, the get-ready card, the game and the results over the finished game,
## opened and closed as the party's phase says.
extends RefCounted

## The "Pause" of one of these pages.
signal pause
## A page's button, "Start" on the sides' page or "Next game" at the results, with the turn that page showed.
signal asked(turn: int, what: Asks.What)
## A page was added and needs its place.
signal added

const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const TeamsPage := preload("res://scripts/party/screens/teams_page.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const ResultsPage := preload("res://scripts/party/screens/results_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const ShapeGate := preload("res://scripts/party/screens/shape_gate.gd")

## The other game, which takes the race's place.
var shapes: ShapeGate
## Each null unless it is on the screen.
var teams: TeamsPage
var card: CardPage
var rally: RallyPage
var results: ResultsPage
## Set before follow: the picture choices of the race, and whether a finger can press this screen.
var graphics: Graphics
var finger := false
## Replaces the Shape Race's safe area in tests and pictures.
var safe: Variant = null
## What the next race's page takes over; null while no race is near.
var ahead: RallyPage.Ahead

var _shell: Control
## Where the pages here were last laid out.
var _area := Rect2()


func _init(shell: Control) -> void:
	_shell = shell
	shell.tree_exiting.connect(_drop_ahead)
	shapes = ShapeGate.new(shell)
	shapes.pause.connect(pause.emit)
	shapes.added.connect(added.emit)


## Whether a game is on the screen, a race or a Shape Race.
func playing() -> bool:
	return rally != null or shapes.up()


## Whether a game, or a page on the way to one, is on the screen.
func up() -> bool:
	return playing() or teams != null or card != null


## The button that takes the focus when Pause closes; null where the pages here have none.
func behind() -> Button:
	if results != null:
		return results.next
	return null if teams == null else teams.start


## The game, a race or a Shape Race, takes the pages' place and stays under the results.
func follow_race(host: HostPage) -> void:
	shapes.follow(host, graphics, finger, safe)
	_build_ahead(host)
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
	rally.ahead = ahead
	rally.after_card = true
	ahead = null
	rally.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rally.pause.connect(pause.emit)
	_shell.add_child(rally)
	added.emit()
	rally.show_host(host)


func follow_results(host: HostPage) -> void:
	var shown := playing() and host.party_host.party.phase == Party.Phase.RESULTS
	if shown == (results != null):
		return
	if not shown:
		_shell.remove_child(results)
		results.queue_free()
		results = null
		return
	results = ResultsPage.new()
	results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	results.next_chosen.connect(asked.emit.bind(Asks.What.NEXT))
	_shell.add_child(results)
	added.emit()
	results.show_host(host)


## The sides' page and the get-ready card, the two pages before a game.
func follow_card(host: HostPage) -> void:
	_follow_teams(host)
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


## Back on a game or a page before it asks for Pause, as the page's button does. False where there is none.
func ask_pause() -> bool:
	if rally != null:
		rally.pause.emit()
	elif teams != null:
		teams.pause.emit()
	elif card != null:
		card.pause.emit()
	elif shapes.up():
		pause.emit()
	else:
		return false
	return true


## While Pause is over them, the pages are not refreshed.
func cover(covered: bool) -> void:
	if teams != null:
		teams.covered = covered
	if card != null:
		card.covered = covered
	if rally != null:
		rally.covered = covered
	if results != null:
		results.covered = covered
	shapes.cover(covered)


func lay_out(area: Rect2) -> void:
	_area = area
	if rally != null:
		rally.lay_out(area)
	shapes.lay_out(area)
	if results != null:
		var corner: Button = rally.corner if rally != null else shapes.corner()
		results.lay_out(area, corner.get_rect().end.y if finger and corner != null else 0.0)
	if teams != null:
		teams.lay_out(area)
	if card != null:
		card.lay_out(area)


# One step a picture on the get-ready card, after the card's own have made the drivers and the town, which these then
# only read. Pause over the card holds it back with the rest. Gone when the party goes anywhere but into the race.
func _build_ahead(host: HostPage) -> void:
	var party: Party = host.party_host.party
	if party.phase == Party.Phase.GAME and host.party_host.race.session != null:
		# The page that opens now takes it over.
		return
	if party.phase != Party.Phase.CARD or party.kind() != Result.Game.RALLY or host.draws_race_for_one(finger):
		_drop_ahead()
		return
	# A card that stood for another game first makes the race's own only in its next picture.
	if party.paused or card == null or card.ahead == null or card.ahead.left() > 0:
		return
	if ahead == null:
		ahead = RallyPage.Ahead.new()
	ahead.follow(_shell, party.players, _area)


func _drop_ahead() -> void:
	if ahead != null:
		ahead.drop()
	ahead = null


func _follow_teams(host: HostPage) -> void:
	var shown := host.party_host.party.phase == Party.Phase.TEAMS
	if shown == (teams != null):
		return
	if not shown:
		_shell.remove_child(teams)
		teams.queue_free()
		teams = null
		return
	teams = TeamsPage.new()
	teams.finger = finger
	teams.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	teams.start_chosen.connect(asked.emit.bind(Asks.What.START))
	teams.pause.connect(pause.emit)
	_shell.add_child(teams)
	added.emit()
	teams.show_host(host)
