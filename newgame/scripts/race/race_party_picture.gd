## The party race's picture: the 3D view and what lies flat over it, put as children on the page that shows a race.
## The page says when the race moved; its buttons and what happens to them are its own.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")

## The two parts; null unless open.
var view: PartyView
var hud: Hud

var _page: Control


func _init(page: Control) -> void:
	_page = page


func open(safe: Rect2) -> void:
	view = PartyView.new()
	_page.add_child(view)
	hud = Hud.new()
	_page.add_child(hud)
	hud.lay_out(safe)


func close() -> void:
	for part: Node in [view, hud]:
		if part != null:
			_page.remove_child(part)
			part.queue_free()
	view = null
	hud = null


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


## Puts a finger's button in the corner of the race; the ranking stays under it where a finger is there to press it.
func place_corner(corner: Button, safe: Rect2, session: RaceSession, finger: bool) -> void:
	var rect := Hud.back_rect(safe, session.sim.track)
	corner.add_theme_font_size_override("font_size", roundi(safe.size.y * RaceHud.TEXT_HIGH))
	corner.position = rect.position
	corner.size = rect.size
	hud.keep_clear(rect if finger else Rect2())
