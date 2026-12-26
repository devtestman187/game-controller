## Base of the tests of the big screen's Shape Race page: a host with players and no phones, the page over it, and the
## game stepped by hand. A picture moves the game by the given time and then tells the page, as the host would.
extends "res://tests/case.gd"

const ShapePage := preload("res://scripts/party/screens/shape_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const ShapeGame := preload("res://scripts/party/party_shape_game.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")

const TV := Vector2i(1920, 1080)
const TABLET := Vector2i(1280, 800)
## Far past what a search takes, so that one that hangs fails.
const MOST_WAITS := 2000
## Far past the building steps of any picture.
const MOST_STEPS := 200

var host: HostPage
var page: ShapePage
var shape: ShapeGame


func unmount() -> void:
	if shape != null:
		shape.stop()
		shape.drop_ahead()
	super()
	shape = null
	page = null
	host = null


## A hosted party of one player a side given, and the page up over it on a screen of this size.
func open(sides: Array, size := TV, finger := false, together := false) -> void:
	await open_host(sides, size, together)
	await put_up(size, finger)


func open_host(sides: Array, size := TV, together := false) -> void:
	host = HostPage.new()
	await mount(host, Vector2i(16, 16))
	check(host.start(), "hosting")
	host.open_party()
	host.set_process(false)
	var party := host.party_host.party
	for i in sides.size():
		party.join(i + 1, i + 1)
		party.player(i + 1).name = "P%d" % (i + 1)
	shape = host.party_host.shape
	shape.on_screen(Vector2(size), Rect2(Vector2.ZERO, Vector2(size)), false)
	# The party deals its sides only on its way to a round; the game is told these.
	shape.stand(PackedInt32Array(sides), together)
	for i in sides.size():
		shape.came(i + 1, i + 1)


func put_up(size := TV, finger := false, ahead: ShapePage.Ahead = null) -> void:
	page = ShapePage.new()
	page.finger = finger
	if ahead != null:
		page.ahead = ahead
	await mount(page, size)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.lay_out(Rect2(Vector2.ZERO, Vector2(size)))
	page.show_host(host)
	await settle()


## One picture of `ms`: the game, then the page.
func picture(ms := 0) -> void:
	shape.step(ms, ms / 1000.0)
	host.passed_s = ms / 1000.0
	host.stepped.emit()


func pictures(count: int, ms := 0) -> void:
	for i in count:
		picture(ms)


## Starts the game and waits for its match, then for the page to have built its picture of it.
func start(game_seed := 5) -> Match:
	if not shape.start(host.party_host.party.players, game_seed):
		check(false, "started")
		return null
	for i in MOST_WAITS:
		if shape.game_match != null:
			break
		OS.delay_msec(5)
		shape.step(0, 0.0)
	check(shape.game_match != null, "the match is there")
	built()
	return shape.game_match


func built() -> void:
	for i in MOST_STEPS:
		if page.ready_for_match():
			return
		picture()
	check(false, "the page built its picture")


## The first `count` pieces of a side sit in their targets.
func fill(side: int, count: int) -> void:
	var board := shape.game_match.boards[side]
	for i in count:
		board.lies[i].state = Lie.State.LOCKED
		board.lies[i].slot = i
		board.lies[i].pos = board.target_at(i)
		board.lies[i].angle_deg = board.puzzle.pieces[i].target_angle_deg
		if not board.placed_order.has(i):
			board.placed_order.append(i)


## Past the 3-2-1 of 3 s, so that the clock runs.
func play() -> void:
	pictures(30, 100)


## The visible words of the page, in tree order.
func words() -> Array[String]:
	var out: Array[String] = []
	for label: Label in page.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text != "":
			out.append(label.text)
	return out


func named(node_name: String) -> Node:
	var out := page.find_child(node_name, true, false)
	check(out != null, node_name + " is there")
	return out


func shown_text(node_name: String) -> String:
	var label := named(node_name) as Label
	return "" if label == null or not label.is_visible_in_tree() else label.text
