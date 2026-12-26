## Where the start's time goes: loads everything the start page brings in, the leaves first, and times each load.
##   godot --path newgame --script res://tests/measure_start.gd [-- <resource path>]
##   godot --path newgame --script res://tests/measure_start.gd -- --run
## starts the app as it starts itself: when the first picture is there, when the title is, and the longest stop between.
## This PC is many times faster than the TV, so read the shares, not the milliseconds.
extends SceneTree

const KINDS := {"gd": "scripts", "tscn": "scenes", "ttf": "fonts", "png": "pictures", "svg": "pictures",
	"jpg": "pictures", "gdshader": "shaders", "json": "data"}

const CodeAhead := preload("res://scripts/code_ahead.gd")
const STEP_MOST_MS := 8

var _preload := RegEx.create_from_string("(?m)^[^#\\n]*\\bpreload\\(\"(res://[^\"]+)\"\\)")
var _order: Array[String] = []
var _seen: Dictionary[String, bool] = {}


func _initialize() -> void:
	var booted := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	if args.has("--run"):
		_time_run.call_deferred(booted)
		return
	var root_path := args[0] if not args.is_empty() else "res://scenes/start.tscn"
	_walk(root_path)
	var count: Dictionary[String, int] = {}
	var bytes: Dictionary[String, int] = {}
	var spent: Dictionary[String, float] = {}
	var slowest: Array[Array] = []
	var held: Array[Resource] = []
	var total := 0.0
	for path in _order:
		var from := Time.get_ticks_usec()
		held.append(load(path))
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		var kind: String = KINDS.get(path.get_extension(), path.get_extension())
		# Scripts by folder, so that the table says which part of the game costs.
		if kind == "scripts":
			kind = path.get_base_dir().trim_prefix("res://")
		count[kind] = count.get(kind, 0) + 1
		bytes[kind] = bytes.get(kind, 0) + _size(path)
		spent[kind] = spent.get(kind, 0.0) + ms
		slowest.append([ms, path])
		total += ms
	print("START booted to this script: %d ms; %s brings %d files, %.0f ms" % [booted, root_path, _order.size(), total])
	for kind: String in spent:
		print("START %-22s count=%-4d kb=%-6d ms=%-7.1f share=%.0f%%" % [kind, count[kind], bytes[kind] / 1024,
			spent[kind], 100.0 * spent[kind] / total])
	slowest.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in slowest.slice(0, 10):
		print("START slow %.1f ms %s" % row)
	quit()


# A stop shows as a gap between two pictures that is longer than a refresh and a step.
func _time_run(booted: int) -> void:
	# With vsync, as on the TV: without it the main thread spins and starves the one that reads.
	var stop_ms := 1000.0 / DisplayServer.screen_get_refresh_rate() + STEP_MOST_MS
	var from := Time.get_ticks_msec()
	var page: Node = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	# The engine makes a scene the current one before it is ready, and only then does the app start with its title.
	root.child_entered_tree.connect(func(node: Node) -> void:
		if node == page:
			current_scene = page, CONNECT_ONE_SHOT)
	root.add_child(page)
	await RenderingServer.frame_post_draw
	var first := Time.get_ticks_msec()
	print("START run: booted %d ms, first picture %d ms later" % [booted, first - from])
	var last := Time.get_ticks_usec()
	var longest := 0.0
	var long_ones := 0
	var frames := 0
	while page.get_node_or_null("Loading") != null:
		await process_frame
		var now := Time.get_ticks_usec()
		var gap := (now - last) / 1000.0
		last = now
		frames += 1
		longest = maxf(longest, gap)
		if gap > stop_ms:
			long_ones += 1
			var loading := page.get_node_or_null("Loading")
			var at := "title"
			if loading != null:
				var reader: CodeAhead = loading.get("reader")
				at = "read %.2f" % reader.share()
			print("START stop %.1f ms at %d ms, %s, drawn %s" % [gap, Time.get_ticks_msec() - first, at,
				"-" if loading == null else str(loading.get("_next"))])
	print("START run: title %d ms after the first picture, %d pictures, longest gap %.1f ms, %d over %.1f ms" % [
		Time.get_ticks_msec() - first, frames, longest, long_ones, stop_ms])
	await _time_behind(page, first)
	quit()


# Behind the title: when the rest of the code is in, and how long the party's page then takes. The show is cut short
# by setting the street's clock past its end.
func _time_behind(page: Node, first: int) -> void:
	var front: Node = page.get("front")
	if front == null:
		return
	var reader: CodeAhead = front.get("reader")
	while reader.share() < 1.0:
		await process_frame
	var code_in := Time.get_ticks_msec()
	print("START run: code in %d ms after the first picture" % (code_in - first))
	var world: Node = front.get("world")
	world.set("time_s", 1000.0)
	while page.get("front") != null:
		await process_frame
	await RenderingServer.frame_post_draw
	print("START run: the party's page %d ms after that" % (Time.get_ticks_msec() - code_in))


# Post-order, so that each load is that file's own work.
func _walk(path: String) -> void:
	if _seen.has(path):
		return
	_seen[path] = true
	for dependency in ResourceLoader.get_dependencies(path):
		var parts := dependency.split("::")
		_walk(parts[parts.size() - 1])
	# A script's preloads are not among its dependencies, and they load with it.
	if path.get_extension() == "gd":
		for found: RegExMatch in _preload.search_all(FileAccess.get_file_as_string(path)):
			_walk(found.get_string(1))
	_order.append(path)


# The source file, or what the export holds of an imported one.
static func _size(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return 0 if file == null else file.get_length()
