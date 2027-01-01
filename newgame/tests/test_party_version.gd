## A phone of another version, through the real pages: it is told so on its own screen, and nobody else notices. Its
## page is the one shipped; a relay between it and the big screen gives its words another version number.
extends "res://tests/party_whole_case.gd"

const PhonePage := preload("res://scripts/party/screens/phone_page.gd")


## Stands between one phone and the host, and passes both sides' words on.
class Relay:
	var listener := TCPServer.new()
	var from_phone := WebSocketPeer.new()
	var to_host := WebSocketPeer.new()
	var waiting: Array[String] = []
	## How many of the phone's messages got the other version number.
	var changed := 0
	var _accepted := false

	func start(host_port: int) -> Error:
		to_host.connect_to_url("ws://127.0.0.1:%d" % host_port)
		return listener.listen(0, "127.0.0.1")

	func step() -> void:
		if not _accepted and listener.is_connection_available():
			_accepted = from_phone.accept_stream(listener.take_connection()) == OK
		from_phone.poll()
		to_host.poll()
		while from_phone.get_available_packet_count() > 0:
			var text := from_phone.get_packet().get_string_from_ascii()
			if text.contains('"v":7'):
				changed += 1
			waiting.append(text.replace('"v":7', '"v":4'))
		while to_host.get_ready_state() == WebSocketPeer.STATE_OPEN and not waiting.is_empty():
			var next: String = waiting.pop_front()
			to_host.send_text(next)
		while to_host.get_available_packet_count() > 0 and from_phone.get_ready_state() == WebSocketPeer.STATE_OPEN:
			from_phone.send_text(to_host.get_packet().get_string_from_ascii())


var relay: Relay


func unmount() -> void:
	if relay != null:
		relay.listener.stop()
		relay.from_phone.close(-1)
		relay.to_host.close(-1)
		relay = null
	super()


func tick(delta_ms: int) -> void:
	if relay != null:
		relay.step()
	super(delta_ms)


## A third phone, of another version, comes as far as its code and Join.
func _add_other_version() -> Page:
	relay = Relay.new()
	eq(relay.start(big.host.server.port()), OK, "relay listens")
	NameFile.new().keep("Ada")
	var phone := await _page(Page.Kind.PHONE, PHONE_SIZE)
	await press(phone, "Join")
	var player := joining(phone).phone.player
	player.set_process(false)
	phones.append(phone)
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": relay.listener.get_local_port(), "name": "Den"})
	await heard()
	player.found_view.code.text = big.host.server.code()
	player.found_view.join_button.pressed.emit()
	for i in MOST_PICTURES:
		if player.client.problem() != "":
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	await heard()
	return phone


func _shows(page: Page, text: String) -> bool:
	for node: Node in page.find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and label.text == text:
			return true
	return false


## Every word that shows on a page, in the page's order.
func _all_words(page: Page) -> Array[String]:
	var out: Array[String] = []
	for node: Node in page.find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree():
			out.append(label.text)
	for node: Node in page.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree():
			out.append("%s %s" % [button.text, button.disabled])
	return out


## What the others have: the party's players and turn, and every word on their screens.
func _what_others_see() -> Array:
	var names := party().players.map(func(p: RefCounted) -> String: return "%s %s" % [p.get("name"), p.get("here")])
	return [names, party().turn, party().phase, party().paused, _all_words(big), _all_words(phones[0]),
		_all_words(phones[1])]


## In the lobby, and once the party is under way.
func _told_and_nobody_else(start_first: bool) -> void:
	await open_big()
	await add_phone("Mia")
	await add_phone("Leo")
	if start_first:
		await start_three_games()
	var before := _what_others_see()
	var other := await _add_other_version()
	check(relay.changed > 0, "the phone's words went out as another version")
	# The words of the spec's page for this case.
	check(_shows(other, "Update the game on both devices."), "told so: %s" % [_all_words(other)])
	eq(joining(other).phone.player.client.problem(), "wrong_version", "reason")
	eq(joining(other).phone.player.client.seat(), 0, "no seat")
	var after := _what_others_see()
	eq(after, before, "nobody else notices")


func test_in_the_lobby_a_phone_of_another_version_is_told_and_nobody_else_notices() -> void:
	await _told_and_nobody_else(false)


func test_on_the_card_a_phone_of_another_version_is_told_and_nobody_else_notices() -> void:
	await _told_and_nobody_else(true)
