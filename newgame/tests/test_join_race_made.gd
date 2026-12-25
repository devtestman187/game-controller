## A race message is made to be sent, not in every picture for every phone to see whether anything changed. A message
## handed to the link is never written again, and what a waiting phone gets holds nothing of a racing one.
extends "res://tests/case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")

const SEATS: Array[int] = [1, 2, 3, 4]
const PICTURE_MS := 8
## 4 s: longer than several repeats of an unchanged message.
const PICTURES := 500


## The host, noting which message objects it made.
class NotingHost extends "res://scripts/join/host_race.gd":
	var made: Dictionary[int, bool] = {}

	# Private, but the only place that sees a message that is not sent.
	func _message_for(phone: Phone) -> Message:
		var message := super(phone)
		made[message.get_instance_id()] = true
		return message


var race: NotingHost
var takes := true
var offered: Array[Message] = []
var as_text: Array[String] = []
var seats: Array[int] = []


func _take(seat: int, message: Message) -> bool:
	seats.append(seat)
	offered.append(message)
	as_text.append(Codec.encode(message))
	return takes


func _host() -> void:
	race = NotingHost.new(_take)
	for seat in SEATS:
		race.joined(seat, seat)


func _run(pictures: int) -> void:
	for i in pictures:
		race.step(PICTURE_MS)


func _written_again() -> int:
	var wrong := 0
	for i in offered.size():
		wrong += 0 if Codec.encode(offered[i]) == as_text[i] else 1
	return wrong


# One message more than were offered may exist: the one kept to be filled.
func test_phones_told_the_same_again_and_again_have_no_messages_made_between() -> void:
	_host()
	_run(PICTURES)
	# 4 phones, told at once and then every 1000 ms of the 4000.
	eq(offered.size(), 16, "messages offered")
	check(race.made.size() <= offered.size() + 1, "messages made: %d for %d offered" % [race.made.size(),
			offered.size()])


func test_a_paused_race_has_no_messages_made_between_repeats() -> void:
	_host()
	race.start(Options.new(), 3)
	_run(100)
	race.paused = true
	_run(1)
	race.made.clear()
	var before := offered.size()
	_run(PICTURES)
	var told := offered.size() - before
	check(told >= 12, "phones told %d times while paused" % told)
	check(race.made.size() <= told + 1, "messages made: %d for %d offered" % [race.made.size(), told])


func test_a_message_handed_over_is_never_written_again_refused_or_not() -> void:
	_host()
	race.start(Options.new(), 3)
	for i in SEATS:
		race.gone(i)
		race.joined(i, i)
	for turn in 20:
		takes = turn % 2 == 0
		_run(100)
	check(offered.size() > 40, "messages offered: %d" % offered.size())
	eq(_written_again(), 0, "messages changed after they were handed over")


func test_a_waiting_phone_is_told_no_lap_and_no_bolts_of_a_racing_one() -> void:
	_host()
	race.start(Options.new(), 3)
	_run(600)
	# A finished first lap's worth of facts for the racing cars, and a fifth phone that has no car.
	for car: RefCounted in race.session.sim.cars.values():
		car.set("bolts", 5)
	race.joined(5, 5)
	offered.clear()
	seats.clear()
	_run(PICTURES)
	var waiting := 0
	var wrong := 0
	for i in offered.size():
		if seats[i] != 5:
			continue
		waiting += 1
		var m := offered[i]
		wrong += 0 if [m.phase, m.place, m.of, m.lap, m.laps, m.bolts] == [Message.PHASE_WAIT, 1, 4, 0, 1, 0] else 1
	check(waiting >= 4, "told the waiting phone %d times" % waiting)
	eq(wrong, 0, "waiting messages with a car's facts")
