## Trouble in a whole evening: phones that go and come back, a late comer and a restarted big screen, all through the
## real pages. A phone that is gone is put away (no pictures) and is not in `phones`, so no check asks its page.
extends "res://tests/party_evening_case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
## Past the host's 4 s of silence, after which a phone counts as gone (in pictures of 100 ms).
const SILENCE_PICTURES := 45
## More frames than a page's town has pieces to change.
const REBUILD_FRAMES := 200

## A phone that came while a party was on: fed pictures, but not yet one of the players.
var waiting: Array[Page] = []
## Who went away while the moment showed: the moment is not built again for that, the next page shows it.
var left_in_moment: Party.Player


func check_lot(page: Page, lot: int, player: Party.Player, at: String) -> void:
	if player != left_in_moment:
		super(page, lot, player, at)
		return
	var card: Dictionary = cards(page).get(lot, {})
	eq([card.get("name"), card.get("away")], [player.name, false], at + ": the card as the moment began")
	eq(rewards_on(page, lot), maxi(player.rewards.size(), 1), at + ": rewards on the lot")


## Frames enough for a page's town to be built anew, so that what is checked is not the page before it.
func rebuilt() -> void:
	for i in REBUILD_FRAMES:
		tick(0)
		await tree.process_frame


func unmount() -> void:
	waiting.clear()
	super()


func tick(delta_ms: int) -> void:
	for phone in waiting:
		phone.joining.phone.player.picture(delta_ms)
	# While "Go on with your party?" stands, the big screen takes no step, as in the app.
	if big != null and big.host != null and not big.host.runs_party():
		var asking := big
		big = null
		super(delta_ms)
		big = asking
		return
	super(delta_ms)


## Puts the phone away (locked, out of the room) until the host has dropped it. Its player is returned.
func leave(phone: Page) -> Party.Player:
	var player := player_of(phone)
	phones.erase(phone)
	away.append(phone)
	pictures(SILENCE_PICTURES)
	await heard()
	eq(player.here, false, player.name + " is gone")
	return player


## The same phone is picked up again: it finds the host by itself and is the same player.
func come_back(phone: Page, player: Party.Player) -> void:
	away.erase(phone)
	phones.append(phone)
	for i in MOST_PICTURES:
		if player.here and phone.joining.phone.player.client.party() != null:
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	await heard()
	eq(player.here, true, player.name + " is back")
	eq(seat_of(phone), player.seat, player.name + " keeps the seat")


## The number of the player whose car is first once it has crossed the line, else of the best player's car.
func first_player_in() -> int:
	var session := big.host.party_host.race.session
	for i in MOST_PICTURES:
		if session.sim.cars[session.places()[0]].finished:
			break
		tick(FRAME_MS)
	for car_id: String in session.places():
		for player in party().players:
			if car_id == "s%d" % player.seat:
				return player.number
	check(false, "a player's car is on the track")
	return 0


## The phone of the player with this number.
func phone_of(number: int) -> Page:
	for phone in phones:
		if player_of(phone).number == number:
			return phone
	check(false, "no phone for player %d" % number)
	return null


## "Next" on the results, and the moment watched only until its town is up.
func moment_start(at: String) -> void:
	await press(big, "Next")
	eq(party().phase, Party.Phase.REWARD, at + ": the moment")
	await wait_for_town(big, party().players.size())


## Every reward anybody holds, as "number kind puzzle".
func held_rewards() -> Array[String]:
	var held: Array[String] = []
	for player in party().players:
		for reward: Reward in player.rewards:
			held.append("%d %s %s" % [player.number, reward.kind, reward.puzzle])
	return held


## A phone that types the code while a party is on: it is told so and waits.
func add_late(wanted: String) -> Page:
	NameFile.new().keep(wanted)
	var phone := await _page(Page.Kind.PHONE, PHONE_SIZE)
	await press(phone, "Join")
	var player := phone.joining.phone.player
	player.set_process(false)
	waiting.append(phone)
	var server_now := big.host.server
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server_now.port(), "name": "Den"})
	await heard()
	player.found_view.code.text = server_now.code()
	await push(player.found_view.join_button, "Join the found host")
	for i in MOST_PICTURES:
		if texts(phone).has("A party is on. Join the next one!"):
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	says(phone, "A party is on. Join the next one!", "late phone")
	return phone


## The big screen's app is killed (no goodbye to anybody) and started again, and "Go on" with the saved party is
## pressed. The phones find it by themselves.
func restart_big() -> void:
	var port := big.host.server.port()
	var host := big.host
	host.party_host.tree_exiting.disconnect(host.party_host.leave)
	# Shut without a reason, the phones take it for a lost line; leaving the tree would say goodbye.
	host.server.close()
	var view := big.get_parent()
	_mounted.erase(view)
	tree.root.remove_child(view)
	view.free()
	var usual := HostPage.default_port
	HostPage.default_port = port
	big = await _page(Page.Kind.BIG, BIG_SIZE)
	await push(big.title.main, "Host")
	HostPage.default_port = usual
	says(big, "Go on with your party?", "after the restart")
	await press(big, "GoOn")
	big.host.set_process(false)
	big.host.party_host.options.laps = 1
	big.host.party_host.options.car_speed = 5.0
	for i in MOST_PICTURES:
		if party().players.all(func(player: Party.Player) -> bool: return player.here):
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	await heard()
	check(party().players.all(func(player: Party.Player) -> bool: return player.here), "every phone found the host")
