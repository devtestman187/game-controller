## The time the party race gets from the Host page: the exact seconds of each picture, not the whole milliseconds the
## server's limits count, which would run 0, 1 or 2 rule steps in turn at an even 60 pictures a second.
extends "res://tests/join_page_case.gd"

const FRAME_S := 1.0 / 60.0
const PICTURES := 180
## Fractions of a millisecond already owed when the pictures start, so no one phase hides the fault.
const OWED_MS: Array[float] = [0.0, 0.2, 0.5, 0.9]


# A host page with a race past its countdown, driven by the computer for the one seat.
func _racing() -> void:
	await open_host()
	host.rally.race.joined(1, 1)
	host.rally.start()
	host.rally.race.session.run_for(0.05)
	while host.rally.race.session.countdown_left_s() > 0.0:
		host.rally.race.session.run_for(0.05)


func test_even_pictures_run_one_rule_step_each() -> void:
	await _racing()
	var sim_of := host.rally.race.session
	for owed in OWED_MS:
		host._owed_ms = owed
		var wrong := 0
		for i in PICTURES:
			var before := sim_of.sim.time_s
			host._process(FRAME_S)
			if roundi((sim_of.sim.time_s - before) / FRAME_S) != 1:
				wrong += 1
		eq(wrong, 0, "pictures without exactly one step, %.1f ms owed" % owed)


func test_the_race_and_the_page_keep_the_same_time_over_minutes() -> void:
	await _racing()
	host.rally.race.session.sim.settings.laps = 1000
	var race_from := host.rally.race.session.sim.time_s
	var page_from := host._now_ms
	# A screen of 59.94 pictures a second for 2 minutes: 7193 pictures are 7193 / 59.94 = 120.003 s.
	for i in 7193:
		host._process(1.0 / 59.94)
	var race_s := host.rally.race.session.sim.time_s - race_from
	var page_s := (host._now_ms - page_from) / 1000.0
	check(absf(race_s - 120.003) < 0.02, "race clock: got %.4f s, want 120.003" % race_s)
	check(absf(page_s - race_s) < 0.02, "page %.4f s and race %.4f s apart" % [page_s, race_s])
