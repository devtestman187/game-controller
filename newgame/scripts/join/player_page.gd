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
const HandSender := preload("res://scripts/join/hand_sender.gd")
const FindView := preload("res://scripts/join/find_view.gd")
const Finder := preload("res://scripts/join/finder.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")
const HostChoice := preload("res://scripts/join/host_choice.gd")
const LastHostFile := preload("res://scripts/join/last_host_file.gd")
const HostList := preload("res://scripts/join/host_list.gd")
const TrialLog := preload("res://scripts/join/trial_log.gd")
const TypedJoin := preload("res://scripts/join/typed_join.gd")
const PlayerWords := preload("res://scripts/join/player_words.gd")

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
## Off unless the scene turns it on, and the link's lines with it.
var trial_log := TrialLog.new()

## The time of the pictures so far.
var _now_ms := 0
## Frame time not yet handed on, under 1 ms.
var _owed_ms := 0.0
var _pace := SendPace.new()
## The Shape Race's stick and buttons, which go out by their own pace while its controls are up. Its count of taps
## is sent with every other input too, or the host would take a count gone back to 0 for taps.
var _hand := HandSender.new()
var _playing := false
## A seat is held, or being won back.
var _seated := false
## The player chose to type the address: the form shows in place of the found hosts.
var _typing := false
## The found view shows hosts of the search running now, so an emptied list is news.
var _listing := false
## How much longer a new search waits to hear the host the player has a claim on: a lost host's usual time.
var _await_ms := 0
## The try made by itself is going: the search goes on beside it, and none of its words show.
var _unasked := false
## The typed address: its join number fans out to one address per network.
var _typed_join := TypedJoin.new(client, form)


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
	found_view.host_picked.connect(_end_unasked.unbind(1))
	found_view.code.text_changed.connect(_end_unasked.unbind(1))
	finder.last_good = last_host.read()
	_run_finder()


## The app's comings and goings. Some phones send only one of the two on the way back.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			let_go()
			client.pause()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			let_go()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			client.resume()


## A finger's lift may never reach a phone that left the app or a page that was covered, so the car is told now to go
## straight.
func let_go() -> void:
	_let_go_hand()
	if race.release():
		# Noted like any other: the host counts it, and an uncounted one would hide a loss.
		var seq := client.send_input(0.0, 0.0, _hand.buttons())
		if seq > 0:
			_pace.sent(0.0)
		stats.sent(seq, _now_ms)


## The Shape Race's controls came or went. Gone, every finger is let go.
func hold_hand(up: bool) -> void:
	_hand.up = up
	if not up:
		_let_go_hand()


## What the fingers on the Shape Race's controls hold now: the stick and HandInput's buttons. A button goes at once.
func steer_hand(stick: Vector2, held: int) -> void:
	_hand.hold(stick, held)
	if _hand.due(0):
		_send_hand()


func _send_hand() -> void:
	if client.state() != JoinClient.State.PLAYING:
		return
	var seq := client.send_input(_hand.stick.x, _hand.stick.y, _hand.buttons())
	if seq > 0:
		_hand.sent()
		stats.sent(seq, _now_ms)


## Sent whatever the pace says, as a stick back in the middle may be its last word.
func _let_go_hand() -> void:
	if _hand.let_go():
		_send_hand()


func _process(delta: float) -> void:
	picture(take_ms(delta))


## The whole milliseconds of the time so far; the rest waits, so the client's time limits don't run slow.
func take_ms(delta_s: float) -> int:
	_owed_ms += delta_s * 1000.0
	var whole := int(_owed_ms)
	_owed_ms -= whole
	return whole


## One picture's work. The input is the way held on the race page, straight without one, and it measures the link. The
## pace says which pictures send: fewer while the halves steer a race.
func picture(delta_ms: int) -> void:
	_now_ms += delta_ms
	client.step(delta_ms)
	finder.step(delta_ms)
	trial_log.watch(finder)
	_await_ms = maxi(_await_ms - delta_ms, 0)
	found_view.pass_list_time(delta_ms / 1000.0)
	_show_found()
	if stats == null:
		return
	if not _hand.up:
		_send_steer(delta_ms)
	elif _hand.due(delta_ms):
		_send_hand()
	stats.step(_now_ms)
	if play.is_visible_in_tree():
		play.show_numbers(stats.run, states_received)


