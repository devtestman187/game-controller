## The host of "Play here", for the same pages as hosting: no server listens. It reads this device's fingers, keys,
## remote and pad as the race alone does, and hands the steer to the party before each step.
extends "res://scripts/party/screens/host_page.gd"

## "Was that fun?" was answered, 1 to 3, by the one who plays here: for the party's record.
signal fun_said(value: int)

const PartyAlone := preload("res://scripts/party/party_alone.gd")
const Party := preload("res://scripts/party/party.gd")
const RaceInput := preload("res://scripts/race/race_input.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const PartyPuzzles := preload("res://scripts/party/party_puzzles.gd")
const Result := preload("res://scripts/party/party_result.gd")
const HostCounts := preload("res://scripts/stats/host_counts.gd")

## The play stats' counts of this device's player, from open_party() on.
var device_counts: HostCounts
## The race's corner button, or null: a press on it is its own and must not steer as well.
var corner: Button
var input := RaceInput.new()
## The last Shape Race's puzzle, "" before the first; the next one differs.
var last_puzzle := ""


## The puzzle of the next Shape Race, of the level chosen in More.
func next_puzzle() -> String:
	last_puzzle = PartyPuzzles.pick(SetupFile.new().puzzles(), last_puzzle, rng)
	return last_puzzle


func say_fun(value: int) -> void:
	fun_said.emit(value)


## The Shape Race's round is over, and its ending begins.
func shape_decided(finished: bool) -> void:
	var alone: PartyAlone = party_host
	alone.shape_decided(finished, last_puzzle)


## The Shape Race's end card has stood; the pages hear of it like of any step.
func shape_done(finished: bool) -> void:
	var alone: PartyAlone = party_host
	alone.shape_done(finished, last_puzzle)
	stepped.emit()


func _ready() -> void:
	super()
	Input.joy_connection_changed.connect(_on_pad_changed)


func _exit_tree() -> void:
	Input.joy_connection_changed.disconnect(_on_pad_changed)


## One player holds this phone or tablet. A screen without a finger is a TV's or a PC's, seen from further off.
func draws_race_for_one(finger: bool) -> bool:
	return finger


func start() -> bool:
	var alone := PartyAlone.new(server, rng)
	alone.race_file = race_file
	alone.podium_ms = PodiumClock.LENGTH_MS
	alone.save_path = save_path
	party_host = alone
	add_child(party_host)
	return true


func open_party() -> void:
	var alone: PartyAlone = party_host
	alone.open_alone(NameFile.new().saved())
	device_counts = HostCounts.new(server.stats, input, PartyAlone.SEAT)
	set_process(true)


func picture(delta_ms: int, exact_s := HostRace.AS_WHOLE_MS) -> void:
	# Whatever was held is let go outside the race, so that no press crosses into it.
	if _racing():
		var alone: PartyAlone = party_host
		alone.steer(input.steer())
	else:
		input.release_all()
	super(delta_ms, exact_s)
	device_counts.step(passed_s, party_host.party, get_viewport().get_visible_rect().size)


# Ahead of the GUI, which would otherwise keep the arrow keys for its focus.
func _input(event: InputEvent) -> void:
	if _racing() and not _presses_corner(event):
		input.take(event, get_viewport().get_visible_rect().size.x)
		device_counts.took(event)
	elif device_counts != null:
		device_counts.lifted(event)


func _notification(what: int) -> void:
	input.note(what)


func _racing() -> bool:
	if party_host == null:
		return false
	var party: Party = party_host.party
	# The Shape Race reads its own presses.
	return party.phase == Party.Phase.GAME and not party.paused and party.kind() == Result.Game.RALLY


# Releases still pass, so that no steer stays held.
func _presses_corner(event: InputEvent) -> bool:
	if corner == null or not corner.is_visible_in_tree():
		return false
	var touch := event as InputEventScreenTouch
	var click := event as InputEventMouseButton
	if touch != null:
		return touch.pressed and corner.get_global_rect().has_point(touch.position)
	return click != null and click.pressed and corner.get_global_rect().has_point(click.position)


func _on_pad_changed(device: int, connected: bool) -> void:
	if not connected:
		input.drop_device(device)
