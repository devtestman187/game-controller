## Base of the lobby's tests: a lobby with its real host at a screen of choice, its parts by path, and the check that
## everything on it is inside the safe area and apart.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const Lobby := preload("res://scripts/party/screens/lobby_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")

## Screens and their safe areas (956x440 loses 62 px at both sides and 21 at the bottom).
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const LONG_NAME := "WWWWWWWWWW"

var host: HostPage
var lobby: Lobby
var town: TownGate
## What the lobby asked for, in order.
var _starts: Array[int] = []
var _backs := 0
## The made-up addresses the next host's device has, and how often it was asked for them.
var _addresses: Array = []
var _asked := 0


func unmount() -> void:
	_addresses = []
	for client in clients:
		client.socket.close(-1)
	clients.clear()
	if host != null:
		host.get_parent().remove_child(host)
	# The server here is the host's own, freed with it.
	server = null
	# The pages leave while their host still is there.
	super()
	if host != null:
		host.free()
		host = null


func tick(delta_ms: int) -> void:
	host.picture(delta_ms)
	for client in clients:
		client.poll()
	OS.delay_msec(1)


## A lobby with its host and an open party that only steps when a test says so. A port of 0 is free; a held port makes a
## host that cannot start.
func _lobby(screen: Array = SCREENS[1], port := 0, tv := false) -> Lobby:
	host = HostPage.new()
	host.port = port
	host.save_path = run_path("party_lobby.json")
	host.rng.seed = 1
	_asked = 0
	host.addresses = func() -> PackedStringArray:
		_asked += 1
		return PackedStringArray(_addresses)
	# As under the shell: the host and its town are on the same screen as the lobby.
	var page := Control.new()
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	page.add_child(paper)
	await mount(page, screen[0])
	page.add_child(host)
	server = host.server
	if host.start():
		host.open_party()
	host.set_process(false)
	lobby = Lobby.new()
	lobby.tv = tv
	page.add_child(lobby)
	_starts.clear()
	_backs = 0
	lobby.start_chosen.connect(func(turn: int) -> void: _starts.append(turn))
	lobby.back_chosen.connect(func() -> void: _backs += 1)
	await settle()
	lobby.lay_out(screen[1])
	town = TownGate.new()
	town.set_shown(false)
	page.add_child(town)
	lobby.show_host(host, town)
	await settle()
	return lobby


func _seat(seat: int, called: String, ready := false) -> void:
	var p := host.party_host.party.join(seat, seat)
	p.name = called
	p.ready = ready
	lobby.refresh()


func _part(path: String) -> Control:
	var found := lobby.get_node_or_null(path) as Control
	return found if found != null and found.is_visible_in_tree() else null


func _text(path: String) -> String:
	var found := _part(path)
	return "(none)" if found == null else str(found.get("text"))


func _focused() -> String:
	var held := lobby.get_viewport().gui_get_focus_owner()
	return str(held.name) if held != null else "(none)"


func _key(code: Key, downs: Array = [true, false]) -> void:
	for down: bool in downs:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		lobby.get_viewport().push_input(e)
	await settle()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		lobby.get_viewport().push_input(e)
	await settle()


## Where the lobby's two corner buttons stand: 2% of the safe width from the side and 3% of the safe height from the
## top like every corner button, as high as one, and 15% of the width, narrower than one (20%).
func _corners(safe: Rect2) -> Array[Rect2]:
	var high := Parts.corner_rect(safe).size.y
	var size := Vector2(safe.size.x * 0.15, high)
	var top := safe.position.y + safe.size.y * 0.03
	return [Rect2(Vector2(safe.position.x + safe.size.x * 0.02, top), size),
		Rect2(Vector2(safe.end.x - safe.size.x * 0.02 - size.x, top), size)]


## The card, Start and the corner buttons are inside the safe area and apart; the card holds its texts apart; the digits
## are three times the words or more, to read from a sofa.
func _check_boxes(safe: Rect2, at: String) -> void:
	var boxes: Array[Rect2] = []
	for path: String in ["JoinCard", "Back", "Start", "Settings"]:
		var c := _part(path)
		if c == null:
			check(false, "no %s %s" % [path, at])
			return
		var box := c.get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s %s outside the safe area %s" % [path, box, at])
		for other in boxes:
			check(not box.intersects(other), "%s overlaps %s" % [path, at])
		boxes.append(box)
	check(boxes[2].is_equal_approx(Parts.main_rect(safe)), "Start at the main button's place " + at)
	var corners := _corners(safe)
	check(boxes[1].is_equal_approx(corners[1]), "Back at the top right, got %s %s" % [boxes[1], at])
	check(boxes[3].is_equal_approx(corners[0]), "Settings at the top left, got %s %s" % [boxes[3], at])
	for button: Rect2 in [boxes[1], boxes[3]]:
		check(not boxes[0].grow_individual(safe.size.x * 0.01, 0, safe.size.x * 0.01, 0).intersects(button),
			"the card stands clear of a corner button " + at)
	var inside: Array[Rect2] = []
	var on_card: Array[String] = ["JoinCard/Join", "JoinCard/Type", "JoinCard/Code"]
	if _part("JoinCard/Number") != null:
		on_card.append("JoinCard/Number")
	for path: String in on_card:
		var c := _part(path)
		if c == null:
			check(false, "no %s %s" % [path, at])
			return
		var box := c.get_global_rect()
		check(boxes[0].grow(0.5).encloses(box), "%s %s leaves the card %s %s" % [path, box, boxes[0], at])
		for other in inside:
			check(not box.intersects(other), "%s overlaps on the card %s" % [path, at])
		inside.append(box)
	var words := (_part("JoinCard/Join") as Label).get_theme_font_size("font_size")
	var digits := (_part("JoinCard/Code") as Label).get_theme_font_size("font_size")
	check(digits >= words * 3, "digits %d px beside words %d px %s" % [digits, words, at])
