## The get-ready card before a game, on the big screen and small on a phone: which game of how many, the game with its
## picture, how to steer, and "Get ready!". The party counts its seconds; the page only shows. Its one button is the
## big screen's finger "Pause".
extends Control

## The corner button, or Back.
signal pause

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const CardArt := preload("res://scripts/party/screens/card_art.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")
const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const AwayHeads := preload("res://scripts/party/screens/away_heads.gd")
const Player := preload("res://scripts/party/party_player.gd")
const PageAhead := preload("res://scripts/party/screens/page_ahead.gd")
const ResultsPage := preload("res://scripts/party/screens/results_page.gd")

const GAME_OF := "Game %d of %d"
const LAST_GAME := "Last game! Golden floor!"
## Tops and heights as shares of the safe height, then the text sizes.
const GAME_TOP := 0.04
const KIND_TOP := 0.16
const CARS_TOP := 0.35
const CARS_HIGH := 0.19
const CONTROLS_TOP := 0.58
const CONTROLS_HIGH := 0.17
const READY_TOP := 0.8
const GAME_TEXT := 0.055
const BIG_TEXT := 0.12
## The first line's share of the safe width: centered, it stays clear of the corner button.
const GAME_WIDE := 0.52
## Half the width of the words and pictures in the middle, as a share of the safe height; who is away stays left of it.
const MIDDLE_HALF := 0.329

## Set before show_host: whether a finger can press this screen. A TV has no finger.
var finger := false
## Changes made to what is on screen.
var writes := 0
## What the race after this card will need, made while it stands.
var ahead: RaceAhead
## Times the page's words were worked out: only when what they say changed.
var builds := 0
var corner := Parts.button("PauseCard", "Pause")
## Set while Pause is over the page: nothing is refreshed until it closes, and then at once.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			refresh()

var _game := _line("Game")
var _kind := _line("Kind")
var _ready_line := _line("GetReady")
var _cars := CardArt.new(CardArt.Art.CARS)
var _controls := CardArt.new(CardArt.Art.CONTROLS)
var _pieces := CardArt.new(CardArt.Art.PIECES)
var _away := AwayHeads.new()
## What the results after this card's game are made of, made while it stands.
var _pages := PageAhead.new()
## Nobody is here: nothing gets ready, and who is away stands where "Get ready!" does.
var _nobody := false
var _host: HostPage
var _area := Rect2()
## The game and the length the words were last worked out for.
var _number := 0
var _length := 0


## The words this card will show for the party's next game, in their sizes on this safe area; none before the party
## has its games.
static func ahead_texts(party: Party, safe: Rect2) -> Array[PageAhead.Text]:
	if party.kinds.is_empty():
		return []
	var font := Style.title_font()
	var high := safe.size.y
	var number := party.games_played + 1
	var words := LAST_GAME if number == party.length else GAME_OF % [number, party.length]
	return [
		PageAhead.Text.new(font, int(high * BIG_TEXT), Kinds.row(party.kind()).title),
		PageAhead.Text.new(font, int(high * BIG_TEXT), "Get ready!"),
		PageAhead.Text.new(font, int(high * GAME_TEXT), words),
		PageAhead.Text.new(font, int(high * Parts.CORNER_TEXT), "Pause")]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kind.text = "Rally"
	_ready_line.text = "Get ready!"
	_cars.name = "Cars"
	_controls.name = "Controls"
	_pieces.name = "Pieces"
	_pieces.visible = false
	add_child(_cars)
	add_child(_controls)
	add_child(_pieces)
	# A finger's button only, so that a key's OK never pauses by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(pause.emit)
	add_child(corner)
	add_child(_away)


