## A whole evening of parties through the real pages: every page change is checked on the big screen and every phone by
## what a player sees (words, buttons, the town's lots), never by a page's private members. All asking of pages is
## here. One function per page: a later visit to Settings from the lobby plugs into lobby_page (press it, come back,
## call lobby_page again); "alone with puzzles" (one device, no phones) reuses the big screen halves (*_big) with no
## phones. A leaver or late comer changes `phones` and `away` between two page functions.
extends "res://tests/party_whole_case.gd"

const Reward := preload("res://scripts/party/party_reward.gd")
const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
## What the town still has to build; the big screen's houses and a phone's lot both have one.
const Ahead := preload("res://scripts/town/town_ahead.gd")

## Past the moment's fall and words, well inside its 8 s (in pictures of 100 ms).
const MOMENT_SEEN_PICTURES := 50
## A town is built a piece a frame; this is far more frames than any town has pieces.
const TOWN_FRAMES := 900


## Names the page on which a script or engine error came (run.gd fails the test for it anyway).
class PageErrors extends Logger:
	var errors: PackedStringArray = []

	func _log_error(...what: Array) -> void:
		if what[6] != ERROR_TYPE_WARNING:
			errors.append("%s:%d %s %s" % [what[1], what[2], what[3], what[4]])


var _errors := PageErrors.new()


func _init() -> void:
	super()
	OS.add_logger(_errors)


func unmount() -> void:
	OS.remove_logger(_errors)
	super()


# --- Pressing: a finger on the button, never pressed.emit().


func push(button: Button, node_name: String) -> void:
	check(button != null and not button.disabled, "%s can be pressed" % node_name)
	if button == null or button.disabled:
		return
	check(await tap(button), node_name + " takes a finger")
	await tree.process_frame
	await heard()


## By the button's name among those seen: a label may have the same name (the board's "Next").
func press(page: Page, node_name: String) -> void:
	var found: Button = null
	for button in _buttons(page):
		if String(button.name) == node_name:
			found = button
	await push(found, node_name)


func open_big(kind := Page.Kind.BIG) -> void:
	big = await _page(kind, BIG_SIZE)
	await push(big.title.main, "Host")
	big.host.set_process(false)
	big.host.party_host.options.laps = 1
	big.host.party_host.options.car_speed = 5.0


func add_phone(wanted: String) -> Page:
	NameFile.new().keep(wanted)
	var phone := await _page(Page.Kind.PHONE, PHONE_SIZE)
	await press(phone, "Join")
	var player := phone.joining.phone.player
	player.set_process(false)
	phones.append(phone)
	var server_now := big.host.server
	(player.finder as Object).call("say", {"address": LOOPBACK, "port": server_now.port(), "name": "Den"})
	await heard()
	player.found_view.code.text = server_now.code()
	await push(player.found_view.join_button, "Join the found host")
	for i in MOST_PICTURES:
		if player.client.party() != null:
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	check(player.client.party() != null, wanted + " is told of the party")
	await heard()
	await press(phone, "Done")
	return phone


## From the lobby: own head, another hat or color, Done.
func pick_look(phone: Page) -> void:
	await press(phone, "MyHead")
	var cells: Array[Button] = []
	for button in _buttons(phone):
		if not ["Done", "ChangeName", "LeaveJoin"].has(String(button.name)) and not button.disabled:
			cells.append(button)
	check(not cells.is_empty(), "the picking page shows looks to pick")
	if not cells.is_empty():
		await push(cells.back(), "the last look")
	await press(phone, "Done")


# --- What a player sees.


## Controls of this class that are on the page's own picture and not faded out.
func _controls(page: Page, type: String) -> Array[Control]:
	var out: Array[Control] = []
	for node: Node in page.find_children("*", type, true, false):
		var control := node as Control
		if control.is_visible_in_tree() and not control.is_queued_for_deletion() \
				and control.get_viewport() == page.get_viewport() and _alpha(control) > 0.5:
			out.append(control)
	return out


static func _alpha(item: CanvasItem) -> float:
	var alpha := item.self_modulate.a
	while item != null:
		alpha *= item.modulate.a
		item = item.get_parent() as CanvasItem
	return alpha


func _buttons(page: Page) -> Array[Button]:
	var out: Array[Button] = []
	for control in _controls(page, "Button"):
		out.append(control as Button)
	return out


