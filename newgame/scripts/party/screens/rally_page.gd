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
const Result := preload("res://scripts/party/party_result.gd")
const Told := preload("res://scripts/party/party_told.gd")
const PartyRally := preload("res://scripts/party/party_rally.gd")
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
const RaceCount := preload("res://scripts/race/race_count.gd")
const AwayHeads := preload("res://scripts/party/screens/away_heads.gd")
const Ahead := preload("res://scripts/party/screens/rally_page_ahead.gd")
const PodiumView := preload("res://scripts/race/race_podium_view.gd")
const PodiumClock := preload("res://scripts/race/race_podium_clock.gd")
const PodiumAhead := preload("res://scripts/race/race_podium_ahead.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")

## The corner button's least width as a share of the safe height: its word with clear space on both sides.
const PAUSE_WIDE := 0.23

## Set before show_host: the picture choices, and whether a finger can press this screen. A TV has no finger.
var graphics: Graphics
var finger := false
## Set before show_host: what was built for this page on the get-ready card; null when nothing was.
var ahead: Ahead
## Set before show_host: the page follows a get-ready card, on which its ending is built.
var after_card := false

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
var count_chip := RaceCount.new()
var count_line: Label
## Who is away, at the top left, clear of the track, the ranking and the corner button.
var away := AwayHeads.new()
## Set while Pause is over the race: nothing is drawn until it closes, and then the count shows at once. The corner
## button goes, as its own corner would stick out from under the card.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			corner.visible = finger and not covered
			# Nothing is drawn while covered, so a digit would stand there. The words stay for the next picture.
			count_chip.visible = not covered and count_line.text != ""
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
	count_chip.visible = false
	count_line = count_chip.label
	count_line.name = "ResumeNumber"


## Once, in the tree and laid out, while the party has a race.
func show_host(host: HostPage) -> void:
	_host = host
	graphics.apply(get_viewport())
	_picture = _picture_for(host)
	var ending_built: PodiumAhead = null
	if ahead != null:
		# Built for the whole track; a screen that shows the race for one has no use for it.
		if _picture is PartyPicture:
			ending_built = ahead.take_podium()
			ahead.hand_over(_picture as PartyPicture)
		else:
			ahead.drop()
		ahead = null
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
	# After the page's own: the ending hides what the page has just drawn.
	var ending := PodiumView.new(self, ending_built, after_card and _picture is PartyPicture)
	add_child(ending)
	ending.burst.connect(host.podium_burst.emit)
	host.stepped.connect(ending.follow)


## For the ending (race_podium_view.gd): the race, its ending's clock and whether the party waits.
func race_now() -> RaceSession:
	return null if _host == null else _host.party_host.race.session


func clock_now() -> PodiumClock:
	return null if _host == null else _host.party_host.podium


## The car ids in the order the ending's steps are filled: the results page's, so who was away comes last.
func standing_now() -> Array[String]:
	var result: Result = _host.party_host.party.ending
	if result == null:
		return race_now().places()
	var cars := PartyRally.cars_of(_host.party_host.race, result.places)
	var out: Array[String] = []
	for index in Told.listed_indexes(result):
		out.append(cars[index])
	return out


func paused_now() -> bool:
	return _host == null or _host.party_host.party.paused


## Whether the party is still in its game; out of it, no press is the ending's.
func in_game() -> bool:
	return _host != null and _host.party_host.party.phase == Party.Phase.GAME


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
	count_chip.visible = words != ""
	if count_chip.visible:
		count_chip.show_count(words)
	else:
		count_line.text = words
	_picture.cover_count(count_chip.visible)


func _place_count() -> void:
	count_chip.lay_out_count(get_viewport_rect().size, _area)


## In the strip over the loop, left of the corner button; a screen without one has room up to the ranking's widest row.
func _place_away() -> void:
	var right := corner.position.x if finger else _area.end.x - _area.size.y * Hud.WIDE_BACK_IN
	away.lay_row(AwayHeads.inside(_area, right - _area.position.x, _area.size.y), _area.size.y, _grid)


func _place_corner() -> void:
	_picture.place_corner(corner, _area, _host.party_host.race.session, finger)
	# The race for one has its round button, which needs no more room and no frame.
	if _picture is AlonePicture:
		return
	# "Pause" needs more room than a wide board's corner gives: it grows to the left, and the ranking stays clear.
	var right := corner.position.x + corner.size.x
	corner.size.x = maxf(corner.size.x, _area.size.y * PAUSE_WIDE)
	corner.position.x = right - corner.size.x
	_picture.keep_clear(Rect2(corner.position, corner.size) if finger else Rect2())
	Parts.frame(corner, _area.size.y)
