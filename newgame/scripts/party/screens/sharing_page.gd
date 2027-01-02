## "Data sharing": one card a question with "No" and "Yes", nothing picked at first. An answer is saved at once. At the
## first start the button at the foot says "Later" until every shown question has an answer, then "Done"; opened from
## Settings the page has "Back" instead, and the install id for whoever asks for their data to be deleted.
extends Control

signal done
signal later
signal back_chosen

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Focus := preload("res://scripts/party/screens/party_focus.gd")
const PageStick := preload("res://scripts/party/screens/page_stick.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")

## The address the old app uses (controller_app/lib/src/app_info.dart). A TV shows it in two lines, split here.
const ADDRESS_LINES: Array[String] = ["https://devtestman187.github.io/", "game-controller/privacy.html"]
const CRASH := "Crash"
const STATS := "Stats"
const QUESTIONS: Dictionary[String, Array] = {
	CRASH: ["Send crash reports?", "If the game breaks, it sends what went wrong and on which device. No names."],
	STATS: ["Share play stats?", "How games go, how buttons get used, and on which device. No names, no ads."],
}
## What a crash report holds about the device, word for word as in the old apps' crash words (consent_text.dart). It
## takes the whole width of its card, under the words, to stay at two lines.
const CRASH_DETAILS := "It also includes technical details about the device that help find the cause, such as memory, " \
	+ "storage, battery level, screen size, processor and kind of connection (Wi-Fi or not)."
const ADULT_WORDS := "For an adult to answer. Change it any time in Settings."
const ID_WORDS := "Controller ID"
const PICKED_MARK := "✓ "
## The install id is read out to somebody in groups of this many characters.
const ID_GROUP := 4
## Shares of the safe width and height. QUESTION, WORDS and SMALL are text sizes; SMALL keeps 14 px on a phone.
const SIDE := 0.02
const PAD := 0.025
const GAP := 0.02
const ANSWER_WIDE := 0.17
const ANSWER_HIGH := 0.62
const QUESTION_TEXT := 0.058
const WORDS_TEXT := 0.044
const SMALL_TEXT := 0.03
## The words under a question are at most this share of the safe width, so that they stay at two lines on an iPad's
## tall shape, where their share of the height alone makes them too wide.
const WORDS_OF_WIDTH := 0.027
## The floor in points, where SMALL_TEXT of the height would be under it (a phone).
const SMALL_LEAST_PT := 14.0
## The crash card's share of the two cards' height: it holds three texts, the other card two.
const CRASH_SHARE := 0.59

## Whether this build can send crash reports, and play stats; whoever wires the sending replaces them.
static var can_crash: Callable = func() -> bool: return false
static var can_stats: Callable = func() -> bool: return true
## What opens the privacy page; tests replace it, so none opens a browser.
static var open_url: Callable = func(url: String) -> void: OS.shell_open(url)

var _tv := false
var _from_settings := false
var _file := SharingFile.new()
var _area := Rect2()
## Its own, as the page stands over the title; it takes the presses meant for what is under it.
var _paper := Parts.paper()
var _title := Style.label("Data sharing", Style.title_font(), 16)
var _privacy := Parts.button("Privacy", "Privacy")
var _back := Parts.button("Back", "Back")
var _later := Parts.button("Later", "Later")
var _done := Parts.main_button("Done", "Done")
var _adult := _text("Adult", ADULT_WORDS)
var _id := _text("ControllerId", "")
var _address := _text("Address", "\n".join(ADDRESS_LINES))
## The shown questions' keys, cards, texts and answers, in the same order.
var _keys: Array[String] = []
var _cards: Array[Panel] = []
var _heads: Array[Label] = []
var _bodies: Array[Label] = []
## The crash card's line under its words; none in a build that sends no crash reports.
var _details: Label
var _answers: Array[Array] = []


## Whether there is anything to ask here: no page and no button otherwise.
static func offered() -> bool:
	return can_crash.call() or can_stats.call()


## Whether a question that would be shown has no answer yet.
static func needed() -> bool:
	var file := SharingFile.new()
	return (can_crash.call() and file.crash() == "") or (can_stats.call() and file.stats() == "")


func _init(from_settings := false, tv := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_from_settings = from_settings
	_tv = tv
	_paper.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_paper)
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	_privacy.pressed.connect(_show_privacy)
	add_child(_privacy)
	if can_crash.call():
		_add_card(CRASH)
	if can_stats.call():
		_add_card(STATS)
	_back.pressed.connect(back_chosen.emit)
	_later.pressed.connect(later.emit)
	_done.pressed.connect(done.emit)
	for node: Control in [_back, _later, _done, _adult, _id, _address]:
		add_child(node)
	_address.visible = false
	_id.visible = from_settings
	_adult.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	PageStick.new(self)


