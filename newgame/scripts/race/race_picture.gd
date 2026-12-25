## What a page asks of a race's picture, whichever it is: the 3D view and what lies flat over it, put as children on
## the page. The page says when the race moved; its buttons and what happens to them are its own.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")

var _page: Control


func _init(page: Control) -> void:
	_page = page


func open(_safe: Rect2) -> void:
	pass


func close() -> void:
	pass


func lay_out(_safe: Rect2) -> void:
	pass


func show_session(_session: RaceSession) -> void:
	pass


## One picture of the race shown, `passed_s` of race time after the last.
func draw(_session: RaceSession, _passed_s: float) -> void:
	pass


## Puts a finger's button in the corner of the race.
func place_corner(_corner: Button, _safe: Rect2, _session: RaceSession, _finger: bool) -> void:
	pass


## Where that button ended up, for what lies flat to stay clear of it.
func keep_clear(_taken: Rect2) -> void:
	pass


## Hides this picture's own count while the page shows one over it.
func cover_count(_on: bool) -> void:
	pass


## From left to right, the part of the screen where the cars stand at the start, for the page's own heads to keep off;
## zero where the page has none to show.
func start_span() -> Vector2:
	return Vector2.ZERO
