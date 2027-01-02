## When "Was that fun?" comes: after a party, on a joined phone and on the device of a party alone that said yes to play
## stats, once the crown and the glide are over; never on the big screen. Through the real shell and host.
extends "res://tests/party_phone_case.gd"

const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const FunAsk := preload("res://scripts/stats/fun_ask.gd")
const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const TownState := preload("res://tests/town_state.gd")

## Longer than the 4 s the crown is looked at and than any glide; a single step of this settles the wait.
const LONG_S := 10.0
## The phone's camera goes up the house in 2.5 s (PhoneLot).
const GLIDE_S := 2.5
## The question waits this long once the end is still: 4 s to look at the crown.
const LOOK_S := 4.0
## Past the page's hop of half a second.
const HOP_S := 1.0
const SMALL: Array = [Vector2i(844, 390), Rect2(0, 0, 844, 390)]
const FRAME_MS_ALONE := 100
## Far more pictures than the phone's house needs, a piece a picture.
const BUILD_FRAMES := 600

var _sent: Array[Message] = []
var _said: Array[int] = []


func unmount() -> void:
	super()
	_sent.clear()
	_said.clear()


func _ask() -> FunAsk:
	return shell.find_child("FunAsk", true, false) as FunAsk


func _up() -> bool:
	var ask := _ask()
	return ask != null and ask.page != null and ask.page.is_visible_in_tree()


## Every message the phone hands to the line from here on is noted and then sent as before.
func _note_sends() -> void:
	var stats := _phone().player.client.phone_stats
	var real: Callable = stats.say
	stats.say = func(m: Message) -> bool:
		_sent.append(m)
		return real.call(m)


func _funs() -> Array[int]:
	var out: Array[int] = []
	for m in _sent:
		if m.type == Message.TALLY and m.data.has("fun"):
			var value: float = m.data["fun"]
			out.append(int(value))
	return out


## The joined phone's party is ended from the host; the page is told, and the lot stands with its glide not yet run.
func _end_the_party() -> void:
	var ask := _ask()
	if ask != null:
		ask.set_process(false)
	# A floor in each house, so that the camera has a way up it.
	for player in hosting.party.players:
		player.entries.clear()
		player.entries.append(Entry.of("", 3))
	hosting.party.end_party()
	await _heard()
	var lot := _phone().pages.lot
	for i in BUILD_FRAMES:
		if lot.is_standing():
			break
		await tree.process_frame
	check(lot.is_standing(), "the house stands")
	# The glide that the end's news began, from the foot again, now with this test's time only.
	lot.glide()
	lot.set_process(false)


## From the lobby to the end of a party.
func _phone_at_end(answer: String) -> void:
	_answer(answer)
	await _in_lobby()
	_note_sends()
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	await _end_the_party()


func _answer(answer: String) -> void:
	if answer == "yes" or answer == "no":
		SharingFile.new().answer_stats(answer == "yes")
	elif answer == "damaged":
		var file := FileAccess.open(SharingFile.default_path, FileAccess.WRITE)
		file.store_string("{garbage")
		file.close()


## The glide runs out and the crown is looked at.
func _settle_the_end() -> void:
	_phone().pages.lot.advance(GLIDE_S + 0.5)
	var ask := _ask()
	if ask != null:
		ask.advance(LOOK_S + 0.5)


func _press(face: int) -> void:
	var ask := _ask()
	if ask == null or ask.page == null:
		return
	(ask.page.find_child("Face_%d" % face, true, false) as Button).pressed.emit()
	ask.page.advance(HOP_S)


func test_a_phone_with_a_yes_asks_after_the_glide_and_sends_one_tally() -> void:
	_answer("yes")
	await _in_lobby()
	_note_sends()
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	_ask().advance(LONG_S)
	check(not _up(), "nothing before the end")
	await _end_the_party()
	_ask().advance(LONG_S)
	check(not _up(), "nothing while the camera glides")
	_phone().pages.lot.advance(GLIDE_S + 0.5)
	_ask().advance(LOOK_S - 0.5)
	check(not _up(), "3.5 s after the glide the crown is still looked at")
	_ask().advance(1.0)
	check(_up(), "4.5 s after the glide: the page is up")
	check(_phone().pages.front() == _ask().page, "a press lands on the question")
	_press(3)
	settle()
	eq(_funs(), [3] as Array[int], "one tally with fun")
	eq(server.stats.of(1).get("fun"), 3, "the host has it")
	check(not _up(), "the page is gone")
	var focus := shell.get_viewport().gui_get_focus_owner()
	check(focus != null and focus.name == "Again", "the end page has the focus again, got %s" % focus)


func test_without_a_yes_there_is_no_page_and_no_fun() -> void:
	# "Later" leaves the file without an answer, as not asked does.
	for answer: String in ["no", "not asked", "damaged"]:
		await _phone_at_end(answer)
		_settle_the_end()
		check(not _up(), "%s: no page" % answer)
		eq(_funs(), [] as Array[int], "%s: no fun sent" % answer)
		unmount()
		SavedJson.remove(SharingFile.default_path)


func test_a_no_given_before_the_press_sends_nothing() -> void:
	await _phone_at_end("yes")
	_settle_the_end()
	check(_up(), "the page is up")
	SharingFile.new().answer_stats(false)
	_press(1)
	settle()
	eq(_funs(), [] as Array[int], "no fun sent")


