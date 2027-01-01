## The trial log of finding the host: turns numbers into lines with a fixed prefix and prints them. It is off until
## turned on, which only the "Host and join" page does: a party's phone prints nothing. The phone's line is one per try, a try being one search; the host's line
## says what its answerer has counted. Lines hold numbers, the OS and the kind of device: never an address, join
## number, code, secret or device id.
extends RefCounted

const Finder := preload("res://scripts/join/finder.gd")
const SweepTrial := preload("res://scripts/join/sweep_trial.gd")
const Answerer := preload("res://scripts/join/host_answerer.gd")
const Device := preload("res://scripts/device.gd")

const PHONE_PREFIX := "FIND"
const HOST_PREFIX := "FIND-HOST"
## The host's numbers change with every question, so its line comes at most this often.
const HOST_EVERY_MS := 10000

## Set before the first search or host. While off no search is counted and nothing is printed.
var on := false
## Also given each phone line, to keep where it can be read without a cable.
var keep := Callable()

## The try not yet printed, null when there is none.
var _trial: SweepTrial
## A try no picture has seen is no search: the page's client can start one while the page is leaving.
var _seen := false
## No host was saved when the try began, which is how a first start is told.
var _first := false
var _hosts := 0
## The counts of the last host line: heard, sent, held back.
var _host_counts: Array[int] = [0, 0, 0]
var _host_line_ms := -HOST_EVERY_MS


## A search has started on this finder.
func begin(finder: Finder) -> void:
	if not on:
		return
	_trial = finder.trial
	_seen = false
	_first = finder.last_good == ""
	_hosts = 0


## Once a picture: counts the hosts, which a stopped finder forgets, and prints once the search is over.
func watch(finder: Finder) -> String:
	if _trial == null:
		return ""
	_seen = true
	_hosts = maxi(_hosts, finder.hosts().size())
	return "" if finder.searching() else end_try(finder)


## The try is over: the search ended, or it is about to be stopped or started over.
func end_try(finder: Finder) -> String:
	if _trial == null or not _seen:
		return ""
	_hosts = maxi(_hosts, finder.hosts().size())
	var line := _phone_line(_trial)
	_trial = null
	if keep.is_valid():
		keep.call(line)
	return _print(line)


## Tells a host that cannot be found apart from one that nobody asks. Empty when the answerer opened.
func host_opened(answerer: Answerer) -> String:
	if answerer.open_error == OK:
		return ""
	return _print("%s host open_error=%d" % [HOST_PREFIX, answerer.open_error])


func host(answerer: Answerer, now_ms: int) -> String:
	if _counts(answerer) == _host_counts or now_ms - _host_line_ms < HOST_EVERY_MS:
		return ""
	return _host_line(answerer, now_ms)


## The last line of a host, whether or not anything changed.
func host_closed(answerer: Answerer, now_ms: int) -> String:
	return _host_line(answerer, now_ms)


func _phone_line(trial: SweepTrial) -> String:
	var kind := Answerer.device_kind(OS.get_name(), Device.is_tv())
	# The app cannot know whether Wi-Fi was just switched on.
	var device := "device=%s os=%s first=%s wifi_just_on=unknown" % [kind, OS.get_name(), "yes" if _first else "no"]
	var rounds := "start_ms=%d rounds=%d round_ms=%s" % [trial.start_ms, trial.rounds, _list(trial.round_ms)]
	var answers := "first_send_ms=%d first_answer_ms=%d first_answer_round=%d hosts=%d" % [
		trial.first_send_ms, trial.first_answer_ms, trial.first_answer_round, _hosts]
	return "%s %s %s %s sends=%s open_error=%d" % [
		PHONE_PREFIX, device, rounds, answers, _sends(trial.send_results), trial.open_error]


func _host_line(answerer: Answerer, now_ms: int) -> String:
	_host_counts = _counts(answerer)
	_host_line_ms = now_ms
	return _print("%s ms=%d heard=%d sent=%d held=%d" % ([HOST_PREFIX, now_ms] + Array(_host_counts)))


static func _counts(answerer: Answerer) -> Array[int]:
	return [answerer.questions_heard, answerer.answers_sent, answerer.answers_held]


static func _list(numbers: Array[int]) -> String:
	return "none" if numbers.is_empty() else ",".join(numbers.map(func(n: int) -> String: return str(n)))


## code:count, lowest error code first.
static func _sends(results: Dictionary[int, int]) -> String:
	var codes := results.keys()
	codes.sort()
	var parts := codes.map(func(code: int) -> String: return "%d:%d" % [code, results[code]])
	return "none" if parts.is_empty() else ",".join(parts)


## The one place a trial line is printed.
func _print(line: String) -> String:
	if on:
		print(line)
	return line
