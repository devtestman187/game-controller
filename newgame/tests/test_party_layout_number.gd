## The join number on the lobby's card, for a phone that finds no big screen: its words, its place and size at four
## screens, an address that comes, changes or goes, and a phone that gets in by it. All addresses are made up.
extends "res://tests/party_lobby_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const JoinPage := preload("res://scripts/join/join_page.gd")
const Ink := preload("res://tests/count_ink.gd")

## The phone beside the lobby, in the test that joins by the number.
var _joiner: Page


func unmount() -> void:
	if _joiner != null:
		_joiner = null
		SavedJson.remove(NameFile.default_path)
	super()


func tick(delta_ms: int) -> void:
	super(delta_ms)
	if _joiner != null and _joiner.joining.phone != null:
		_joiner.joining.phone.player.picture(delta_ms)


## Without an address the card is the card as it was: its top at 0.015 and its height 0.23 of the safe height.
func _check_card_without_number(safe: Rect2, at: String) -> void:
	check(_part("JoinCard/Number") == null, "no number line " + at)
	var card := _part("JoinCard").get_global_rect()
	var top := safe.position.y + safe.size.y * 0.015
	check(absf(card.position.y - top) <= 0.5, "card top %.2f, not %.2f, %s" % [card.position.y, top, at])
	var high := safe.size.y * 0.23
	check(absf(card.size.y - high) <= 0.5, "card height %.2f, not %.2f, %s" % [card.size.y, high, at])


## Pictures of 100 ms each.
func _pictures(count: int) -> void:
	for i in count:
		host.picture(100)


func test_the_card_says_the_join_number_under_the_code() -> void:
	# 192.168.1.27: the last part is 27.
	_addresses = ["192.168.1.27"]
	await _lobby()
	eq(_text("JoinCard/Number"), "Number: 27", "the words")


func test_the_number_reads_and_fits_under_the_widest_code_at_four_screens() -> void:
	for screen: Array in SCREENS:
		for count: int in [1, 4]:
			_addresses = ["192.168.1.254"]
			await _lobby(screen)
			for i in count:
				_seat(i + 1, LONG_NAME, true)
			# The host's code is random; the widest one stands in for it, with the pictures stopped.
			(_part("JoinCard/Code") as Label).text = "8888"
			await settle()
			var size: Vector2i = screen[0]
			var at := "%d players at %s" % [count, size]
			var r: Dictionary = Readability.check(lobby.get_parent(), Vector2(size))
			eq(r.faults, [] as Array[String], "readability " + at)
			# Four texts on the card, two buttons and one name a player.
			eq(r.seen, 6 + count, "texts seen " + at)
			_check_boxes(screen[1], at)
			_check_number_is_small_and_under(at)
			unmount()


func _check_number_is_small_and_under(at: String) -> void:
	var number := _part("JoinCard/Number") as Label
	if number == null:
		check(false, "no number " + at)
		return
	var digits := _part("JoinCard/Code") as Label
	check(number.get_theme_font_size("font_size") * 3 <= digits.get_theme_font_size("font_size"),
			"the number is small print " + at)
	check(number.get_global_rect().position.y >= digits.get_global_rect().end.y - 0.5,
			"the number is under the code " + at)


## The other lines keep a room to the card's edge: the words stand that far from its left side. The number's digits sit
## on its baseline (no letter of it hangs below), and keep at least that much to the card's lower edge.
func test_the_number_keeps_as_much_room_below_as_the_words_keep_at_the_side() -> void:
	var screens: Array = SCREENS.duplicate()
	screens.append([Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)])
	for screen: Array in screens:
		_addresses = ["192.168.1.103"]
		await _lobby(screen)
		var at := str(screen[0])
		var number := _part("JoinCard/Number") as Label
		var card := _part("JoinCard").get_global_rect()
		var side := minf(_part("JoinCard/Join").get_global_rect().position.x,
				_part("JoinCard/Type").get_global_rect().position.x) - card.position.x
		var ascent := number.get_theme_font("font").get_ascent(number.get_theme_font_size("font_size"))
		var under := card.end.y - (number.get_global_rect().position.y + ascent)
		check(under >= side - 1.0, "%.1f under the number, %.1f beside the words, %s" % [under, side, at])
		# Apart from the row of players, and on the screen.
		check(card.position.y >= 0.0, "card off the top: %s %s" % [card, at])
		check(card.end.y < _part("Row/Place0").get_global_rect().position.y, "card on the row: %s %s" % [card, at])
		unmount()


