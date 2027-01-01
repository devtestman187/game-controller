## The Pause of a running game has that game's music row: a step is heard in the pause, and going on keeps it. A
## Pause over another page, and a joined phone's, have none.
extends "res://tests/music_case.gd"

const Readability := preload("res://tests/readability.gd")
const PausePage := preload("res://scripts/party/screens/pause_page.gd")
const SIZES_FIVE: Array = [
	[Vector2i(640, 360), Rect2(0, 0, 640, 360)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]


## A race paused by the big screen.
func _paused_race(screen: Array = SCREENS[1]) -> bool:
	await _to_card(screen)
	await _to_phase(Party.Phase.GAME)
	return await _paused_by(Party.SCREEN)


func test_the_pause_of_a_race_has_the_rally_music_row() -> void:
	if not await _paused_race():
		return
	var label := _seen("music_rally_name") as Label
	eq("" if label == null else label.text, "Rally music", "its name")
	eq(_words("rally"), "1 Big Beat", "the choice")
	check(_seen("music_shape") == null and _seen("music_volume") == null, "only that row")
	eq(_focus_name(), "Keep", "Keep playing has the focus")


func test_a_step_in_the_pause_is_heard_and_going_on_keeps_it() -> void:
	if not await _paused_race():
		return
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_UP)
	eq(_focus_name(), "music_rally_value", "up from Keep playing")
	await _key(KEY_RIGHT)
	eq(_words("rally"), "2 Long Race", "stepped")
	await _pictures(1)
	eq(await _plays(), "rally-2.ogg", "heard in the pause")
	check(absf(_bus_level() - 0.6) < 0.001, "as loud as in the race while it is picked: %f" % _bus_level())
	await _tap("Keep")
	await _pictures(1)
	check(page.pause == null, "playing again")
	eq(await _plays(), "rally-2.ogg", "kept")
	check(absf(_bus_level() - 0.6) < 0.001, "at full again: %f" % _bus_level())


func test_the_question_to_end_the_party_hides_the_row() -> void:
	if not await _paused_race():
		return
	await _tap("End")
	check(_seen("music_rally") == null, "hidden")
	await _tap("No")
	check(_seen("music_rally") != null, "back")


func test_the_pause_of_a_shape_race_has_the_shape_music_row() -> void:
	await _to_card()
	_party().kinds = [Result.Game.SHAPE_RACE] as Array[int]
	await _to_phase(Party.Phase.GAME)
	if not await _paused_by(Party.SCREEN):
		return
	var label := _seen("music_shape_name") as Label
	eq("" if label == null else label.text, "Shape Race music", "its name")
	eq(_words("shape"), "1 Marimba", "the choice")
	check(_seen("music_rally") == null, "not the race's")


## At the results no game runs any more, and the card without "Skip this game" has no room between its title and buttons.
func test_a_pause_at_the_results_has_no_music_row() -> void:
	await _to_card()
	await _to_phase(Party.Phase.RESULTS)
	if not await _paused_by(Party.SCREEN):
		return
	check(_seen("music_rally") == null, "no row")


## With everybody away the party pauses itself, and the away heads need the card's room.
func test_a_pause_the_party_made_itself_has_no_music_row() -> void:
	await _to_card()
	await _to_phase(Party.Phase.GAME)
	_party().pause(Party.NOBODY)
	await _pictures(1)
	check(page.pause != null, "paused by itself")
	check(_seen("music_rally") == null, "no row")


func test_a_pause_over_the_get_ready_card_has_no_music_row() -> void:
	await _to_card()
	if not await _paused_by(Party.SCREEN):
		return
	check(_seen("music_rally") == null and _seen("music_shape") == null, "no row")


func test_a_joined_phone_s_pause_has_no_music_row() -> void:
	var pause := PausePage.new()
	await mount(pause, SIZES_FIVE[1][0])
	pause.lay_out(SIZES_FIVE[1][1])
	var told := Message.new()
	told.phase = "game"
	told.lead = true
	told.who = ""
	pause.show_told(told, true, null)
	check(pause.find_children("music_*", "", true, false).is_empty(), "no row")


func test_the_pause_with_the_row_reads_well_and_fits_at_five_sizes() -> void:
	for screen: Array in SIZES_FIVE:
		if not await _paused_race(screen):
			return
		var result := Readability.check(page.pause, Vector2(screen[0]))
		eq(result.faults, [] as Array[String], str(screen[0]))
		var seen: int = result.seen
		check(seen >= 7, "texts looked at: %d" % seen)
		_no_overlap(str(screen[0]))
		super.unmount()
		page = null


## The head, the title, the row and the buttons stand one under another.
func _no_overlap(where: String) -> void:
	var rects: Array[Rect2] = []
	for node_name: String in ["Face", "Title", "music_rally", "Skip", "End", "Keep"]:
		var node := _seen(node_name)
		if node != null:
			rects.append(node.get_global_rect())
	check(rects.size() >= 4, "%s: parts shown: %d" % [where, rects.size()])
	check(_seen("music_rally") != null, where + ": the row shows")
	for i in rects.size() - 1:
		check(rects[i].end.y <= rects[i + 1].position.y + 0.5, "%s: %s over %s" % [where, rects[i], rects[i + 1]])
