## A whole party race of four steering phones and every message the host offered in it, one line each:
## "time seat text". The pictures are 8 ms, so some run no rules step. It has the countdown, a pause, a phone that goes
## (the computer drives) and comes back, many passes, the finish and the standings after it.
extends RefCounted

const HostRace := preload("res://scripts/join/host_race.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")

const PATH := "res://tests/traces/place_messages.txt"
## A race in which the first phone's place changes often: 19 times.
const SEED := 12
const PICTURE_MS := 8
const SEATS: Array[int] = [1, 2, 3, 4]
## Each phone says what it holds this often, within the host's 500 ms of silence.
const INPUT_EVERY_PICTURES := 50
## Far longer than the race: it ends the script if the race never does.
const MAX_PICTURES := 30000
## The pictures at which the race pauses and goes on, and at which phone 3 goes and comes back.
const PAUSE_AT := 1500
const GO_ON_AT := 1800
const GONE_AT := 2500
const BACK_AT := 3200
const AFTER_PICTURES := 300


class Recorder:
	var lines: PackedStringArray = []
	var race: HostRace
	var now := 0
	var picture := 0
	var steering := RandomNumberGenerator.new()

	func _init() -> void:
		race = HostRace.new(_take)
		steering.seed = SEED

	func _take(seat: int, message: Message) -> bool:
		lines.append("%d %d %s" % [now, seat, Codec.encode(message)])
		return true

	func run_picture() -> void:
		if picture % INPUT_EVERY_PICTURES == 0:
			for seat in SEATS:
				# Half straight, a quarter to each side.
				var x: float = [-1.0, 0.0, 0.0, 1.0][steering.randi_range(0, 3)]
				race.input(seat, x)
		picture += 1
		now += PICTURE_MS
		race.step(PICTURE_MS)


static func record() -> PackedStringArray:
	var script := Recorder.new()
	var race := script.race
	for seat in SEATS:
		race.joined(seat, seat)
	var options := RecordedOptions.make()
	options.laps = 2
	options.help = SteeringHelp.Help.STRONG
	race.start(options, SEED)
	for i in MAX_PICTURES:
		if race.session.race_over():
			break
		if script.picture == PAUSE_AT:
			race.paused = true
		elif script.picture == GO_ON_AT:
			race.paused = false
		elif script.picture == GONE_AT:
			race.gone(3)
		elif script.picture == BACK_AT:
			race.joined(3, 3)
		script.run_picture()
	script.lines.append("race over %s" % race.session.race_over())
	for i in AFTER_PICTURES:
		script.run_picture()
	return script.lines
