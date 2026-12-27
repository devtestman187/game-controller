## Base of the tests that pull things out of a party played through the real pages: phones dropped and back, the big
## screen closed and opened again, the app left and resumed. Every button is pressed by a mouse at its place, and each
## phone keeps its own name and secret, as a device does.
extends "res://tests/party_whole_case.gd"

const FakeSecretFile := preload("res://tests/fake_secret_file.gd")
const SecretFile := preload("res://scripts/join/secret_file.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Player := preload("res://scripts/party/party_player.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

## The phone's pages of a party, and the one each phase of the big screen's party shows.
const PHONE_PAGES: Array[String] = ["lobby", "card", "game", "results", "board", "ended", "pause"]
const PAGE_OF: Dictionary[Party.Phase, String] = {Party.Phase.LOBBY: "lobby", Party.Phase.CARD: "card",
		Party.Phase.GAME: "game", Party.Phase.RESULTS: "results", Party.Phase.BOARD: "board",
		Party.Phase.END: "ended"}

## The big screen's step while a reconnect is waited for: the link takes real time, which a busy PC stretches, and the
## card or the 3-2-1 must not run out over it.
const WAITING_BIG_MS := 1

## Each phone's own name and secret file.
var _names: Dictionary[Page, String] = {}
var _secrets: Dictionary[Page, SecretFile] = {}


func unmount() -> void:
	super()
	_names.clear()
	_secrets.clear()
	SavedJson.remove(NameFile.default_path)
	SavedJson.remove(HostPage.default_save_path)


## While the question about a saved party stands there is no party to step, as the page's own process knows.
func tick(delta_ms: int) -> void:
	if big != null and big.host != null and big.host.party_host.party == null:
		var asking := big
		big = null
		super(delta_ms)
		big = asking
		return
	super(delta_ms)


func open_big(kind := Page.Kind.BIG) -> void:
	big = await _page(kind, BIG_SIZE)
	await push(big.title.main, "the title's Host")
	big.host.set_process(false)
	quick_races()


## The big screen's app goes. Killed, its line just ends and nothing is tidied; closed, it says goodbye.
func close_big(killed: bool) -> void:
	if killed:
		big.host.party_host.tree_exiting.disconnect(big.host.party_host.leave)
		big.host.server.close()
	var view := big.get_parent()
	_mounted.erase(view)
	tree.root.remove_child(view)
	view.free()
	big = null


## A new party reads the race's file anew, so this is set again after each one.
func quick_races() -> void:
	if big.host.party_host.party != null:
		big.host.party_host.options.laps = 1
		big.host.party_host.options.car_speed = 5.0


func add_phone(wanted: String) -> Page:
	var phone := await knock(wanted)
	for i in MOST_PICTURES:
		if client(phone).party() != null:
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	check(client(phone).party() != null, wanted + " is told of the party")
	await heard()
	# The picking page stands before the lobby.
	await press(phone, "Done")
	return phone


## A new phone up to its Join with the code typed, whatever the big screen then answers.
func knock(wanted: String) -> Page:
	var secret := FakeSecretFile.new()
	_keep_as(wanted, secret)
	var phone := await _page(Page.Kind.PHONE, PHONE_SIZE)
	_names[phone] = wanted
	_secrets[phone] = secret
	await press(phone, "Join")
	var player := joining(phone).phone.player
	player.set_process(false)
	phones.append(phone)
	var server_now := big.host.server
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server_now.port(), "name": "Den"})
	await heard()
	player.found_view.code.text = server_now.code()
	await push(player.found_view.join_button, wanted + "'s Join with the code")
	return phone


## The name and secret the next Join finds on the device.
func _keep_as(wanted: String, secret: SecretFile) -> void:
	NameFile.new().keep(wanted)
	JoinClient.default_secret_file = func() -> SecretFile: return secret


