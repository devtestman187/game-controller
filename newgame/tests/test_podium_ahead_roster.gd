## The ending built on the get-ready card is always the podium of the race's own players: when a player or a color
## changes after it was built and before the race opens, it is built anew.
extends "res://tests/case.gd"

const Race := preload("res://tests/test_party_race_page.gd")
const PodiumView := preload("res://scripts/race/race_podium_view.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Result := preload("res://scripts/party/party_result.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SCREEN_MS := 16
const MOST_PICTURES := RACE_MOST_PICTURES
## The same race every run.
const RACE_SEED := 4
## Longer than the whole card, so that it ends before anything is asked to build again.
const CARD_END_MS := 5000
## The seeded race of three players and a computer ends 95 pictures of 100 ms after the card, in every run; with two
## players other cars drive, and it is 90. MOST_PICTURES only stops a race that hangs.
const OPENS_BY_PICTURE := 100

var _run: Race
var _now_ms := 0


func unmount() -> void:
	PlayerColors.use(PlayerColors.EVERYONE)
	if _run != null:
		_run.unmount()
		_run = null
	super()


func _start(count: int) -> Page:
	_run = Race.new()
	_run.tree = tree
	var page := await _run._lobby(Race.SCREENS[1])
	page.host.rng.seed = RACE_SEED
	for seat in range(2, count + 1):
		page.host.party_host.party.join(seat, seat)
	page.host.party_host.party.offered = [Result.Game.RALLY] as Array[int]
	page.ahead.clock = func() -> int: return _now_ms
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	return page


# Pictures on the card until it holds a whole stage of the ending, with the lobby's own pieces made on the way.
func _until_built(page: Page) -> Node:
	var gate: Object = page.get("_game")
	for i in MOST_PICTURES:
		page.ahead.follow(page.host.party_host.party.players)
		page.ahead.step()
		var ahead: Object = gate.get("ahead")
		var podium: Object = null if ahead == null else ahead.get("podium")
		if podium != null and podium.get("camera") != null:
			return podium.get("stage")
		page.host.picture(SCREEN_MS)
		_now_ms += SCREEN_MS
	check(false, "the card built no ending")
	return null


# The card ends in one picture, and the race runs to its ending: the podium then stands for exactly the race's cars.
func _to_podium(page: Page) -> Node:
	page.host.picture(CARD_END_MS)
	check(page.rally != null, "the race page is up")
	if page.rally == null:
		return null
	var ending := page.rally.find_children("PodiumView", "", true, false)[0] as PodiumView
	for i in MOST_PICTURES:
		var clock := page.host.party_host.podium
		if clock != null and clock.at_ms >= 1500:
			break
		page.host.picture(100)
	var stage := ending.stage
	check(ending.showing and stage != null, "the ending shows")
	if stage == null:
		return null
	var cars: Array = page.host.party_host.race.session.sim.cars.keys()
	eq(stage.toys.size(), cars.size(), "toys on the podium")
	for id: String in cars:
		check(stage.holder_of(id).visible, "%s stands" % id)
	return stage


func test_the_ending_opens_in_the_very_picture_the_race_is_over() -> void:
	var page := await _start(3)
	_until_built(page)
	page.host.picture(CARD_END_MS)
	check(page.rally != null, "the race page is up")
	if page.rally == null:
		return
	var ending := page.rally.find_children("PodiumView", "", true, false)[0] as PodiumView
	var over_at := 0
	var opened_at := 0
	for i in range(1, MOST_PICTURES + 1):
		page.host.picture(100)
		if over_at == 0 and page.host.party_host.race.session.race_over():
			over_at = i
		if ending.showing:
			opened_at = i
			break
	check(over_at > 0, "the race ends")
	eq(opened_at, over_at, "the picture in which the ending opens")
	check(opened_at <= OPENS_BY_PICTURE, "opened after %d pictures, at most %d" % [opened_at, OPENS_BY_PICTURE])


# After `change` on the card the race's ending is built anew and the card's is freed.
func _built_anew_after(change: Callable) -> void:
	var page := await _start(3)
	var card_stage := _until_built(page)
	if card_stage == null:
		return
	var old_id := card_stage.get_instance_id()
	change.call(page.host.party_host.party)
	var stage := _to_podium(page)
	await settle()
	check(stage != null and stage.get_instance_id() != old_id, "built anew")
	check(not is_instance_id_valid(old_id), "the card's is freed")


func test_a_player_gone_between_the_card_and_the_start() -> void:
	await _built_anew_after(func(party: Party) -> void: party.players.remove_at(1))


func test_another_animal_between_the_card_and_the_start() -> void:
	await _built_anew_after(func(party: Party) -> void: party.players[1].look.animal = PlayerLook.ANIMALS[7])


func test_other_colors_between_the_card_and_the_start() -> void:
	await _built_anew_after(func(party: Party) -> void: party.players[1].look.color = 6)


func test_the_color_help_changed_between_the_card_and_the_start() -> void:
	await _built_anew_after(func(_party: Party) -> void: PlayerColors.use(PlayerColors.EVERYONE + 1))


func test_a_player_away_and_back_keeps_the_cards_ending() -> void:
	var page := await _start(3)
	var card_stage := _until_built(page)
	if card_stage == null:
		return
	var party: Party = page.host.party_host.party
	party.set_here(2, false)
	party.set_here(2, true)
	var stage := _to_podium(page)
	check(stage == card_stage, "the same stage: nothing of the race's players changed")
	await settle()


func test_a_race_skipped_on_the_card_and_another_with_other_players() -> void:
	var page := await _start(3)
	var card_stage := _until_built(page)
	if card_stage == null:
		return
	var old_id := card_stage.get_instance_id()
	var party: Party = page.host.party_host.party
	check(page.host.party_host.ask(Asks.What.SKIP, party.turn), "skipped")
	page.host.picture(SCREEN_MS)
	await settle()
	check(not is_instance_id_valid(old_id), "the skipped card's is freed")
	party.players.remove_at(2)
	check(page.host.party_host.ask(Asks.What.NEXT, party.turn), "next game")
	for i in MOST_PICTURES:
		if page.card != null:
			break
		page.host.picture(100)
	check(page.card != null, "on the next card")
	_until_built(page)
	_to_podium(page)
	await settle()