## Every word on the page, the buttons' too; line breaks read as spaces.
func texts(page: Page) -> PackedStringArray:
	var out: PackedStringArray = []
	for control in _controls(page, "Label") + _controls(page, "Button"):
		var said := str(control.get("text")).replace("\n", " ")
		if said != "":
			out.append(said)
	return out


## The town a player sees on this page, or null: the big screen's own, or the picture of a phone's lot.
func town(page: Page) -> Node3D:
	for node: Node in page.find_children("Built", "Node3D", true, false):
		var built := node as Node3D
		if not built.is_visible_in_tree():
			continue
		var view := built.get_parent() as Node3D
		var picture := view.get_parent() as SubViewport
		if picture == null:
			return view
		var shown := picture.get_parent().get_node_or_null("LotShown") as Control
		if shown != null and shown.is_visible_in_tree():
			return view
	return null


## What is written on the houses, by lot: {name, points, away}. Empty while the town is not to be seen.
func cards(page: Page) -> Dictionary[int, Dictionary]:
	var out: Dictionary[int, Dictionary] = {}
	var view := town(page)
	if view == null:
		return out
	# What the town holds once it is on the screen. The veil over the signs is not asked: close up the moment hides
	# them on purpose (test_house_moment_show.gd).
	var signs := view.get_node("Over/Veil/Signs") as Control
	if not signs.visible or signs.modulate.a < 0.99:
		return out
	for child in signs.get_children():
		var card := child as Control
		if not card.visible or not String(card.name).begins_with("Writing"):
			continue
		var points := card.get_node("Count") as Label
		out[int(String(card.name).substr(7))] = {"name": (card.get_node("Name") as Label).text,
			"points": points.text if points.visible else "", "away": (card.get_node("Away") as Label).visible}
	return out


## Whether a toy in this page's town wears the crown: the champion's out on the street, or on the lot.
func _crowned(page: Page) -> bool:
	var view := town(page)
	if view == null:
		return false
	for path: String in ["Built/Champ0/Toy/Crown", "Built/Lot0/Toy/Crown"]:
		var crown := view.get_node_or_null(path) as Node3D
		if crown != null and crown.is_visible_in_tree():
			return true
	return false


## Waits, picture by picture, until the town's name cards are to be seen and nothing of it is left to build (a lot
## changes a piece a frame, so until then it may show what stood before).
func wait_for_town(page: Page, lots: int) -> void:
	for i in TOWN_FRAMES:
		if cards(page).size() == lots and _left_to_build(page) == 0:
			return
		tick(0)
		await tree.process_frame
	check(false, "the town with %d name cards came up" % lots)


func _left_to_build(page: Page) -> int:
	var ahead: Ahead = town(page).get("ahead")
	return ahead.left()


# --- Checks shared by the pages.


func check_common(at: String) -> void:
	for page: Page in [big] + phones:
		var who := "%s, %s" % [at, "big screen" if page == big else "phone %d" % (phones.find(page) + 1)]
		check(not texts(page).is_empty() or town(page) != null, who + ": the page is not empty")
	eq(_errors.errors.size(), 0, "%s: errors %s" % [at, "; ".join(_errors.errors)])
	_errors.errors.clear()


func says(page: Page, words_wanted: String, at: String) -> void:
	check(texts(page).has(words_wanted), "%s: \"%s\" is seen, got %s" % [at, words_wanted, texts(page)])


func seat_of(phone: Page) -> int:
	return phone.joining.phone.player.client.seat()


func player_of(phone: Page) -> Party.Player:
	var seat := seat_of(phone)
	for player in party().players:
		if player.seat == seat:
			return player
	check(false, "a player sits at seat %d" % seat)
	return null


## One house of the big screen's town against the party's player: the writing, the toy's look, the floors.
func check_lot(page: Page, lot: int, player: Party.Player, at: String) -> void:
	var card: Dictionary = cards(page).get(lot, {})
	eq(card.get("name"), player.name, at + ": name on the house")
	eq(card.get("away"), not player.here, at + ": away on the house")
	# No count before the first game: the lobby's houses are unplayed.
	var counted := player.here and party().phase != Party.Phase.LOBBY
	eq(card.get("points"), str(player.points) if counted else "", at + ": points on the house")
	check_house(page, lot, player, at)
	var stands: Array = town(page).get_node("Built/Lot%d" % lot).get_meta("stands")
	eq(stands.slice(0, 2), [player.look.paint_key(), player.look.hat], at + ": the toy's look")


