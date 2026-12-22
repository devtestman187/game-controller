## The kept speed results in the end panel, newest first, with Back and, while there is one, Older. The start page
## opens it as it opens a scene, so the remote's Back closes it too.
extends Control

## The Back button was pressed.
signal back_requested

const SpeedLog := preload("res://scripts/speed_log.gd")
const SpeedResult := preload("res://scripts/speed_result.gd")

var _results: Array[SpeedResult]
var _safe: Rect2
var _shown := 0
var _panel: Control = null
var _back: Button
var _older: Button


## results must not be empty; safe is the part of the screen to keep to.
func _init(results: Array[SpeedResult], safe: Rect2) -> void:
	_results = results
	_safe = safe


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back = _add_button("Back", "Back_touch", 0)
	_back.pressed.connect(back_requested.emit)
	_older = _add_button("Older", "Older", 1)
	_older.pressed.connect(_show_older)
	get_viewport().size_changed.connect(_show)
	_show()
	_back.grab_focus()


func _exit_tree() -> void:
	if get_viewport().size_changed.is_connected(_show):
		get_viewport().size_changed.disconnect(_show)


func _add_button(text: String, node_name: String, slot: int) -> Button:
	var b := SpeedLog.corner_button(text, _safe, slot)
	b.name = node_name
	add_child(b)
	return b


func _show_older() -> void:
	_shown += 1
	_show()


func _show() -> void:
	if _panel != null:
		remove_child(_panel)
		_panel.queue_free()
	_panel = SpeedLog.panel(_results[_shown].shown_rows(), get_viewport_rect().size, _safe)
	add_child(_panel)
	# Under the buttons.
	move_child(_panel, 0)
	_older.visible = _shown < _results.size() - 1
	_link_focus()
	if not _older.visible:
		_back.grab_focus()


## Up and down (and Tab) go between the two buttons; without Older, Back keeps the focus.
func _link_focus() -> void:
	var under := _older if _older.visible else _back
	for b: Button in [_back, _older]:
		var other := under if b == _back else _back
		b.focus_next = b.get_path_to(other)
		b.focus_previous = b.get_path_to(other)
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_right = NodePath(".")
	_back.focus_neighbor_top = NodePath(".")
	_back.focus_neighbor_bottom = _back.get_path_to(under)
	_older.focus_neighbor_top = _older.get_path_to(_back)
	_older.focus_neighbor_bottom = NodePath(".")
