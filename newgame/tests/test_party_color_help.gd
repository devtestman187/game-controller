## The "Colorblind mode" card on Settings: on every kind of screen, readable, by finger and by keys, and at once.
extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const TitleGate := preload("res://scripts/party/screens/title_gate.gd")
const World := preload("res://scripts/title/title_world.gd")
const Graphics := preload("res://scripts/graphics.gd")
const ColorHelp := preload("res://scripts/party/color_help.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")

const CHOICES: Array[String] = ["color_help_0", "color_help_1", "color_help_2"]
## A screen, its safe area; the second is a phone with a notch.
const SCREENS: Array = [
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
## Name, kind, has a touch screen.
const FORMS: Array = [["phone", Page.Kind.PHONE, true], ["tablet", Page.Kind.BIG, true],
	["big", Page.Kind.BIG, false], ["tv", Page.Kind.TV, false]]

var _page: Page


func unmount() -> void:
	_page = null
	super()


## A screen with no picture switch at all when `bare`: the card is then the only thing to set on a big screen.
func _open(form: Array, screen: Array = SCREENS[0], bare := false) -> void:
	_page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	_page.kind = form[1]
	_page.safe = screen[1]
	var hz := 60.0 if bare else 120.0
	_page.graphics = Graphics.new(FakeGraphicsFile.new(), func() -> float: return hz, Graphics.Kind.MOBILE,
		FakeGpu.new("metal", "mobile", not bare))
	var touch: bool = form[2]
	_page.has_touch = func() -> bool: return touch
	await mount(_page, screen[0])
	if form[1] == Page.Kind.TV:
		_page.go_back()
		await settle()


func _seen(node_name: String) -> Button:
	for node: Node in _page.find_children(node_name, "Button", true, false):
		var b := node as Button
		if b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null


func _press(node_name: String) -> void:
	var b := _seen(node_name)
	check(b != null, "no button to press: " + node_name)
	if b == null:
		return
	past_fresh(b)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = b.get_global_rect().get_center()
		event.pressed = down
		b.get_viewport().push_input(event)
	await settle()


func _key(code: Key) -> void:
	past_fresh(_page)
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		_page.get_viewport().push_input(event)
	await settle()


func _focused() -> String:
	var at := _page.get_viewport().gui_get_focus_owner()
	return "" if at == null else str(at.name)


## Which choices show a check mark, and which carry the chosen card's frame.
func _marked() -> Array:
	var ticks: Array[int] = []
	var frames: Array[int] = []
	for i in CHOICES.size():
		var b := _seen(CHOICES[i])
		if b == null:
			continue
		if (b.get_node("Tick") as Control).visible:
			ticks.append(i)
		if (b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Parts.CHOSEN_FILL:
			frames.append(i)
	return [ticks, frames]


func test_every_screen_has_the_card_with_its_three_choices() -> void:
	for form: Array in FORMS:
		await _open(form, SCREENS[2], true)
		await _press("Settings")
		var words: Array[String] = []
		for node_name in CHOICES:
			var b := _seen(node_name)
			if b != null:
				words.append((b.get_node("Words") as Label).text)
		eq(words, ["Off", "Red-green", "Blue-yellow"] as Array[String], "the choices on a " + str(form[0]))
		var title := _page.find_child("ColorHelpTitle", true, false) as Label
		eq("" if title == null else title.text, "Colorblind mode", "the title on a " + str(form[0]))
		eq(_marked(), [[0] as Array[int], [0] as Array[int]], "Off is marked at first on a " + str(form[0]))
		unmount()


func test_a_press_marks_saves_and_recolors() -> void:
	await _open(FORMS[0])
	await _press("Settings")
	await _press("color_help_2")
	eq(_marked(), [[2] as Array[int], [2] as Array[int]], "frame and check mark move together")
	eq(ColorHelp.saved(), 2, "saved")
	eq(PlayerColors.active(), 2, "in use at once")
	await _press("color_help_0")
	eq(_marked(), [[0] as Array[int], [0] as Array[int]], "back to Off")
	eq(PlayerColors.active(), 0, "everyone's colors")


func test_the_saved_choice_is_marked_when_settings_opens() -> void:
	ColorHelp.choose(1)
	await _open(FORMS[2], SCREENS[2])
	await _press("Settings")
	eq(_marked(), [[1] as Array[int], [1] as Array[int]], "Red-green")


func test_the_own_choice_is_marked_under_a_hosts_set() -> void:
	ColorHelp.follow_host(2)
	await _open(FORMS[0])
	await _press("Settings")
	await _press("color_help_1")
	eq(_marked(), [[1] as Array[int], [1] as Array[int]], "this device's choice")
	eq(PlayerColors.active(), 2, "the host's colors stay")


## The title's toys are in the street behind it, which is built in the colors of its day.
func test_the_titles_street_is_built_in_the_new_colors_after_back() -> void:
	var sets: Array[int] = []
	TitleGate.default_world = func() -> World:
		sets.append(PlayerColors.active())
		return World.new()
	await _open(FORMS[0])
	await _press("Settings")
	await _press("color_help_1")
	await _press("Back")
	eq(sets, [0, 1] as Array[int], "made, and made again in the set in use")
	eq(PlayerColors.of(0).to_html(false), "3899f9", "which is the red-green blue")


func test_keys_and_a_remote_reach_and_press_all_three() -> void:
	for form: Array in FORMS:
		await _open(form, SCREENS[2], true)
		# The title: up and left end on Settings, which is its top left button.
		_page.title.main.grab_focus()
		await _key(KEY_UP)
		await _key(KEY_UP)
		await _key(KEY_LEFT)
		eq(_focused(), "Settings", "arrows reach Settings on a " + str(form[0]))
		await _key(KEY_ENTER)
		# Down from Back to the card's line, however many card lines stand over it.
		var tries := 0
		while not _focused().begins_with("color_help_") and tries < 8:
			await _key(KEY_DOWN)
			tries += 1
		for i in 3:
			await _key(KEY_LEFT)
		for set_number: int in [0, 1, 2]:
			eq(_focused(), CHOICES[set_number], "left to right on a " + str(form[0]))
			await _key(KEY_ENTER)
			eq(PlayerColors.active(), set_number, "OK chooses on a " + str(form[0]))
			await _key(KEY_RIGHT)
		unmount()


func test_the_card_reads_and_fits_on_every_screen() -> void:
	for form: Array in FORMS:
		for screen: Array in SCREENS:
			await _open(form, screen)
			await _press("Settings")
			var what := "%s at %s" % [form[0], screen[0]]
			var found := Readability.check(_page, Vector2(screen[0]))
			eq(found.faults, [] as Array[String], what)
			_fits(what, screen[1])
			unmount()


## A chosen button's frame is thick: the whole button stays inside the card's own border, clear of it by a pixel at
## least, and is still a finger's size.
func test_every_choice_lies_inside_the_cards_border() -> void:
	for form: Array in FORMS:
		for screen: Array in SCREENS:
			await _open(form, screen)
			await _press("Settings")
			var card := _page.find_child("Row_color_help", true, false) as Control
			var safe: Rect2 = screen[1]
			var edge := Parts.edge_px(safe.size.y)
			var inside := card.get_global_rect().grow(-(edge + 1.0))
			for node_name in CHOICES:
				var box := _seen(node_name).get_global_rect()
				var what := "%s %s, %s at %s" % [node_name, box, form[0], screen[0]]
				check(inside.encloses(box), "%s is on the card's border %s" % [what, card.get_global_rect()])
				check(box.size.y >= Parts.SpeedLog.MIN_TOUCH_PX, what + " is under a finger")
			unmount()


## Nothing over anything else, words whole, a finger's size, and text as large as the other Settings texts
## (0.048 of the safe height is a card's name).
func _fits(what: String, safe: Rect2) -> void:
	var title := _page.find_child("ColorHelpTitle", true, false) as Label
	check(title != null, "a title, " + what)
	if title == null:
		return
	var floor_px := int(safe.size.y * 0.048)
	check(title.get_theme_font_size("font_size") >= floor_px, "the title's size, " + what)
	var parts: Array[Rect2] = [title.get_global_rect()]
	for node: Node in _page.find_children("*", "Button", true, false):
		var b := node as Button
		if not b.is_visible_in_tree():
			continue
		var box := b.get_global_rect()
		check(safe.grow(0.5).encloses(box), "%s off the safe area, %s" % [b.name, what])
		check(box.size.x >= Parts.SpeedLog.MIN_TOUCH_PX and box.size.y >= Parts.SpeedLog.MIN_TOUCH_PX,
			"%s is %s, under a finger, %s" % [b.name, box.size, what])
		for other in parts:
			check(not box.grow(-0.5).intersects(other), "%s overlaps, %s" % [b.name, what])
		parts.append(box)
		if str(b.name) in CHOICES:
			_fits_inside(b, floor_px, "%s, %s" % [b.name, what])


## Inside the frame, which is at most 0.021 of the safe height (the focus frame): check mark, words and colors apart.
func _fits_inside(b: Button, floor_px: int, what: String) -> void:
	var words := b.get_node("Words") as Label
	var tick := b.get_node("Tick") as Control
	var dots := b.get_node("Dots") as Control
	check(words.get_theme_font_size("font_size") >= floor_px, "the words' size, " + what)
	var need := words.get_theme_font("font").get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		words.get_theme_font_size("font_size"))
	check(need.x <= words.size.x + 0.5 and need.y <= words.size.y + 0.5, "words cut, " + what)
	var inside := b.get_global_rect().grow(-2.0)
	for part: Control in [words, tick, dots]:
		check(inside.encloses(part.get_global_rect()), "%s leaves its button, %s" % [part.name, what])
	check(not words.get_global_rect().intersects(dots.get_global_rect()), "words on colors, " + what)
	check(not tick.get_global_rect().intersects(dots.get_global_rect()), "mark on colors, " + what)
	check(not tick.get_global_rect().intersects(words.get_global_rect()), "mark on words, " + what)
	# A child points at a color: each dot is at least 3% of the screen's height across.
	var least := b.get_viewport_rect().size.y * 0.03
	var across: float = dots.get_meta("dot_px", 0.0)
	check(across >= least, "dots %.1f px, want %.1f, %s" % [across, least, what])


## The words stand over the middle of their dots; a chosen one's check mark and words stand there together.
func test_each_choices_words_stand_over_the_middle_of_its_dots() -> void:
	for form: Array in FORMS:
		for screen: Array in SCREENS:
			await _open(form, screen)
			await _press("Settings")
			for chosen in CHOICES.size():
				await _press(CHOICES[chosen])
				for i in CHOICES.size():
					var b := _seen(CHOICES[i])
					var words := (b.get_node("Words") as Control).get_global_rect()
					var dots := (b.get_node("Dots") as Control).get_global_rect()
					if i == chosen:
						words = words.merge((b.get_node("Tick") as Control).get_global_rect())
					var off := words.get_center().x - dots.get_center().x
					check(absf(off) <= 1.0, "%s is %.1f px off, %d chosen, %s at %s" % [CHOICES[i], off, chosen,
						form[0], screen[0]])
			unmount()


## On the 1280x800 tablet a dot is at least 0.045 of the screen's height across: 36 px.
func test_a_tablets_dots_are_large() -> void:
	await _open(FORMS[1], SCREENS[2])
	await _press("Settings")
	var across: float = _seen(CHOICES[0]).get_node("Dots").get_meta("dot_px", 0.0)
	check(across >= 36.0, "dots %.1f px, want 36" % across)