## Once, in the tree and laid out. The focus starts on the button at the foot, or on "Back".
func show_page() -> void:
	if _from_settings:
		_id.text = "%s\n%s" % [ID_WORDS, _in_groups(_file.install())]
	_refresh()
	_link_focus()
	_foot_button().grab_focus()


func lay_out(area: Rect2) -> void:
	_area = area
	# To the screen's edges, past the safe area.
	if is_inside_tree():
		_paper.size = get_viewport_rect().size
	var corner := Parts.corner_rect(area)
	Parts.place(_back, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)
	Parts.place(_privacy, corner, Parts.CORNER_TEXT, area)
	Parts.place_title(_title, area, corner)
	var left_end := Parts.left_corner_rect(area).end.x
	_place_text(_address, Rect2(left_end, corner.position.y, corner.position.x - left_end, corner.size.y))
	var foot := Parts.main_rect(area)
	Parts.place(_later, foot, Parts.MAIN_TEXT, area)
	Parts.place(_done, foot, Parts.MAIN_TEXT, area)
	# Half the cards' side room: the line for adults needs the width to stay at two lines on a tablet.
	var side := area.size.x * SIDE / 2.0
	var wide := (area.size.x if _from_settings else foot.position.x - area.position.x) / (2.0 if _from_settings else 1.0)
	_place_text(_adult, Rect2(area.position.x + side, foot.position.y, wide - side * 2.0, foot.size.y))
	_place_text(_id, Rect2(area.position.x + wide + side, foot.position.y, wide - side * 2.0, foot.size.y))
	_lay_out_cards(corner.end.y + area.size.y * GAP, foot.position.y - area.size.y * GAP)
	_refresh()


static func _text(node_name: String, words: String) -> Label:
	var l := Style.label(words, Style.title_font(), 16)
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _in_groups(id: String) -> String:
	var groups := PackedStringArray()
	for from in range(0, id.length(), ID_GROUP):
		groups.append(id.substr(from, ID_GROUP))
	return " ".join(groups)


func _add_card(key: String) -> void:
	var card := Panel.new()
	card.name = key + "_card"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var head := _text(key + "_question", str(QUESTIONS[key][0]))
	var body := _text(key + "_words", str(QUESTIONS[key][1]))
	for l: Label in [head, body]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_child(l)
	if key == CRASH:
		_details = _text(key + "_details", CRASH_DETAILS)
		_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_child(_details)
	var pair: Array[Button] = []
	for yes: bool in [false, true]:
		var b := Parts.button("%s_%s" % [key, "yes" if yes else "no"], "Yes" if yes else "No")
		b.pressed.connect(_answer.bind(key, yes))
		card.add_child(b)
		pair.append(b)
	_keys.append(key)
	_cards.append(card)
	_heads.append(head)
	_bodies.append(body)
	_answers.append(pair)


func _answer(key: String, yes: bool) -> void:
	var error := _file.answer_crash(yes) if key == CRASH else _file.answer_stats(yes)
	if error != OK:
		push_error("cannot save the data sharing answer: " + error_string(error))
	var had_focus := _later.has_focus()
	_refresh()
	_link_focus()
	if had_focus and _done.visible:
		_done.grab_focus()


func _saved(key: String) -> String:
	return _file.crash() if key == CRASH else _file.stats()


func _foot_button() -> Button:
	if _from_settings:
		return _back
	return _done if _done.visible else _later


func _refresh() -> void:
	var open := false
	for i in _keys.size():
		var saved := _saved(_keys[i])
		open = open or saved == ""
		for c in 2:
			var b: Button = _answers[i][c]
			var chosen := saved == (SharingFile.YES if c == 1 else SharingFile.NO)
			b.text = (PICKED_MARK if chosen else "") + ("Yes" if c == 1 else "No")
			if _area.has_area():
				Parts.mark(b, chosen, _area.size.y)
	_back.visible = _from_settings
	_later.visible = not _from_settings and open
	_done.visible = not _from_settings and not open


func _show_privacy() -> void:
	if not _tv:
		open_url.call("".join(ADDRESS_LINES))
		return
	# The address takes the title's place: nowhere else is it wide enough for two lines.
	_address.visible = not _address.visible
	_title.visible = not _address.visible


