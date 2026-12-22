## Finds hosts by asking every address of the local network, a few a step: rounds for a while, and each host that
## answered again every second so that it stays listed. A search that gave up closes its socket. Time comes only
## from step().
extends "res://scripts/join/finder.gd"

const UdpSocket := preload("res://scripts/join/udp_socket.gd")
const SweepAddresses := preload("res://scripts/join/sweep_addresses.gd")
const Words := preload("res://scripts/join/finder_words.gd")

## About a quarter second for one network of 253 at 60 pictures a second.
const MAX_SENDS_PER_STEP := 32
## A flood waits in the socket instead of holding the picture up.
const MAX_PACKETS_PER_STEP := 32
const ROUND_MS := 1500
## Well inside the list's expiry, so a lost packet or two do not drop a host.
const REASK_MS := 1000
## Full rounds; counted from the first send that works, since Apple's question holds sends back. Until one does, the
## same time from the start of the search: without Wi-Fi, or blocked, it must still end.
const SEARCH_MS := 10000
## What a round tries while no send has worked yet: the likely addresses.
const PROBE_SENDS := 4
## Hosts asked again. Over the list's room so "too many" stays true, under a step's sends.
const MAX_KNOWN := 16
## Sends can fail without limit, so the round starts kept for the log are bounded.
const MAX_ROUNDS_KEPT := 64

var _socket: UdpSocket
var _interfaces: Callable
var _port: int
var _loopback_ok: bool
var _clock_ms := 0
var _open := false
var _round_at_ms := -1
## When a send of this search first worked, -1 before.
var _search_from_ms := -1
var _queue: Array[String] = []
var _urgent: Array[String] = []
## Hosts that answered lately: when each was last heard and last asked.
var _heard_ms: Dictionary[String, int] = {}
var _asked_ms: Dictionary[String, int] = {}
var _sends_left := 0
## Until when a number typed after the end is asked, -1 when none is; and whether anyone answered since.
var _typed_until_ms := -1
var _typed_answered := false


## `interfaces` answers like IP.get_local_interfaces. Loopback is for tests on one machine.
func _init(socket: UdpSocket, interfaces: Callable, port: int, loopback_ok := false) -> void:
	_socket = socket
	_interfaces = interfaces
	_port = port
	_loopback_ok = loopback_ok


func step(delta_ms: int) -> void:
	# Counted while stopped too, so the log can say when a search started.
	_clock_ms += delta_ms
	super(delta_ms)


func searching() -> bool:
	var from_ms := trial.start_ms if _search_from_ms < 0 else _search_from_ms
	return running() and _clock_ms - from_ms < SEARCH_MS


func search_again() -> void:
	# A new search has its own numbers in the trial log.
	trial = SweepTrial.new()
	trial.start_ms = _clock_ms
	_search_from_ms = -1
	_round_at_ms = -1
	_typed_until_ms = -1
	_queue.clear()


func _begin() -> void:
	_open = false
	search_again()


func _end() -> void:
	_close()
	_typed_until_ms = -1
	_queue.clear()
	_urgent.clear()
	_heard_ms.clear()
	_asked_ms.clear()


func _poll() -> void:
	if _open:
		_read()
	_forget_silent()
	if not searching():
		_queue.clear()
		_after_the_end()
	elif _queue.is_empty() and (_round_at_ms < 0 or _clock_ms - _round_at_ms >= ROUND_MS):
		_start_round()
	_sends_left = MAX_SENDS_PER_STEP
	_send_urgent()
	_ask_known_again()
	_send_round()


## A new number is asked on the next step.
func _set_join_number(number: int) -> void:
	if number == join_number:
		return
	join_number = number
	if not running():
		return
	_urgent.assign(SweepAddresses.join_targets(_local(), number, _loopback_ok))
	# With hosts listed the socket is open already and stays for them.
	if not searching() and (not _open or _heard_ms.is_empty()):
		_typed_until_ms = _clock_ms + SEARCH_MS
		_typed_answered = false


## With the search over, the socket stays only for hosts still listed, or for a typed number until it is answered or
## its time is up.
func _after_the_end() -> void:
	if _typed_until_ms < 0:
		if _heard_ms.is_empty():
			_close()
		return
	if not _open and not _urgent.is_empty() and not _open_socket():
		_urgent.clear()
		_typed_until_ms = -1
	elif _typed_answered or _clock_ms >= _typed_until_ms:
		_close()
		_urgent.clear()
		_typed_until_ms = -1


func _open_socket() -> bool:
	var error := _socket.open()
	_open = error == OK
	if not _open:
		trial.open_error = error
	return _open


## Nothing is read or sent over a closed socket.
func _close() -> void:
	if _open:
		_socket.close()
		_open = false


func _local() -> Array:
	return _interfaces.call()


func _read() -> void:
	for i in MAX_PACKETS_PER_STEP:
		if not _socket.has_packet():
			return
		var packet := _socket.take_packet()
		var entry := Words.read_answer(packet, _socket.sender(), _loopback_ok)
		if not entry.is_empty():
			_hear(entry)
			_note_answer(_socket.sender())


## A host not heard of before ends the round, and later rounds leave it out so they reach the others.
func _note_answer(address: String) -> void:
	_typed_answered = true
	if trial.first_answer_ms < 0:
		trial.first_answer_ms = _clock_ms
		trial.first_answer_round = trial.rounds
	if not _heard_ms.has(address):
		if _heard_ms.size() >= MAX_KNOWN:
			return
		_asked_ms[address] = _clock_ms
		_queue.clear()
		_urgent.erase(address)
	_heard_ms[address] = _clock_ms


func _forget_silent() -> void:
	for address: String in _heard_ms.keys():
		if _clock_ms - _heard_ms[address] >= HostList.EXPIRE_MS:
			_heard_ms.erase(address)
			_asked_ms.erase(address)


## The interfaces are read each round: Wi-Fi may have just come on.
func _start_round() -> void:
	_round_at_ms = _clock_ms
	trial.rounds += 1
	if trial.round_ms.size() < MAX_ROUNDS_KEPT:
		trial.round_ms.append(_clock_ms)
	if not _open and not _open_socket():
		return
	for address in SweepAddresses.targets(_local(), join_number, last_good, _loopback_ok):
		if not _heard_ms.has(address):
			_queue.append(address)


func _send_urgent() -> void:
	while _open and _sends_left > 0 and not _urgent.is_empty():
		_ask(_urgent.pop_front())


func _ask_known_again() -> void:
	for address: String in _asked_ms.keys():
		if _open and _sends_left > 0 and _clock_ms - _asked_ms[address] >= REASK_MS:
			_asked_ms[address] = _clock_ms
			_ask(address)


func _send_round() -> void:
	var probes := 0
	while _sends_left > 0 and not _queue.is_empty():
		if _search_from_ms < 0 and probes == PROBE_SENDS:
			_queue.clear()
			return
		probes += 1
		_ask(_queue.pop_front())


func _ask(address: String) -> void:
	_sends_left -= 1
	var error := _socket.send(address, _port, Words.QUESTION.to_ascii_buffer())
	trial.send_results[error] = trial.send_results.get(error, 0) + 1
	if error != OK:
		return
	# A typed number is still asked after the end; it does not start the search again.
	if _search_from_ms < 0 and searching():
		_search_from_ms = _clock_ms
	if trial.first_send_ms < 0:
		trial.first_send_ms = _clock_ms
