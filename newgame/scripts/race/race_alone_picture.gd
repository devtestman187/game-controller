## The picture of a race for one: the camera follows the player's car with their chosen view and tilt, under the lap,
## the places and the map of the race for one.
extends "res://scripts/race/race_picture.gd"

const Options := preload("res://scripts/race/race_options.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")

## The two parts; null unless open, the world until a race is shown.
var world: RaceWorld
var hud: RaceHud

var _options: Options


## `options` are the saved choices as the race starts: a later change counts from the next picture made.
func _init(page: Control, options: Options) -> void:
	super(page)
	_options = options


func open(safe: Rect2) -> void:
	hud = RaceHud.new()
	_page.add_child(hud)
	hud.lay_out(safe)


func close() -> void:
	for part: Node in [world, hud]:
		if part != null:
			_page.remove_child(part)
			part.queue_free()
	world = null
	hud = null


func lay_out(safe: Rect2) -> void:
	hud.lay_out(safe)


func show_session(session: RaceSession) -> void:
	var mine := session.players[0].id
	world = RaceWorld.new(Options.CAR_SIZE_MAX, mine, session.players)
	_page.add_child(world)
	world.set_camera_view(_options.camera_view, _options.camera_tilt_deg)
	world.update(session)
	hud.map.player_id = mine
	hud.refresh(session, session.held_of(mine), 0.0)


func draw(session: RaceSession, passed_s: float) -> void:
	world.update(session, passed_s)
	hud.refresh(session, session.held_of(session.players[0].id), passed_s)
	# The results stand over the picture alone.
	hud.visible = not session.race_over()


func cover_count(on: bool) -> void:
	hud.count_chip.cover(on)


func place_corner(corner: Button, safe: Rect2, _session: RaceSession, _finger: bool) -> void:
	var rect := hud.back_rect()
	corner.add_theme_font_size_override("font_size", roundi(safe.size.y * RaceHud.TEXT_HIGH))
	corner.position = rect.position
	corner.size = rect.size
