## The Join page while it finds hosts: looking, one game, a short list to pick from, or none. Told what to show,
## it signals what the player wants and knows nothing of finders or sockets. Everything sits in the upper part, where
## a phone's keyboard does not cover the code field.
extends Control

const FoundHost := preload("res://scripts/join/found_host.gd")
const FinderWords := preload("res://scripts/join/finder_words.gd")
const HostChoice := preload("res://scripts/join/host_choice.gd")
const JoinForm := preload("res://scripts/join/join_form.gd")
const Codec := preload("res://scripts/join/codec.gd")
const FreshRule := preload("res://scripts/join/fresh_rule.gd")
const Style := preload("res://scripts/style.gd")

enum Page { SEARCHING, ONE, SEVERAL, NONE }

## The most a phone screen holds readably. Of more, the first heard are listed; "Type it" reaches the others.
const MOST_LISTED := 4
## The kinds a host calls itself. The name is another device's text, so nothing else of it is shown.
const KINDS: Array[String] = FinderWords.KINDS
## [top of each row, height of a row, font size], as shares of the area's height.
const ROW_TOPS: Array[float] = [0.03, 0.18, 0.34, 0.50]
const ROW_SHARE := 0.13
const FONT_SHARE := 0.07
## [left, width], as shares of the area's width.
## Caption and field make one block, from 0.14 to 0.86, so it stands in the middle like the lines above it.
const CAPTION_SPAN := Vector2(0.14, 0.24)
const FIELD_SPAN := Vector2(0.41, 0.45)
const MIDDLE_SPAN := Vector2(0.25, 0.5)
const LIST_SPANS: Array[Vector2] = [Vector2(0.08, 0.4), Vector2(0.52, 0.4)]

signal join_pressed(host: FoundHost, code: String)
signal type_pressed
signal again_pressed
signal host_picked(host: FoundHost)

var line := Style.label("", Style.number_font(), 16)
var code_caption := Style.label("Code", Style.number_font(), 16)
var code := JoinForm.new_field("CodeField", LineEdit.KEYBOARD_TYPE_NUMBER)
var join_button := Style.button("Join")
var message := Style.label("", Style.number_font(), 16)
var type_button := Style.button("Type it")
var again_button := Style.button("Try again")
var host_buttons: Array[Button] = []
## The control under the view (the scene's Back), for a remote.
var below: Control
## How often a choice was drawn, so a test can tell that none is in a picture that changed nothing.
var drawn := 0

## What is_news() was last asked with, and the claim there was then.
var _made_of := Vector2i(-1, -1)
var _claimed := ""
var _page := Page.SEARCHING
var _area := Rect2()
## The host of the one-host page, and the hosts of the list.
var _host: FoundHost
var _listed: Array[FoundHost] = []
## The player chose _host from the list.
var _picked := false
## The address the typed code is meant for.
var _code_address := ""
## When a press counts on each entry of the list: not as its game has just come under the finger.
var _fresh: Array[FreshRule] = []
## The entries whose press, as it goes down now, is to do nothing.
var _dead: Array[bool] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.name = "Found"
	code_caption.name = "CodeCaption"
	join_button.name = "JoinNow"
	message.name = "Message"
	type_button.name = "TypeIt"
	again_button.name = "TryAgain"
	code.max_length = Codec.CODE_DIGITS
	for label: Label in [line, message]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in MOST_LISTED:
		var button := Style.button("")
		button.name = "Host%d" % (i + 1)
		button.button_down.connect(_on_entry_down.bind(i))
		button.pressed.connect(_on_entry_pressed.bind(i))
		var rule := FreshRule.new()
		rule.see(button)
		_fresh.append(rule)
		_dead.append(false)
		host_buttons.append(button)
		add_child(button)
	for node: Control in [line, code_caption, code, join_button, message, type_button, again_button]:
		add_child(node)
	join_button.pressed.connect(_on_join)
	code.text_submitted.connect(func(_text: String) -> void: _on_join())
	code.gui_input.connect(JoinForm.leave_on_up_or_down.bind(code))
	type_button.pressed.connect(type_pressed.emit)
	again_button.pressed.connect(again_pressed.emit)
	_set_page(Page.SEARCHING)