func test_a_new_party_takes_the_page_and_the_next_end_asks_again() -> void:
	await _phone_at_end("yes")
	_settle_the_end()
	check(_up(), "the page is up")
	hosting.ask(Asks.What.FRESH, hosting.party.turn)
	await _heard()
	check(not _up(), "gone with the new party")
	eq(_funs(), [] as Array[int], "nothing sent for it")
	hosting.ask(Asks.What.START, hosting.party.turn)
	past_goal(hosting.party)
	await _heard()
	await _end_the_party()
	_settle_the_end()
	check(_up(), "asked again after the next party")


func test_asked_once_however_often_the_end_is_told() -> void:
	await _phone_at_end("yes")
	_settle_the_end()
	check(_up(), "the page is up")
	(_ask().page.find_child("Skip", true, false) as Button).pressed.emit()
	check(not _up(), "Skip sends it away")
	_phone().pages.show_told(_phone().player.client.party())
	_settle_the_end()
	check(not _up(), "not brought again by the same word")
	eq(_funs(), [] as Array[int], "Skip sends nothing")


func test_back_on_a_phone_takes_only_the_page_away() -> void:
	await _phone_at_end("yes")
	_settle_the_end()
	_phone().pages.back()
	check(not _up(), "Back takes it away")
	check(_phone().pages.ended.visible, "the end page stands")


## "Play here" on a phone, brought to the end of its party, with the crown's way not yet run.
func _alone_at_end(answer: String) -> void:
	_answer(answer)
	# The base's pictures need a room, which "Play here" itself does not use.
	open_room(0)
	NameFile.new().keep(my_name)
	shell = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	shell.kind = Shell.Kind.PHONE
	shell.safe = SMALL[1]
	shell.graphics = Graphics.new(FakeGraphicsFile.new(""))
	shell.has_touch = func() -> bool: return true
	await mount(shell, SMALL[0])
	(shell.title.find_child("Play", true, false) as Button).pressed.emit()
	await _frames()
	shell.host.set_process(false)
	(shell.find_child("Done", true, false) as Button).pressed.emit()
	await _frames()
	(shell.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await _frames()
	(shell.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(shell.host.party_host.party)
	shell.host.picture(FRAME_MS_ALONE)
	await _frames()
	(shell.host as AloneHost).fun_said.connect(func(v: int) -> void: _said.append(v))
	shell.host.party_host.party.end_party()
	shell.host.picture(FRAME_MS_ALONE)
	await _frames()
	check(shell.ending != null, "the end page is there")
	shell.ending.set_process(false)
	TownState.run(shell.town.view)
	await _frames()
	var ask := _ask()
	if ask != null:
		ask.set_process(false)


func test_a_party_alone_asks_once_the_crown_sits_and_tells_the_host() -> void:
	await _alone_at_end("yes")
	check(_ask() != null, "the end has its question waiting")
	_ask().advance(LONG_S)
	check(not _up(), "nothing before the crown sits")
	shell.ending.advance(LONG_S)
	_ask().advance(LOOK_S - 0.5)
	check(not _up(), "3.5 s after: the crown is still looked at")
	_ask().advance(1.0)
	check(_up(), "4.5 s after: the page is up")
	_press(2)
	eq(_said, [2] as Array[int], "said once")
	check(not _up(), "gone")
	eq(shell.get_viewport().gui_get_focus_owner(), shell.ending.again, "Play again has the focus back")


func test_alone_a_no_given_before_the_press_tells_nothing() -> void:
	await _alone_at_end("yes")
	shell.ending.advance(LONG_S)
	_ask().advance(LONG_S)
	check(_up(), "the page is up")
	SharingFile.new().answer_stats(false)
	_press(3)
	eq(_said, [] as Array[int], "nothing said")


func test_a_party_alone_without_a_yes_is_not_asked() -> void:
	await _alone_at_end("no")
	shell.ending.advance(LONG_S)
	if _ask() != null:
		_ask().advance(LONG_S)
	check(not _up(), "no page")
	eq(_said, [] as Array[int], "nothing said")


func test_alone_a_new_party_takes_the_page_away() -> void:
	await _alone_at_end("yes")
	shell.ending.advance(LONG_S)
	_ask().advance(LONG_S)
	check(_up(), "the page is up")
	shell.ending.new_party.pressed.emit()
	shell.host.picture(FRAME_MS_ALONE)
	await _frames()
	check(shell.ending == null, "the end page is gone")
	check(_ask() == null or not _up(), "the question with it")


func test_the_big_screen_of_a_hosted_party_is_never_asked() -> void:
	_answer("yes")
	open_room(0)
	shell = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	shell.kind = Shell.Kind.BIG
	shell.safe = SMALL[1]
	shell.has_touch = func() -> bool: return true
	await mount(shell, SMALL[0])
	shell.title.main.pressed.emit()
	shell.host.set_process(false)
	var party: PartyRules = shell.host.party_host.party
	party.join(1, 1)
	party.join(2, 2)
	shell.lobby.refresh()
	(shell.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await _frames()
	(shell.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(party)
	party.end_party()
	shell.host.picture(FRAME_MS_ALONE)
	await _frames()
	check(shell.ending != null, "the end page is there")
	shell.ending.set_process(false)
	shell.ending.advance(LONG_S)
	if _ask() != null:
		_ask().advance(LONG_S)
	check(not _up(), "no page on the big screen")
