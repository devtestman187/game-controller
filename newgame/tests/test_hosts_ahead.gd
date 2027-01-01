## All the sounds of a party are asked for a few at a time: the hosts' lines, the effects and the engines together cost
## no picture more than 2 ms, and all are there within a few seconds.
extends "res://tests/case.gd"

const Player := preload("res://scripts/sound/effects_player.gd")
const Engines := preload("res://scripts/sound/engine_sounds.gd")
const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Rally := preload("res://scripts/party/screens/hosts_rally.gd")
const Shape := preload("res://scripts/party/screens/hosts_shape.gd")
const FakeLoader := preload("res://tests/fake_music_loader.gd")
const AskAhead := preload("res://scripts/sound/ask_ahead.gd")

const STEP_S := 0.016
## The effects' files by kind (2 firework, 1 show, 4 + 6 + 4 + 4 crowds, 3 tire, 2 gravel, 2 bump, 1 hedge, 1 takeoff,
## 1 landing, 2 boost, 2 bolt, 1 count, 1 go), the engines' 8 types of 6 loops and the Rally's 66 lines with 3 numbered
## takes each.
const EFFECT_FILES := 37
const ENGINE_FILES := 48
const RALLY_LINES := 66
const SHAPE_LINES := 23
const TAKES := 3
## A made-up file takes this long to ask for: a picture's 200 us then have room for 2 (150 and 300).
const SLOW_US := 150
const SLOW_A_PICTURE := 2
## At one a picture, where a busy PC stretches the asking, the most looks there are (198) still fit.
const MOST_PICTURES := 250
const MOST_MS := 2.0


## A loader whose asking costs time, as a real one's does.
class SlowLoader extends "res://tests/fake_music_loader.gd":
	func start(path: String) -> void:
		var until := Time.get_ticks_usec() + SLOW_US
		while Time.get_ticks_usec() < until:
			pass
		super(path)


var _looked := 0


# The three players, off the clock: each picture is stepped by hand.
func _players(real: bool) -> Array[Node]:
	AskAhead.picture_us = AskAhead.PICTURE_US
	var player := Player.new()
	var engines := Engines.new()
	var talk := Talk.new()
	if not real:
		player.loader = SlowLoader.new()
		engines.loader = SlowLoader.new()
		talk.takes.loader = FakeLoader.new()
		talk.takes.exists = func(path: String) -> bool:
			var until := Time.get_ticks_usec() + SLOW_US
			while Time.get_ticks_usec() < until:
				pass
			_looked += 1
			return path.ends_with("-1.ogg")
	talk.set_on(true)
	var out: Array[Node] = [player, engines, talk]
	for node in out:
		tree.root.add_child(node)
		node.set_process(false)
	return out


func _let_go(nodes: Array[Node]) -> void:
	for node in nodes:
		tree.root.remove_child(node)
		node.queue_free()


func _step(nodes: Array[Node]) -> void:
	for node in nodes:
		node.call("step", STEP_S)


func test_a_picture_asks_only_until_its_time_is_used_and_all_come() -> void:
	var nodes := _players(false)
	var player: Player = nodes[0]
	var engines: Engines = nodes[1]
	var talk: Talk = nodes[2]
	var effects_loader: FakeLoader = player.loader
	var engines_loader: FakeLoader = engines.loader
	var most := [0, 0, 0]
	var before := [0, 0, 0]
	player.load_ahead()
	engines.load_ahead()
	talk.load_ahead(Rally.slugs())
	for i in MOST_PICTURES:
		_step(nodes)
		var now := [effects_loader.asked.size(), engines_loader.asked.size(), _looked]
		for part in 3:
			most[part] = maxi(most[part], now[part] - before[part])
		before = now
	check(most.all(func(count: int) -> bool: return count <= SLOW_A_PICTURE),
		"the most in a picture (effects, engines, looks for takes): %s" % [most])
	eq(before, [EFFECT_FILES, ENGINE_FILES, RALLY_LINES * TAKES], "all of them")
	var voices: FakeLoader = talk.takes.loader
	eq([effects_loader.taken.size(), engines_loader.taken.size(), voices.taken.size()],
		[EFFECT_FILES, ENGINE_FILES, RALLY_LINES], "all have come")
	_let_go(nodes)


func test_asking_for_the_same_again_asks_for_nothing_more() -> void:
	var nodes := _players(false)
	var talk: Talk = nodes[2]
	var player: Player = nodes[0]
	for i in 2:
		player.load_ahead()
		talk.load_ahead(Shape.slugs())
	for i in MOST_PICTURES:
		_step(nodes)
		if i == 0:
			player.load_ahead()
			talk.load_ahead(Shape.slugs())
	var loader: FakeLoader = player.loader
	eq([loader.asked.size(), _looked], [EFFECT_FILES, SHAPE_LINES * TAKES], "each once")
	_let_go(nodes)


func test_a_line_taken_while_its_takes_are_still_looked_for_gets_them_all_later() -> void:
	var nodes := _players(false)
	var talk: Talk = nodes[2]
	talk.takes.exists = func(_path: String) -> bool: return true
	talk.takes.loader = SlowLoader.new()
	# Two lines, 6 files, 2 a picture: the first line is taken while it has only some.
	talk.load_ahead(["man-go", "man-count-1"] as Array[String])
	# One step takes what has been asked for: 2 of its 3.
	talk.step(0.0)
	check(talk.takes.take("man-go") != null, "one of the first two is there to take")
	for i in MOST_PICTURES:
		_step(nodes)
	var heard: Dictionary[AudioStream, bool] = {}
	for i in TAKES:
		heard[talk.takes.take("man-go")] = true
	eq([heard.size(), heard.has(null)], [TAKES, false], "each take of the line once in its turns")
	_let_go(nodes)


## With the real files: the dearest picture of the whole loading, and of the Shape Race's.
func test_no_picture_of_the_loading_costs_over_2_ms() -> void:
	var took := await smallest(_dearest, MOST_MS)
	check(took[0] <= MOST_MS, "a party's sounds: %.2f ms in a picture" % took[0])
	check(took[1] <= MOST_MS, "the Shape Race's lines: %.2f ms in a picture" % took[1])


func _dearest() -> Array[float]:
	var nodes := _players(true)
	var player: Player = nodes[0]
	var engines: Engines = nodes[1]
	var talk: Talk = nodes[2]
	var out: Array[float] = []
	var ask := _ms(func() -> void:
		player.load_ahead()
		engines.load_ahead()
		talk.load_ahead(Rally.slugs()))
	out.append(maxf(ask, await _dearest_picture(nodes)))
	ask = _ms(func() -> void: talk.load_ahead(Shape.slugs()))
	out.append(maxf(ask, await _dearest_picture(nodes)))
	check(talk.takes.take("man-count-3") != null and talk.takes.take("man-ready-set-build") != null, "they are there")
	_let_go(nodes)
	await tree.process_frame
	return out


func _dearest_picture(nodes: Array[Node]) -> float:
	var worst := 0.0
	for i in MOST_PICTURES:
		worst = maxf(worst, _ms(_step.bind(nodes)))
		await tree.process_frame
	return worst


func _ms(work: Callable) -> float:
	var from := Time.get_ticks_usec()
	work.call()
	return (Time.get_ticks_usec() - from) / 1000.0
