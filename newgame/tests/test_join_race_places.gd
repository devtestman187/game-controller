## The places in the phones' messages: the same bytes as recorded in traces/place_messages.txt (make_place_messages.gd),
## always the rules' own order, and worked out at most once a rules step however many phones are told.
extends "res://tests/case.gd"

const HostRace := preload("res://scripts/join/host_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Message := preload("res://scripts/join/message.gd")
const PlaceMessages := preload("res://tests/traces/place_messages.gd")

const SEATS: Array[int] = [1, 2, 3, 4]
## The screen is faster than the rules: some pictures run no step.
const PICTURE_MS := 8
## Longer than the gap between two messages to a phone, and than the repeat of an unchanged one.
const TOLD_MS := 1000

## Messages whose place was another than the rules' own at the time they were sent, and messages sent.
var wrong := 0
var sends := 0
var race: HostRace


func _take(seat: int, message: Message) -> bool:
	sends += 1
	if race.session != null:
		var want := race.session.sim.place_order().find("s%d" % seat) + 1
		wrong += 0 if message.place == want else 1
	return true


func _new_race(race_seed: int) -> void:
	if race == null:
		race = HostRace.new(_take)
		for seat in SEATS:
			race.joined(seat, seat)
	else:
		race.stop()
	var options := Options.new()
	options.laps = 2
	race.start(options, race_seed)


func _reads() -> int:
	return race.session._order.reads


func test_a_whole_race_sends_the_recorded_bytes() -> void:
	var want := FileAccess.get_file_as_string(PlaceMessages.PATH).replace("\r", "").split("\n", false)
	var got_lines := PlaceMessages.record()
	eq(got_lines.size(), want.size(), "how many")
	for i in mini(got_lines.size(), want.size()):
		if got_lines[i] != want[i]:
			eq(got_lines[i], want[i], "line %d, the first that differs" % (i + 1))
			return
	# What the recording is worth: the first phone's place changes often, and the race ends.
	var places: Array[String] = []
	for line in want:
		if line.get_slice(" ", 1) == "1" and line.contains("\"phase\":\"race\""):
			var place := line.get_slice("\"place\":", 1).get_slice(",", 0)
			if places.is_empty() or places[-1] != place:
				places.append(place)
	check(places.size() > 6, "the first phone's places in turn: %s" % ", ".join(places))
	check(want.has("race over true"), "the race was run to its end")


func test_four_phones_told_in_one_picture_work_the_places_out_once() -> void:
	_new_race(3)
	race.step(PICTURE_MS * 4)
	eq(sends, 4, "phones told")
	eq(_reads(), 1, "workings out")


# 40 s with all four phones steering by the computer: countdown, passes, a lap.
func test_no_rules_step_has_the_places_worked_out_twice() -> void:
	_new_race(3)
	for seat in SEATS:
		race.gone(seat)
		race.joined(seat, seat)
	var read_at := -1
	var twice := 0
	var most := 0
	for i in 5000:
		var before := _reads()
		race.step(PICTURE_MS)
		var now := _reads() - before
		most = maxi(most, now)
		if now > 0:
			twice += 1 if race.session.sim.tick == read_at else 0
			read_at = race.session.sim.tick
	eq(most, 1, "most workings out in one picture")
	eq(twice, 0, "rules steps worked out a second time")
	eq(wrong, 0, "messages of %d with another place than the rules'" % sends)


func test_a_paused_race_is_not_worked_out_again() -> void:
	_new_race(3)
	for i in 500:
		race.step(PICTURE_MS)
	race.paused = true
	race.step(PICTURE_MS)
	var before := _reads()
	var told := sends
	for i in 2 * TOLD_MS / PICTURE_MS:
		race.step(PICTURE_MS)
	check(sends - told >= 8, "phones told %d times while paused" % (sends - told))
	check(_reads() - before <= 1, "workings out while paused: %d" % (_reads() - before))
	eq(wrong, 0, "messages with another place than the rules'")


# A phone that goes hands its car to the computer and takes it back; neither moves a car by itself.
func test_a_takeover_and_back_keeps_the_places_right() -> void:
	_new_race(3)
	for i in 1500:
		if i == 600:
			race.gone(2)
		if i == 1000:
			race.joined(2, 2)
			race.input(2, 0.0)
		race.step(PICTURE_MS)
	eq(wrong, 0, "messages of %d with another place than the rules'" % sends)


# The old race's leader is not the new grid's, so places kept over from it would be wrong.
func test_a_new_race_tells_its_own_places_not_the_last_ones() -> void:
	_new_race(3)
	for i in 500:
		race.step(PICTURE_MS)
	# A finished car leads the standings, so the first car leads the old race.
	race.session.sim.finish_ticks["s1"] = 1
	for i in TOLD_MS / PICTURE_MS:
		race.step(PICTURE_MS)
	eq(race.session.place_of("s1"), 1, "the old race's leader")
	_new_race(4)
	wrong = 0
	sends = 0
	check(race.session.sim.place_order()[0] != "s1", "the new grid has another leader")
	for i in TOLD_MS / PICTURE_MS:
		race.step(PICTURE_MS)
	check(sends >= 4, "phones told in the new race: %d" % sends)
	eq(wrong, 0, "messages with another place than the new race's rules'")