## A house with the toy on it, built from every game the player has an entry for.
func check_house(page: Page, lot: int, player: Party.Player, at: String) -> void:
	var holder := town(page).get_node("Built/Lot%d" % lot)
	check(holder.has_node("House") and holder.has_node("Toy"), at + ": a house with the toy")
	var played := player.entries.map(func(entry: Entry) -> String: return entry.text())
	eq(holder.get_meta("stands")[4], played, at + ": a floor for every game")


## The big screen's town: one writing a player at the seat's house, nothing on the free places.
func check_town_big(at: String) -> void:
	await wait_for_town(big, party().players.size())
	eq(cards(big).size(), party().players.size(), at + ": name cards")
	if cards(big).size() != party().players.size():
		return
	for player in party().players:
		check_lot(big, player.seat - 1, player, "%s, big screen, seat %d" % [at, player.seat])


## Waits until the phone's own lot is to be seen, standing as it was last asked for, a falling reward landed.
func wait_for_lot(phone: Page) -> bool:
	for i in TOWN_FRAMES:
		var view := town(phone)
		if view != null:
			var lot := view.get_parent().get_parent() as PhoneLot
			if lot.is_standing() and not lot.dropping():
				return true
			lot.advance(FRAME_MS / 1000.0)
		tick(0)
		await tree.process_frame
	check(false, "the phone's lot came up")
	return false


## A phone's one house, with nothing written on it: the board and the end say the name and points in their own words,
## the lobby the name. A floor for every game the player has an entry for, and the toy on its roof.
func check_town_phone(phone: Page, at: String) -> void:
	if not await wait_for_lot(phone):
		return
	var player := player_of(phone)
	if player == null:
		return
	var view := town(phone)
	var mine := (view.get_parent().get_parent() as PhoneLot).shown_lot()
	eq([mine.look.paint_key(), mine.look.hat], [player.look.paint_key(), player.look.hat], at + ": own look")
	var written := func(entry: Entry) -> String: return entry.text()
	eq(mine.entries.map(written), player.entries.map(written), at + ": own floors")
	var toy := view.get_node_or_null("Built/Lot0/Toy") as Node3D
	check(toy != null and view.has_node("Built/Lot0/House"), at + ": a house with the toy")
	if toy != null:
		var high := Sizes.height(Entry.floors(player.entries))
		check(absf(toy.position.y - high) < 0.01, "%s: the toy is at %s, the roof at %s" % [at, toy.position.y, high])


# --- One function a page.


func lobby_page(at: String) -> void:
	await check_town_big(at + " lobby")
	says(big, big.host.code(), at + " lobby, big screen")
	says(big, "Start", at + " lobby, big screen")
	for phone in phones:
		says(phone, "You're in!", at + " lobby, phone")
		says(phone, player_of(phone).name, at + " lobby, phone")
		await check_town_phone(phone, at + " lobby, phone")
	check_common(at + " lobby")


## The setup page, from the lobby's Start to the card.
func setup_page(at: String) -> void:
	await press(big, "Start")
	says(big, "Short 3", at + " setup")
	check_common(at + " setup")
	await press(big, "Short")
	await press(big, "Start")
	past_goal(party())
	await heard()


func card_page(at: String, game: int) -> void:
	eq(party().phase, Party.Phase.CARD, at + ": get ready")
	for page: Page in [big] + phones:
		var last := game == party().length
		says(page, "Last game! Two floors!" if last else "Game %d of %d" % [game, party().length], at + " get ready")
		says(page, "Get ready!", at + " get ready")
		eq(town(page) == null, true, at + " get ready: no town drawn")
	check_common(at + " get ready")


func race_page(at: String) -> void:
	if not await to_phase(Party.Phase.GAME):
		return
	for phone in phones:
		check(seen(phone, "PausePhone") != null, at + " race: the phone has Pause")
	for page: Page in [big] + phones:
		eq(town(page) == null, true, at + " race: no town drawn")
	check_common(at + " race")


func results_page(at: String) -> void:
	if not await to_phase(Party.Phase.RESULTS):
		return
	says(big, "Next game", at + " results, big screen")
	for player in party().players:
		says(big, player.name, at + " results, big screen")
		if party().gains.has(player.number):
			says(big, "+%d" % party().gains[player.number], at + " results, big screen")
	for phone in phones:
		says(phone, str(player_of(phone).points), at + " results, phone points")
	check_common(at + " results")


