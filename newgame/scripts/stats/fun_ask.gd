## "Was that fun?" after a party, on a device that said yes to play stats: once for each party, when its end has stood a
## while after the crown and the glide. The page is opened over `holder` and covers the screen; the answer is passed on
## only if the yes still holds at the press.
extends Node

signal answered(value: int)
## The page has gone by itself or by a press; what it covered takes the focus back.
signal left

const FunPage := preload("res://scripts/party/screens/fun_page.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const Pages := preload("res://scripts/party/screens/shell_pages.gd")

## Seconds the crown and the house are looked at once they are still, before the question covers them.
const LOOK_S := 4.0

## The page while it is up, else null.
var page: FunPage

var _holder: Control
## -> bool: the party's end is on the screen and nothing of it is still on its way.
var _settled: Callable
var _area := Rect2()
var _looked_s := 0.0
## This party's question has had its moment, whether or not it came.
var _asked := false


func _init(holder: Control, settled: Callable) -> void:
	name = "FunAsk"
	_holder = holder
	_settled = settled


func _process(delta: float) -> void:
	advance(delta)


## Counts the look on the step time. The test calls it too, so no test waits for real time.
func advance(delta: float) -> void:
	if _asked or not _settled.call():
		return
	_looked_s += delta
	if _looked_s < LOOK_S:
		return
	_asked = true
	if SharingFile.new().may_stats():
		_open()


## The party's end is over: the page goes, and the next end asks again.
func new_party() -> void:
	_close()
	_asked = false
	_looked_s = 0.0


## The page goes without an answer.
func dismiss() -> void:
	_close()
	left.emit()


## `area` is the safe area on the screen.
func lay_out(area: Rect2) -> void:
	_area = area
	if page == null:
		return
	# The page's paper covers the whole screen, so it starts at the screen's corner.
	page.position = -_holder.global_position
	page.size = _holder.get_viewport_rect().size
	page.lay_out(area)


func _open() -> void:
	page = FunPage.new()
	page.answered.connect(_on_answered)
	page.gone.connect(dismiss)
	_holder.add_child(page)
	lay_out(_area)
	page.show_page()


func _on_answered(value: int) -> void:
	if SharingFile.new().may_stats():
		answered.emit(value)


func _close() -> void:
	if page != null:
		Pages.close(page)
		page = null