## The text is its share of the height, but not under its floor in points; where that takes more than two lines it gets
## smaller, down to the floor.
func _place_text(l: Label, rect: Rect2, share := SMALL_TEXT) -> void:
	var least := ceili(SMALL_LEAST_PT * Parts.Limits.MIN_TOUCH_PX / Parts.Limits.MIN_TOUCH_PT)
	var px := maxi(int(_area.size.y * share), least)
	l.position = rect.position
	l.add_theme_font_size_override("font_size", px)
	# A wrapping label keeps the height its old width asked for until its lines are counted at the new one.
	l.size = Vector2(rect.size.x, 0.0)
	while l.get_line_count() > 2 and px > least:
		px -= 1
		l.add_theme_font_size_override("font_size", px)
	l.update_minimum_size()
	l.size = rect.size


func _lay_out_cards(top: float, bottom: float) -> void:
	var high := _area.size.y
	var gap := high * GAP
	var y := top
	for i in _cards.size():
		# As high as with two questions, also where one stands alone.
		var share := CRASH_SHARE if _keys[i] == CRASH else 1.0 - CRASH_SHARE
		var size := Vector2(_area.size.x * (1.0 - SIDE * 2.0), (bottom - top - gap) * share)
		_cards[i].position = Vector2(_area.position.x + _area.size.x * SIDE, y)
		_cards[i].size = size
		_cards[i].add_theme_stylebox_override("panel",
			Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
		var pad := _area.size.x * PAD
		var answer := Vector2(_area.size.x * ANSWER_WIDE, 0.0)
		var wide := size.x - pad * 4.0 - answer.x * 2.0
		# The height beside which the answers stand: the card, or what is over the details line.
		var over := Vector2(0.0, size.y)
		if _keys[i] == CRASH:
			over = _stack_crash(i, size, Vector2(pad, wide))
		else:
			_place_text(_heads[i], Rect2(pad, 0.0, wide, size.y * 0.36), QUESTION_TEXT)
			_place_text(_bodies[i], Rect2(pad, size.y * 0.36, wide, size.y * 0.62), _words_text())
		answer.y = maxf(over.y * ANSWER_HIGH, Parts.Limits.MIN_TOUCH_PX)
		for c in 2:
			var at := Vector2(size.x - pad - answer.x * (2 - c) - pad * (1 - c), over.x + (over.y - answer.y) / 2.0)
			var b: Button = _answers[i][c]
			Parts.place(b, Rect2(at, answer), Parts.CORNER_TEXT, _area)
		y += size.y + gap


func _words_text() -> float:
	return minf(WORDS_TEXT, _area.size.x * WORDS_OF_WIDTH / _area.size.y)


## The crash card's three texts under each other, as high as their lines, the room left over spread between them.
## `inner` is the side room and the width beside the answers. Returns the top and height of question and words.
func _stack_crash(i: int, size: Vector2, inner: Vector2) -> Vector2:
	var labels: Array[Label] = [_heads[i], _bodies[i], _details]
	var widths: Array[float] = [inner.y, inner.y, size.x - inner.x * 2.0]
	var shares: Array[float] = [QUESTION_TEXT, _words_text(), _words_text()]
	var highs: Array[float] = []
	var free := size.y
	for n in labels.size():
		_place_text(labels[n], Rect2(inner.x, 0.0, widths[n], 0.0), shares[n])
		highs.append(labels[n].get_minimum_size().y)
		free -= highs[n]
	var between := maxf(free / (labels.size() + 1), 0.0)
	var y := between
	for n in labels.size():
		labels[n].position = Vector2(inner.x, y)
		labels[n].size = Vector2(widths[n], highs[n])
		y += highs[n] + between
	return Vector2(between, highs[0] + between + highs[1])


## The top line, one line a question, the button at the foot: left and right stop at a line's ends, up and down keep
## to the side, Tab goes through them all.
func _link_focus() -> void:
	var top: Array[Button] = [_privacy]
	if _from_settings:
		top.push_front(_back)
	var lines: Array[Array] = [top]
	lines.append_array(_answers)
	if not _from_settings:
		lines.append([_foot_button()])
	var all: Array[Control] = []
	for r in lines.size():
		for c in lines[r].size():
			var b: Button = lines[r][c]
			var over: Array = lines[maxi(r - 1, 0)]
			var under: Array = lines[mini(r + 1, lines.size() - 1)]
			var left: Button = lines[r][maxi(c - 1, 0)]
			var right: Button = lines[r][mini(c + 1, lines[r].size() - 1)]
			var up: Button = b if r == 0 else over[mini(c, over.size() - 1)]
			var down: Button = b if r == lines.size() - 1 else under[mini(c, under.size() - 1)]
			Focus.neighbors(b, left, up, right, down)
			all.append(b)
	Focus.ring(all)
