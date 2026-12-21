## The Host page's wiring: starts the host server, steps it each picture and answers every seat with one state, and
## tells the view what to show. The server closes its sockets when it leaves the tree with this page. Nothing here is
## logged, since the code is shown on screen only.
extends Control

const HostServer := preload("res://scripts/join/host_server.gd")
const HostView := preload("res://scripts/join/host_view.gd")
const LocalAddress := preload("res://scripts/join/local_address.gd")
const Message := preload("res://scripts/join/message.gd")

## Set before adding to the tree. `addresses` returns the device's addresses as a PackedStringArray.
var bind_address := ""
var port := 0
var addresses := Callable()
var server := HostServer.new()
var view := HostView.new()

## The last input applied and the states sent, of each seat that has its player.
var _acks: Dictionary[int, int] = {}
var _seqs: Dictionary[int, int] = {}
## Frame time not yet handed on, under 1 ms.
var _owed_ms := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	add_child(server)
	server.player_joined.connect(_on_joined)
	server.player_gone.connect(_on_gone)
	server.player_input.connect(_on_input)
	if server.start(bind_address, port) != OK:
		view.show_problem()
		return
	var found: PackedStringArray = addresses.call()
	view.show_address(LocalAddress.pick(found))
	_refresh()


func _process(delta: float) -> void:
	picture(take_ms(delta))


## The whole milliseconds of the time so far; the rest waits, so the host's time limits don't run slow.
func take_ms(delta_s: float) -> int:
	_owed_ms += delta_s * 1000.0
	var whole := int(_owed_ms)
	_owed_ms -= whole
	return whole


## One picture's work: what arrived is applied first, so the states acknowledge it.
func picture(delta_ms: int) -> void:
	server.step(delta_ms)
	for seat: int in _acks:
		_seqs[seat] += 1
		server.send_state(seat, _seqs[seat], _acks[seat])
	_refresh()


## The code changes after too many wrong guesses, so it is read each time.
func _refresh() -> void:
	view.show_code(server.code())
	view.show_seats(_acks.keys())


func _on_joined(seat: int) -> void:
	_acks[seat] = 0
	_seqs[seat] = 0


func _on_gone(seat: int) -> void:
	_acks.erase(seat)
	_seqs.erase(seat)


func _on_input(seat: int, message: Message) -> void:
	_acks[seat] = message.seq
