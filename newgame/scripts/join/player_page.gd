## The Join page's wiring: searches for hosts, starts the join client from a found host or from what the form holds,
## steps both each picture, sends one input and counts the link while playing, and tells the three views what to show.
## The client and the finder close their sockets when this page leaves the tree. Only link_stats and trial_log print,
## and their lines hold no code or address.
extends Control

const JoinClient := preload("res://scripts/join/join_client.gd")
const JoinForm := preload("res://scripts/join/join_form.gd")
const PlayView := preload("res://scripts/join/play_view.gd")
const RaceView := preload("res://scripts/join/phone_race_view.gd")
const LinkStats := preload("res://scripts/join/link_stats.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const Message := preload("res://scripts/join/message.gd")
const SendPace := preload("res://scripts/join/send_pace.gd")
const FindView := preload("res://scripts/join/find_view.gd")
const Finder := preload("res://scripts/join/finder.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")
const HostChoice := preload("res://scripts/join/host_choice.gd")
const LastHostFile := preload("res://scripts/join/last_host_file.gd")
const SweepAddresses := preload("res://scripts/join/sweep_addresses.gd")
const HostList := preload("res://scripts/join/host_list.gd")
const Codec := preload("res://scripts/join/codec.gd")
const TrialLog := preload("res://scripts/join/trial_log.gd")

## A join number is the last part of an address, so it has no more digits than this.
const JOIN_NUMBER_DIGITS := 3
## The states in which no connection is being made or held, so the player may be shown hosts.
const SEARCH_STATES: Array[JoinClient.State] = [
	JoinClient.State.IDLE, JoinClient.State.NEEDS_CODE, JoinClient.State.FAILED,
]

## Set before adding to the tree. `interfaces` answers like IP.get_local_interfaces.
var port := HostServer.DEFAULT_PORT
var finder := Finder.new()
var interfaces: Callable
var last_host: LastHostFile
var loopback_ok := false
var client := JoinClient.new()
var found_view := FindView.new()
var form := JoinForm.new()
var play := PlayView.new()
## Over the play view while the host runs a race.
var race := RaceView.new()
## The link's numbers, from the first seat until the page closes.
var stats: LinkStats
var states_received := 0
## Off unless the scene turns it on.
var trial_log := TrialLog.new()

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
## The player chose to type the address: the form shows in place of the found hosts.
var _typing := false
## The found view shows hosts of the search running now, so an emptied list is news.
var _listing := false
## How much longer a new search waits to hear the host the player has a claim on: a lost host's usual time.
var _await_ms := 0
## The addresses a typed number may mean, one per network, while none of them has answered.
var _targets := PackedStringArray()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.visible = false
	form.visible = false
	add_child(form)
	add_child(found_view)
	add_child(play)
	add_child(race)
	add_child(client)
	race.covers = play
	client.race_received.connect(race.take)
	form.submitted.connect(_on_submitted)
	client.state_changed.connect(_on_state)
	client.state_received.connect(_on_received)
	form.again.pressed.connect(client.retry)
	found_view.join_pressed.connect(_on_found_join)
	found_view.type_pressed.connect(_type_it)
	found_view.again_pressed.connect(_search_anew)
	finder.last_good = last_host.read()
	_run_finder()


## The app's comings and goings. Some phones send only one of the two on the way back.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_let_go()
			client.pause()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_let_go()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			client.resume()


## A finger's lift may never reach a phone that left the app, so the car is told now to go straight.
func _let_go() -> void:
	if race.release():
		client.send_input(0.0, 0.0, 0)


func _process(delta: float) -> void:
	picture(take_ms(delta))


## The whole milliseconds of the time so far; the rest waits, so the client's time limits don't run slow.
func take_ms(delta_s: float) -> int:
	_owed_ms += delta_s * 1000.0
	var whole := int(_owed_ms)
	_owed_ms -= whole
	return whole


## One picture's work. The input is the way held on the race page, straight without one, and it measures the link.
func picture(delta_ms: int) -> void:
	_now_ms += delta_ms
	client.step(delta_ms)
	finder.step(delta_ms)
	trial_log.watch(finder)
	_await_ms = maxi(_await_ms - delta_ms, 0)
	_show_found()
	if stats == null:
		return
	# Asked every picture, so the pace is that of the time, not of the seat.
	if _pace.due(delta_ms) and client.state() == JoinClient.State.PLAYING:
		stats.sent(client.send_input(race.x(), 0.0, 0), _now_ms)
	stats.step(_now_ms)
	play.show_numbers(stats.run, states_received)


func lay_out(area: Rect2) -> void:
	form.lay_out(area)
	found_view.lay_out(area)
	play.lay_out(area)
	race.lay_out(area)


## `below` is the control under the page (the scene's Back), for a remote.
func focus_first(below: Control) -> void:
	form.below = below
	found_view.below = below
	race.below = below
	found_view.focus_first()


## From the form back to the search. False when the form is not showing, so there is no step to take.
func step_back() -> bool:
	if not form.visible:
		return false
	_search_anew()
	return true


func _exit_tree() -> void:
	# The client, a child, has left and closed before this, so nothing is in flight.
	trial_log.end_try(finder)
	finder.stop()
	if stats != null:
		stats.finish(_now_ms)
		stats = null


## Searches only while no connection is being made or held, and not behind the form.
func _run_finder() -> void:
	if _typing or not client.state() in SEARCH_STATES:
		trial_log.end_try(finder)
		finder.stop()
	elif not finder.running():
		finder.start()
		trial_log.begin(finder)
		_listing = false
		_await_ms = HostList.EXPIRE_MS


## Hosts show as soon as they are found; "none" only once the search is over. Until a new search has something to
## say, the view keeps what it showed, so a player who mistyped the code stays with their host.
func _show_found() -> void:
	if not found_view.visible or not finder.running():
		return
	var hosts := finder.hosts()
	if _awaiting(hosts):
		# The view shows a host, so an emptied list is news once the wait is over.
		_listing = true
	elif not hosts.is_empty() or finder.overflowed() or not finder.searching():
		found_view.show_choice(HostChoice.of(hosts, finder.overflowed()))
		_listing = true
	elif _listing:
		found_view.show_searching()
		_listing = false


## True while the new search has not heard the player's host and may still: others that answer first do not take
## its place. Once heard, or with no claim on a host, the wait is over.
func _awaiting(hosts: Array[FoundHost]) -> bool:
	if _await_ms == 0:
		return false
	var claimed := found_view.claimed_address()
	if claimed == "" or hosts.any(func(host: FoundHost) -> bool: return host.address == claimed):
		_await_ms = 0
	return _await_ms > 0


func _type_it() -> void:
	_typing = true
	# The message is left from the last try, which the player is leaving to type a new address.
	form.message.text = ""
	_run_finder()
	_show_page()


func _search_anew() -> void:
	_typing = false
	_targets.clear()
	trial_log.end_try(finder)
	client.close()
	finder.search_again()
	if finder.running():
		trial_log.begin(finder)
	_listing = false
	found_view.show_searching()
	_show_page()
	_run_finder()


func _on_found_join(host: FoundHost, code: String) -> void:
	_targets.clear()
	if client.start(host.address, host.port, code) == OK:
		_address = host.address
	else:
		found_view.message.text = "Check the address."


func _on_submitted() -> void:
	var address := form.typed_address()
	var code := form.typed_code()
	var number := join_number_in(address)
	_targets.clear()
	if number > 0:
		# The finder asks this one first when it searches again.
		finder.join_number = number
		var targets := SweepAddresses.join_targets(_local(), number, loopback_ok)
		if targets.is_empty():
			var offline := SweepAddresses.own_addresses(_local(), loopback_ok).is_empty()
			form.message.text = "No Wi-Fi." if offline else "Check the number."
			return
		# A host that asks for the code again stays the one asked.
		var asking := client.state() == JoinClient.State.NEEDS_CODE and targets.has(_address)
		address = _address if asking else targets[0]
		_targets = targets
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


## Nobody answered at the address: the next try goes to the typed number on the next network.
func _try_the_next_network() -> void:
	if _targets.size() < 2:
		return
	var next := _targets[(_targets.find(_address) + 1) % _targets.size()]
	if client.redirect(next, port):
		_address = next


func _local() -> Array:
	return interfaces.call()


## The join number the text holds, or 0 when it is not one.
static func join_number_in(text: String) -> int:
	if text.is_empty() or text.length() > JOIN_NUMBER_DIGITS:
		return 0
	for digit: String in text:
		if not Codec.DIGITS.contains(digit):
			return 0
	var number := text.to_int()
	return number if number >= SweepAddresses.FIRST_HOST and number <= SweepAddresses.LAST_HOST else 0


func _on_state(state: JoinClient.State) -> void:
	if state == JoinClient.State.RECONNECTING:
		_try_the_next_network()
	elif state in [JoinClient.State.NEEDS_CODE, JoinClient.State.PLAYING]:
		# This address answered: the typed number is settled.
		_targets.clear()
	if state == JoinClient.State.PLAYING:
		_seated = true
		# Only a host that welcomed us is worth asking first next time.
		last_host.write(_address)
		finder.last_good = _address
		if stats == null:
			stats = LinkStats.new(client.seat())
		# A rejoin may give another seat.
		stats.seat = client.seat()
		play.show_seat(client.seat())
	else:
		if _playing:
			stats.cut()
		if state in SEARCH_STATES:
			_seated = false
	_playing = state == JoinClient.State.PLAYING
	play.show_status(not _playing)
	# What the host said before the line was lost is old.
	if not _playing:
		race.forget()
	form.message.text = _words(state)
	found_view.message.text = form.message.text
	form.again.visible = state == JoinClient.State.FAILED
	_run_finder()
	_show_page()
	# After _show_page, so the way back has the focus.
	if form.again.visible and form.again.is_visible_in_tree():
		form.again.grab_focus()


func _on_received(_seq: int, ack: int) -> void:
	states_received += 1
	stats.answered(ack, _now_ms)


## Shows the found hosts, the form or the play page, and moves the focus only when they change places.
func _show_page() -> void:
	var typing := _typing and not _seated
	var finding := not _typing and not _seated
	if play.visible == _seated and form.visible == typing and found_view.visible == finding:
		return
	play.visible = _seated
	form.visible = typing
	found_view.visible = finding
	# The client also changes state while the page is leaving the tree.
	if form.below == null or not form.below.is_inside_tree() or not found_view.is_inside_tree():
		return
	if _seated:
		form.below.grab_focus()
	elif typing:
		form.focus_first()
	else:
		# What the old search showed is stale after a game, with any wait for one of its hosts.
		_await_ms = 0
		found_view.show_searching()
		found_view.focus_first()


## Placeholder words for a device that typed too many wrong codes.
func wait_words() -> String:
	return "Too many tries. Wait a little."


## The short sentence for where the client is.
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
