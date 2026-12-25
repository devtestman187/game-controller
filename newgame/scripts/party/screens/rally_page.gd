## The party's race on the screen: the race picture, and a finger's "Pause" in the corner. The picture is the whole
## track, or for one player on their own phone or tablet the race for one. It moves in the game while the race does, and
## stands still while the party waits and under the results. It holds no rules.
extends Control

## The corner button, or Back.
signal pause

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Picture := preload("res://scripts/race/race_picture.gd")
const PartyPicture := preload("res://scripts/race/race_party_picture.gd")
const AlonePicture := preload("res://scripts/race/race_alone_picture.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const Graphics := preload("res://scripts/graphics.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const AwayHeads := preload("res://scripts/party/screens/away_heads.gd")

## The corner button's least width as a share of the safe height: its word with clear space on both sides.
const PAUSE_WIDE := 0.23
## The 3-2-1's chip and number as shares of the safe height: large enough to read from across a room.
const COUNT_HIGH := 0.36
const COUNT_TEXT := 0.25

## Set before show_host: the picture choices, and whether a finger can press this screen. A TV has no finger.
var graphics: Graphics
var finger := false

## The whole track and its overlay; null on a screen that shows the race for one.
var view: PartyView:
	get:
		var party := _picture as PartyPicture
		return null if party == null else party.view
var hud: Hud:
	get:
		var party := _picture as PartyPicture
		return null if party == null else party.hud
## The race for one and its overlay; null on a screen that shows the whole track.
var world: RaceWorld:
	get:
		var alone := _picture as AlonePicture
		return null if alone == null else alone.world
var race_hud: RaceHud:
	get:
		var alone := _picture as AlonePicture
		return null if alone == null else alone.hud
var corner := Parts.button("PauseRace", "Pause")
## The 3-2-1 after going on, large over the race.
var count_chip := Panel.new()
var count_line := Parts.line("ResumeNumber", "")
## Who is away, at the top left, clear of the track, the ranking and the corner button.
var away := AwayHeads.new()
## Set while Pause is over the race: nothing is drawn until it closes, and then the count shows at once. The corner
## button goes, as its own corner would stick out from under the card.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			corner.visible = finger and not covered
			# Pause says who is away itself.
			away.visible = not covered
			_draw_picture()

## Null until show_host.
var _picture: Picture
## Where the cars stand at the start, from left to right: who is away keeps off it.
var _grid := Vector2.ZERO
var _host: HostPage
var _area := Rect2()
## The phase of the last picture, so that the one in which the race ended is still drawn.
var _phase := Party.Phase.GAME


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A finger's button only, so that a key's OK never pauses by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(pause.emit)
	count_chip.name = "ResumeCount"
	count_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_chip.visible = false
	count_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_chip.add_child(count_line)


## Once, in the tree and laid out, while the party has a race.
func show_host(host: HostPage) -> void:
	_host = host
	graphics.apply(get_viewport())
	_picture = _picture_for(host)
	_picture.open(_area)
	_picture.show_session(host.party_host.race.session)
	_grid = _picture.start_span()
	add_child(corner)
	corner.visible = finger
	_place_corner()
	add_child(count_chip)
	_place_count()
	add_child(away)
	_place_away()
	host.stepped.connect(_draw_picture)


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	if _host != null:
		_picture.lay_out(area)
		_place_corner()
		_place_count()
		_place_away()


func _exit_tree() -> void:
	if _host == null:
		return
	_host.stepped.disconnect(_draw_picture)
	_host = null
	_picture.close()
	graphics.restore()


## The saved camera is read for each race, so that a change counts from the next one.
func _picture_for(host: HostPage) -> Picture:
	if not host.draws_race_for_one(finger):
		# The results page shows the places.
		return PartyPicture.new(self, false)
	var options := Options.new() if host.race_file == null else Sliders.load_from(host.race_file)
	return AlonePicture.new(self, options)


func _draw_picture() -> void:
	# The step that closes the page still reaches it: the signal's list was taken before it left.
	if _host == null or covered:
		return
	var race := _host.party_host.race
	if race.session == null:
		return
	_show_count(_host.party_host.resume_left_ms)
	var phase: Party.Phase = _host.party_host.party.phase
	var ran := phase == Party.Phase.GAME or _phase == Party.Phase.GAME
	_phase = phase
	# Under the results the players who are away have their gray heads in the row.
	away.visible = phase == Party.Phase.GAME
	away.show_players(_host.party_host.party.players)
	if ran and not race.paused:
		_picture.draw(race.session, _host.passed_s)


func _show_count(left_ms: int) -> void:
	var words := "" if left_ms == 0 else str(ceili(left_ms / 1000.0))
	if count_line.text == words:
		return
	count_line.text = words
	count_chip.visible = words != ""


func _place_count() -> void:
	var high := _area.size.y
	var side := high * COUNT_HIGH
	count_chip.position = _area.get_center() - Vector2(side, side) / 2.0
	count_chip.size = Vector2(side, side)
	count_chip.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	count_line.add_theme_font_size_override("font_size", int(high * COUNT_TEXT))
	count_line.size = count_chip.size


## In the strip over the loop, left of the corner button; a screen without one has room up to the ranking's widest row.
func _place_away() -> void:
	var right := corner.position.x if finger else _area.end.x - _area.size.y * Hud.WIDE_BACK_IN
	away.lay_row(AwayHeads.inside(_area, right - _area.position.x, _area.size.y), _area.size.y, _grid)


func _place_corner() -> void:
	_picture.place_corner(corner, _area, _host.party_host.race.session, finger)
	# "Pause" needs more room than a wide board's corner gives: it grows to the left, and the ranking stays clear.
	var right := corner.position.x + corner.size.x
	corner.size.x = maxf(corner.size.x, _area.size.y * PAUSE_WIDE)
	corner.position.x = right - corner.size.x
	_picture.keep_clear(Rect2(corner.position, corner.size) if finger else Rect2())
	Parts.frame(corner, _area.size.y)
