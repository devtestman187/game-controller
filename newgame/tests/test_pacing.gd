## The frame rate when the app around the game paces the display (the iPhone host): the game asks for a rate through
## the environment and leaves the engine's own cap at 0. Without the flag nothing changes.
extends "res://tests/case.gd"

const Flags := preload("res://scripts/flags.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const FakePacer := preload("res://tests/fake_pacer.gd")
const Speed := preload("res://scripts/speed.gd")


func _graphics(hz: float, pacer: FakePacer, args: Array = ["--host-paces"]) -> Graphics:
	var g := Graphics.new(FakeFile.new(), func() -> float: return hz, Graphics.Kind.MOBILE, FakeGpu.new(), pacer)
	g.use_flags(Flags.parse(PackedStringArray(args)))
	return g


func test_the_flag_is_taken_and_the_older_flags_still_work() -> void:
	var f := Flags.parse(PackedStringArray(["--host-paces", "--fps=max", "--feed-port=1"]))
	eq(f.host_paces, true, "paced")
	eq(f.fps, "max", "fps")
	eq(f.embedded, true, "embedded")
	eq(f.errors, [] as Array[String], "errors")
	eq(Flags.parse(PackedStringArray([])).host_paces, false, "not by default")
	var bad := Flags.parse(PackedStringArray(["--host-paces=0"]))
	eq(bad.host_paces, false, "a value is not taken")
	eq(bad.errors.size(), 1, "and is reported")


func test_paced_on_a_120_screen_asks_60_and_leaves_the_engine_uncapped() -> void:
	var pacer := FakePacer.new()
	var g := _graphics(120.0, pacer)
	Engine.max_fps = 33
	g.apply_rate()
	eq(pacer.asked, ["60"] as Array[String], "asked")
	eq(Engine.max_fps, 0, "no engine cap")
	g.restore_rate()
	eq(Engine.max_fps, 33, "put back")
	Engine.max_fps = 0


func test_paced_the_toggle_asks_for_the_screen_rate_and_back() -> void:
	var pacer := FakePacer.new()
	var g := _graphics(120.0, pacer)
	g.apply_rate()
	g.set_high_fps(true)
	g.apply_rate()
	eq(Engine.max_fps, 0, "on: no engine cap")
	g.set_high_fps(false)
	g.apply_rate()
	eq(pacer.asked, ["60", "0", "60"] as Array[String], "off, on, off")
	eq(Engine.max_fps, 0, "off: no engine cap")
	g.restore_rate()


func test_paced_the_wish_is_written_once_per_change() -> void:
	var pacer := FakePacer.new()
	var g := _graphics(120.0, pacer)
	g.apply_rate()
	g.apply_rate()
	var view := SubViewport.new()
	g.apply(view)
	g.restore()
	eq(pacer.asked, ["60"] as Array[String], "one write")
	eq(Engine.max_fps, 0, "no engine cap in a scene")
	g.restore_rate()
	view.free()


func test_paced_on_a_60_screen_asks_for_the_screen_rate() -> void:
	for on: bool in [false, true]:
		var pacer := FakePacer.new()
		var g := _graphics(60.0, pacer)
		g.set_high_fps(on)
		g.apply_rate()
		eq(pacer.asked, ["0"] as Array[String], "choice %s" % on)
		g.restore_rate()


## A scene run on its own puts the wish back as it was, here never set.
func test_paced_restore_puts_the_wish_back() -> void:
	var pacer := FakePacer.new()
	var g := _graphics(120.0, pacer)
	var view := SubViewport.new()
	g.apply(view)
	g.restore()
	eq(pacer.asked, ["60", ""] as Array[String], "asked, then put back")
	view.free()


func test_paced_two_applies_then_restore_put_the_first_wish_back() -> void:
	var pacer := FakePacer.new()
	var g := _graphics(120.0, pacer)
	var view := SubViewport.new()
	g.apply(view)
	g.apply(view)
	g.restore()
	eq(pacer.asked, ["60", ""] as Array[String], "asked once, then put back to never asked")
	view.free()


func test_paced_two_rate_applies_then_restore_put_the_first_wish_back() -> void:
	var pacer := FakePacer.new()
	var g := _graphics(120.0, pacer)
	g.apply_rate()
	g.apply_rate()
	g.restore_rate()
	eq(pacer.asked, ["60", ""] as Array[String], "asked once, then put back to never asked")


func test_not_paced_the_cap_is_the_engines_and_nothing_is_asked() -> void:
	var pacer := FakePacer.new()
	var g := _graphics(120.0, pacer, [])
	g.apply_rate()
	eq(Engine.max_fps, 60, "choice off")
	g.set_high_fps(true)
	g.apply_rate()
	eq(Engine.max_fps, 0, "choice on")
	g.restore_rate()
	eq(pacer.asked, [] as Array[String], "nothing asked")


func test_paced_words_and_fields_say_asked_applied_and_cap() -> void:
	var g := _graphics(120.0, FakePacer.new("60"))
	g.apply_rate()
	eq(g.pacing_words(), "host paces yes, asked 60, applied 60, max_fps 0", "words")
	eq(g.pacing_fields(), {"host_paces": 1, "rate_asked": "60", "rate_applied": "60", "max_fps": 0}, "fields")
	g.restore_rate()


func test_not_paced_words_say_no_and_name_the_cap() -> void:
	var g := _graphics(120.0, FakePacer.new(), [])
	g.apply_rate()
	eq(g.pacing_words(), "host paces no, asked none, applied none, max_fps 60", "words")
	eq(g.pacing_fields(), {"host_paces": 0, "rate_asked": "none", "rate_applied": "none", "max_fps": 60}, "fields")
	g.restore_rate()


func test_the_speed_line_and_panel_say_how_the_run_was_paced() -> void:
	var scene: Speed = (load("res://scenes/speed.tscn") as PackedScene).instantiate()
	scene.set("flags", Flags.parse(PackedStringArray(["--host-paces", "--seconds=2"])))
	scene.set("graphics", _graphics(120.0, FakePacer.new("60")))
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	scene.advance(2.1)
	for field: String in [" host_paces=1", " rate_asked=60", " rate_applied=60", " max_fps=0"]:
		check(scene.final_line.contains(field), "'%s' missing: %s" % [field, scene.final_line])
	var texts: Array[String] = []
	for label: Node in scene.hud.find_child("SpeedPanel", true, false).get_children():
		texts.append((label as Label).text)
	check(texts.has("host paces yes, asked 60, applied 60, max_fps 0"), "row missing in %s" % [texts])