## The moment after a game: who won is said, the lots hold the new reward, and "Go on" ends it.
func moment_page(at: String) -> void:
	await press(big, "Next")
	eq(party().phase, Party.Phase.REWARD, at + ": the moment")
	if party().phase != Party.Phase.REWARD:
		return
	# The winners' words wait for their own floor, which has only just set out.
	for phone in phones:
		if party().rewarded.has(player_of(phone).number):
			var lot: PhoneLot = phone.joining.phone.pages.lot
			check(lot.awaiting_landing(), at + " moment: the winner's floor is on its way")
			check(not texts(phone).has("You won a trophy!"), at + " moment: no words before it lands")
	await wait_for_town(big, party().players.size())
	pictures(MOMENT_SEEN_PICTURES)
	await heard()
	await check_moment(at)
	await go_on_after_moment(big)


## What every page holds while the moment shows.
func check_moment(at: String) -> void:
	await check_town_big(at + " moment")
	var winners: Array[Party.Player] = []
	for number in party().rewarded:
		winners.append(party().player(number))
	check(not winners.is_empty(), at + " moment: someone won")
	for winner in winners:
		says(big, "%s won a trophy!" % winner.name, at + " moment, big screen")
	for phone in phones:
		var player := player_of(phone)
		# Steps the own fall by the page's time until it has landed; the words come with the landing.
		await check_town_phone(phone, at + " moment, phone")
		if winners.has(player):
			says(phone, "You won a trophy!", at + " moment, winner's phone")
		elif winners.size() == 1:
			says(phone, "%s won a trophy!" % winners[0].name, at + " moment, other phone")
	check_common(at + " moment")


func board_page(at: String) -> void:
	eq(party().phase, Party.Phase.BOARD, at + ": the board")
	await check_town_big(at + " board")
	var last := party().games_played == party().length - 1
	says(big, "Last game! Two floors!" if last else "Next: Rally", at + " board")
	for phone in phones:
		says(phone, player_of(phone).name, at + " board, phone name")
		says(phone, str(player_of(phone).points), at + " board, phone points")
		await check_town_phone(phone, at + " board, phone")
	check_common(at + " board")
	await press(big, "Next")


func end_page(at: String) -> void:
	eq(party().phase, Party.Phase.END, at + ": the end")
	await check_town_big(at + " end")
	var champions := party().champions()
	var title := "It's a tie!" if champions.size() > 1 else "%s wins the party!" % party().player(champions[0]).name
	says(big, title, at + " end")
	says(big, "Play again", at + " end")
	says(big, "New party", at + " end")
	for phone in phones:
		var player := player_of(phone)
		says(phone, player.name, at + " end, phone name")
		says(phone, str(player.points), at + " end, phone points")
		await check_town_phone(phone, at + " end, phone")
		eq(_crowned(phone), champions.has(player.number), at + " end: the crown on the phone's toy")
	check_common(at + " end")


## From the first get ready to the end, every page checked. Three games, the shortest party.
func play_party(at: String) -> void:
	for game in range(1, party().length + 1):
		var now := "%s game %d" % [at, game]
		await card_page(now, game)
		await race_page(now)
		await results_page(now)
		if party().phase != Party.Phase.RESULTS:
			return
		await moment_page(now)
		if game < party().length:
			await board_page(now)
	await end_page(at)


# --- The evening.


## Lobby to end, "Play again", a second party, "New party": the lots are empty and the looks stay.
func evening(names: Array[String]) -> void:
	await open_big()
	for wanted in names:
		await add_phone(wanted)
	await pick_look(phones[0])
	var looks := _looks()
	await lobby_page("first")
	await setup_page("first")
	await play_party("first")
	await press(big, "Again")
	past_goal(party())
	await heard()
	for player in party().players:
		eq(player.points, 0, "points after Play again")
		eq(player.rewards.size(), 0, "rewards after Play again")
	await play_party("second")
	await press(big, "NewParty")
	eq(party().phase, Party.Phase.LOBBY, "New party goes to the lobby")
	await lobby_page("new party")
	for player in party().players:
		eq(player.rewards.size(), 0, "New party: the lots are empty")
	eq(_looks(), looks, "New party: the looks stay")


func _looks() -> Array:
	return party().players.map(func(player: Party.Player) -> Array:
		return [player.seat, player.name, player.look.color, player.look.hat])
