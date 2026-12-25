## The Shape Race over the shell when playing alone: opened as the party's game is it, kept under the results, and
## stopped while Pause is over it.
extends RefCounted

## The Shape Race's "Pause".
signal pause

const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const SettingsGate := preload("res://scripts/party/screens/settings_gate.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const SCENE := preload("res://scenes/shape.tscn")

## Null unless it is on the screen.
var scene: ShapeScene

var _shell: Control


func _init(shell: Control) -> void:
	_shell = shell


## `safe` replaces the safe area in tests and pictures.
func follow(host: HostPage, graphics: Graphics, finger: bool, safe: Variant) -> void:
	var party: Party = host.party_host.party
	var shown := party.phase == Party.Phase.GAME and party.kind() == Result.Game.SHAPE_RACE
	# The result counts the game as played, so under the results the kind is already the next one's.
	if scene != null and party.phase == Party.Phase.RESULTS:
		shown = true
	if shown == (scene != null):
		return
	if not shown:
		close()
		return
	var alone: AloneHost = host
	scene = SCENE.instantiate()
	scene.party_puzzle = alone.next_puzzle()
	scene.party_time_s = SetupFile.new().puzzle_time_s()
	# The file Settings writes: the puzzle reads the stick from where it was chosen.
	scene.tuning_file = GraphicsFile.new(SettingsGate.default_tuning_path)
	scene.graphics = graphics
	scene.finger = finger
	scene.safe = safe
	scene.pause_asked.connect(pause.emit)
	scene.party_over.connect(alone.shape_done)
	_shell.add_child(scene)
	# Entering the tree dealt the round; the reward names what is on the board, which a broken file can change.
	if scene.game != null:
		alone.last_puzzle = scene.game.board.puzzle.id


func cover(covered: bool) -> void:
	if scene != null:
		scene.paused = covered


func close() -> void:
	if scene == null:
		return
	_shell.remove_child(scene)
	scene.queue_free()
	scene = null
