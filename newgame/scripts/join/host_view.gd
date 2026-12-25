## Draws the Host page: the code, the join number beside it, the address to type and the 8 seats, or why there is no
## hosting. Sizes and places are shares of the safe area's height, so they hold the readability floors on a phone and
## a TV alike.
extends Control

const Codec := preload("res://scripts/join/codec.gd")
const Style := preload("res://scripts/style.gd")
const LocalAddress := preload("res://scripts/join/local_address.gd")

const TAKEN_COLOR := Style.INK
const FREE_COLOR := Style.CARD
## [top, font size] of each line, as shares of the height.
const TITLE_SHARE := Vector2(0.02, 0.07)
## The caption and code start low enough to leave the top left corner to the "Laps" row.
const CAPTION_SHARE := Vector2(0.125, 0.05)
const CODE_SHARE := Vector2(0.2, 0.2)
## The title keeps to the middle, between the corners.
const TITLE_SPAN := Vector2(0.3, 0.4)
## [left, width] of the code's half and the join number's half, as shares of the width. Without a number the code has
## the whole width.
const CODE_SPAN := Vector2(0.1, 0.4)
const NUMBER_SPAN := Vector2(0.5, 0.4)
const WHOLE_SPAN := Vector2(0, 1)
const ADDRESS_SHARE := Vector2(0.45, 0.07)
const COUNT_SHARE := Vector2(0.755, 0.05)
const PROBLEM_SHARE := Vector2(0.35, 0.07)
const SEAT_TOP_SHARE := 0.57
const SEAT_SIDE_SHARE := 0.12
const SEAT_FONT_SHARE := 0.06
## A seat's skipped/dropped numbers, between the seats and the count; each is as wide as a seat and its gap.
const LINK_SHARE := Vector2(0.695, 0.04)
## Longer numbers would run into the next seat's: from 1000 up only the thousands are shown, and no more than 99 of
## them. The link lines have the exact numbers.
const THOUSAND := 1000
const MAX_THOUSANDS := 99
const COUNT_NOTE := ". Below: skipped/dropped"
## What a player reads when hosting cannot start, here and in the party.
const CANT_HOST := "Can't host now.\nClose the other game."
## A seat is at most this share of the width, and the gap between two is this share of a seat.
const SEAT_WIDTH_SHARE := 0.1
const SEAT_GAP_SHARE := 0.4

var _title := _line("Title", "Host", Style.title_font())
var _caption := _line("Caption", "Code", Style.number_font())
var _code := _line("Code", "", Style.title_font())
var _number_caption := _line("NumberCaption", "Number", Style.number_font())
var _number := _line("JoinNumber", "", Style.title_font())
var _address := _line("Address", "", Style.number_font())
var _count := _line("Count", "", Style.number_font())
var _problem := _line("Problem", CANT_HOST, Style.number_font())
var _seats: Array[ColorRect] = []
var _links: Array[Label] = []
var _area := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_problem.visible = false
	_number_caption.visible = false
	_number.visible = false
	for seat in range(1, Codec.SEATS + 1):
		var box := ColorRect.new()
		box.name = "Seat%d" % seat
		var number := Style.label(str(seat), Style.title_font(), 16)
		number.name = "Number"
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(number)
		add_child(box)
		_seats.append(box)
		var link := _line("Link%d" % seat, "", Style.number_font())
		link.visible = false
		_links.append(link)
	show_seats([])


func lay_out(area: Rect2) -> void:
	_area = area
	_place(_title, TITLE_SHARE, TITLE_SPAN)
	var lines: Dictionary[Label, Vector2] = {_address: ADDRESS_SHARE, _count: COUNT_SHARE, _problem: PROBLEM_SHARE}
	for line: Label in lines:
		_place(line, lines[line], WHOLE_SPAN)
	_lay_out_code()
	_lay_out_seats(area)


