## The counts of the player on the host's own device, kept in the host's stats as a joined phone's are: the host's own
## answer is their yes, and without it nothing is counted or kept. A game's counts go in when the party leaves it, through
## the same messages and limits as a phone's. It reads the party and the race's input and changes neither.
extends RefCounted

const ControlCounts := preload("res://scripts/stats/control_counts.gd")
const HostStats := preload("res://scripts/stats/host_stats.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const Wire := preload("res://scripts/stats/stats_wire.gd")
const StatList := preload("res://scripts/stats/stat_list.gd")
const Party := preload("res://scripts/party/party.gd")
const RaceInput := preload("res://scripts/race/race_input.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## What this device's controls feed, the race's through this script and Shape Race's through its pad.
var counts := ControlCounts.new()

var _stats: HostStats
var _input: RaceInput
var _player: int
## The kind of the game that runs, "" between games.
var _game := ""
var _answers_seen := -1
var _next_n := 1


func _init(stats: HostStats, input: RaceInput, player: int) -> void:
	_stats = stats
	_input = input
	_player = player
	counts.off = true


## After each picture. `screen`: the size of what the fingers touch.
func step(delta_s: float, party: Party, screen: Vector2) -> void:
	if _answers_seen != SharingFile.changes:
		_ask()
	counts.paused = party.paused
	counts.step(delta_s)
	var game := ""
	if party.phase == Party.Phase.GAME:
		game = StatList.GAME_NAMES[party.kind()]
	if game != _game:
		_end_game()
		# A count begun since the last game's end belongs to no game.
		counts.take()
		_game = game
	if _game == "rally":
		if not counts.off and not counts.running("left"):
			var half := Vector2(screen.x / 2.0, screen.y)
			counts.begin(screen, {"left": Rect2(Vector2.ZERO, half), "right": Rect2(Vector2(half.x, 0), half)})
		_show_held()


## An event the race's input has just taken.
func took(event: InputEvent) -> void:
	if not counts.running("left"):
		return
	counts.event(event)
	_show_held()
	var side := _input.tapped
	if side != Steer.Kind.NONE and not _input.finger_on(side):
		counts.tap("left" if side == Steer.Kind.LEFT else "right")


## A finger lifted while the race takes no input.
func lifted(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null and not touch.pressed and counts.running("left"):
		counts.event(event)


# Only fingers are held for a time; a key's press was counted as it came.
func _show_held() -> void:
	counts.held("left", _input.finger_on(Steer.Kind.LEFT))
	counts.held("right", _input.finger_on(Steer.Kind.RIGHT))


func _ask() -> void:
	_answers_seen = SharingFile.changes
	var yes := SharingFile.new().may_stats()
	counts.off = not yes
	if not yes:
		counts.take()
	_stats.take(_player, Wire.Message.share(yes))


# The host takes tallies only from a player who said yes.
func _end_game() -> void:
	if _game == "" or not counts.running():
		return
	var facts := Wire.Facts.new()
	facts.share = true
	facts.touch = {_game: counts.take()}
	var messages := Wire.messages(facts, _next_n)
	# The first is the share, which has no number.
	_next_n += messages.size() - 1
	for message in messages:
		_stats.take(_player, message)
