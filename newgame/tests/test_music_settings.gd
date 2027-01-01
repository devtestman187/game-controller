## "Sound" in Settings: its own page with the loudness, the sounds and voices, and each game's piece. A step is heard at once and goes on while
## the row is chosen; leaving brings the page's piece back. By finger, remote and gamepad, saved for the next start.
extends "res://tests/music_case.gd"

const Readability := preload("res://tests/readability.gd")
## The sizes the pictures are made at, and the smaller ones the page must hold.
const SIZES_FIVE: Array = [
	[Vector2i(667, 375), Rect2(0, 0, 667, 375)],
	[Vector2i(640, 360), Rect2(0, 0, 640, 360)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]


func _open_music(screen: Array = SCREENS[1], kind := Page.Kind.BIG) -> void:
	await _open_page(kind, screen)
	await _tap("Settings")
	await _tap("Sound")
	check(_seen("MusicBack") != null or _seen("music_rally") != null, "the music page")


func _pad(button: JoyButton) -> void:
	past_fresh(page)
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		page.get_viewport().push_input(event)
	await settle()


func test_the_page_has_the_music_rows_with_their_words() -> void:
	await _open_music()
	var words: Array[String] = []
	for key: String in ["volume", "rally", "shape"]:
		var label := _seen("music_%s_name" % key) as Label
		words.append("" if label == null else label.text)
	eq(words, ["Music", "Rally music", "Shape Race music"] as Array[String], "names")
	eq([_words("volume"), _words("rally"), _words("shape")], ["60%", "1 Big Beat", "1 Marimba"], "choices")


func test_the_arrows_reach_music_from_back() -> void:
	await _open_page(Page.Kind.BIG)
	await _tap("Settings")
	await _key(KEY_UP)
	eq(_focus_name(), "Back", "up")
	await _key(KEY_RIGHT)
	eq(_focus_name(), "Sound", "right of it")


func test_a_step_with_the_remote_plays_that_piece_and_leaving_brings_the_page_s_back() -> void:
	await _open_music()
	eq(_focus_name(), "music_volume_value", "at first")
	eq(await _plays(), "dance-c.ogg", "the page's piece")
	await _to_rally_row()
	eq(_focus_name(), "music_rally_value", "down")
	eq(await _plays(), "rally-1.ogg", "the chosen row plays")
	await _key(KEY_RIGHT)
	eq(_words("rally"), "2 Long Race", "stepped")
	eq(await _plays(), "rally-2.ogg", "at once")
	await _key(KEY_RIGHT)
	eq(_words("rally"), "Off", "then off")
	eq(await _plays(), "", "silent")
	await _key(KEY_RIGHT)
	eq(_words("rally"), "Off", "and no further")
	await _key(KEY_LEFT)
	await _key(KEY_DOWN)
	eq(await _plays(), "shape-1.ogg", "the other row")
	await _key(KEY_UP)
	await _key(KEY_UP)
	eq(await _plays(), "dance-c.ogg", "a row of no game keeps the page's piece")
	await _tap("Back")
	eq(await _plays(), "dance-c.ogg", "Settings")


func test_leaving_the_page_from_a_chosen_row_brings_the_page_s_piece_back() -> void:
	await _open_music()
	await _to_rally_row()
	eq(await _plays(), "rally-1.ogg", "the row")
	check(page.go_back(), "the system's Back is used")
	await settle()
	check(_seen("music_rally") == null, "the page is gone")
	check(page.settings.page != null and page.settings.page.visible, "Settings is back")
	eq(_focus_name(), "Sound", "on the button that opened it")
	eq(await _plays(), "dance-c.ogg", "the page's piece")


func test_a_finger_on_plus_and_minus_steps_and_chooses_the_row() -> void:
	await _open_music()
	await _tap("music_rally_plus")
	eq(_words("rally"), "2 Long Race", "plus")
	eq(await _plays(), "rally-2.ogg", "heard")
	await _tap("music_rally_minus")
	eq(_words("rally"), "1 Big Beat", "minus")
	eq(await _plays(), "rally-1.ogg", "heard")
	var plus := _seen("music_rally_plus") as Button
	check(plus != null and plus.size.y >= 56.0 and plus.size.x >= 56.0, "a finger's room")


## The loudness: 60, then 40, 20 and Off.
func test_the_pad_steps_the_loudness_down_to_off() -> void:
	await _open_music()
	await _pad(JOY_BUTTON_DPAD_LEFT)
	eq(_words("volume"), "40%", "one step")
	check(absf(_bus_level() - 0.4) < 0.001, "at once: %f" % _bus_level())
	await _pad(JOY_BUTTON_DPAD_LEFT)
	await _pad(JOY_BUTTON_DPAD_LEFT)
	eq(_words("volume"), "Off", "off")
	eq(await _plays(), "", "silent")


func test_the_choice_is_saved_for_the_next_start() -> void:
	await _open_music()
	await _tap("music_rally_plus")
	await _tap("music_volume_plus")
	var again := Choices.load_from(Choices.default_path)
	eq(again.shown("rally", MusicList.shared()), "2 Long Race", "rally")
	eq(again.volume, 80, "loudness")


## Every button that shows and the credit: at least 56 px high and wide for the buttons, all inside the safe area, and
## none over another.
func _page_faults(area: Rect2) -> Array[String]:
	var out: Array[String] = []
	var shown: Array[Control] = []
	for node: Node in page.settings.music.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree():
			shown.append(button)
			# A hair under 56 is the float sum of a position and a size.
			if minf(button.size.x, button.size.y) < 56.0 - 0.01:
				out.append("%s small: %s" % [button.name, button.size])
	shown.append(_seen("Credit"))
	shown.append(_seen("Title"))
	for i in shown.size():
		var box := shown[i].get_global_rect()
		if not area.grow(0.5).encloses(box):
			out.append("%s outside: %s" % [shown[i].name, box])
		for other: Control in shown.slice(i + 1):
			if box.grow(-0.5).intersects(other.get_global_rect().grow(-0.5)):
				out.append("%s over %s" % [shown[i].name, other.name])
	return out


func test_the_sound_page_reads_well_and_fits_at_every_size() -> void:
	for screen: Array in SIZES_FIVE:
		for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG]:
			Choices.current().rally = "rally-2.ogg"
			await _open_music(screen, kind)
			var result := Readability.check(page, Vector2(screen[0]))
			eq(result.faults, [] as Array[String], "%s %d" % [screen[0], kind])
			eq(_page_faults(screen[1]), [] as Array[String], "fit %s %d" % [screen[0], kind])
			var seen: int = result.seen
			check(seen >= 18, "texts looked at: %d" % seen)
			super.unmount()
			page = null


## Music, Sounds, Voices, then Rally music.
func _to_rally_row() -> void:
	for i in 3:
		await _key(KEY_DOWN)
