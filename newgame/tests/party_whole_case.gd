## Base of the whole parties played through the real pages: a big screen's party page and phones' party pages over
## loopback, all fed the same pictures of 100 ms. Buttons are pressed as the pages show them.
extends "res://tests/join_net_case.gd"

const JoinClient := preload("res://scripts/join/join_client.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const RallyEnd := preload("res://tests/rally_end.gd")

const BIG_SIZE := Vector2i(1280, 800)
const PHONE_SIZE := Vector2i(844, 390)
const FRAME_MS := 100
## Enough pictures for what was said to be heard and the answer told.
const HEARD_PICTURES := 3
## Long enough for a packet to cross the loopback.
const LINE_MS := 20
const MOST_PICTURES := RACE_MOST_PICTURES
## 1.6 s, past the moment's 1.5 s without a press.
const MOMENT_DEAF_PICTURES := 16

var big: Page
var phones: Array[Page] = []
## Phones that are not fed pictures, as a phone put away is not.
var away: Array[Page] = []
## The big screen's own step per picture, when its clock is to run slower than the phones'; 0 for the same.
var big_step_ms := 0
## The longest of the page changes measured, in ms, and what it was.
var slowest_ms := 0.0
var slowest := ""


func unmount() -> void:
	super()
	phones.clear()
	away.clear()
	big = null
	server = null


func tick(delta_ms: int) -> void:
	if big != null and big.host != null:
		big.host.picture(delta_ms if big_step_ms == 0 or delta_ms == 0 else big_step_ms)
	for phone in phones:
		if not away.has(phone) and joining(phone).phone != null:
			joining(phone).phone.player.picture(delta_ms)
	OS.delay_msec(1)


func party() -> Party:
	return big.host.party_host.party


func pictures(count: int) -> void:
	for i in count:
		tick(FRAME_MS)


## What was said crosses the line and the pages are laid out.
func heard() -> void:
	OS.delay_msec(LINE_MS)
	pictures(HEARD_PICTURES)
	if big != null and big.host != null and party() != null:
		var fed: Array[JoinClient] = []
		for phone in phones:
			if not away.has(phone) and joining(phone).phone != null:
				fed.append(joining(phone).phone.player.client)
		until_told(fed, party())
	await settle()


func _page(kind: Page.Kind, size: Vector2i) -> Page:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = Rect2(Vector2.ZERO, size)
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	# A big screen here is a tablet, with its finger's "Pause"; a TV has none.
	page.has_touch = func() -> bool: return kind != Page.Kind.TV
	await mount(page, size)
	return page


## The big screen's title, its Host pressed: a lobby on loopback whose races are one quick lap.
func open_big(kind := Page.Kind.BIG) -> void:
	big = await _page(kind, BIG_SIZE)
	if kind != Page.Kind.TV:
		big.title.main.pressed.emit()
		await settle()
	big.host.set_process(false)
	one_quick_lap(big.host)


## A new phone: title, Join, the found host, its code typed, Join.
func add_phone(wanted: String) -> Page:
	NameFile.new().keep(wanted)
	var phone := await _page(Page.Kind.PHONE, PHONE_SIZE)
	await press(phone, "Join")
	var player := joining(phone).phone.player
	player.set_process(false)
	phones.append(phone)
	var server_now := big.host.server
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server_now.port(), "name": "Den"})
	await heard()
	player.found_view.code.text = server_now.code()
	player.found_view.join_button.pressed.emit()
	for i in MOST_PICTURES:
		if player.client.party() != null:
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	check(player.client.party() != null, wanted + " is told of the party")
	await heard()
	# The picking page stands before the lobby.
	await press(phone, "Done")
	return phone


## The node of this name that can be seen on this device, or null.
func seen(page: Page, node_name: String) -> Control:
	for node: Node in page.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func words(page: Page, node_name: String) -> String:
	var node := seen(page, node_name)
	return "" if node == null else str(node.get("text"))


## Presses a button that shows and is not grey, then waits for what it says to be heard.
func press(page: Page, node_name: String) -> void:
	await push(seen(page, node_name) as Button, node_name)


## The same for a button already found.
func push(button: Button, node_name: String) -> void:
	var at := "" if big.host == null else " in %s paused=%s" % [Party.Phase.keys()[party().phase], party().paused]
	check(button != null and not button.disabled, "%s can be pressed%s, button=%s" % [node_name, at, button])
	if button == null or button.disabled:
		return
	var from := Time.get_ticks_usec()
	button.pressed.emit()
	await tree.process_frame
	_measured(from, "press " + node_name)
	await heard()


## A finger on the button's place: true when the button took it. Unlike pressed.emit(), a press that something in front
## swallows is seen.
func tap(button: Button) -> bool:
	var taken: Array[bool] = [false]
	var note := func() -> void: taken[0] = true
	button.pressed.connect(note)
	past_fresh(button)
	finger(button.get_viewport(), button.get_global_rect().get_center())
	if is_instance_valid(button) and button.pressed.is_connected(note):
		button.pressed.disconnect(note)
	return taken[0]


func finger(view: Viewport, at: Vector2) -> void:
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.position = at
		mouse.global_position = at
		mouse.pressed = down
		view.push_input(mouse)
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = down
		view.push_input(touch)


func _measured(from_usec: int, what: String) -> void:
	var ms := (Time.get_ticks_usec() - from_usec) / 1000.0
	if ms > slowest_ms:
		slowest_ms = ms
		slowest = what


## Pictures until the party is in this phase and its pages are up.
func to_phase(phase: Party.Phase) -> bool:
	for i in MOST_PICTURES:
		if party().phase == phase:
			break
		var from := Time.get_ticks_usec()
		tick(FRAME_MS)
		if party().phase == phase:
			await tree.process_frame
			_measured(from, "to %s" % Party.Phase.keys()[phase])
	eq(party().phase, phase, "phase")
	await heard()
	return party().phase == phase


## Ends the Rally that is on, the players home in this order (0 is a computer's car), without driving it.
func finish_race(places: Array[int]) -> void:
	var ended: bool = await RallyEnd.in_order(big.host.party_host.race, places, tick.bind(FRAME_MS))
	check(ended, "the race is over in the order %s" % [places])


## Who comes home where in a race that is not driven: player 1 wins every game but the last, which goes to the next
## player and sees player 1 last. One player alone races three computer cars (0). Two players end on equal points.
func places_of(game: int) -> Array[int]:
	var places: Array[int] = []
	for player in party().players:
		places.append(player.number)
	if places.size() == 1:
		places.append_array([0, 0, 0])
	if game == party().length:
		places.append(places.pop_front())
	return places


## From a card or a Rally to its results, the race ended in this order and not driven.
func to_results(places: Array[int]) -> void:
	if await to_phase(Party.Phase.GAME):
		await finish_race(places)
		await to_phase(Party.Phase.RESULTS)


## The moment after a won game, watched past its wait and then ended by a finger on this device's "Go on".
func go_on_after_moment(page: Page) -> void:
	eq(party().phase, Party.Phase.REWARD, "the moment")
	pictures(MOMENT_DEAF_PICTURES)
	await heard()
	var button := seen(page, "GoOn") as Button
	check(button != null and await tap(button), "Go on takes a finger")
	await tree.process_frame
	await heard()


## The lobby's Start and setup's three games: the card before the first of them.
func start_three_games() -> void:
	await press(big, "Start")
	await press(big, "Short")
	await press(big, "Start")
	past_goal(party())
	await heard()
