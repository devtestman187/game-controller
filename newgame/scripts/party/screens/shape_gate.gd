## The Shape Race over the shell: opened as the party's game is it, kept under the results, and stopped while Pause is
## over it. Playing alone it is today's page, which plays the game itself; a party with phones has the game in its host,
## and the page in its place only draws it (shape_page.gd). What that page draws is built while sides are picked and on
## the card.
extends RefCounted

## The Shape Race's "Pause".
signal pause
## A page was added and needs its place.
signal added

const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const OnScreen := preload("res://scripts/party/game_on_screen.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const SettingsGate := preload("res://scripts/party/screens/settings_gate.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const ShapePage := preload("res://scripts/party/screens/shape_page.gd")
const Pages := preload("res://scripts/party/screens/shell_pages.gd")
const SCENE := preload("res://scenes/shape.tscn")

## The lone player's page; null unless it is on the screen.
var scene: ShapeScene
## The page of a hosted game; null unless it is on the screen.
var place: ShapePage
## What the next hosted game's page will draw; null once a page has it and while no such game is near.
var ahead: ShapePage.Ahead

var _shell: Control


func _init(shell: Control) -> void:
	_shell = shell
	shell.tree_exiting.connect(_drop_ahead)


## Whether either page is on the screen.
func up() -> bool:
	return scene != null or place != null


## The "Pause" the results' card stays below; null where the page has none.
func corner() -> Button:
	if scene != null:
		return scene.back
	return null if place == null else place.corner


## `safe` replaces the safe area in tests and pictures.
func follow(host: HostPage, graphics: Graphics, finger: bool, safe: Variant) -> void:
	var party: Party = host.party_host.party
	_build_ahead(host, party)
	# It opens in the game only; under the results the one that was played stays.
	var shown := OnScreen.kind(party) == Result.Game.SHAPE_RACE and (up() or party.phase == Party.Phase.GAME)
	# Also after a skip, which comes before the page's own ending is over.
	if scene != null and party.phase == Party.Phase.RESULTS:
		scene.leave_ending()
	if shown == up():
		return
	if not shown:
		close()
	elif host.party_host.shape != null:
		_open_place(host, graphics, finger)
	elif host is AloneHost:
		_open_scene(host as AloneHost, graphics, finger, safe)


func cover(covered: bool) -> void:
	if scene != null:
		scene.paused = covered
	if place != null:
		place.covered = covered


func lay_out(area: Rect2) -> void:
	if place != null:
		place.lay_out(area)


func close() -> void:
	var page: Node = scene if scene != null else place
	if page == null:
		return
	Pages.close(page)
	scene = null
	place = null


# One step a picture, before the game. Pause over these pages holds it back with the rest.
func _build_ahead(host: HostPage, party: Party) -> void:
	var shape := host.party_host.shape
	if party.phase == Party.Phase.GAME and shape != null:
		# The page that opens now takes it over.
		return
	if shape == null or not (party.phase == Party.Phase.TEAMS or party.phase == Party.Phase.CARD):
		_drop_ahead()
		return
	if party.paused:
		return
	if ahead == null:
		ahead = ShapePage.Ahead.new()
	ahead.follow(host)


func _drop_ahead() -> void:
	if ahead != null:
		ahead.drop()
	ahead = null


func _open_place(host: HostPage, graphics: Graphics, finger: bool) -> void:
	place = ShapePage.new()
	if ahead != null:
		place.ahead = ahead
		ahead = null
	place.name = "ShapePlace"
	place.finger = finger
	place.graphics = graphics
	place.pause.connect(pause.emit)
	Pages.open(_shell, place)
	added.emit()
	place.show_host(host)


func _open_scene(alone: AloneHost, graphics: Graphics, finger: bool, safe: Variant) -> void:
	scene = SCENE.instantiate()
	var alone_party: PartyAlone = alone.party_host
	scene.player_look = alone_party.me().look
	scene.party_puzzle = alone.next_puzzle()
	scene.party_time_s = SetupFile.new().puzzle_time_s()
	# The file Settings writes: the puzzle reads the stick from where it was chosen.
	scene.tuning_file = GraphicsFile.new(SettingsGate.default_tuning_path)
	scene.graphics = graphics
	scene.finger = finger
	scene.safe = safe
	# There from open_party() on; without it nothing is counted.
	if alone.device_counts != null:
		scene.pad.counts = alone.device_counts.counts
	scene.pause_asked.connect(pause.emit)
	scene.party_decided.connect(alone.shape_decided)
	scene.party_over.connect(alone.shape_done)
	_shell.add_child(scene)
	alone_party.shape_scene = scene
	# Entering the tree dealt the round; the reward names what is on the board, which a broken file can change.
	if scene.game != null:
		alone.last_puzzle = scene.game.board.puzzle.id
