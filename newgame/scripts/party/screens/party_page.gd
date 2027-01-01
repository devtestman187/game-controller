## The party's shell (a scene of start.gd's contract): the paper and which page shows on it. It knows what kind of
## device this is and tells which way in was chosen; its gates open their own pages. A hidden page is not refreshed.
extends Control

signal finished
signal back_requested
## &"host", &"join" or &"play".
signal asked(choice: StringName)

const Flags := preload("res://scripts/flags.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Device := preload("res://scripts/device.gd")
const ShapeDevice := preload("res://scripts/shape/shape_device.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Lobby := preload("res://scripts/party/screens/lobby_page.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Setup := preload("res://scripts/party/screens/setup_page.gd")
const Party := preload("res://scripts/party/party.gd")
const More := preload("res://scripts/party/screens/more_page.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const CardPage := preload("res://scripts/party/screens/card_page.gd")
const ResultsPage := preload("res://scripts/party/screens/results_page.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const EndPage := preload("res://scripts/party/screens/end_page.gd")
const RewardPage := preload("res://scripts/party/screens/reward_page.gd")
const PausePage := preload("res://scripts/party/screens/pause_page.gd")
const PauseGate := preload("res://scripts/party/screens/pause_gate.gd")
const HostingGate := preload("res://scripts/party/screens/hosting_gate.gd")
const RaceGate := preload("res://scripts/party/screens/race_gate.gd")
const PointsGate := preload("res://scripts/party/screens/points_gate.gd")
const JoinGate := preload("res://scripts/party/screens/join_gate.gd")
const AloneGate := preload("res://scripts/party/screens/alone_gate.gd")
const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const SettingsGate := preload("res://scripts/party/screens/settings_gate.gd")
const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const TitleGate := preload("res://scripts/party/screens/title_gate.gd")
const MusicGate := preload("res://scripts/party/screens/music_gate.gd")

enum Kind { PHONE, BIG, TV }

## The title's main button and the ones beside it, per kind of device. A TV only hosts.
const MAIN_WAY: Dictionary[Kind, StringName] = {Kind.PHONE: &"join", Kind.BIG: &"host", Kind.TV: &"host"}
const OTHER_WAYS: Dictionary[Kind, Array] = {
	Kind.PHONE: [&"play", &"host"], Kind.BIG: [&"join", &"play"], Kind.TV: []}

var flags: Flags
## Set before adding to the tree to replace the safe area (safe_area.gd).
var safe: Variant = null
## Set before adding to the tree to stand for another device (tests, pictures).
var kind: Kind = device_kind()
var title: Title = Title.new()
## What every race shares.
var ahead := RaceAhead.new(true)
## The party being hosted; null on the title.
var host: HostPage:
	get:
		return _hosting.host
## The page on the party being hosted; null on the title.
var lobby: Lobby:
	get:
		return _hosting.lobby
## The big screen's town; null where no lobby was opened.
var town: TownGate:
	get:
		return _hosting.town
## The page before a party starts, over the lobby; null unless open.
var setup: Setup:
	get:
		return _hosting.setup
## Setup's More, over it; null unless open.
var more: More:
	get:
		return _hosting.more
## What a new shell takes; tests replace it, so none reads the player's choices.
static var default_race_file: Callable = func() -> RaceFile: return RaceFile.new()

## Where More keeps the race's choices; set before adding to the tree to replace it (tests).
var race_file: RaceFile = default_race_file.call()
## The race, in place of the pages; null unless one is on the screen.
var rally: RallyPage:
	get:
		return _game.rally
## The get-ready card, in place of the pages before a game; null unless the party is on it.
var card: CardPage:
	get:
		return _game.card
## The Shape Race, in place of the pages; null unless one is on the screen.
var shape: ShapeScene:
	get:
		return _game.shapes.scene
## The results, over the finished race; null unless the party is on them. Not `results`: start.gd hands every scene
## its speed results under that name.
var results_page: ResultsPage:
	get:
		return _game.results
## The points between two games, in place of the lobby; null unless the party is on it.
var board: BoardPage:
	get:
		return _points.board
## The moment after a game, in place of the lobby; null unless the party is on it.
var reward: RewardPage:
	get:
		return _points.reward
## What the party is played for, before the first game; null unless the party is on it.
var goal: PointsGate.GoalPage:
	get:
		return _points.goal
## Who won the party, in place of the lobby; null unless the party is over.
var ending: EndPage:
	get:
		return _points.ending
## Pause, over everything; null unless the party waits.
var pause: PausePage:
	get:
		return _pause.page
## The street behind the title, standing already; start.gd hands it over before the page enters the tree. Null: the page
## makes its own.
var title_world: Node3D:
	get:
		return _street.world
	set(given):
		_street.world = given as TitleGate.World
## The way in that was chosen before the page was made; &"" for none.
var chosen_ahead: StringName = &""
## The picture choices of the race; start.gd sets the game's own.
var graphics: Graphics
## Whether this big screen has a touch screen; a test replaces it.
var has_touch: Callable = func() -> bool: return DisplayServer.is_touchscreen_available()

## This device joining somebody's party; on a TV one that opens nothing (join_gate.gd). Set as the page gets ready.
var joining: JoinGate
var settings := SettingsGate.new(self)
## When a press on the page in front counts.
var _fresh := Fresh.new()
var _paper := Parts.paper()
## The street behind the title, and the battery of a device left alone on it.
var _street := TitleGate.new(self, title, _street_gone, _show_paper)
var _gates: Dictionary[StringName, HostingGate] = {&"host": HostingGate.new(self), &"play": AloneGate.new(self)}
## The one of the party that is open, or was last.
var _hosting: HostingGate = _gates[&"host"]
var _game := RaceGate.new(self)
var _points := PointsGate.new(self)
var _pause := PauseGate.new(self)
var _music := MusicGate.new()


static func device_kind() -> Kind:
	if Device.is_tv():
		return Kind.TV
	return Kind.PHONE if ShapeDevice.here() else Kind.BIG


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_paper)
	var others: Array[StringName] = []
	others.assign(OTHER_WAYS[kind])
	title.build(MAIN_WAY[kind], others)
	graphics = settings.offer(title, kind == Kind.PHONE or _finger(), graphics, safe, race_file)
	# The town behind the pages is drawn on the shell's own screen; claimed for as long as the shell is, never between.
	graphics.keep(get_viewport())
	joining = JoinGate.of(self, kind == Kind.TV, graphics)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.chosen.connect(asked.emit)
	title.test_pages.connect(back_requested.emit)
	title.visibility_changed.connect(_layout)
	asked.connect(_on_asked)
	add_child(title)
	# Internal: it is no page.
	add_child(_music, false, Node.INTERNAL_MODE_BACK)
	_connect_gates()
	resized.connect(_layout)
	_layout()
	title.main.grab_focus()
	title.visibility_changed.connect(_street.follow)
	_street.graphics = graphics
	_street.own_toy = kind == Kind.PHONE
	_street.saves = kind == Kind.PHONE or _finger()
	_street.open()
	# A TV goes straight to the lobby, the title waiting behind it. Elsewhere a press made before this page counts now.
	if kind == Kind.TV:
		asked.emit(&"host")
	else:
		title.press(chosen_ahead)
	chosen_ahead = &""


func _exit_tree() -> void:
	_street.close()
	graphics.release()


## One piece a picture of what the first race needs, while no game is on the screen: on the title, the question, the
## lobby, setup and the board, and only once a town on the screen is built. None while the moment plays, which is to run
## smoothly, and none during the title's show. The card sees to the rest.
func _process(delta: float) -> void:
	_street.step(delta)
	_music.follow(host, joining.is_open(), _game.finger, _points, _game.shapes)
	# With a party, its host's pictures are the pages' time; before one, the engine's.
	if host == null or not host.runs_party():
		pass_time(delta)
	if not _game.up() and (title.visible or host != null):
		if host != null and host.party_host != null and host.party_host.party != null:
			ahead.follow(host.party_host.party.players)
		if reward == null and _street.show_over() and (town == null or not town.is_building()):
			ahead.step()


# Ahead of the GUI, after the children, of whom none that steers takes it. Only a press looks for the page in front.
func _input(event: InputEvent) -> void:
	_street.touched(event)
	if Fresh.is_press(event):
		_watch()
	if _fresh.swallows(event) or title.holds_back(event):
		get_viewport().set_input_as_handled()


## Lets the pages' own time pass.
func pass_time(delta_s: float) -> void:
	_street.pass_time(delta_s)
	_fresh.step(delta_s)
	_watch()
	if _hosting.picking != null:
		_hosting.picking.pass_time(delta_s)
	joining.pass_time(delta_s)


## Asked before the system's Back, which is no input event.
func swallows_back() -> bool:
	if joining.phone_in_front():
		return joining.swallows_back()
	if _hosting.picking != null and _hosting.picking.is_visible_in_tree():
		return _hosting.picking.swallows_back()
	_watch()
	return _fresh.press()


## For start.gd's Back: from the lobby to the title. False on the title, which has no step to go back to.
func go_back() -> bool:
	if host == null:
		return settings.go_back() or joining.go_back()
	# Settings over the lobby.
	if settings.go_back():
		return true
	# Back in Pause keeps playing, and at its question answers No, as on a phone. From the card to the board it asks
	# for Pause, as the corner button does; it never leaves the party from there.
	if pause != null:
		pause.back()
		return true
	if _game.ask_pause() or _points.ask_pause():
		return true
	if not _hosting.go_back():
		# The end page stands over the lobby and goes with the party.
		_points.close_end()
		_paper.visible = true
		_show_title()
	return true


func _connect_gates() -> void:
	for gate: HostingGate in _gates.values():
		gate.race_file = race_file
		gate.added.connect(_layout)
		gate.changed.connect(_follow)
		gate.back_chosen.connect(go_back)
		gate.town_changed.connect(_show_paper)
		gate.settings_chosen.connect(func() -> void: settings.open_over(lobby, lobby.focus_settings))
	_game.added.connect(_layout)
	_game.pause.connect(_pause.press)
	_game.asked.connect(_ask)
	_points.added.connect(_layout)
	_points.town_changed.connect(_show_paper)
	_points.pause.connect(_pause.press)
	_points.asked.connect(_ask)
	_pause.asked.connect(_ask)
	joining.added.connect(_layout)
	joining.left.connect(_show_title)


func _on_asked(choice: StringName) -> void:
	if host != null or joining.is_open():
		return
	title.visible = false
	if choice == &"join":
		joining.open()
	else:
		_hosting = _gates[choice]
		_hosting.open(kind == Kind.TV)
		host.stepped.connect(_follow)
		# After _follow, so that a page this picture brought up is seen with its whole wait ahead.
		host.stepped.connect(func() -> void: pass_time(host.passed_s))


func _show_title() -> void:
	title.visible = true
	title.main.grab_focus()


func _watch() -> void:
	var front := _front()
	# What was won is always seen: the end and the moment wait longer.
	var slow := front != null and (front == ending or front == reward)
	_fresh.see(front, Fresh.END_FRESH_S if slow else Fresh.FRESH_S)


## The page a press would land on; null on a running game, and on a joining phone's pages, which keep their own watch.
func _front() -> Control:
	if pause != null:
		# "End this party?" is a page of its own, told apart by its "No".
		return pause.no if pause.questioning else pause
	if results_page != null:
		return results_page
	if _game.playing():
		return null
	for page: Control in [_game.teams, card, more, setup, ending, reward, goal, board, _hosting.question, lobby,
			settings.namer, settings.music, settings.page, joining.name_page(), _hosting.namer, title]:
		if page != null and page.is_visible_in_tree():
			return page
	return null


## Puts the pages of the party's phase on the screen, whoever changed it: the card before a game, the race in it, the
## results over the finished race, the board between games, the end, else the lobby. A covered page is hidden and not
## refreshed; one under Pause stays in sight and is not refreshed either.
func _follow() -> void:
	var phase: Party.Phase = host.party_host.party.phase
	# A party that left the lobby, from here or by a phone, has no use for setup or Settings.
	if phase != Party.Phase.LOBBY:
		settings.drop()
		if setup != null:
			_hosting.close_setup()
	if graphics == null and phase == Party.Phase.GAME:
		graphics = Graphics.new()
	_game.graphics = graphics
	_game.finger = _finger()
	_game.safe = safe
	_points.finger = _game.finger
	_game.follow_race(host)
	_game.follow_results(host)
	_points.follow(host, town)
	_game.follow_card(host)
	var covered := _game.up() or settings.page != null or setup != null
	covered = covered or goal != null or reward != null or board != null or ending != null
	_hosting.stand_behind(covered, rally)
	# From get ready on, what the town still had to build is given up, not only put off.
	if town != null and (phase == Party.Phase.CARD or phase == Party.Phase.GAME):
		town.cancel()
	_show_paper()
	var behind := _game.behind()
	if goal != null:
		behind = goal.go_on
	elif reward != null:
		behind = reward.go_on
	elif board != null:
		behind = board.next
	_pause.follow(host, behind)
	_game.cover(pause != null)
	_points.cover(pause != null)


## Whether the street behind the title is to be given up.
func _street_gone() -> bool:
	return joining.has_phone() or (town != null and town.is_standing())


## The paper is under every page but a game, a page with the town and a title with its street.
func _show_paper() -> void:
	var town_shown := (lobby != null and lobby.shows_town) or (board != null and board.shows_town) \
		or (goal != null and goal.shows_town) \
		or (reward != null and reward.shows_town) or (ending != null and ending.shows_town)
	_paper.visible = not _game.playing() and not town_shown and not _street.uncovers()


## A page's button, asked with the turn that page showed.
func _ask(turn: int, what: Asks.What) -> void:
	host.party_host.ask(what, turn)
	_follow()


func _finger() -> bool:
	return kind != Kind.TV and has_touch.call()


func _layout() -> void:
	_paper.size = get_viewport_rect().size
	var area := SafeArea.of(get_viewport(), safe)
	_street.lay_out(area)
	if title.visible:
		title.refresh(area)
	_hosting.lay_out(area)
	_game.lay_out(area)
	_points.lay_out(area)
	_pause.lay_out(area)
	joining.lay_out(area)