## A finger's press, as the mouse a device makes of it, at the button's place; the button has to hear it.
func push(button: Button, node_name: String) -> void:
	var at := "" if big == null or big.host == null or party() == null else " in %s paused=%s" % [
			Party.Phase.keys()[party().phase], party().paused]
	check(button != null and button.is_visible_in_tree() and not button.disabled, "%s can be pressed%s, button=%s" % [
			node_name, at, button])
	if button == null or not button.is_visible_in_tree() or button.disabled:
		return
	var heard_it: Array[bool] = [false]
	button.pressed.connect(func() -> void: heard_it[0] = true, CONNECT_ONE_SHOT)
	past_fresh(button)
	var view := button.get_viewport()
	var place := button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = place
		click.global_position = place
		click.pressed = down
		view.push_input(click)
	check(heard_it[0], "%s heard the finger%s" % [node_name, at])
	await tree.process_frame
	await heard()


## "Next game" on the big screen's results, then the moment after the game and its "Go on".
func next_after_results() -> void:
	await push(big.results_page.next, "results' Next")
	await go_on_after_moment(big)


func client(phone: Page) -> JoinClient:
	return joining(phone).phone.player.client


## Which of the phone's party pages show; "lost" is "Finding the screen…".
func shown(phone: Page) -> Array[String]:
	var out: Array[String] = []
	var on := joining(phone).phone
	if on == null:
		return out
	if seen(phone, "LostFinding") != null:
		out.append("lost")
	for page_name: String in PHONE_PAGES:
		var page: Control = on.pages.get(page_name)
		if page.is_visible_in_tree():
			out.append(page_name)
	return out


## Every player of the party by number: seat (which is the color), name and points.
func who() -> Dictionary:
	var out := {}
	for player in party().players:
		out[player.number] = [player.seat, player.name, player.points]
	return out


## The party's player on this phone, by its name; null when the party has none.
func mine(phone: Page) -> Player:
	for player in party().players:
		if player.name == _names[phone]:
			return player
	return null


## The phone's line is cut at the big screen's end, and the phone is not run, so it makes no try until come_back().
func drop(phone: Page) -> void:
	var seat := client(phone).seat()
	var server_now := big.host.server
	away.append(phone)
	server_now._links[server_now.connection_of(seat)].socket.close(-1)
	for i in MOST_PICTURES:
		if mine(phone) == null or not mine(phone).here:
			break
		tick(FRAME_MS)
	check(mine(phone) != null and not mine(phone).here, _names[phone] + " is away")
	await heard()


## The phone runs again, until the big screen has it back and it shows a party page.
func come_back(phone: Page) -> void:
	away.erase(phone)
	await until_back(phone)


func until_back(phone: Page) -> void:
	big_step_ms = WAITING_BIG_MS
	for i in MOST_PICTURES:
		var player := mine(phone)
		if player != null and player.here and client(phone).state() == JoinClient.State.PLAYING \
				and joining(phone).phone.seated():
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	big_step_ms = 0
	check(mine(phone) != null and mine(phone).here, _names[phone] + " is back")
	await heard()


## The phone is on the page the party is on, with the points the big screen has for it.
func check_lands(phone: Page, what: String) -> void:
	var page_name: String = "pause" if party().paused else PAGE_OF[party().phase]
	eq(shown(phone), [page_name] as Array[String], what + ": the phone's page")
	var told := client(phone).party()
	var player := mine(phone)
	check(told != null and player != null, what + ": told and in the party")
	if told != null and player != null:
		eq([client(phone).seat(), told.points], [player.seat, player.points], what + ": seat and points told")


## Mia, who leads, and Leo, both in the lobby of a big screen.
func two_in_the_lobby() -> Array[Page]:
	await open_big()
	var mia := await add_phone("Mia")
	var leo := await add_phone("Leo")
	return [mia, leo]


## Both ready, then three games chosen and started: the first card.
func start_short(both: Array[Page]) -> void:
	for phone in both:
		await press(phone, "ImReady")
	await start_three_games()


## Pictures until the cars are past their start count.
func race_on() -> void:
	for i in MOST_PICTURES:
		var session := big.host.party_host.race.session
		if session != null and session.countdown_left_s() <= 0.0:
			break
		tick(FRAME_MS)
	await heard()
