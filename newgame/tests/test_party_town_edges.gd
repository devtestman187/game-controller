## The party's town has the saved edge smoothing, as the races and the trial do, and the screen's buffers are made anew
## only once: when the party's shell opens. The phone's own house has it too, and the loading screen draws with the same.
extends "res://tests/join_net_case.gd"

const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Start := preload("res://scripts/start.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const FakeResults := preload("res://tests/fake_results_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")

## Not the default 2x, so that the saved choice is what is seen.
const SAVED := '{"msaa": 4, "scale": 0.75}'
const SCREEN := Vector2i(1280, 800)
const FRAME_MS := 100
## Far past the end of a one-lap race.
const MOST_PICTURES := 1000


## Counts the writes that change the watched screen's smoothing: each makes its buffers anew.
class Counted extends "res://scripts/graphics.gd":
	var watched: Viewport = null
	var changes := 0

	# Overridden as it is the one place that writes: a change undone within one picture cannot be seen from outside.
	func _put(viewport: Viewport, samples: Viewport.MSAA, mode: Viewport.Scaling3DMode, scale: float) -> void:
		if viewport == watched and viewport.msaa_3d != samples:
			changes += 1
		super(viewport, samples, mode, scale)


var page: Page
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


func test_every_page_of_a_party_has_the_saved_smoothing_and_one_change_makes_it() -> void:
	var graphics := Counted.new(FakeGraphicsFile.new(SAVED))
	var vp := await _open(graphics, Page.Kind.BIG)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	_party().join(1, 1)
	page.host.party_host.options.laps = 1
	page.host.party_host.options.car_speed = 5.0
	page.lobby.refresh()
	await settle()
	var seen: Array = [["lobby", vp.msaa_3d]]
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	seen.append(["goal", vp.msaa_3d])
	past_goal(_party())
	await _picture()
	seen.append(["card", vp.msaa_3d])
	await _game(vp, seen)
	seen.append(["board", vp.msaa_3d])
	eq(_party().phase, Party.Phase.BOARD, "at the board")
	# The last game of the party: after its moment comes the end.
	_party().games_played = _party().length - 1
	_ask(Asks.What.NEXT)
	await _picture()
	await _game(vp, seen)
	eq(_party().phase, Party.Phase.END, "at the end")
	seen.append(["end", vp.msaa_3d])
	for at: Array in seen:
		eq(at[1], Viewport.MSAA_4X, "smoothing at %s" % at[0])
	eq(graphics.changes, 1, "changes of the screen's smoothing: one, as the party's shell opens")


func test_smoothing_saved_as_off_changes_nothing() -> void:
	var graphics := Counted.new(FakeGraphicsFile.new('{"msaa": 0}'))
	var vp := await _open(graphics, Page.Kind.TV)
	page.host.set_process(false)
	await settle()
	eq([vp.msaa_3d, graphics.changes], [Viewport.MSAA_DISABLED, 0], "off, and never written over")


func test_leaving_the_party_puts_the_screen_back() -> void:
	var vp := await _open(Counted.new(FakeGraphicsFile.new(SAVED)), Page.Kind.BIG)
	vp.remove_child(page)
	eq([vp.msaa_3d, vp.scaling_3d_scale], [Viewport.MSAA_DISABLED, 1.0], "as before the party")
	vp.add_child(page)


func test_a_joining_phone_s_own_house_has_the_saved_smoothing() -> void:
	NameFile.new().keep("Ava")
	await _open(Counted.new(FakeGraphicsFile.new(SAVED)), Page.Kind.PHONE)
	page.title.main.pressed.emit()
	await settle()
	check(joining(page).phone != null, "the phone's page")
	if joining(page).phone != null:
		eq(joining(page).phone.pages.lot.picture.msaa_3d, Viewport.MSAA_4X, "the house's picture")


func test_the_loading_screen_draws_as_the_town_is_then_drawn() -> void:
	var graphics := Counted.new(FakeGraphicsFile.new(SAVED))
	var start: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	start.args = PackedStringArray()
	start.results = SpeedResults.new(FakeResults.new())
	start.graphics = graphics
	start.preloads = true
	var vp := tree.root
	var before := [vp.msaa_3d, vp.scaling_3d_mode, vp.scaling_3d_scale]
	graphics.watched = vp
	_mounted.append(start)
	vp.add_child(start)
	# As the app's main scene it opens the party by itself once loading is done.
	tree.current_scene = start
	var loading := [vp.msaa_3d, vp.scaling_3d_mode, vp.scaling_3d_scale]
	var frames := 0
	while start.current == null and frames < 2000:
		await tree.process_frame
		frames += 1
	await settle()
	check(start.current is Page, "the party opened")
	eq([vp.msaa_3d, vp.scaling_3d_mode, vp.scaling_3d_scale], loading, "the town as the loading screen")
	# The saved choice: 4x, drawn at three quarters.
	eq(loading, [Viewport.MSAA_4X, Viewport.SCALING_3D_MODE_BILINEAR, 0.75], "loading")
	eq(graphics.changes, 1, "made once, not off and on again between loading and party")
	tree.current_scene = null
	_mounted.erase(start)
	vp.remove_child(start)
	start.queue_free()
	eq([vp.msaa_3d, vp.scaling_3d_mode, vp.scaling_3d_scale], before, "put back")


func test_the_claim_leaves_the_frame_cap_and_a_race_gives_the_picture_back() -> void:
	var graphics := Graphics.new(FakeGraphicsFile.new(SAVED), func() -> float: return 120.0)
	var view := SubViewport.new()
	var old_cap := Engine.max_fps
	Engine.max_fps = 144
	graphics.keep(view)
	eq([view.msaa_3d, view.scaling_3d_scale, Engine.max_fps], [Viewport.MSAA_4X, 0.75, 144], "claimed")
	graphics.apply(view)
	# 120 Hz with "Extra smooth" off: held to 60.
	eq(Engine.max_fps, 60, "the race's cap")
	graphics.restore()
	eq([view.msaa_3d, view.scaling_3d_scale, Engine.max_fps], [Viewport.MSAA_4X, 0.75, 144], "after the race")
	graphics.release()
	eq([view.msaa_3d, view.scaling_3d_scale], [Viewport.MSAA_DISABLED, 1.0], "released")
	Engine.max_fps = old_cap
	view.free()


func test_a_claim_released_under_a_race_is_undone_when_the_race_ends() -> void:
	var graphics := Graphics.new(FakeGraphicsFile.new(SAVED))
	var view := SubViewport.new()
	var old_cap := Engine.max_fps
	graphics.keep(view)
	graphics.apply(view)
	graphics.release()
	eq(view.msaa_3d, Viewport.MSAA_4X, "the race still draws")
	graphics.restore()
	eq([view.msaa_3d, view.scaling_3d_scale], [Viewport.MSAA_DISABLED, 1.0], "as before both")
	Engine.max_fps = old_cap
	view.free()


func test_sharper_picture_changes_the_claimed_screen_at_once() -> void:
	var graphics := Graphics.new(FakeGraphicsFile.new(""), Callable(), Graphics.Kind.MOBILE, FakeGpu.new())
	var view := SubViewport.new()
	graphics.keep(view)
	graphics.set_upscaling(true)
	# MetalFX draws from 0.67 of the screen (graphics.gd).
	eq([view.scaling_3d_mode, snappedf(view.scaling_3d_scale, 0.01)],
		[Viewport.SCALING_3D_MODE_METALFX_SPATIAL, 0.67], "on")
	graphics.set_upscaling(false)
	eq([view.scaling_3d_mode, view.scaling_3d_scale], [Viewport.SCALING_3D_MODE_BILINEAR, 1.0], "off")
	graphics.release()
	view.free()


func _open(graphics: Counted, kind: Page.Kind) -> SubViewport:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_town_edges.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.graphics = graphics
	page.has_touch = func() -> bool: return true
	var vp := SubViewport.new()
	vp.size = SCREEN
	graphics.watched = vp
	vp.add_child(page)
	tree.root.add_child(vp)
	_mounted.append(vp)
	await settle()
	return vp


# From the card through the race, its results and its moment.
func _game(vp: SubViewport, seen: Array) -> void:
	await _until(Party.Phase.GAME)
	seen.append(["race", vp.msaa_3d])
	await _until(Party.Phase.RESULTS)
	seen.append(["results", vp.msaa_3d])
	_ask(Asks.What.NEXT)
	await _picture()
	eq(_party().phase, Party.Phase.REWARD, "the moment")
	seen.append(["moment", vp.msaa_3d])
	# The moment's own time, passed at once.
	_party().step(8000)
	await _picture()


func _until(phase: Party.Phase) -> void:
	for i in MOST_PICTURES:
		if _party().phase == phase:
			break
		page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, phase, "phase")


func _picture() -> void:
	page.host.picture(FRAME_MS)
	await settle()


func _party() -> Party:
	return page.host.party_host.party


func _ask(what: Asks.What) -> void:
	check(page.host.party_host.ask(what, _party().turn), "asked")
