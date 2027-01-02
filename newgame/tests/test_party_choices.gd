## More's Laps, Car speed and Steering help are what the party's race is run with: picked through the pages, read back
## from the running race. They are read as a party begins, so a change during one counts from the next.
extends "res://tests/join_net_case.gd"

const RecordStart := preload("res://scripts/stats/record_start.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const Options := preload("res://scripts/race/race_options.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")

var PATH := run_path("party_race_choices.json")
const FRAME_MS := 100
## The card lasts 3 s: far more pictures of 100 ms than that.
const MOST_PICTURES := 60
## Laps 3, 5, 7, 10: the fourth button. Help Off, Light, Strong: the first. Speed 2, one step of 0.25 up.
const PICKS: Array[String] = ["laps_3", "help_0", "car_speed_plus"]

var page: Page


func unmount() -> void:
	page = null
	super()


func _picked() -> Array:
	return [10, 2.25, SteeringHelp.Help.OFF]


## A new shell on the big screen with one player in the lobby, keeping the race's choices at PATH.
func _shell() -> void:
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.race_file = RaceFile.new(PATH)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	await mount(page, Vector2i(844, 390))
	page.title.main.pressed.emit()
	await settle()
	page.host.set_process(false)
	_party().join(1, 1)
	page.lobby.refresh()


func _forget() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _party() -> Party:
	return page.host.party_host.party


func _press(on: Control, node_name: String) -> void:
	(on.find_child(node_name, true, false) as Button).pressed.emit()
	await settle()


## From the lobby: Start, More, the named buttons, and back to setup.
func _choose(buttons: Array[String]) -> void:
	await _press(page.lobby, "Start")
	await _press(page.setup, "More")
	for button in buttons:
		await _press(page.more, button)
	await _press(page.more, "Back")


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


## Steps to the race that the card leads to; its laps, speed and help.
func _raced() -> Array:
	past_goal(_party())
	for i in MOST_PICTURES:
		if page.host.party_host.race.session != null:
			break
		page.host.picture(FRAME_MS)
	await settle()
	var session := page.host.party_host.race.session
	if session == null:
		check(false, "no race runs")
		return []
	return [session.sim.settings.laps, session.sim.settings.speed, session.sim.settings.help]


func _ask(what: Asks.What) -> void:
	check(page.host.party_host.ask(what, _party().turn), "asked")
	await _picture()


func test_what_more_picks_is_what_the_race_runs_with() -> void:
	_forget()
	await _shell()
	await _choose(PICKS)
	await _press(page.setup, "Start")
	eq(await _raced(), _picked(), "laps, speed, help")


func test_a_new_shell_finds_the_choices_saved() -> void:
	_forget()
	await _shell()
	await _choose(PICKS)
	unmount()
	await _shell()
	await _press(page.lobby, "Start")
	await _press(page.setup, "Start")
	eq(await _raced(), _picked(), "laps, speed, help")


func test_back_to_normal_reaches_the_race() -> void:
	_forget()
	await _shell()
	await _choose(PICKS)
	unmount()
	await _shell()
	await _choose(["Normal"] as Array[String])
	await _press(page.setup, "Start")
	# The defaults: 5 laps, speed 2, help Light.
	eq(await _raced(), [5, 2.0, SteeringHelp.Help.LIGHT], "laps, speed, help")


func test_a_phones_start_while_more_is_open_takes_the_choices() -> void:
	_forget()
	await _shell()
	await _press(page.lobby, "Start")
	await _press(page.setup, "More")
	for button in PICKS:
		await _press(page.more, button)
	_party().start()
	eq(await _raced(), _picked(), "laps, speed, help")


func _kick() -> float:
	return page.host.party_host.race.session.sim.settings.kick_strength


func test_the_bump_strength_picked_in_more_is_what_the_race_runs_with() -> void:
	_forget()
	await _shell()
	# Start value 1.5, one step of 0.25 up.
	await _choose(["bump_strength_plus"] as Array[String])
	await _press(page.setup, "Start")
	await _raced()
	eq(_kick(), 1.75, "kick strength")


func test_the_drift_picked_in_more_is_what_the_race_runs_with() -> void:
	_forget()
	await _shell()
	await _choose(["drift_1"] as Array[String])
	await _press(page.setup, "Start")
	await _raced()
	eq(page.host.party_host.race.session.sim.settings.new_drift, true, "the race's rules")
	var record := RecordStart.of(page.host.party_host, _party(), false, "", {})
	eq(record.party.settings.drift, 1, "the play stats")


# As More saves: it writes the file and the host reads its choices again.
func test_a_bump_strength_saved_by_more_reaches_the_same_partys_next_race() -> void:
	_forget()
	await _shell()
	await _press(page.lobby, "Start")
	await _press(page.setup, "Start")
	await _raced()
	eq(_kick(), 1.5, "the first race, at the start value")
	var other := Options.new()
	other.bump_strength = 0.25
	Sliders.save(other, page.race_file)
	page.host.party_host.read_choices()
	_party().skip()
	await _picture()
	await _ask(Asks.What.NEXT)
	await _raced()
	eq(_kick(), 0.25, "the same party's second race")


func test_a_change_while_a_party_runs_counts_from_its_next_party() -> void:
	for way: Asks.What in [Asks.What.FRESH, Asks.What.AGAIN]:
		_forget()
		await _shell()
		await _choose(PICKS)
		await _press(page.setup, "Start")
		eq(await _raced(), _picked(), "the first race")
		var other := Options.new()
		other.laps = 3
		other.car_speed = 4.0
		other.help = SteeringHelp.Help.STRONG
		Sliders.save(other, page.race_file)
		_party().skip()
		await _picture()
		await _ask(Asks.What.NEXT)
		eq(await _raced(), _picked(), "the same party's second race")
		_party().end_party()
		await _picture()
		await _ask(way)
		if way == Asks.What.FRESH:
			await _press(page.lobby, "Start")
			await _press(page.setup, "Start")
		eq(await _raced(), [3, 4.0, SteeringHelp.Help.STRONG], "the next party, by %s" % way)
		unmount()