## Once, in the tree and laid out.
func show_host(host: HostPage) -> void:
	_host = host
	ahead = RaceAhead.new(false, host.draws_race_for_one(finger), host.party_host.party.players)
	corner.visible = finger
	# Over a game the results stay below the finger's "Pause".
	var under := Parts.corner_rect(_area).end.y if finger else 0.0
	ResultsPage.ahead(_pages, host.party_host.party, _area, under)
	host.stepped.connect(refresh)
	host.stepped.connect(_make_ahead)
	refresh()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_place_line(_game, GAME_TOP, GAME_TEXT)
	_place_line(_kind, KIND_TOP, BIG_TEXT)
	_place_line(_ready_line, READY_TOP, BIG_TEXT)
	_place_art(_cars, CARS_TOP, CARS_HIGH)
	_place_art(_controls, CONTROLS_TOP, CONTROLS_HIGH)
	# The puzzle's one picture has the room of the Rally's two.
	_place_art(_pieces, CARS_TOP, CONTROLS_TOP + CONTROLS_HIGH - CARS_TOP)
	Parts.place(corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	_lay_out_away()


func _lay_out_away() -> void:
	var high := _area.size.y
	if not _nobody:
		var wide := _area.size.x / 2.0 - high * MIDDLE_HALF + AwayHeads.margin(_area)
		_away.lay_out(AwayHeads.inside(_area, wide, high), high, true)
		return
	var whole := AwayHeads.inside(_area, _area.size.x, high)
	var top := _area.position.y + high * (CONTROLS_TOP + CONTROLS_HIGH)
	_away.lay_out(Rect2(whole.position.x, top, whole.size.x, whole.end.y - top), high, true, true)


func refresh() -> void:
	if _host == null or not is_visible_in_tree():
		return
	var party: Party = _host.party_host.party
	# Also while nobody is here and the card waits: it says for whom. And under Pause, where the shade shows it.
	_show_nobody(not party.players.is_empty() and party.players.all(func(p: Player) -> bool: return not p.here))
	_away.show_players(party.players)
	if covered:
		return
	show_game(party.games_played + 1, party.length)
	show_kind(party.kind())


func _show_nobody(nobody: bool) -> void:
	if _nobody == nobody:
		return
	_nobody = nobody
	_ready_line.visible = not nobody
	_lay_out_away()
	writes += 1


## The game that comes, by its Result.Game number; its name and picture are the table's. A number no kind has changes
## nothing. The phone's card is told this by the party's message.
func show_kind(id: int) -> void:
	var row := Kinds.row(id)
	if row == null or _kind.text == row.title:
		return
	# A game without places is a puzzle.
	var puzzle := not row.places
	_kind.text = row.title
	_pieces.visible = puzzle
	_cars.visible = not puzzle
	# The arrows say how to steer, which a puzzle does not ask for.
	_controls.visible = not puzzle
	writes += 1


## Which game of how many the card says. The phone's card is told these by the party's message.
func show_game(number: int, length: int) -> void:
	if number == _number and length == _length:
		return
	_number = number
	_length = length
	builds += 1
	var words := LAST_GAME if number == length else GAME_OF % [number, length]
	if _game.text != words:
		_game.text = words
		writes += 1


## One piece a picture of what the race will need, then of what the results will; nothing while the party waits, and
## a puzzle needs nothing of the race.
func _make_ahead() -> void:
	# The step that closes the page still reaches it.
	if _host == null or covered:
		return
	if _host.party_host.party.kind() == Result.Game.RALLY:
		ahead.follow(_host.party_host.party.players)
		if ahead.left() > 0:
			ahead.step()
			return
	_pages.step()


func _exit_tree() -> void:
	_pages.drop()
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host.stepped.disconnect(_make_ahead)
		_host = null


func _line(node_name: String) -> Label:
	var line := Style.label("", Style.title_font(), 16)
	line.name = node_name
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(line)
	return line


## Across the whole safe width, so that new words stay centered without being placed again.
func _place_line(line: Label, top: float, text: float) -> void:
	line.add_theme_font_size_override("font_size", int(_area.size.y * text))
	var high := ceilf(line.get_theme_font("font").get_height(int(_area.size.y * text)))
	line.position = Vector2(_area.position.x, floorf(_area.position.y + _area.size.y * top))
	line.size = Vector2(_area.size.x, high)
	if line == _game:
		line.position.x += _area.size.x * (1.0 - GAME_WIDE) / 2.0
		line.size.x = _area.size.x * GAME_WIDE


func _place_art(picture: CardArt, top: float, high: float) -> void:
	picture.position = Vector2(_area.position.x, _area.position.y + _area.size.y * top)
	picture.size = Vector2(_area.size.x, _area.size.y * high)
	picture.queue_redraw()