## Lets the entries' waits run; the page that holds the view calls it with each picture's time.
func pass_list_time(delta_s: float) -> void:
	for rule in _fresh:
		rule.step(delta_s)


func show_searching() -> void:
	_set_page(Page.SEARCHING)


## Asked in every picture: whether a choice from these hosts may show something else than the last one that was asked
## for did. Only the hosts (`revision`), whether the search goes on and the player's claim make the page.
func is_news(revision: int, searching: bool) -> bool:
	var claimed := claimed_address()
	var made_of := Vector2i(revision, int(searching))
	if _page != Page.SEARCHING and made_of == _made_of and claimed == _claimed:
		return false
	_made_of = made_of
	_claimed = claimed
	return true


## A host the player picked, or started typing a code for, stays on screen while it is still listed.
func show_choice(choice: HostChoice) -> void:
	drawn += 1
	match choice.kind:
		HostChoice.Kind.ONE:
			_show_one(choice.host)
		HostChoice.Kind.SEVERAL, HostChoice.Kind.TOO_MANY when not choice.hosts.is_empty():
			var held := _held(choice.hosts)
			if held != null:
				_show_one(held)
			else:
				_show_list(choice.hosts.slice(0, MOST_LISTED))
		_:
			_set_page(Page.NONE)


## The address of the host on the one-host page when the player picked it or typed a code for it, else "".
func claimed_address() -> String:
	return _host.address if _page == Page.ONE and (_picked or code.text != "") else ""


## Empties the code box for a new try. The player keeps their claim on the host the code was typed for.
func clear_code() -> void:
	if _page == Page.ONE and code.text != "":
		_picked = true
	code.text = ""


## Puts the focus on the page's obvious control. Call it once `below` is set.
func focus_first() -> void:
	_link()
	_focus_obvious()


func lay_out(area: Rect2) -> void:
	_area = area
	var font_px := int(area.size.y * FONT_SHARE)
	for node: Control in [line, code_caption, code, join_button, message, type_button, again_button] + host_buttons:
		node.add_theme_font_size_override("font_size", font_px)
	for label: Label in [line, code_caption]:
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(line, Vector2(0, 1), 0)
	_place(code_caption, CAPTION_SPAN, 1)
	_place(code, FIELD_SPAN, 1)
	_place(join_button, FIELD_SPAN, 2)
	_place(message, Vector2(0, 1), 3)
	_place(again_button, MIDDLE_SPAN, 1)
	for i in host_buttons.size():
		@warning_ignore("integer_division")
		_place(host_buttons[i], LIST_SPANS[i % 2], 1 + i / 2)
	_place_type_button()


func _place(node: Control, span: Vector2, row: int) -> void:
	node.position = _area.position + Vector2(_area.size.x * span.x, _area.size.y * ROW_TOPS[row])
	node.size = Vector2(_area.size.x * span.y, maxf(_area.size.y * ROW_SHARE, JoinForm.MIN_TOUCH_PX))


## The one button that is on every page, so its place depends on what else is there.
func _place_type_button() -> void:
	match _page:
		Page.ONE:
			_place(type_button, CAPTION_SPAN, 2)
		Page.SEVERAL:
			_place(type_button, MIDDLE_SPAN, 3)
		_:
			_place(type_button, MIDDLE_SPAN, 2)


## The focus moves only when the page changes, so an update leaves the player where they are.
func _set_page(page: Page) -> void:
	var changed := page != _page
	_page = page
	if page != Page.ONE:
		_picked = false
	if page == Page.SEARCHING:
		line.text = "Looking..."
	elif page == Page.NONE:
		line.text = "No game found"
	for node: Control in [code_caption, code, join_button, message]:
		node.visible = page == Page.ONE
	again_button.visible = page == Page.NONE
	for i in host_buttons.size():
		host_buttons[i].visible = page == Page.SEVERAL and i < _listed.size()
	_place_type_button()
	_link()
	if changed:
		_focus_obvious()


func _show_one(host: FoundHost) -> void:
	if host.address != _code_address:
		_code_address = host.address
		# Another address is shown: the player's pick and typed code were for the host before.
		_picked = false
		code.text = ""
		message.text = ""
	_host = host
	line.text = "Found " + _title(host)
	_set_page(Page.ONE)