## What the eye sees: the number's ink stands as far under the digits' ink as it stands above the card's frame. The
## two may differ by half a percent of the safe height (2 px at least) for the pixels' rounding, and neither is less
## than 1.5 percent of it, so that neither is a mere touch.
func test_the_number_stands_in_the_middle_of_the_room_under_the_digits() -> void:
	var screens: Array = SCREENS.duplicate()
	screens.append([Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)])
	for screen: Array in screens:
		_addresses = ["192.168.1.254"]
		await _lobby(screen)
		var digits := _part("JoinCard/Code") as Label
		digits.text = "8888"
		await settle()
		var high: float = screen[1].size.y
		var card := _part("JoinCard")
		var frame := (card.get_theme_stylebox("panel") as StyleBoxFlat).border_width_bottom
		var number_ink := Ink.box(_part("JoinCard/Number") as Label)
		var above := number_ink.position.y - Ink.box(digits).end.y
		var under := card.get_global_rect().end.y - frame - number_ink.end.y
		var at := "%.1f above and %.1f under the number at %s" % [above, under, screen[0]]
		check(absf(above - under) <= maxf(2.0, high * 0.005), at)
		check(minf(above, under) >= high * 0.015, at)
		unmount()


## The digits stay in the title font's bold weight, 600, however the card sizes their line.
func test_the_code_keeps_its_bold_digits_with_the_number_under_them() -> void:
	_addresses = ["192.168.1.103"]
	await _lobby()
	var font := (_part("JoinCard/Code") as Label).get_theme_font("font") as FontVariation
	eq(font.variation_opentype.values(), [600], "the code's weight")


func test_without_an_address_the_card_is_as_before() -> void:
	for screen: Array in SCREENS:
		await _lobby(screen)
		_check_card_without_number(screen[1], str(screen[0]))
		unmount()


func test_an_address_that_comes_late_shows_within_5_s_without_asking_every_picture() -> void:
	await _lobby()
	_check_card_without_number(SCREENS[1][1], "before Wi-Fi")
	_addresses = ["192.168.1.27"]
	# 50 pictures of 100 ms are 5 s: one ask at the start and one more.
	_pictures(50)
	eq(_text("JoinCard/Number"), "Number: 27", "shown after 5 s")
	eq(_asked, 2, "asks in 5 s")


func test_a_changed_address_changes_the_number_and_a_lost_one_takes_the_line_away() -> void:
	_addresses = ["10.0.0.27"]
	await _lobby()
	eq(_text("JoinCard/Number"), "Number: 27", "first")
	_addresses = ["10.0.0.143"]
	_pictures(50)
	eq(_text("JoinCard/Number"), "Number: 143", "changed")
	_addresses = []
	_pictures(50)
	await settle()
	_check_card_without_number(SCREENS[1][1], "Wi-Fi gone")


## A press and release on the button, as a finger does it.
func _tap(button: Control) -> void:
	if button == null:
		check(false, "no button to tap")
		return
	past_fresh(button)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = button.get_global_rect().get_center()
		e.global_position = e.position
		e.pressed = down
		button.get_viewport().push_input(e)
	await settle()


## The phone's node of this name that can be seen, or null.
func _on_phone(node_name: String) -> Control:
	for node: Node in _joiner.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func test_a_phone_that_finds_nothing_gets_in_by_the_number_and_the_code() -> void:
	# The lobby's device is number 1 on its network; the phone is number 2 on loopback's, so 1 is where the host is.
	_addresses = ["192.168.5.1"]
	await _lobby()
	var number := _text("JoinCard/Number").trim_prefix("Number: ")
	var code := _text("JoinCard/Code")
	NameFile.new().keep("Mia")
	JoinPage.default_interfaces = func() -> Array:
		return [{"name": "eth0", "friendly": "Ethernet", "addresses": ["127.0.0.2"]}]
	_joiner = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	_joiner.kind = Page.Kind.PHONE
	await mount(_joiner, SCREENS[1][0])
	await _tap(_on_phone("Join"))
	var phone := _joiner.joining.phone
	if phone == null:
		check(false, "no join page")
		return
	phone.player.set_process(false)
	phone.player.loopback_ok = true
	phone.player.port = server.port()
	await _tap(_on_phone("TypeIt"))
	var field := _on_phone("AddressField") as LineEdit
	var code_field := _on_phone("CodeField") as LineEdit
	if field == null or code_field == null:
		check(false, "no typing form")
		return
	field.text = number
	code_field.text = code
	await _tap(_on_phone("JoinNow"))
	check(until(func() -> bool: return phone.player.client.party() != null), "the phone is in the party")
	eq(host.party_host.party.players.size(), 1, "one player at the lobby's host")
