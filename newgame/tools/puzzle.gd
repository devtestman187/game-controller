## The puzzle tool's entry, run by puzzle.sh:
## godot --path newgame --script res://tools/puzzle.gd -- new|check|render ...
extends SceneTree

const Cli := preload("res://tools/puzzle_cli.gd")
const Library := preload("res://tools/puzzle_library.gd")
const Render := preload("res://tools/puzzle_render.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
## Ignored by git, and by Godot's import through the .gdignore above it.
const RENDER_DIR := "res://build/render"
const LIMIT_S := 60.0


func _initialize() -> void:
	create_timer(LIMIT_S).timeout.connect(quit.bind(Cli.FAILED))
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: Array[String] = []
	var code := Cli.NO_SUCH
	if args.size() == 2 and args[0] == "render":
		code = await _render(args[1], out)
	else:
		code = Cli.run(args, Loader.DATA_DIR.trim_suffix("/"), out)
	for line in out:
		printraw(line + "\n")
	quit(code)


func _render(id: String, out: Array[String]) -> int:
	var folder := Loader.DATA_DIR.trim_suffix("/")
	if not FileAccess.file_exists(folder.path_join(id + ".json")):
		out.append(Cli.no_puzzle(folder, id))
		return Cli.NO_SUCH
	var loader := Loader.new()
	var puzzle := loader.load_puzzle(id)
	if puzzle == null:
		out.append("%s: %s" % [id, loader.error])
		return Cli.FAILED
	DirAccess.make_dir_recursive_absolute(RENDER_DIR)
	var ignore := FileAccess.open(RENDER_DIR.get_base_dir().path_join(".gdignore"), FileAccess.WRITE)
	if ignore != null:
		ignore.close()
	var written := await Render.render(self, puzzle, RENDER_DIR)
	if written.is_empty():
		out.append("Could not write the pictures into %s" % Cli.label(RENDER_DIR))
		return Cli.FAILED
	for name in written:
		out.append("Wrote %s/%s" % [Cli.label(RENDER_DIR), name])
	out.append("Night is a stand-in: the game has no night look yet, so only the board takes the rule book's night color.")
	return Cli.OK_CODE
