## Draws the Join page while playing: the seat, whether the line holds, and the link's numbers in two columns.
extends Control

const Style := preload("res://scripts/style.gd")
const LinkTally := preload("res://scripts/join/link_tally.gd")

## [top, font size] as shares of the area's height.
const SEAT_SHARE := Vector2(0.03, 0.1)
const STATUS_SHARE := Vector2(0.19, 0.06)
const NUMBER_ROW_TOPS: Array[float] = [0.34, 0.46, 0.58]
const NUMBER_FONT_SHARE := 0.06
## The two columns: each is this share of the width, the first one starting at COLUMN_LEFT.
const COLUMN_LEFT := 0.08
const COLUMN_WIDTH := 0.42

var _seat := _line("Seat", Style.title_font())
var _status := _line("Status", Style.number_font())
## Row by row, left then right.
var _sent := _line("Sent", Style.number_font())
var _average := _line("Average", Style.number_font())
var _received := _line("Received", Style.number_font())
var _p95 := _line("P95", Style.number_font())
var _lost := _line("Lost", Style.number_font())
var _slowest := _line("Slowest", Style.number_font())


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_seat(seat: int) -> void:
	_seat.text = "Player %d" % seat


func show_status(reconnecting: bool) -> void:
	_status.text = "Reconnecting..." if reconnecting else "Playing"


## received: the states that came from the host; the rest is the link's whole run.
func show_numbers(run: LinkTally, received: int) -> void:
	_sent.text = "Sent %d" % run.sent
	_received.text = "Received %d" % received
	_lost.text = "Lost %d" % run.lost
	_average.text = "Average %d ms" % roundi(run.avg_ms())
	_p95.text = "p95 %d ms" % run.p95_ms()
	_slowest.text = "Slowest %d ms" % run.max_ms


func lay_out(area: Rect2) -> void:
	for row: Array in [[_seat, SEAT_SHARE], [_status, STATUS_SHARE]]:
		var line: Label = row[0]
		var share: Vector2 = row[1]
		line.add_theme_font_size_override("font_size", int(area.size.y * share.y))
		line.position = area.position + Vector2(0, area.size.y * share.x)
		line.size = Vector2(area.size.x, 0)
	var numbers: Array[Label] = [_sent, _average, _received, _p95, _lost, _slowest]
	for i in numbers.size():
		@warning_ignore("integer_division")
		var top: float = NUMBER_ROW_TOPS[i / 2]
		var left := COLUMN_LEFT + COLUMN_WIDTH * (i % 2)
		numbers[i].add_theme_font_size_override("font_size", int(area.size.y * NUMBER_FONT_SHARE))
		numbers[i].position = area.position + Vector2(area.size.x * left, area.size.y * top)
		numbers[i].size = Vector2(area.size.x * COLUMN_WIDTH, 0)


func _line(node_name: String, font: Font) -> Label:
	var line := Style.label("", font, 16)
	line.name = node_name
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(line)
	return line
