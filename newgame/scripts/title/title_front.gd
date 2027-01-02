## The title in front of the game while the rest is read: the title page over its street, built under the loading
## screen. A press is kept and shown until the code is in; a TV has no buttons but a small bar, and goes on by itself.
## Then `go`: start.gd makes the party's page, hands it given() and frees this in the same picture. It may load nothing
## of the party's pages or games (title_list.gd).
extends Control

## The street stands and has been drawn once: the loading screen may go.
signal shown
## The game is in: make the party's page now. &"" for no press, else a way in or a name from title_list.gd.
signal go(choice: StringName)

const CodeAhead := preload("res://scripts/code_ahead.gd")
const Graphics := preload("res://scripts/graphics.gd")
const LoadingScreen := preload("res://scripts/loading_screen.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Device := preload("res://scripts/device.gd")
const ShapeDevice := preload("res://scripts/shape/shape_device.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const Message := preload("res://scripts/join/message.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const TitleName := preload("res://scripts/title/title_name.gd")
const TitleWorld := preload("res://scripts/title/title_world.gd")
const TitleList := preload("res://scripts/title/title_list.gd")
const StepQueue := preload("res://scripts/step_queue.gd")

## The party page's kinds and ways in, said again because that page may not be loaded here; a test holds them equal.
enum Kind { PHONE, BIG, TV }
const MAIN_WAY: Dictionary[Kind, StringName] = {Kind.PHONE: &"join", Kind.BIG: &"host", Kind.TV: &"host"}
const OTHER_WAYS: Dictionary[Kind, Array] = {
	Kind.PHONE: [&"play", &"host"], Kind.BIG: [&"join", &"play"], Kind.TV: []}
## Reading that takes longer than this is left: the party's page then reads what it needs by itself. Counted in
## pictures, so that a pause by the system does not use it up.
const READ_LIMIT_S := 30.0
## The name is made next to the street, in about 20 pictures; after this many more the show begins without it.
const NAME_PICTURES := 120
## The most one picture counts for, so that the first one after a pause is not the whole pause.
const PICTURE_MOST_S := 0.25
## How long one picture builds at the title's street before the next is drawn: a bar at 25 pictures a second is calm
## enough, and a longer one would look stuck.
const BUILD_BUDGET_MS := 40
## The TV's bar: shares of the safe width and height, and its gap to the bottom.
const BAR_WIDE := 0.28
const BAR_HIGH := 0.035
const BAR_BOTTOM := 0.04

## What the title is made of; tests replace these.
static var own_world: Callable = func() -> TitleWorld: return TitleWorld.new()
static var own_reader: Callable = func() -> CodeAhead:
	return CodeAhead.new(CodeAhead.pages(default_kind.call() == Kind.TV))
static var own_title: Callable = func() -> Title: return Title.new()
static var own_kind: Callable = func() -> Kind: return _device_kind()
static var make_world: Callable = own_world
static var make_reader: Callable = own_reader
static var make_title: Callable = own_title
static var default_kind: Callable = own_kind
## Milliseconds since the app started; tests replace it.
static var own_clock: Callable = func() -> int: return Time.get_ticks_msec()
static var clock: Callable = own_clock

## Set before adding to the tree. The party's page takes the same object, so the screen's buffers are made once.
var graphics: Graphics
## The same, for the safe area (safe_area.gd).
var safe: Variant = null
var kind: Kind
var world: TitleWorld
var title: Title
## Reads the rest of the game; null until the title is up.
var reader: CodeAhead
## The games' effects were drawn here, under the paper.
var drew_effects := false

var _steps := StepQueue.new()
var _drawn := false
## Pictures waited for the name's own picture so far.
var _waited := 0
var _code_in := false
var _read_s := 0.0
## The button that was pressed before the game was in; &"" for none.
var _waiting: StringName = &""
var _ok := false
var _gone := false
## What was chosen and what had the focus when the party's page was asked for; unset until then.
var _choice: StringName = &""
var _focused := ""
var _handed := false
## Fingers, the mouse's button and OK that are down: the page is not changed under one.
var _held: Dictionary[String, bool] = {}
var _bar: Panel = null
var _fill: Panel = null
## The title's music (title_music.gd), a child of the start page until the party's page takes it over; and what reads
## its file, once the title stands.
var _music: Node = null
var _music_reader: CodeAhead = null
var _away := false


func _ready() -> void:
	name = "TitleFront"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	kind = default_kind.call()
	graphics.keep(get_viewport())
	_build_page()
	world = make_world.call()
	world.own_look = _own_look()
	world.name_sign = _name_sign()
	add_child(world)
	_steps.add_steps(world.steps())
	resized.connect(_layout)
	_layout()


func _exit_tree() -> void:
	if reader != null:
		reader.stop()
	if _music_reader != null:
		_music_reader.stop()
	# Still here: no party page took it over.
	if _music != null:
		_music.queue_free()
	# Handed over, the party's page holds the claim.
	if not _handed:
		graphics.release()


func _process(delta: float) -> void:
	if reader == null:
		_build()
		return
	# The title's first picture has been drawn by now.
	_start_music()
	_read(delta)
	if _gone:
		return
	if kind == Kind.TV:
		_show_bar()
	elif _waiting != &"":
		title.fill(_waiting, reader.share())
	if _ready_to_go():
		_leave()


func _input(event: InputEvent) -> void:
	_note_held(event)
	if kind == Kind.TV and event.is_action_pressed("ui_accept"):
		_ok = true
		get_viewport().set_input_as_handled()
	# As the party's page does: one push of a pad's stick moves one button.
	elif title.holds_back(event):
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# A release that happens while the app is away is never heard.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held.clear()
	# A player made while the app is away has heard nothing of it; one that is there hears it itself.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_away = true
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		_away = false


## Back takes a waiting choice away, and does nothing once the party's page is on its way. False when nothing waits:
## Back then leaves the app, as on the party's title.
func go_back() -> bool:
	if _gone:
		return true
	if _waiting == &"":
		return false
	_waiting = &""
	title.fill(&"", 0.0)
	return true


## What the party's page is given before it enters the tree; asked right before it is made.
func given() -> Dictionary:
	var focused := get_viewport().gui_get_focus_owner()
	_focused = "" if focused == null else str(focused.name)
	var way := &"" if _choice == TitleList.SETTINGS else _choice
	return {"title_world": world, "chosen_ahead": way, "kind": kind}


## The party's page has just been added over this one.
func hand_to(page: Node) -> void:
	var gate := page.find_child("MusicGate", false, false)
	if _music != null and gate != null:
		gate.call("take_over", _music)
		_music = null
	var page_title: Control = page.get("title")
	if _choice == TitleList.SETTINGS:
		var settings: Button = page_title.get("settings")
		settings.pressed.emit()
	if _choice != &"":
		return
	# Nothing changes for the player: the new page takes a press at once, and the same button stays focused.
	page.call("pass_time", 0.0)
	page.call("pass_time", INF)
	var same := page_title.find_child(_focused, false, false) as Button if _focused != "" else null
	if same != null:
		same.grab_focus()


func _build_page() -> void:
	title = make_title.call()
	var others: Array[StringName] = []
	others.assign(OTHER_WAYS[kind])
	title.build(MAIN_WAY[kind], others)
	title.add_settings().pressed.connect(_choose.bind(TitleList.SETTINGS))
	title.chosen.connect(_choose)
	title.test_pages.connect(_choose.bind(TitleList.TEST_PAGES))
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(title)
	if kind != Kind.TV:
		return
	title.show_buttons(false)
	_bar = Panel.new()
	_bar.name = "Bar"
	add_child(_bar)
	_fill = Panel.new()
	_bar.add_child(_fill)


# As many steps a picture as fit in the budget (the loading screen covers it, and nothing on that moves but the bar),
# then one picture with all of it under the loading screen, and then the title is up.
func _build() -> void:
	if not _steps.is_empty():
		_steps.step_for(BUILD_BUDGET_MS, clock)
		return
	if world.name_sign != null and not world.name_sign.is_ready() and _waited < NAME_PICTURES:
		_waited += 1
		return
	if not _drawn:
		_drawn = true
		return
	reader = make_reader.call()
	_layout()
	world.begin(true)
	if kind != Kind.TV:
		title.main.grab_focus()
	shown.emit()


func _read(delta: float) -> void:
	if _code_in:
		return
	_read_s += minf(delta, PICTURE_MOST_S)
	_code_in = reader.poll()
	if not _code_in and _read_s >= READ_LIMIT_S:
		push_warning("the title gave up reading at %d %%" % int(reader.share() * 100.0))
		_code_in = true


func _start_music() -> void:
	if _music != null:
		return
	if _music_reader == null:
		var paths: Array[String] = [TitleList.MUSIC]
		_music_reader = CodeAhead.new(paths)
	if not _music_reader.poll():
		return
	_music = (load(TitleList.MUSIC) as GDScript).new()
	get_parent().add_child(_music, false, Node.INTERNAL_MODE_BACK)
	_music.call("set_away", _away)


func _ready_to_go() -> bool:
	if not _code_in or not _held.is_empty():
		return false
	if kind == Kind.TV:
		return _ok or world.is_show_over()
	# Making the party's page stops the picture for a moment: a press is worth that, else a calm one is waited for.
	return _waiting != &"" or world.is_calm()


func _leave() -> void:
	_gone = true
	if kind != Kind.TV:
		_go()
		return
	# The TV goes to the lobby now: the games' effects are drawn under the paper on the way there.
	var cover: LoadingScreen = LoadingScreen.under_paper(safe)
	cover.done.connect(func() -> void:
		drew_effects = true
		world.visible = true
		# It fades over the lobby, and so must not be freed with this title.
		cover.reparent(get_parent())
		_go())
	world.visible = false
	add_child(cover)


func _go() -> void:
	_choice = _waiting
	_handed = _choice != TitleList.TEST_PAGES
	go.emit(_choice)


func _choose(choice: StringName) -> void:
	if not _gone:
		_waiting = choice


func _note_held(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var finger := event as InputEventScreenTouch
	var source := ""
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		source = "mouse"
	elif finger != null:
		source = "finger %d" % finger.index
	elif event.is_action("ui_accept"):
		source = "ok"
	if source == "":
		return
	if event.is_pressed():
		_held[source] = true
	else:
		_held.erase(source)


func _layout() -> void:
	var area := SafeArea.of(get_viewport(), safe)
	title.refresh(area)
	if reader != null:
		# A TV shows no buttons here: the street has the room down to the bar.
		var foot := Title.buttons_top(area)
		if kind == Kind.TV:
			foot = area.end.y - area.size.y * (BAR_BOTTOM * 2.0 + BAR_HIGH)
		world.lay_out(area, Title.name_rect(area).end.y, foot)
	if _bar == null:
		return
	_bar.size = Vector2(area.size.x * BAR_WIDE, area.size.y * BAR_HIGH)
	_bar.position = Vector2(area.get_center().x - _bar.size.x / 2.0,
		area.end.y - area.size.y * BAR_BOTTOM - _bar.size.y)
	LoadingScreen.dress_bar(_bar, _fill)


func _show_bar() -> void:
	LoadingScreen.fill_bar(_bar, _fill, reader.share())


# The name is the page's child; the street moves it.
func _name_sign() -> TitleName:
	for child: Node in title.get_children():
		if child is TitleName:
			return child as TitleName
	return null


# A phone's own toy waves: the color and hat its player wished.
func _own_look() -> PlayerLook:
	var wish: Message = JoinParty.saved_look() if kind == Kind.PHONE else null
	return null if wish == null else wish.own_look()


static func _device_kind() -> Kind:
	if Device.is_tv():
		return Kind.TV
	return Kind.PHONE if ShapeDevice.here() else Kind.BIG
