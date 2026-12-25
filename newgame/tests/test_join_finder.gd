## The finder's list and the choice made from it, through the fake. The values are made up.
extends "res://tests/case.gd"

const FakeFinder := preload("res://scripts/join/fake_finder.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")
const HostChoice := preload("res://scripts/join/host_choice.gd")

var finder := FakeFinder.new()


## Host n of the made-up network is 10.0.0.n.
func _entry(n: int, name := "tv", port := 47810) -> Dictionary:
	return {"address": "10.0.0.%d" % n, "port": port, "name": name}


## Hears the entries on a step that passes no time.
func _hear(entries: Array) -> void:
	for entry: Variant in entries:
		finder.say(entry)
	finder.step(0)


func _found() -> Array[String]:
	var out: Array[String] = []
	for host: FoundHost in finder.hosts():
		out.append("%s:%d %s" % [host.address, host.port, host.name])
	return out


func _choice() -> HostChoice:
	return HostChoice.of(finder.hosts(), finder.overflowed())


func test_a_said_host_is_found_on_the_next_step() -> void:
	finder.start()
	finder.say(_entry(1))
	eq(_found(), [] as Array[String], "before the step")
	finder.step(16)
	eq(_found(), ["10.0.0.1:47810 tv"] as Array[String], "after it")


func test_start_and_stop_happen_once_each() -> void:
	eq(finder.running(), false, "new")
	finder.start()
	finder.start()
	eq([finder.running(), finder.begun, finder.ended], [true, 1, 0], "started twice")
	finder.stop()
	finder.stop()
	eq([finder.running(), finder.begun, finder.ended], [false, 1, 1], "stopped twice")


func test_a_stopped_finder_finds_nothing() -> void:
	_hear([_entry(1)])
	eq(_found(), [] as Array[String], "never started")
	finder.start()
	_hear([_entry(2)])
	finder.stop()
	eq(_found(), [] as Array[String], "stop forgets")
	_hear([_entry(3)])
	finder.start()
	finder.step(0)
	eq(_found(), [] as Array[String], "what was said while stopped is dropped")


func test_a_silent_host_expires_after_5_seconds() -> void:
	finder.start()
	_hear([_entry(1)])
	finder.step(4999)
	eq(_found().size(), 1, "at 4999 ms")
	finder.step(1)
	eq(_found().size(), 0, "at 5000 ms")


func test_hearing_a_host_again_keeps_it() -> void:
	finder.start()
	_hear([_entry(1), _entry(2)])
	finder.step(3000)
	_hear([_entry(1)])
	finder.step(3000)
	eq(_found(), ["10.0.0.1:47810 tv"] as Array[String], "the one heard again")


func test_one_address_is_one_host_and_the_newest_word_counts() -> void:
	finder.start()
	_hear([_entry(1, "old", 80), _entry(2), _entry(1, "new", 81)])
	eq(_found(), ["10.0.0.1:81 new", "10.0.0.2:47810 tv"] as Array[String], "in the order first heard")


func test_a_bad_entry_is_not_listed() -> void:
	finder.start()
	_hear(["10.0.0.1", _entry(1, "tv", 0), {}, _entry(2)])
	eq(_found(), ["10.0.0.2:47810 tv"] as Array[String], "only the good one")


func test_a_lost_host_goes_at_once() -> void:
	finder.start()
	_hear([_entry(1), _entry(2)])
	finder.gone("10.0.0.1")
	finder.gone("10.0.0.9")
	finder.step(0)
	eq(_found(), ["10.0.0.2:47810 tv"] as Array[String], "the other stays")


func test_the_list_holds_8_hosts() -> void:
	finder.start()
	_hear(range(1, 9).map(_entry))
	eq([_found().size(), finder.overflowed()], [8, false], "8 fit")
	_hear([_entry(1, "again")])
	eq(finder.overflowed(), false, "one already listed is not one too many")
	_hear([_entry(9)])
	eq([_found().size(), finder.overflowed()], [8, true], "the 9th")
	eq(_found()[7], "10.0.0.8:47810 tv", "the first 8 stay")


func test_the_overflow_is_forgotten_when_the_9th_falls_silent() -> void:
	finder.start()
	_hear(range(1, 10).map(_entry))
	finder.step(4999)
	eq(finder.overflowed(), true, "at 4999 ms")
	finder.step(1)
	eq(finder.overflowed(), false, "at 5000 ms")


func test_stop_forgets_the_overflow() -> void:
	finder.start()
	_hear(range(1, 10).map(_entry))
	finder.stop()
	eq(finder.overflowed(), false, "after stop")


func test_no_host_asks_for_an_address() -> void:
	var choice := _choice()
	eq([choice.kind, choice.host, choice.hosts.size()], [HostChoice.Kind.NONE, null, 0], "none")


func test_one_host_is_the_choice() -> void:
	finder.start()
	_hear([_entry(3)])
	var choice := _choice()
	eq(choice.kind, HostChoice.Kind.ONE, "kind")
	eq(choice.host.address if choice.host != null else "", "10.0.0.3", "host")


func test_several_hosts_are_offered() -> void:
	finder.start()
	_hear([_entry(3), _entry(4)])
	var choice := _choice()
	eq([choice.kind, choice.host, choice.hosts.size()], [HostChoice.Kind.SEVERAL, null, 2], "two")
	_hear(range(5, 11).map(_entry))
	eq([_choice().kind, _choice().hosts.size()], [HostChoice.Kind.SEVERAL, 8], "eight")


func test_too_many_hosts_offers_the_listed_ones() -> void:
	finder.start()
	_hear(range(1, 10).map(_entry))
	var choice := _choice()
	eq([choice.kind, choice.host, choice.hosts.size()], [HostChoice.Kind.TOO_MANY, null, 8], "nine")
