## Base of the tests of whole parties with a Shape Race: the pages of shape_pages_case.gd, a finger on each phone's own
## stick and buttons, and shortcuts to a match and its results.
extends "res://tests/shape_pages_case.gd"

const Match := preload("res://scripts/shape/shape_match.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")
const PlayerParty := preload("res://scripts/party/party_player.gd")

## Field units a hand moves in one picture at full stick.
const UNITS_A_PICTURE := 4.8
const NEAR := 0.5
## Below this a drop fits (15 degrees).
const TURNED_DEG := 12.0
const MOST_WALK := 100
## The two fingers of a phone.
const STICK := 0
const BUTTON := 1


func game_match() -> Match:
	return page.host.party_host.shape.game_match


## The place of phone `at`'s player in the match, which is in the party's player order.
func place_of(at: int) -> int:
	var seat := phones[at].player.client.seat()
	for i in party().players.size():
		if party().players[i].seat == seat:
			return i
	check(false, "phone %d has a player" % at)
	return 0


func side_of(at: int) -> int:
	return game_match().boards.find(game_match().board_of(place_of(at)))


func player_at(at: int) -> PlayerParty:
	return party().players[place_of(at)]


# --- A finger on the phone's own screen.


func _touch(at: int, finger: int, where: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = where
	event.pressed = down
	phones[at].get_viewport().push_input(event, true)


## Puts or drags the stick finger so that the hand moves `way` in the next picture, full stick at most.
func lean(at: int, way: Vector2) -> void:
	var pad := phones[at].pages.shape.pad
	var push := (way / UNITS_A_PICTURE).limit_length()
	var reach := Touch.STICK_DEAD_ZONE + push.length() * (1.0 - Touch.STICK_DEAD_ZONE)
	var to := pad.idle_at + push.normalized() * reach * pad.touch.stick_radius_px
	if not pad.touch.stick_held():
		_touch(at, STICK, pad.idle_at, true)
	var drag := InputEventScreenDrag.new()
	drag.index = STICK
	drag.position = to
	phones[at].get_viewport().push_input(drag, true)


func lift(at: int) -> void:
	_touch(at, STICK, phones[at].pages.shape.pad.idle_at, false)


func press(at: int, button: Control, down: bool) -> void:
	_touch(at, BUTTON, button.get_global_rect().get_center(), down)


func tap_grab(at: int) -> void:
	var grab := phones[at].pages.shape.pad.grab
	press(at, grab, true)
	press(at, grab, false)
	picture()


## Walks the hands of these phones, side by side, until each `left` of them is near nothing.
func walk(ats: Array[int], left: Array[Callable]) -> void:
	for i in MOST_WALK:
		var moving := false
		for n in ats.size():
			var way: Vector2 = left[n].call()
			if way.length() >= NEAR:
				lean(ats[n], way)
				moving = true
			else:
				lift(ats[n])
		picture()
		if not moving:
			return


## The hand of phone `at` takes piece `piece`, turns it and carries it over its target, but does not put it down.
func carry(at: int, piece: int) -> bool:
	var player := place_of(at)
	var board := game_match().board_of(player)
	walk([at], [func() -> Vector2: return board.lies[piece].pos - game_match().hand_of(player).pointer])
	tap_grab(at)
	if game_match().hand_of(player).held != piece:
		check(false, "phone %d holds piece %d, not %d" % [at, piece, game_match().hand_of(player).held])
		return false
	_turn(at, board, piece)
	walk([at], [func() -> Vector2: return board.target_at(piece) - board.lies[piece].pos])
	return true


func _turn(at: int, board: Board, piece: int) -> void:
	var pad := phones[at].pages.shape.pad
	var symmetry := board.puzzle.pieces[piece].outline.symmetry_deg()
	var want := board.twins.angle(piece, piece)
	for i in MOST_WALK:
		if Outline.angle_error_deg(board.lies[piece].angle_deg, want, symmetry) <= TURNED_DEG:
			return
		var clockwise := fposmod(want - board.lies[piece].angle_deg, symmetry) <= symmetry / 2.0
		var button: Control = pad.turn_cw if clockwise else pad.turn_ccw
		press(at, button, true)
		picture()
		press(at, button, false)
		picture()


# --- Shortcuts.


## From the results through the moment to the board or the end.
func past_results(to: Party.Phase) -> void:
	go(FRESH_PICTURES)
	screen(Asks.What.NEXT)
	shows(["reward"], ["reward"], "in the moment")
	pictures_to(to)
	var named := "board" if to == Party.Phase.BOARD else "end"
	shows([named], [named], "after the moment")
	go(FRESH_PICTURES)


## Sets the first `count` pieces of a side into their targets by hand.
func fill(side: int, count: int) -> void:
	var board := game_match().boards[side]
	for i in count:
		board.lies[i].state = Lie.State.LOCKED
		board.lies[i].slot = i
		board.lies[i].pos = board.target_at(i)
		board.lies[i].angle_deg = board.puzzle.pieces[i].target_angle_deg
		if not board.placed_order.has(i):
			board.placed_order.append(i)


## From the lobby, past the Rally, to the sides' page or, with none to pick, the card of the Shape Race.
func to_shape_round(count: int) -> void:
	await open_party(count)
	start_party()
	go(GOAL_PICTURES)
	screen(Asks.What.NEXT)
	rally_to_results()
	past_results(Party.Phase.BOARD)
	screen(Asks.What.NEXT)


func to_shape_match(count: int) -> void:
	await to_shape_round(count)
	if party().phase == Party.Phase.TEAMS:
		all_ready()
	to_match()


## Pictures until this phase; how many it took.
func pictures_taken(phase: Party.Phase) -> int:
	for i in MOST_PICTURES:
		if party().phase == phase:
			return i
		picture()
	check(false, "came to phase %d" % phase)
	return MOST_PICTURES


## Every word to be seen under a node.
func words(under: Node) -> Array[String]:
	var out: Array[String] = []
	for node in under.find_children("*", "", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if node is Label or node is Button:
			out.append(String(node.get("text")))
	return out


func says(under: Node, word: String, at: String) -> void:
	check(words(under).has(word), "%s: \"%s\" is seen, got %s" % [at, word, words(under)])


## The big screen's app is killed without a word and started again, and "Go on" is pressed.
func restart_big() -> void:
	var host := page.host
	_port = host.server.port()
	host.party_host.tree_exiting.disconnect(host.party_host.leave)
	host.server.close()
	var view := page.get_parent()
	_mounted.erase(view)
	tree.root.remove_child(view)
	view.free()
	var usual := HostPage.default_port
	HostPage.default_port = _port
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	await mount(page, BIG)
	page.title.main.pressed.emit()
	HostPage.default_port = usual
	var on := page.find_child("GoOn", true, false) as Button
	check(on != null, "asked whether to go on")
	on.pressed.emit()
	page.host.set_process(false)
	_until_all_here()


func _until_all_here() -> void:
	for i in MOST_PICTURES:
		var here := party().players.all(func(player: PlayerParty) -> bool: return player.here)
		if here and phones.all(func(phone: PhonePage) -> bool: return phone.player.client.party() != null):
			go()
			return
		picture()
	check(false, "every phone found the host")


## Phone `at` closes its line; the host sees it at once.
func leave(at: int) -> void:
	phones[at].player.client.close()
	go()


func back(at: int) -> void:
	link(phones[at])
	go()
