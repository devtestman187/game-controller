## The party race's picture: the whole track from above, with the party's ranking over it.
extends "res://scripts/race/race_picture.gd"

const PartyView := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")

## The two parts; null unless open.
var view: PartyView
var hud: Hud

var _places_card: bool


## Without `places_card` the page shows the places itself.
func _init(page: Control, places_card := true) -> void:
	super(page)
	_places_card = places_card


## Parts built ahead of the page, for open() to use in place of new ones. Either may be null.
func take(ready_view: PartyView, ready_hud: Hud) -> void:
	view = ready_view
	hud = ready_hud


func open(safe: Rect2) -> void:
	if view == null:
		view = PartyView.new()
	_page.add_child(view)
	if hud == null:
		hud = Hud.new()
	_page.add_child(hud)
	hud.lay_out(safe)
	hud.places_card = _places_card


func close() -> void:
	for part: Node in [view, hud]:
		if part != null:
			_page.remove_child(part)
			part.queue_free()
	view = null
	hud = null


func lay_out(safe: Rect2) -> void:
	hud.lay_out(safe)


func show_session(session: RaceSession) -> void:
	view.show_session(session)
	hud.refresh(session, 0.0)
	# A new race starts solid or faded as it stands, with nothing to slide from.
	hud.give_way(view.car_boxes, INF)


## One picture of the race shown, `passed_s` of race time after the last.
func draw(session: RaceSession, passed_s: float) -> void:
	view.keep_off = hud.ranking.covered()
	view.update(passed_s)
	hud.refresh(session, passed_s)
	hud.show_moods(view)
	hud.give_way(view.car_boxes, passed_s)


func cover_count(on: bool) -> void:
	hud.count_chip.cover(on)


## Puts a finger's button in the corner of the race; the ranking stays under it where a finger is there to press it.
func place_corner(corner: Button, safe: Rect2, session: RaceSession, finger: bool) -> void:
	var rect := Hud.back_rect(safe, session.sim.track)
	corner.add_theme_font_size_override("font_size", roundi(safe.size.y * RaceHud.TEXT_HIGH))
	corner.position = rect.position
	corner.size = rect.size
	keep_clear(rect if finger else Rect2())


func keep_clear(taken: Rect2) -> void:
	hud.keep_clear(taken)


func start_span() -> Vector2:
	var span := Vector2(INF, -INF)
	for box in view.car_boxes:
		span = Vector2(minf(span.x, box.position.x), maxf(span.y, box.end.x))
	return span
