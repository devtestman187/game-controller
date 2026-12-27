## Base of the tests of the phone's pages in a party: the shell as a phone, against a real party host over loopback,
## with a second phone beside it.
extends "res://tests/party_link_case.gd"

const Shell := preload("res://scripts/party/screens/party_page.gd")
const PhonePage := preload("res://scripts/party/screens/phone_page.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Readability := preload("res://tests/readability.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## The card lasts 3 s: 40 pictures of 100 ms are past it.
const CARD_PICTURES := 40

var shell: Shell
var other: JoinClient
## What the phone under test is called.
var my_name := "Mia"
## What the second phone is called; "" for none.
var other_name := "Leo"


func tick(delta_ms: int) -> void:
	super(delta_ms)
	if shell != null and joining(shell).phone != null:
		joining(shell).phone.player.picture(delta_ms)


func unmount() -> void:
	super()
	# The readability test mounts anew within one test, and the freed phones must not be closed twice.
	phones.clear()
	shell = null
	other = null
	SavedJson.remove(NameFile.default_path)


func _frames() -> void:
	for i in 3:
		await tree.process_frame


func _heard() -> void:
	settle()
	await _frames()


## The moment after a won game, watched until it ends by itself.
func _watch_moment() -> void:
	watch_moment()
	await _frames()


func _phone() -> PhonePage:
	return joining(shell).phone


## The node of this name that can be seen, or null.
func _seen(node_name: String) -> Control:
	for node: Node in shell.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _words(node_name: String) -> String:
	var node := _seen(node_name)
	return "" if node == null else str(node.get("text"))


## The phone under test in the lobby of a party of `games`, with another phone beside it so that the party goes on.
## Whichever of the two joins first leads.
func _in_lobby(screen: Array = SCREENS[0], games := 5, leads := true, picked := true) -> void:
	NameFile.new().keep(my_name)
	open_room(0)
	hosting.party.length = games
	if not leads:
		other = join_phone(other_name)
		await _heard()
	shell = Shell.new()
	shell.kind = Shell.Kind.PHONE
	shell.safe = screen[1]
	await mount(shell, screen[0])
	await _frames()
	(_seen("Join") as Button).pressed.emit()
	await _frames()
	var player := _phone().player
	player.set_process(false)
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server.port(), "name": "Den"})
	await _heard()
	player.found_view.code.text = server.code()
	player.found_view.join_button.pressed.emit()
	check(until(func() -> bool: return player.client.party() != null), "the party is told")
	if leads:
		other = join_phone(other_name)
	await _heard()
	if picked:
		await _done_picking()


## The picking page stands before the lobby; a real press on its "Done".
func _done_picking() -> void:
	var done := _seen("Done")
	if done == null:
		return
	var at := done.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	await _frames()


func _to_card(screen: Array = SCREENS[0], games := 5, leads := true) -> void:
	await _in_lobby(screen, games, leads)
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	eq(hosting.party.phase, Party.Phase.CARD, "card")


func _to_game(screen: Array = SCREENS[0], games := 5, leads := true) -> void:
	await _to_card(screen, games, leads)
	settle(CARD_PICTURES)
	await _heard()
	eq(hosting.party.phase, Party.Phase.GAME, "game")
	check(until(func() -> bool: return _phone().player.race.driving()), "the race is told")
	await _frames()


func _skip() -> void:
	hosting.ask(Asks.What.SKIP, hosting.party.turn)
	await _heard()
	check(hosting.party.phase != Party.Phase.GAME, "the game is over")


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = down
	shell.get_viewport().push_input(event)


## The mouse a phone makes of its first finger.
func _mouse(at: Vector2, down: bool) -> void:
	if down:
		past_fresh(shell)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = down
	shell.get_viewport().push_input(event)
