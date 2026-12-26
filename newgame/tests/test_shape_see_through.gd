## The controls lie over the picture, so their faces are see-through and their words stay readable over every color
## under them. Contrast is worked here by the sRGB luminance rule, over a face blended with what lies behind it.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Library := preload("res://tools/puzzle_library.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Readability := preload("res://tests/readability.gd")

const PHONE := Vector2i(956, 440)
## "Fills at most about half opaque", and words at least this far from what is behind them.
const MOST_OPAQUE := 0.55
const LEAST_CONTRAST := 4.5


func _scene() -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = true
	await mount(scene, PHONE)
	scene.set_process(false)
	scene.start(Loader.new().load_puzzle("train"))
	return scene


## The face of each control as it is drawn at rest, by name.
func _faces(scene: Scene) -> Dictionary[String, StyleBoxFlat]:
	var out: Dictionary[String, StyleBoxFlat] = {}
	for part: Control in [scene.pad.grab, scene.pad.turn_ccw, scene.pad.turn_cw, scene.clock]:
		out[String(part.name)] = part.get_theme_stylebox("panel") as StyleBoxFlat
	out["Back"] = scene.back.get_theme_stylebox("normal") as StyleBoxFlat
	return out


## Every color that may lie under a control: the pieces of all puzzles, the board, its lines and the shelf's wood.
func _behind() -> Array[Color]:
	var out: Array[Color] = [Kit.CREAM, Kit.INK, Kit.WOOD, Kit.PLAZA]
	for puzzle in Library.read("res://data/shape").puzzles:
		for piece in puzzle.pieces:
			if not out.has(piece.color):
				out.append(piece.color)
	return out


func test_every_control_is_see_through_and_its_words_read_over_every_color() -> void:
	var scene: Scene = await _scene()
	var faces := _faces(scene)
	var behind := _behind()
	check(behind.size() >= 16, "%d colors" % behind.size())
	for part: String in faces:
		var face := faces[part].bg_color
		check(face.a <= MOST_OPAQUE, "%s: alpha %.2f" % [part, face.a])
		check(faces[part].border_color.a >= 1.0, "%s: faint outline" % part)
		for color in behind:
			var mixed := color.blend(face)
			var a := Readability._lum(Color(mixed, 1.0))
			var b := Readability._lum(scene.pad.grab.label.get_theme_color("font_color"))
			var contrast := (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
			check(contrast >= LEAST_CONTRAST, "%s over %s: contrast %.2f" % [part, color.to_html(false), contrast])


func test_a_held_button_is_more_solid() -> void:
	var scene: Scene = await _scene()
	var rest := (scene.pad.grab.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a
	scene.pad.grab.set_down(true)
	var held := (scene.pad.grab.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a
	check(held >= rest + 0.2, "rest %.2f, held %.2f" % [rest, held])
	var pressed := (scene.back.get_theme_stylebox("pressed") as StyleBoxFlat).bg_color.a
	var normal := (scene.back.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.a
	check(pressed >= normal + 0.2, "Back %.2f, held %.2f" % [normal, pressed])
