## The phone's page in a party: it covers today's page once the host has a party, and says why a phone is turned away.
extends "res://tests/join_client_case.gd"

const PhonePage := preload("res://scripts/party/screens/phone_page.gd")
const JoinPage := preload("res://scripts/join/join_page.gd")
const FakeFinder := preload("res://scripts/join/fake_finder.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Readability := preload("res://tests/readability.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## The plan's words, by the reason a phone is turned away.
const TURNED: Dictionary[String, String] = {
	"full": "The party is full.",
	"party_on": "A party is on. Join the next one!",
	"wrong_version": "Update the game on both devices.",
}

var phone: PhonePage
var left := 0


func tick(delta_ms: int) -> void:
	super(delta_ms)
	if phone != null:
		phone.player.picture(delta_ms)


func unmount() -> void:
	phone = null
	left = 0
	super()


func _pump() -> void:
	for i in 40:
		tick(0)


## The page mounted, its client connected to the fake host with its join sent.
func _open(screen: Array = SCREENS[2]) -> void:
	phone = PhonePage.new()
	phone.player.finder = FakeFinder.new()
	phone.player.last_host = JoinPage.default_last_host.call()
	phone.player.interfaces = JoinPage.default_interfaces
	phone.left.connect(func() -> void: left += 1)
	await mount(phone, screen[0])
	phone.player.set_process(false)
	phone.lay_out(screen[1])
	fake = FakeHost.new()
	eq(fake.listener.listen(0, LOOPBACK), OK, "fake host listens")
	phone.player.client.start(LOOPBACK, fake.listener.get_local_port(), "1234")
	check(until(func() -> bool: return fake.heard.size() >= 1), "join arrives")


func _say(message: Message) -> void:
	fake.say(message)
	_pump()


func _in_a_party() -> void:
	_say(Message.welcome(2, secret_text()))
	var told := Message.party()
	told.phase = "lobby"
	told.games = 5
	_say(told)


func _words() -> String:
	var label := phone.find_child("Words", true, false) as Label
	return label.text if label != null and label.is_visible_in_tree() else ""


func _back() -> Button:
	var b := phone.find_child("Back", true, false) as Button
	return b if b != null and b.is_visible_in_tree() else null


func test_a_host_without_a_party_shows_todays_page() -> void:
	await _open()
	_say(Message.welcome(2, secret_text()))
	check(phone.player.play.is_visible_in_tree(), "today's play view")
	check(not phone.pages.is_visible_in_tree(), "no party page")


func test_a_party_message_covers_the_play_view() -> void:
	await _open()
	_in_a_party()
	eq(phone.player.client.state(), JoinClient.State.PLAYING, "seated")
	check(not phone.player.play.is_visible_in_tree(), "play view covered")
	eq([_words(), _back()], ["", null], "nothing on it yet")
	await settle()
	_press_done()
	check(phone.pages.is_visible_in_tree(), "party page")


## A finger on the picking page's "Done", once the page has stood.
func _press_done() -> void:
	var done := phone.find_child("Done", true, false) as Button
	past_fresh(done)
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = done.get_global_rect().get_center()
		click.pressed = down
		phone.get_viewport().push_input(click)


func _told(phase: String) -> Message:
	var told := Message.party()
	told.phase = phase
	told.games = 5
	told.game = 1
	return told


func _racing() -> Message:
	var message := Message.new()
	message.type = Message.RACE
	message.phase = Message.PHASE_RACE
	message.place = 1
	message.of = 2
	message.lap = 1
	message.laps = 3
	return message


func _touch(finger: int, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = true
	phone.get_viewport().push_input(event)


## The party can say its next page before the race says anything: the page alone lets the fingers go.
func test_a_new_page_lets_a_held_steer_go_by_itself() -> void:
	await _open()
	_in_a_party()
	_say(_told("game"))
	_say(_racing())
	_touch(0, Vector2(200, 500))
	eq(phone.player.race.x(), -1.0, "held")
	_say(_told("results"))
	eq(phone.player.race.x(), 0.0, "let go")
	_touch(1, Vector2(1100, 500))
	eq(phone.player.race.x(), 0.0, "a covered race page takes no finger")


func test_each_refusal_is_said_in_the_plans_words_with_a_back() -> void:
	for reason: String in TURNED:
		await _open()
		_say(Message.refused(reason))
		eq(_words(), TURNED[reason], reason)
		check(_back() != null and _back().has_focus(), reason + ": Back has the focus")
		check(not phone.player.is_visible_in_tree(), reason + ": today's page is away")
		unmount()


func test_back_from_a_party_that_is_on_stops_asking() -> void:
	await _open()
	_say(Message.refused(Message.PARTY_ON))
	phone.player.picture(3000)
	_pump()
	eq(fake.accepted, 2, "asked again while the words show")
	var back := _back()
	check(back != null, "Back")
	if back == null:
		return
	back.pressed.emit()
	for i in 4:
		phone.player.picture(3000)
		_pump()
	eq([fake.accepted, fake.heard.size(), left], [2, 2, 1], "no more asks, left once")


func test_a_big_screen_that_ends_the_party_is_said_to_be_gone() -> void:
	await _open()
	_in_a_party()
	_say(Message.bye(Message.BYE_ENDED))
	eq(_words(), "The big screen went away", "gone")
	check(_back() != null, "Back")


func test_a_lost_host_without_a_party_keeps_todays_words() -> void:
	await _open()
	_say(Message.welcome(2, secret_text()))
	_say(Message.bye(Message.BYE_ENDED))
	eq(phone.player.form.message.text, "Lost the game.", "today's words")
	eq(_words(), "", "no party words")


func test_turned_away_pages_are_readable_with_back_as_the_main_button() -> void:
	for screen: Array in SCREENS:
		for reason: String in ["full", "party_on", "wrong_version", "gone"]:
			await _open(screen)
			if reason == "gone":
				_in_a_party()
				_say(Message.bye(Message.BYE_CLOSING))
			else:
				_say(Message.refused(reason))
			await settle()
			var what := "%s %s" % [reason, screen[0]]
			var size_px: Vector2i = screen[0]
			var found: Dictionary = Readability.check(phone, Vector2(size_px))
			eq(found.faults, [] as Array[String], what)
			eq(found.seen, 2, what + ": the words and Back")
			if _back() != null:
				var placed := _back().get_global_rect()
				check(placed.is_equal_approx(Parts.main_rect(screen[1])), what + ": main place %s" % placed)
			unmount()
