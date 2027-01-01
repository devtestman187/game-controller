## The Host page's wiring: starts the host server, steps it each picture and answers every seat with one state, and
## tells the view what to show. The server closes its sockets when it leaves the tree with this page. Only link_stats
## and trial_log print, and their lines hold no address or code: the code is shown on screen only.
extends Control

const HostServer := preload("res://scripts/join/host_server.gd")
const HostView := preload("res://scripts/join/host_view.gd")
const LocalAddress := preload("res://scripts/join/local_address.gd")
const Message := preload("res://scripts/join/message.gd")
const LinkStats := preload("res://scripts/join/link_stats.gd")
const SendPace := preload("res://scripts/join/send_pace.gd")
const TrialLog := preload("res://scripts/join/trial_log.gd")
const HostRally := preload("res://scripts/join/host_rally.gd")
const Graphics := preload("res://scripts/graphics.gd")

## Set before adding to the tree. `addresses` returns the device's addresses as a PackedStringArray.
var bind_address := ""
var port := 0
var addresses := Callable()
## The big screen's race draws with these.
var graphics: Graphics
## True with --timers: the big screen's race prints its speed line.
var timers := false
var server := HostServer.new()
var view := HostView.new()
## Off unless the scene turns it on.
var trial_log := TrialLog.new()
## The party race: its button, and the race screen over this page.
var rally: HostRally

## The server started, so there are counts to log on close.
var _hosting := false
## The host's link numbers of each seat that ever had a player, until the page closes.
var _stats: Dictionary[int, LinkStats] = {}
## The time of the pictures so far.
var _now_ms := 0
## The last input applied and the states sent, of each seat that has its player.
var _acks: Dictionary[int, int] = {}
var _seqs: Dictionary[int, int] = {}
## Frame time not yet handed on, under 1 ms.
var _owed_ms := 0.0
## At 120 pictures a second only every other one sends.
var _pace := SendPace.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	add_child(server)
	# Before the server starts, so that it hears of every phone.
	rally = HostRally.new(server, view)
	rally.graphics = graphics
	rally.timers = timers
	add_child(rally)
	# Also when the race screen closes: the page is then right before it is first seen.
	rally.changed.connect(_refresh)
	server.player_joined.connect(_on_joined)
	server.player_gone.connect(_on_gone)
	server.player_input.connect(_on_input)
	server.state_skipped.connect(func(seat: int) -> void: _stats[seat].skipped_state())
	server.packet_dropped.connect(func(seat: int) -> void: _stats[seat].dropped_packet())
	if server.start(bind_address, port) != OK:
		view.show_problem()
		rally.cannot_host()
		return
	_hosting = true
	trial_log.on = true
	trial_log.host_opened(server.answerer)
	var found: PackedStringArray = addresses.call()
	view.show_address(LocalAddress.pick(found))
	_refresh()


func _process(delta: float) -> void:
	picture(take_ms(delta), delta)


## The whole milliseconds of the time so far; the rest waits, so the host's time limits don't run slow.
func take_ms(delta_s: float) -> int:
	_owed_ms += delta_s * 1000.0
	var whole := int(_owed_ms)
	_owed_ms -= whole
	return whole


## One picture's work: what arrived is applied first, so the states acknowledge it. `exact_s` is the picture's time for
## the race, which steps unevenly on whole milliseconds; the server and every limit keep those.
func picture(delta_ms: int, exact_s := HostRally.AS_WHOLE_MS) -> void:
	_now_ms += delta_ms
	server.step(delta_ms)
	rally.step(delta_ms, exact_s)
	trial_log.host(server.answerer, _now_ms)
	if _pace.due(delta_ms):
		for seat: int in _acks:
			_seqs[seat] += 1
			server.send_state(seat, _seqs[seat], _acks[seat])
	for seat: int in _stats:
		_stats[seat].step(_now_ms)
	_refresh()


func _exit_tree() -> void:
	if _hosting:
		trial_log.host_closed(server.answerer, _now_ms)
	for seat: int in _stats:
		_stats[seat].finish(_now_ms)
	_stats.clear()


## The code changes after too many wrong guesses, so it is read each time. Behind the race screen the page is hidden and
## nothing of it is set: that cost the race time in every picture.
func _refresh() -> void:
	if rally.racing():
		return
	view.show_code(server.code())
	view.show_seats(_acks.keys())
	for seat: int in _stats:
		view.show_link(seat, _stats[seat].run.skipped, _stats[seat].run.dropped)


func _on_joined(seat: int) -> void:
	if not _stats.has(seat):
		_stats[seat] = LinkStats.new(seat)
		_stats[seat].host_side = true
		_stats[seat].prints = trial_log.on
		_stats[seat].step(_now_ms)
	_acks[seat] = 0
	_seqs[seat] = 0


func _on_gone(seat: int) -> void:
	_acks.erase(seat)
	_seqs.erase(seat)


func _on_input(seat: int, message: Message) -> void:
	_acks[seat] = message.seq
