## Base of the title front's tests: the app started as itself, with a made-up street, a title page that says what it
## was told, and a reader that comes in when the test says.
extends "res://tests/case.gd"

const Start := preload("res://scripts/start.gd")
const TitleFront := preload("res://scripts/title/title_front.gd")
const TitleList := preload("res://scripts/title/title_list.gd")
const TitleWorld := preload("res://scripts/title/title_world.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const Step := preload("res://scripts/town/town_step.gd")
const CodeAhead := preload("res://scripts/code_ahead.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphics := preload("res://tests/fake_graphics_file.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")

const SCREEN := Vector2i(956, 440)
## How long a test waits for something to happen before it says it did not: far more than a busy PC takes.
const WAIT_MS := 20000


## A street of three steps whose show and calm the test sets.
class MadeWorld extends TitleWorld:
	var ran := 0
	var begun: Array[bool] = []
	var calm := false
	var over := false
	var laid: Array[float] = []

	func steps() -> Array[Step]:
		var out: Array[Step] = []
		for i in 3:
			out.append(Step.new("part %d" % i, func() -> void: ran += 1))
		return out

	func begin(show: bool) -> void:
		begun.append(show)

	func is_calm() -> bool:
		return calm

	func is_show_over() -> bool:
		return over

	func lay_out(_area: Rect2, name_bottom: float, buttons_top: float) -> void:
		laid = [name_bottom, buttons_top]


class MadeTitle extends Title:
	var filled: Array = [&"", 0.0]

	func fill(choice: StringName, share: float) -> void:
		filled = [choice, share]


## Four paths that come in one at a time, when the test says.
class Held extends CodeAhead:
	var got := 0
	var stopped := 0

	func poll() -> bool:
		return got >= 4

	func share() -> float:
		return got / 4.0

	func stop() -> void:
		stopped += 1


var held := Held.new()
var quits := 0
## Every party page the app made.
var parties: Array[Node] = []
## What was asked of each party page, in order.
var asked: Dictionary[Node, Array] = {}
## The made street of the app started last.
var world: MadeWorld


func unmount() -> void:
	super()
	TitleFront.make_world = TitleFront.own_world
	TitleFront.make_reader = TitleFront.own_reader
	TitleFront.make_title = TitleFront.own_title
	TitleFront.default_kind = TitleFront.own_kind
	TitleFront.clock = TitleFront.own_clock
	tree.current_scene = null


## The app as it starts itself, on a device of `kind`; returns when the title is up.
func app(kind: TitleFront.Kind, args: Array = []) -> Start:
	TitleFront.make_world = func() -> TitleWorld:
		world = MadeWorld.new()
		return world
	TitleFront.make_reader = func() -> CodeAhead: return held
	TitleFront.make_title = func() -> Title: return MadeTitle.new()
	TitleFront.default_kind = func() -> TitleFront.Kind: return kind
	var page := start(args)
	await until(func() -> bool: return world != null and not world.begun.is_empty())
	check(world != null and not world.begun.is_empty(), "the front builds its street and begins the show")
	await settle()
	return page


## The app mounted and started as the main scene, without a wait.
func start(args: Array = []) -> Start:
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray(args)
	page.results = SpeedResults.new(FakeResults.new())
	page.graphics = Graphics.new(FakeGraphics.new(""))
	page.quit_app = func() -> void: quits += 1
	page.child_entered_tree.connect(func(node: Node) -> void:
		if node.scene_file_path == Start.PARTY.path:
			parties.append(node)
			asked[node] = []
			node.connect("asked", func(way: StringName) -> void: asked[node].append(way)))
	# The engine makes a scene the current one before it is ready; only a child of the root can be that.
	tree.root.size = SCREEN
	tree.root.child_entered_tree.connect(func(node: Node) -> void:
		if node == page:
			tree.current_scene = page, CONNECT_ONE_SHOT)
	tree.root.add_child(page)
	_mounted.append(page)
	return page


func until(done: Callable) -> void:
	var from := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - from < WAIT_MS:
		await tree.process_frame


## All of the game's code is in.
func let_in() -> void:
	held.got = 4


## A finger's way: the mouse's left button on the middle of `on`, down or up.
func touch(on: Control, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = on.get_global_rect().get_center()
	e.pressed = down
	on.get_viewport().push_input(e, true)


func ok(page: Control) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = "ui_accept"
		e.pressed = down
		page.get_viewport().push_input(e)


func button(page: Start, name: String) -> Button:
	var title: Control = page.front.get("title")
	return title.find_child(name, false, false) as Button


## The way in this party page was asked for, once; &"" for none.
func choice_of(party: Node) -> StringName:
	check(asked[party].size() <= 1, "asked more than once: %s" % [asked[party]])
	return &"" if asked[party].is_empty() else asked[party][0]
