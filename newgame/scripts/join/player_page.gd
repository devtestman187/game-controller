## The Join page's wiring: starts the join client from what the form holds, steps it each picture, sends one input and
## counts the link while playing, and tells the two views what to show. The client closes its socket when it leaves
## the tree with this page. Only link_stats prints, and its lines hold numbers only.
extends Control

const JoinClient := preload("res://scripts/join/join_client.gd")
const JoinForm := preload("res://scripts/join/join_form.gd")
const PlayView := preload("res://scripts/join/play_view.gd")
const LinkStats := preload("res://scripts/join/link_stats.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const Message := preload("res://scripts/join/message.gd")
const SendPace := preload("res://scripts/join/send_pace.gd")

## Set before adding to the tree.
var port := HostServer.DEFAULT_PORT
var client := JoinClient.new()
var form := JoinForm.new()
var play := PlayView.new()
## The link's numbers, from the first seat until the page closes.
var stats: LinkStats
var states_received := 0

## The time of the pictures so far.
var _now_ms := 0
## Frame time not yet handed on, under 1 ms.
var _owed_ms := 0.0
var _pace := SendPace.new()
## The address last joined.
var _address := ""
var _playing := false
## A seat is held, or being won back.
var _seated := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.visible = false
	add_child(form)
	add_child(play)
	add_child(client)
	form.submitted.connect(_on_submitted)
	client.state_changed.connect(_on_state)
	client.state_received.connect(_on_received)
	form.again.pressed.connect(client.retry)


## The app's comings and goings. Some phones send only one of the two on the way back.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			client.pause()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			client.resume()


func _process(delta: float) -> void:
	picture(take_ms(delta))


## The whole milliseconds of the time so far; the rest waits, so the client's time limits don't run slow.
func take_ms(delta_s: float) -> int:
	_owed_ms += delta_s * 1000.0
	var whole := int(_owed_ms)
	_owed_ms -= whole
	return whole


## One picture's work. The input is a fixed one: this page measures the link.
func picture(delta_ms: int) -> void:
	_now_ms += delta_ms
	client.step(delta_ms)
	if stats == null:
		return
	# Asked every picture, so the pace is that of the time, not of the seat.
	if _pace.due(delta_ms) and client.state() == JoinClient.State.PLAYING:
		stats.sent(client.send_input(0.0, 0.0, 0), _now_ms)
	stats.step(_now_ms)
	play.show_numbers(stats.run, states_received)


func lay_out(area: Rect2) -> void:
	form.lay_out(area)
	play.lay_out(area)


func _exit_tree() -> void:
	# The client, a child, has left and closed before this, so nothing is in flight.
	if stats != null:
		stats.finish(_now_ms)
		stats = null


func _on_submitted() -> void:
	var address := form.typed_address()
	var code := form.typed_code()
	if not address.is_valid_ip_address():
		form.message.text = "Check the address."
	elif code == "":
		form.message.text = "Type the 4 numbers."
	elif client.state() == JoinClient.State.NEEDS_CODE and address == _address:
		client.submit_code(code)
	elif client.start(address, port, code) == OK:
		_address = address
	else:
		form.message.text = "Check the address."


func _on_state(state: JoinClient.State) -> void:
	if state == JoinClient.State.PLAYING:
		_seated = true
		if stats == null:
			stats = LinkStats.new(client.seat())
		# A rejoin may give another seat.
		stats.seat = client.seat()
		play.show_seat(client.seat())
	else:
		if _playing:
			stats.cut()
		if state in [JoinClient.State.IDLE, JoinClient.State.NEEDS_CODE, JoinClient.State.FAILED]:
			_seated = false
	_playing = state == JoinClient.State.PLAYING
	play.show_status(not _playing)
	form.message.text = _words(state)
	form.again.visible = state == JoinClient.State.FAILED
	_show_page()
	# After _show_page, so the way back has the focus.
	if form.again.visible and form.again.is_inside_tree():
		form.again.grab_focus()


func _on_received(_seq: int, ack: int) -> void:
	states_received += 1
	stats.answered(ack, _now_ms)


## Shows the form or the play page, and moves the focus only when they change places.
func _show_page() -> void:
	if play.visible == _seated:
		return
	play.visible = _seated
	form.visible = not _seated
	var next: Control = form.below if _seated else form.address
	# The client also changes state while the page is leaving the tree.
	if next != null and next.is_inside_tree():
		next.grab_focus()


## Placeholder words for a device that typed too many wrong codes.
func wait_words() -> String:
	return "Too many tries. Wait a little."


## The form's short sentence for where the client is.
func _words(state: JoinClient.State) -> String:
	match state:
		JoinClient.State.CONNECTING:
			return "Looking for the game..."
		JoinClient.State.RECONNECTING:
			return "Can't find the game. Trying again."
		JoinClient.State.JOINING:
			return "Joining..."
		JoinClient.State.NEEDS_CODE:
			match client.problem():
				Message.WRONG_CODE:
					return "Wrong code. Try again."
				Message.TOO_MANY_ATTEMPTS:
					return "Too many tries. Get the new code."
				Message.UNKNOWN_SECRET:
					return "Your seat is gone. Type the code."
				Message.WAIT:
					return wait_words()
				_:
					return "Type the code again."
		JoinClient.State.FAILED:
			match client.problem():
				Message.FULL:
					return "The game is full."
				JoinClient.LOST:
					return "Lost the game."
				_:
					return "Can't join this game."
		_:
			return ""
