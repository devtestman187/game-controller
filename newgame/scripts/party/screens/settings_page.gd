## "Settings": on a phone the name, Shape Race's stick, the race's camera and tilt, "Colorblind mode" and the picture
## switches this machine offers; on a big screen "Colorblind mode" and the switches. It writes the same files as the
## trial pages, with their own code, and only when a value changes. "Sound" in the other corner leads to its own page.
## An iPhone's has "Test pages" too, quiet on the top line, away from all that a child sets here.
extends Control

signal back_chosen
signal name_chosen
signal music_chosen
signal sharing_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Focus := preload("res://scripts/party/screens/party_focus.gd")
const Row := preload("res://scripts/party/screens/more_row.gd")
const ColorRow := preload("res://scripts/party/screens/color_help_row.gd")
const ColorHelp := preload("res://scripts/party/color_help.gd")
const Graphics := preload("res://scripts/graphics.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const SliderRow := preload("res://scripts/race/race_slider.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const Knob := preload("res://scripts/shape/shape_knob.gd")
const PageStick := preload("res://scripts/party/screens/page_stick.gd")
const SharingPage := preload("res://scripts/party/screens/sharing_page.gd")

const STICK_KEY := "stick_size"
const NAME_WORDS := "Your name"
const SHARING_WORDS := "Data sharing"
## Shares of the safe area: the room under the corner button, at the foot and between cards; the sides and the gap
## between columns; the switches' height and text. Under cards the switches and the gaps are smaller, so that three
## lines of cards fit a phone with a finger's room for every button.
const TOP_GAP := 0.03
const FOOT := 0.04
const GAP := 0.025
const CARD_GAP := 0.012
const SIDE := 0.03
const COLUMN_GAP := 0.03
const SWITCH_HIGH := 0.16
const SWITCH_HIGH_UNDER_CARDS := 0.13
const SWITCH_TEXT := 0.05
## Under cards, the "Colorblind mode" line's height in card lines: more than one, so that its dots are large enough to
## point at. Less where the other cards would lose their finger's room.
const COLOR_LINES := 1.25
## The least room between a switch's words and each of its sides, as a share of its width.
const SWITCH_ROOM := 0.04
const FLOATING_WORDS := "Floating stick"
const MOTION_WORDS := "Extra smooth"
const UPSCALE_WORDS := "Sharper picture"
## A switch alone on a big screen: its share of the safe width.
const SWITCH_WIDE := 0.4
## "Test pages" between the page's name and "Sound": its gap to each as a share of the safe width, its least height for
## a finger and the most its text takes of the safe height.
const TEST_GAP := 0.025
const TEST_LEAST_PX := 56.0
const TEST_TEXT := 0.04

var _phone := false
var _graphics: Graphics
var _race: RaceFile
var _tuning: GraphicsFile
var _names: NameFile
var _title := Style.label("Settings", Style.title_font(), 16)
var _back := Parts.button("Back", "Back")
var music_button := Parts.button("Sound", "Sound")
var _floating := Parts.button("FloatingStick", "")
var _motion := Parts.button("Motion", "")
var _upscale := Parts.button("Upscale", "")
## A big screen's, with the switches; a phone's is in the name's card. Null where there is nothing to ask.
var _sharing: Button
## Null where the page does not offer it.
var _test_pages: Button
## The cards, two to a line; none on a big screen.
var _cards: Array[Row] = []
var _colors := ColorRow.new()
var _name_row: Row
var _stick_row: Row
var _camera: SliderRow
var _tilt: SliderRow
var _camera_row: Row
var _tilt_row: Row
var _stick: Knob


func _init(phone: bool, graphics: Graphics, race: RaceFile, tuning: GraphicsFile, names: NameFile) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone = phone
	_graphics = graphics
	_race = race
	_tuning = tuning
	_names = names
	_title.name = "Title"
	add_child(_title)
	_back.pressed.connect(back_chosen.emit)
	add_child(_back)
	music_button.pressed.connect(music_chosen.emit)
	add_child(music_button)
	if phone:
		_build_cards()
	_colors.picked.connect(_pick_color)
	add_child(_colors)
	_floating.pressed.connect(_switch_floating)
	_motion.pressed.connect(_switch_motion)
	_upscale.pressed.connect(_switch_upscale)
	for b: Button in [_floating, _motion, _upscale]:
		add_child(b)
	if not phone and SharingPage.offered():
		_sharing = Parts.button("DataSharing", SHARING_WORDS)
		_sharing.pressed.connect(sharing_chosen.emit)
		add_child(_sharing)
	_floating.visible = phone
	_motion.visible = graphics.offers_high()
	_upscale.visible = graphics.offers_upscale()
	PageStick.new(self)


## Back from "Data sharing".
func focus_sharing() -> void:
	(find_child("DataSharing", true, false) as Button).grab_focus()


## Before the page is laid out.
func add_test_pages() -> Button:
	_test_pages = Parts.test_pages_button()
	add_child(_test_pages)
	return _test_pages


## Once, in the tree and laid out. The first thing to change has the focus.
func show_page() -> void:
	refresh()
	_link_focus()
	if _phone:
		_name_row.buttons[0].grab_focus()
	else:
		_colors.chosen().grab_focus()


func lay_out(area: Rect2) -> void:
	var corner := Parts.corner_rect(area)
	Parts.place(_back, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)
	Parts.place(music_button, corner, Parts.CORNER_TEXT, area)
	Parts.place_title(_title, area, corner)
	if _test_pages != null:
		_lay_out_test_pages(area, corner)
	var top := corner.end.y + area.size.y * TOP_GAP
	var bottom := area.end.y - area.size.y * FOOT
	var share := SWITCH_HIGH_UNDER_CARDS if _phone else SWITCH_HIGH
	var high := maxf(area.size.y * share, Parts.Limits.MIN_TOUCH_PX)
	if _phone:
		_lay_out_switches(area, bottom - high, high)
		_lay_out_cards(area, top, bottom - high - area.size.y * CARD_GAP)
	else:
		_lay_out_big(area, top, bottom, high)


func refresh() -> void:
	var switches := {_motion: [MOTION_WORDS, _graphics.high_fps()],
		_upscale: [UPSCALE_WORDS, _graphics.upscaling()]}
	if _phone:
		var tuning := _read_tuning()
		_refresh_cards(tuning)
		switches[_floating] = [FLOATING_WORDS, tuning.floating_stick]
	for b: Button in switches:
		b.text = "%s: %s" % [switches[b][0], "On" if switches[b][1] else "Off"]
	# This device's own choice, also while a host's set counts.
	_colors.put(ColorHelp.saved())


func _build_cards() -> void:
	for row in Sliders.every():
		if row.key == "camera_view":
			_camera = row
		elif row.key == "camera_tilt_deg":
			_tilt = row
	for knob in Tuning.knobs():
		if knob.key == STICK_KEY:
			_stick = knob
	var first := PackedStringArray([""])
	if SharingPage.offered():
		first.append(SHARING_WORDS)
	_name_row = _add_card("name", NAME_WORDS, first, false)
	_name_row.picked.connect(func(index: int) -> void: (name_chosen if index == 0 else sharing_chosen).emit())
	if first.size() > 1:
		_name_row.buttons[1].name = "DataSharing"
		_name_row.fits_words = true
	_camera_row = _add_card(_camera.key, _camera.words, _camera.texts, false)
	_camera_row.picked.connect(func(index: int) -> void: _keep(Sliders.load_from(_race), _camera, index))
	_stick_row = _add_card(_stick.key, _stick.word, _stick_texts(), true)
	_stick_row.stepped.connect(_step_stick)
	_tilt_row = _add_card(_tilt.key, _tilt.words, _tilt.texts, true)
	_tilt_row.stepped.connect(func(by: int) -> void:
		var options := Sliders.load_from(_race)
		_keep(options, _tilt, _tilt.index_in(options) + by))


func _add_card(key: String, words: String, texts: PackedStringArray, with_steps: bool) -> Row:
	var row := Row.new(key, words, texts, with_steps)
	add_child(row)
	_cards.append(row)
	return row


func _stick_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for i in roundi((_stick.high - _stick.low) / _stick.step) + 1:
		out.append("%d%s" % [roundi(_stick.low + _stick.step * i), _stick.suffix])
	return out


func _read_tuning() -> Tuning:
	return Tuning.from_text(_tuning.read())


func _refresh_cards(tuning: Tuning) -> void:
	var options := Sliders.load_from(_race)
	_camera_row.put(_camera.index_in(options))
	_tilt_row.put(_tilt.index_in(options))
	_stick_row.put(roundi((tuning.shown(_stick) - _stick.low) / _stick.step))
	# A phone with no name yet shows the asking words on the button, once.
	var name := _names.saved()
	_name_row.set_words(0, name if name != "" else NAME_WORDS)
	(_name_row.find_child("name_name", false, false) as Label).visible = name != ""


func _keep(options: Options, row: SliderRow, index: int) -> void:
	var before := row.index_in(options)
	row.put(options, index)
	if row.index_in(options) != before:
		Sliders.save(options, _race)
	refresh()


func _step_stick(by: int) -> void:
	var values := _read_tuning()
	var before := values.shown(_stick)
	values.put_shown(_stick, before + _stick.step * by)
	if not is_equal_approx(values.shown(_stick), before):
		_tuning.write(values.to_text())
	refresh()


## Nothing behind this page needs a new picture: the title paints its heads each time it is shown again.
func _pick_color(set_number: int) -> void:
	var error := ColorHelp.choose(set_number)
	if error != OK:
		push_error("cannot save the Colorblind mode choice:" + error_string(error))
	refresh()


func _switch_floating() -> void:
	var values := _read_tuning()
	values.floating_stick = not values.floating_stick
	_tuning.write(values.to_text())
	refresh()


func _switch_motion() -> void:
	_graphics.set_high_fps(not _graphics.high_fps())
	_graphics.apply_rate()
	refresh()


func _switch_upscale() -> void:
	_graphics.set_upscaling(not _graphics.upscaling())
	refresh()


func _switches() -> Array[Button]:
	var out: Array[Button] = []
	for b: Button in [_floating, _motion, _upscale, _sharing]:
		if b != null and b.visible:
			out.append(b)
	return out


## In the room the top line has left, so that nothing else moves or shrinks for it; flat on the paper, as no child needs
## it.
func _lay_out_test_pages(area: Rect2, corner: Rect2) -> void:
	var gap := area.size.x * TEST_GAP
	var left := _title.position.x + _title.size.x + gap
	var size := Vector2(corner.position.x - gap - left, maxf(corner.size.y, TEST_LEAST_PX))
	Parts.place(_test_pages, Rect2(Vector2(left, corner.get_center().y - size.y / 2.0), size), TEST_TEXT, area)
	var px := mini(int(area.size.y * TEST_TEXT), Parts.name_px(_test_pages.text, size.x))
	_test_pages.add_theme_font_size_override("font_size", px)
	# The larger text may have held it wider than its room.
	_test_pages.size = size
	# The flat frame that place() has just made for its disabled state, which it never has.
	var flat := _test_pages.get_theme_stylebox("disabled")
	for state: String in ["normal", "hover", "pressed"]:
		_test_pages.add_theme_stylebox_override(state, flat)


## A big screen: the switches stand along the foot, and "Colorblind mode" in the middle of the room over them, as high
## as its pictures at their widest, or all that room.
func _lay_out_big(area: Rect2, top: float, bottom: float, high: float) -> void:
	var count := Parts.switch_rows(_switches(), _sharing, _phone).size()
	var gap := area.size.y * GAP
	var block := high * count + gap * maxi(count - 1, 0)
	_lay_out_switches(area, bottom - block, high)
	var under := bottom - block - gap if count > 0 else bottom
	var wide := area.size.x * (1.0 - SIDE * 2.0)
	var size := Vector2(wide, minf(under - top, _colors.high_for(wide, area)))
	var at := Vector2(area.position.x + area.size.x * SIDE, (top + under - size.y) / 2.0)
	_colors.lay_out(Rect2(at, size), area, false)


## A phone's switches share one line along the foot; a big screen's rows stand one under another from `top`, each centered.
func _lay_out_switches(area: Rect2, top: float, high: float) -> void:
	var gap := area.size.x * COLUMN_GAP
	var step := high + area.size.y * GAP
	var rows := Parts.switch_rows(_switches(), _sharing, _phone)
	for i in rows.size():
		var row: Array = rows[i]
		var wide := (area.size.x * (1.0 - SIDE * 2.0) - gap * (row.size() - 1)) / maxi(row.size(), 1) if _phone \
			else area.size.x * SWITCH_WIDE
		var left := area.get_center().x - (wide * row.size() + gap * (row.size() - 1)) / 2.0
		for j in row.size():
			Parts.place(row[j], Rect2(Vector2(left + (wide + gap) * j, top + step * i), Vector2(wide, high)), SWITCH_TEXT, area)
	_fit_switches(_switches(), int(area.size.y * SWITCH_TEXT))


## One text size for all the switches: the largest, up to px, that leaves every one its room in its longer state.
func _fit_switches(shown: Array[Button], px: int) -> void:
	for b in shown:
		var longest: String = b.text if b == _sharing else \
			{_floating: FLOATING_WORDS, _motion: MOTION_WORDS, _upscale: UPSCALE_WORDS}[b] + ": Off"
		var font := b.get_theme_font("font")
		while px > 1 and font.get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x \
				> b.size.x * (1.0 - SWITCH_ROOM * 2.0):
			px -= 1
	for b in shown:
		b.add_theme_font_size_override("font_size", px)


func _lay_out_cards(area: Rect2, top: float, bottom: float) -> void:
	var between := area.size.x * COLUMN_GAP
	var gap := area.size.y * CARD_GAP
	# The last line is "Colorblind mode", as wide as two cards.
	var lines := ceili(_cards.size() / 2.0) + 1
	var space := bottom - top - gap * (lines - 1)
	var high := maxf(space / (lines - 1 + COLOR_LINES), minf(space / lines, Row.least_high(area)))
	var size := Vector2((area.size.x * (1.0 - SIDE * 2.0) - between) / 2.0, high)
	var left := area.position.x + area.size.x * SIDE
	for i in _cards.size():
		var at := Vector2(left + (size.x + between) * (i % 2), top + (size.y + gap) * floorf(i / 2.0))
		_cards[i].lay_out(Rect2(at, size), area)
	var last := Rect2(left, top + (size.y + gap) * (lines - 1), size.x * 2.0 + between, space - high * (lines - 1))
	_colors.lay_out(last, area, true)


## The buttons line by line, top to bottom.
func _lines() -> Array[Array]:
	var out: Array[Array] = [[_back, music_button]]
	for i in range(0, _cards.size(), 2):
		out.append(_cards[i].buttons + _cards[i + 1].buttons)
	out.append(_colors.buttons)
	out.append_array(Parts.switch_rows(_switches(), _sharing, _phone))
	return out


## Up into the corners is always Back, as a child knows it; "Sound" is one press right of it. Tab goes through them all.
func _link_focus() -> void:
	var lines := _lines()
	var all := Focus.lines(lines, _back)
	if _test_pages != null:
		# Right of Back stays "Sound": the way here is one step back from there, and Tab's last.
		Focus.neighbors(_test_pages, _back, _test_pages, music_button, Focus.nearest(_test_pages, lines[1]))
		music_button.focus_neighbor_left = music_button.get_path_to(_test_pages)
		all.append(_test_pages)
	Focus.ring(all)