func _show_list(hosts: Array[FoundHost]) -> void:
	var before := _addresses() if _page == Page.SEVERAL else PackedStringArray()
	var focused := ""
	for i in before.size():
		if host_buttons[i].has_focus():
			focused = before[i]
	_listed = hosts.duplicate()
	for i in _listed.size():
		host_buttons[i].text = _title(_listed[i])
	line.text = "Pick one"
	var now := _addresses()
	for i in now.size():
		if i >= before.size() or before[i] != now[i]:
			_renew(i)
	_set_page(Page.SEVERAL)
	if focused == "":
		return
	# The same device keeps the focus, wherever it now is in the list. One that has left hands it to the first entry,
	# which is then new under an OK meant for the one that left.
	var at := now.find(focused)
	if at < 0:
		_renew(0)
	host_buttons[maxi(at, 0)].grab_focus()


func _addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for host in _listed:
		out.append(host.address)
	return out


func _renew(index: int) -> void:
	_fresh[index].renew()
	# A finger or OK already down was meant for what stood here before.
	if host_buttons[index].is_pressed():
		_dead[index] = true


## The host on the one-host page, as now listed, when the player has a claim on it; else null.
func _held(hosts: Array[FoundHost]) -> FoundHost:
	var claimed := claimed_address()
	for host in hosts:
		if host.address == claimed:
			return host
	return null


## The kind of device and the join number, which is the last part of its address.
func _title(host: FoundHost) -> String:
	var kind := host.name if KINDS.has(host.name) else "Game"
	return "%s %s" % [kind, host.address.get_slice(".", 3)]


## A press is judged as it goes down, like the pages' presses (fresh_rule.gd).
func _on_entry_down(index: int) -> void:
	_dead[index] = _fresh[index].press()


func _on_entry_pressed(index: int) -> void:
	if not _dead[index]:
		_pick(index)


func _pick(index: int) -> void:
	var host := _listed[index]
	_show_one(host)
	_picked = true
	host_picked.emit(host)


func _on_join() -> void:
	var typed := JoinForm.code_in(code.text)
	if typed == "":
		message.text = "Type the 4 numbers."
		return
	message.text = ""
	join_pressed.emit(_host, typed)


func _focus_obvious() -> void:
	if not is_visible_in_tree():
		return
	match _page:
		Page.SEARCHING:
			type_button.grab_focus()
		Page.ONE:
			code.grab_focus()
		Page.SEVERAL:
			host_buttons[0].grab_focus()
		Page.NONE:
			again_button.grab_focus()


## The page's controls as the rows a remote moves through.
func _rows() -> Array[Array]:
	match _page:
		Page.ONE:
			return [[code], [type_button, join_button]]
		Page.NONE:
			return [[again_button], [type_button]]
		Page.SEVERAL:
			var rows: Array[Array] = []
			for i in range(0, _listed.size(), 2):
				rows.append(host_buttons.slice(i, mini(i + 2, _listed.size())))
			rows.append([type_button])
			return rows
		_:
			return [[type_button]]


## Ties the remote's four ways to the rows. An edge points at itself, so the focus never wanders off.
func _link() -> void:
	if not is_inside_tree():
		return
	var rows := _rows()
	for r in rows.size():
		for c in rows[r].size():
			var node: Control = rows[r][c]
			var up: Control = node if r == 0 else rows[r - 1][mini(c, rows[r - 1].size() - 1)]
			var down: Control = below if below != null else node
			if r + 1 < rows.size():
				down = rows[r + 1][mini(c, rows[r + 1].size() - 1)]
			node.focus_neighbor_top = node.get_path_to(up)
			node.focus_neighbor_bottom = node.get_path_to(down)
			var left: Control = rows[r][maxi(c - 1, 0)]
			var right: Control = rows[r][mini(c + 1, rows[r].size() - 1)]
			node.focus_neighbor_left = node.get_path_to(left)
			node.focus_neighbor_right = node.get_path_to(right)
	var last: Control = rows[-1][-1]
	# Down from the code goes to Join, not to the way out of it.
	if _page == Page.ONE:
		code.focus_neighbor_bottom = code.get_path_to(join_button)
	if below != null:
		below.focus_neighbor_top = below.get_path_to(last)