## Asked every picture, so the pace is that of the time, not of the seat.
func _send_steer(delta_ms: int) -> void:
	var x := race.x()
	if _pace.wants(delta_ms, x, race.driving()) and client.state() == JoinClient.State.PLAYING:
		var seq := client.send_input(x, 0.0, _hand.buttons())
		if seq > 0:
			_pace.sent(x)
		stats.sent(seq, _now_ms)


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
	if _typing or not (_unasked or client.state() in SEARCH_STATES):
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
	if _awaiting():
		# The view shows a host, so an emptied list is news once the wait is over.
		_listing = true
		return
	if not found_view.is_news(finder.revision(), finder.searching()):
		return
	var hosts := finder.hosts()
	if not hosts.is_empty() or finder.overflowed() or not finder.searching():
		found_view.show_choice(HostChoice.of(hosts, finder.overflowed()))
		_listing = true
	elif _listing:
		found_view.show_searching()
		_listing = false


## True while the new search has not heard the player's host and may still: others that answer first do not take
## its place. Once heard, or with no claim on a host, the wait is over.
func _awaiting() -> bool:
	if _await_ms == 0:
		return false
	var claimed := found_view.claimed_address()
	if claimed == "" or finder.hosts().any(func(host: FoundHost) -> bool: return host.address == claimed):
		_await_ms = 0
	return _await_ms > 0


func _type_it() -> void:
	_end_unasked()
	_typing = true
	# The message is left from the last try, which the player is leaving to type a new address.
	form.message.text = ""
	# "Try again" goes with the message it answers.
	form.again.visible = false
	_run_finder()
	_show_page()


func _search_anew() -> void:
	_typing = false
	_typed_join.targets.clear()
	trial_log.end_try(finder)
	client.close()
	finder.search_again()
	if finder.running():
		trial_log.begin(finder)
	_listing = false
	found_view.show_searching()
	_show_page()
	_run_finder()


## A join with no code, by the secret kept for this host, which stays the last one once it welcomes.
func return_to(host: FoundHost) -> void:
	# Before the start, which says the first state at once.
	_unasked = true
	if client.start(host.address, host.port) == OK:
		_typed_join.last_address = host.address
	else:
		_unasked = false


## The player reached for another game or for the address form, so the try made by itself gives way.
func _end_unasked() -> void:
	if _unasked:
		client.close()


func _on_found_join(host: FoundHost, code: String) -> void:
	_typed_join.targets.clear()
	if client.start(host.address, host.port, code) == OK:
		_typed_join.last_address = host.address
	else:
		found_view.message.text = "Check the address."


func _on_submitted() -> void:
	_typed_join.finder = finder
	_typed_join.submit(form.typed_address(), form.typed_code(), _local(), loopback_ok, port)


func _local() -> Array:
	return interfaces.call()


func _on_state(state: JoinClient.State) -> void:
	# A seat, or a state that shows hosts again, is the end of the try made by itself.
	_unasked = _unasked and state != JoinClient.State.PLAYING and not state in SEARCH_STATES
	if state == JoinClient.State.RECONNECTING:
		_typed_join.try_the_next_network(port)
	elif state in [JoinClient.State.NEEDS_CODE, JoinClient.State.PLAYING, JoinClient.State.WAITING]:
		# This address answered: the typed number is settled.
		_typed_join.targets.clear()
	if state == JoinClient.State.PLAYING:
		_seated = true
		# Only a host that welcomed us is worth asking first next time.
		last_host.write(_typed_join.last_address)
		finder.last_good = _typed_join.last_address
		if stats == null:
			stats = LinkStats.new(client.seat())
			stats.prints = trial_log.on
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
	form.message.text = "" if _unasked else PlayerWords.of(state, client.problem())
	found_view.message.text = form.message.text
	_empty_refused_code(state)
	form.again.visible = state == JoinClient.State.FAILED
	_run_finder()
	_show_page()
	# After _show_page, so the way back has the focus.
	if form.again.visible and form.again.is_visible_in_tree():
		form.again.grab_focus()


## A child should not have to delete four digits before typing the next try.
func _empty_refused_code(state: JoinClient.State) -> void:
	var refused := client.problem() in [Message.WRONG_CODE, Message.TOO_MANY_ATTEMPTS]
	if state == JoinClient.State.NEEDS_CODE and refused:
		form.code.text = ""
		found_view.clear_code()


func _on_received(_seq: int, ack: int) -> void:
	states_received += 1
	stats.answered(ack, _now_ms, client.inputs_got)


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
