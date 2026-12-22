## The PC run of finding a host: a real host in one process and the real sweep in another, on this PC's own network.
## godot --headless --path newgame --script res://tests/measure_find.gd -- --role=host|phone [--seconds=N]
## The host runs beside it for the whole of the phone's run. No address is ever printed.
## The phone's PASS (exit code 0): a host found, no send error and no step over a picture's time.
##
## Both are on one PC, and a sweep leaves the device's own address out, so as built the host would never be asked.
## For this run only, the finder is told that each of the PC's private addresses ends in 0, the network's own number.
## The sweep then asks all of 1..254, the PC's included: one send more a network than a player's sweep makes.
extends SceneTree

const HostServer := preload("res://scripts/join/host_server.gd")
const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const SweepAddresses := preload("res://scripts/join/sweep_addresses.gd")
const UdpSocket := preload("res://scripts/join/udp_socket.gd")
const Words := preload("res://scripts/join/finder_words.gd")

const ALL_IPV4 := "0.0.0.0"
const STEPS_A_SECOND := 60
## A step longer than this makes a 60 a second picture late.
const STEP_LIMIT_US := 16000
## The phone sees the whole 10 s of full rounds; the host is there before it and after it.
const PHONE_SECONDS := 12
const HOST_SECONDS := 18
## Every run ends inside 30 s.
const MAX_SECONDS := 25


## What the phone saw, step by step.
class Seen:
	var steps := 0
	var start_ms := 0
	var found_ms := -1
	var most_hosts := 0


var _role := ""
var _seconds := 0
var _longest_us := 0
var _longest_at := -1
var _slow_steps := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			_role = arg.get_slice("=", 1)
		elif arg.begins_with("--seconds="):
			_seconds = arg.get_slice("=", 1).to_int()
	if _seconds <= 0:
		_seconds = HOST_SECONDS if _role == "host" else PHONE_SECONDS
	_seconds = mini(_seconds, MAX_SECONDS)
	_run.call_deferred()


func _run() -> void:
	var passed := false
	if _role == "host":
		passed = _host()
	elif _role == "phone":
		passed = _phone()
	else:
		print("say --role=host or --role=phone")
	quit(0 if passed else 1)


## Calls `step` with the time passed, 60 times a second for the run's length.
func _paced(step: Callable) -> void:
	var start_ms := Time.get_ticks_msec()
	var last_ms := start_ms
	for i in _seconds * STEPS_A_SECOND:
		while Time.get_ticks_msec() < start_ms + i * 1000 / STEPS_A_SECOND:
			OS.delay_msec(1)
		var now := Time.get_ticks_msec()
		# The hard limit, should steps be so slow that the count would outlast it.
		if now - start_ms > MAX_SECONDS * 1000:
			return
		step.call(now - last_ms)
		last_ms = now


func _host() -> bool:
	var server := HostServer.new()
	var error := server.start(ALL_IPV4, HostServer.DEFAULT_PORT)
	var open := server.answerer.is_open()
	print("HOST listen=%s answerer_open=%s seconds=%d" % [error_string(error), open, _seconds])
	if error == OK:
		_paced(server.step)
	var answerer := server.answerer
	print("HOST questions_heard=%d answers_sent=%d answers_held=%d" % [
		answerer.questions_heard, answerer.answers_sent, answerer.answers_held])
	server.close()
	server.free()
	return error == OK and open


## The device's adapters with every private address moved to its network's number 0.
func _interfaces() -> Array:
	var out := []
	for adapter: Dictionary in IP.get_local_interfaces():
		var addresses: Array = adapter.get("addresses", [])
		var moved: Array[String] = []
		for address: String in addresses:
			if Words.is_private(address):
				moved.append(address.substr(0, address.rfind(".")) + ".0")
		var copy := adapter.duplicate()
		copy["addresses"] = moved
		out.append(copy)
	return out


func _phone() -> bool:
	var adapters := SweepAddresses.own_addresses(IP.get_local_interfaces()).size()
	var targets := SweepAddresses.targets(_interfaces(), 0, "").size()
	print("PHONE adapters_swept=%d targets_a_round=%d seconds=%d" % [adapters, targets, _seconds])
	var finder := SweepFinder.new(UdpSocket.new(), _interfaces, HostServer.DEFAULT_PORT)
	var seen := Seen.new()
	seen.start_ms = Time.get_ticks_msec()
	finder.start()
	_paced(func(delta_ms: int) -> void:
		_timed_step(finder, delta_ms, seen.steps)
		seen.steps += 1
		seen.most_hosts = maxi(seen.most_hosts, finder.hosts().size())
		if seen.found_ms == -1 and not finder.hosts().is_empty():
			seen.found_ms = Time.get_ticks_msec() - seen.start_ms)
	var errors := _report(finder, seen)
	finder.stop()
	return seen.found_ms != -1 and errors == 0 and _slow_steps == 0


func _timed_step(finder: SweepFinder, delta_ms: int, number: int) -> void:
	var before := Time.get_ticks_usec()
	finder.step(delta_ms)
	var took := Time.get_ticks_usec() - before
	if took > STEP_LIMIT_US:
		_slow_steps += 1
	if took > _longest_us:
		_longest_us = took
		_longest_at = number


## Prints what the search did and returns how many sends and opens failed.
func _report(finder: SweepFinder, seen: Seen) -> int:
	var trial := finder.trial
	var first_ms := trial.first_answer_ms - trial.start_ms if trial.first_answer_ms >= 0 else -1
	print("PHONE found=%s found_after_ms=%d first_answer_ms=%d first_answer_round=%d most_hosts=%d" % [
		seen.found_ms != -1, seen.found_ms, first_ms, trial.first_answer_round, seen.most_hosts])
	print("PHONE steps=%d longest_step_ms=%.2f at_step=%d steps_over_16ms=%d rounds=%d" % [
		seen.steps, _longest_us / 1000.0, _longest_at, _slow_steps, trial.rounds])
	var errors := 0 if trial.open_error == OK else 1
	print("PHONE open=%s" % error_string(trial.open_error))
	for code: int in trial.send_results:
		print("PHONE send_result code=%d (%s) count=%d" % [code, error_string(code), trial.send_results[code]])
		if code != OK:
			errors += trial.send_results[code]
	return errors
