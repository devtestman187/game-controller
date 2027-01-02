## A scripted party race and every race message the host offered in it, one line each: "time seat answer text". It has
## joins before and during the race, a waiting phone, a leave and a return, a link that takes nothing for a while, a
## lap, bolts, the places and Back. The computer drives the cars, so the race goes round.
extends RefCounted

const HostRace := preload("res://scripts/join/host_race.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")

const PATH := "res://tests/traces/race_messages.txt"
const PAUSE_PATH := "res://tests/traces/race_messages_pause.txt"
const SEED := 3
const PICTURE_MS := 30
## Far longer than the race: it ends the script if the race never does.
const MAX_PICTURES := 6000


class Recorder:
	var lines: PackedStringArray = []
	var race: HostRace
	var now := 0
	## The seat whose link takes nothing, 0 for none.
	var blocked := 0

	func _init() -> void:
		race = HostRace.new(_take)

	func _take(seat: int, message: Message) -> bool:
		var taken := seat != blocked
		lines.append("%d %d %s %s" % [now, seat, "sent" if taken else "refused", Codec.encode(message)])
		return taken

	func pictures(count: int) -> void:
		for i in count:
			now += PICTURE_MS
			race.step(PICTURE_MS)

	## Gone and back without an input: the computer drives, and the phone is still told.
	func hand_over(seat: int) -> void:
		race.gone(seat)
		race.joined(seat, seat)


static func record() -> PackedStringArray:
	var script := Recorder.new()
	var race := script.race
	for seat: int in [1, 2, 3, 4, 5]:
		race.joined(seat, seat)
	script.pictures(40)
	var options := RecordedOptions.make()
	options.laps = 2
	options.car_speed = 5.0
	race.start(options, SEED)
	for seat: int in [1, 2, 3, 4]:
		script.hand_over(seat)
	script.pictures(130)
	script.blocked = 2
	script.pictures(40)
	script.blocked = 0
	race.session.sim.cars["s1"].bolts = 7
	script.pictures(40)
	race.gone(3)
	script.pictures(60)
	race.joined(6, 6)
	script.pictures(60)
	race.joined(3, 3)
	for i in MAX_PICTURES:
		if race.session.race_over():
			break
		script.pictures(1)
	script.lines.append("race over %s" % race.session.race_over())
	script.pictures(80)
	race.stop()
	script.pictures(50)
	return script.lines


## Four phones race and a fifth waits, through a pause: in it a phone leaves and comes back, one presses, and one's
## link takes nothing. Seat 1 steers for itself once and then goes straight, so the race ends by the last call.
static func record_with_a_pause() -> PackedStringArray:
	var script := Recorder.new()
	var race := script.race
	for seat: int in [1, 2, 3, 4]:
		race.joined(seat, seat)
	var options := RecordedOptions.make()
	options.laps = 1
	options.car_speed = 5.0
	race.start(options, SEED)
	for seat: int in [2, 3, 4]:
		script.hand_over(seat)
	script.pictures(120)
	race.input(1, 1.0)
	race.joined(5, 5)
	script.pictures(60)
	_pause(script)
	for i in MAX_PICTURES:
		if race.session.race_over():
			break
		script.pictures(1)
	script.lines.append("race over %s" % race.session.race_over())
	script.pictures(80)
	return script.lines


static func _pause(script: Recorder) -> void:
	var race := script.race
	script.lines.append("pause")
	race.paused = true
	script.pictures(40)
	race.gone(4)
	script.pictures(20)
	race.joined(4, 4)
	race.input(2, -1.0)
	script.pictures(40)
	script.blocked = 3
	script.pictures(40)
	script.blocked = 0
	script.pictures(20)
	race.paused = false
	script.lines.append("go on")