## Shows the address and, beside the code, its join number.
func show_address(address: String) -> void:
	_address.text = "Address: " + address if address != "" else "No Wi-Fi address"
	_number.text = LocalAddress.join_number(address)
	_number_caption.visible = address != ""
	_number.visible = address != ""
	_lay_out_code()


func show_code(code: String) -> void:
	_code.text = code


## Called in every picture, so only what differs from what is shown is set: a theme override redraws even when it is
## the same, and so does a count set without its note and then with it.
func show_seats(taken: Array[int]) -> void:
	for i in _seats.size():
		var full := taken.has(i + 1)
		var color := TAKEN_COLOR if full else FREE_COLOR
		var number := _seats[i].get_child(0) as Label
		if _seats[i].color == color and number.has_theme_color_override("font_color"):
			continue
		_seats[i].color = color
		number.add_theme_color_override("font_color", Style.PAPER if full else Style.INK)
	var count := "%d of %d players" % [taken.size(), Codec.SEATS]
	if _links.any(func(link: Label) -> bool: return link.visible):
		count += COUNT_NOTE
	_count.text = count


## A seat's numbers appear once there is something to show.
func show_link(seat: int, skipped: int, dropped: int) -> void:
	if skipped == 0 and dropped == 0:
		return
	var link := _links[seat - 1]
	link.text = "%s/%s" % [_short(skipped), _short(dropped)]
	link.visible = true
	if not _count.text.ends_with(COUNT_NOTE):
		_count.text += COUNT_NOTE


static func _short(count: int) -> String:
	if count < THOUSAND:
		return str(count)
	@warning_ignore("integer_division")
	var thousands := count / THOUSAND
	return "%dk" % mini(thousands, MAX_THOUSANDS)


## Hosting did not start: the message takes the place of everything a player would join with.
func show_problem() -> void:
	_problem.visible = true
	for node: Control in [_caption, _code, _number_caption, _number, _address, _count] + _seats + _links:
		node.visible = false


func _line(node_name: String, text: String, font: Font) -> Label:
	var line := Style.label(text, font, 16)
	line.name = node_name
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(line)
	return line


## share: [top, font size] of the height; span: [left, width] of the width.
func _place(line: Label, share: Vector2, span: Vector2) -> void:
	line.add_theme_font_size_override("font_size", int(_area.size.y * share.y))
	line.position = _area.position + Vector2(_area.size.x * span.x, _area.size.y * share.x)
	line.size = Vector2(_area.size.x * span.y, 0)


func _lay_out_code() -> void:
	var span := CODE_SPAN if _number.visible else WHOLE_SPAN
	_place(_caption, CAPTION_SHARE, span)
	_place(_code, CODE_SHARE, span)
	_place(_number_caption, CAPTION_SHARE, NUMBER_SPAN)
	_place(_number, CODE_SHARE, NUMBER_SPAN)


func _lay_out_seats(area: Rect2) -> void:
	var side := minf(area.size.y * SEAT_SIDE_SHARE, area.size.x * SEAT_WIDTH_SHARE)
	var step := side * (1.0 + SEAT_GAP_SHARE)
	var left := (area.size.x - step * _seats.size() + side * SEAT_GAP_SHARE) * 0.5
	for i in _seats.size():
		_seats[i].position = area.position + Vector2(left + step * i, area.size.y * SEAT_TOP_SHARE)
		_seats[i].size = Vector2(side, side)
		var number := _seats[i].get_child(0) as Label
		number.add_theme_font_size_override("font_size", int(area.size.y * SEAT_FONT_SHARE))
		number.size = Vector2(side, side)
		_links[i].add_theme_font_size_override("font_size", int(area.size.y * LINK_SHARE.y))
		_links[i].position = area.position + Vector2(left + step * i - side * SEAT_GAP_SHARE * 0.5,
			area.size.y * LINK_SHARE.x)
		# Just short of the next one's, so rounding cannot make two boxes meet.
		_links[i].size = Vector2(floorf(step) - 1.0, 0)
