## The pictures in "Colorblind mode" on a big screen: the same still scene of eight toys for each set, drawn once, with
## nothing but the colors different. The headless runner draws nothing, so the scene itself is read here; its pixels
## are checked in both renderers by hand.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Scene := preload("res://scripts/party/screens/color_scene.gd")
const Pictures := preload("res://scripts/party/screens/color_pictures.gd")
const Graphics := preload("res://scripts/graphics.gd")
const ColorHelp := preload("res://scripts/party/color_help.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")

const CHOICES: Array[String] = ["color_help_0", "color_help_1", "color_help_2"]
const BIG_SCREENS: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1080)]
## Name, kind, has a touch screen.
const BIG_FORMS: Array = [["big", Page.Kind.BIG, false], ["tv", Page.Kind.TV, false]]
## A finger's screen gets the phone's page, a tablet used as a player's phone too.
const FINGER_FORMS: Array = [["phone", Page.Kind.PHONE, true], ["tablet", Page.Kind.BIG, true]]
## The three sets as the job's page gives them, in color number order.
const SETS: Array = [
	["3494f3", "f58703", "8124bd", "1acfbe", "c8499d", "f6c924", "f20000", "2a8448"],
	["3899f9", "ff9625", "764dbd", "1cddee", "ec5da3", "fdf540", "96110c", "3e8a4c"],
	["279af2", "fe984f", "a15dc8", "0e7666", "f7348d", "f0d724", "a92d2f", "52f278"]]
## The picture's least width in logical px, by screen width and number of switches under the card. Worked out from the
## layout: a button is a third of the card (0.94 of the screen) less its margins, the picture that less the focus
## frame on each side; with two switches the card's height limits it instead.
const LEAST_WIDE := {1280: [325, 325, 290], 1920: [495, 495, 430]}

var _page: Page
var _drawn := 0


func unmount() -> void:
	_page = null
	super()


## Stands in for the renderer: a plain image, one for every scene asked for.
func _fake_renderer() -> void:
	_drawn = 0
	Pictures.grab = func(_view: SubViewport) -> Image:
		_drawn += 1
		return Image.create_empty(175, 100, false, Image.FORMAT_RGB8)


## switches: 0, 1 (the frame rate) or 2 (and the sharper picture).
func _open(form: Array, screen: Vector2i, switches := 0) -> void:
	_page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	_page.kind = form[1]
	_page.safe = Rect2(Vector2.ZERO, screen)
	var hz := 60.0 if switches == 0 else 120.0
	_page.graphics = Graphics.new(FakeGraphicsFile.new(), func() -> float: return hz, Graphics.Kind.MOBILE,
		FakeGpu.new("metal", "mobile", switches == 2))
	var touch: bool = form[2]
	_page.has_touch = func() -> bool: return touch
	await mount(_page, screen)
	if form[1] == Page.Kind.TV:
		_page.go_back()
		await settle()
	await _press("Settings")


func _seen(node_name: String) -> Button:
	for node: Node in _page.find_children(node_name, "Button", true, false):
		var b := node as Button
		if b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null


func _press(node_name: String) -> void:
	var b := _seen(node_name)
	check(b != null, "no button to press: " + node_name)
	if b == null:
		return
	past_fresh(b)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = b.get_global_rect().get_center()
		event.pressed = down
		b.get_viewport().push_input(event)
	await settle()


## The maker takes a frame a toy and a few more a set.
func _wait_for_pictures() -> void:
	for i in 15:
		await settle()


## A toy takes a few ms to build: eight in one frame would stop the page.
func test_the_toys_are_built_one_a_frame() -> void:
	var frames: Array[int] = []
	Pictures.grab = func(_view: SubViewport) -> Image:
		frames.append(Engine.get_process_frames())
		return Image.create_empty(175, 100, false, Image.FORMAT_RGB8)
	await _open(BIG_FORMS[0], BIG_SCREENS[0])
	await _wait_for_pictures()
	eq(frames.size(), 3, "one scene a set")
	for i in range(1, frames.size()):
		check(frames[i] - frames[i - 1] >= 8, "set %d drawn %d frames after the one before, want 8 or more" % [i,
			frames[i] - frames[i - 1]])


func _shown(choice: String, part: String) -> bool:
	var node := _seen(choice).get_node_or_null(part) as Control
	return node != null and node.visible


func test_a_big_screen_shows_a_picture_for_each_choice() -> void:
	_fake_renderer()
	for form: Array in BIG_FORMS:
		await _open(form, BIG_SCREENS[0])
		await _wait_for_pictures()
		for choice in CHOICES:
			check(_shown(choice, "Picture"), "%s has its picture on a %s" % [choice, form[0]])
			check(not _shown(choice, "Dots"), "%s has no dots under it on a %s" % [choice, form[0]])
		unmount()


func test_the_dots_hold_the_place_until_a_picture_is_drawn() -> void:
	await _open(BIG_FORMS[0], BIG_SCREENS[0])
	await _wait_for_pictures()
	for choice in CHOICES:
		check(_shown(choice, "Dots"), choice + " keeps its dots")
		check(not _shown(choice, "Picture"), choice + " shows no empty box")


func test_a_phones_page_keeps_its_dots_and_draws_nothing() -> void:
	_fake_renderer()
	for form: Array in FINGER_FORMS:
		await _open(form, Vector2i(844, 390) if form[0] == "phone" else BIG_SCREENS[0])
		await _wait_for_pictures()
		for choice in CHOICES:
			check(_shown(choice, "Dots"), "%s has its dots on a %s" % [choice, form[0]])
			check(not _shown(choice, "Picture"), "%s has no picture on a %s" % [choice, form[0]])
		unmount()
	eq(_drawn, 0, "scenes drawn for a finger's screen")


func test_the_pictures_are_drawn_once_and_kept() -> void:
	_fake_renderer()
	await _open(BIG_FORMS[0], BIG_SCREENS[0])
	await _wait_for_pictures()
	eq(_drawn, 3, "one scene a set")
	await _press("Back")
	await _press("Settings")
	for choice in CHOICES:
		check(_shown(choice, "Picture"), choice + " has its picture at once")
	await _wait_for_pictures()
	eq(_drawn, 3, "nothing drawn again")
	eq(_page.find_children("*", "SubViewport", true, false).size(), 0, "no scene left behind")


func test_leaving_before_the_pictures_are_drawn_is_safe() -> void:
	_fake_renderer()
	await _open(BIG_FORMS[0], BIG_SCREENS[0])
	await _press("Back")
	await _press("Settings")
	await _wait_for_pictures()
	for choice in CHOICES:
		check(_shown(choice, "Picture"), choice + " has its picture")


## Every node with where it stands and what it is set to, without the toys' meshes.
func _layout(view: SubViewport) -> Array[String]:
	var out: Array[String] = ["%s %d %d %s" % [view.size, view.msaa_3d, view.render_target_update_mode,
		view.own_world_3d]]
	for node: Node in view.find_children("*", "Node3D", true, false):
		var at := node as Node3D
		out.append("%s %s %s" % [view.get_path_to(node) if view.is_inside_tree() else node.name,
			node.get_class(), at.transform])
		if node is Camera3D:
			out.append("%d %s" % [(node as Camera3D).projection, (node as Camera3D).size])
		if node is DirectionalLight3D:
			var sun := node as DirectionalLight3D
			out.append("%s %s %s" % [sun.light_color, sun.light_energy, sun.shadow_enabled])
	for node: Node in view.find_children("*", "WorldEnvironment", true, false):
		var env := (node as WorldEnvironment).environment
		out.append("%s %s %s" % [env.background_color, env.ambient_light_color, env.ambient_light_energy])
	return out


func test_the_three_scenes_differ_in_the_colors_alone() -> void:
	var scenes: Array[SubViewport] = [Scene.build(0), Scene.build(1), Scene.build(2)]
	eq(_layout(scenes[1]), _layout(scenes[0]), "Red-green against Off")
	eq(_layout(scenes[2]), _layout(scenes[0]), "Blue-yellow against Off")
	var names: Array[String] = []
	for node in scenes[0].get_children():
		names.append(str(node.name))
	eq(names, ["Lawn", "Road", "Toy0", "Toy1", "Toy2", "Toy3", "Toy4", "Toy5", "Toy6", "Toy7", "Camera", "Sun",
		"Air"] as Array[String], "ground, eight toys, camera and light, nothing else")
	for view in scenes:
		view.free()


func _body(view: SubViewport, color: int) -> ArrayMesh:
	var node := view.get_node_or_null("Toy%d/Body" % color) as MeshInstance3D
	return null if node == null else node.mesh as ArrayMesh


func _has_color(mesh: ArrayMesh, html: String) -> bool:
	if mesh == null:
		return false
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for c in colors:
		if c.to_html(false) == html:
			return true
	return false


func test_each_toy_has_its_color_of_the_set() -> void:
	for set_number in 3:
		var view := Scene.build(set_number)
		for color in 8:
			check(_has_color(_body(view, color), SETS[set_number][color]),
				"toy %d of set %d is %s" % [color, set_number, SETS[set_number][color]])
		view.free()


## The town's own bear with no hat (so with ears) and arms down: the very same meshes.
func test_the_toys_are_the_towns_with_ears_and_arms_down() -> void:
	var view := Scene.build(0)
	var toys := Toy.new(Kit.new())
	for color in 8:
		var own := toys.make(PlayerLook.new(color, "none", "bear"))
		for part: String in ["Body", "ArmLeft", "ArmRight"]:
			var there := view.get_node_or_null("Toy%d/%s" % [color, part]) as MeshInstance3D
			check(there != null and there.mesh == (own.get_node(part) as MeshInstance3D).mesh,
				"%s of toy %d" % [part, color])
		own.free()
	view.free()


## The daylight of the approved pictures of the town: a warm sun without shadows and a cool light from all around.
func test_the_toys_stand_in_the_towns_daylight() -> void:
	var view := Scene.build(0)
	var sun := view.get_node("Sun") as DirectionalLight3D
	eq([sun.light_color.to_html(false), snappedf(sun.light_energy, 0.001), sun.shadow_enabled], ["fff2da", 0.62, false],
		"the sun")
	var air := (view.get_node("Air") as WorldEnvironment).environment
	eq([air.ambient_light_color.to_html(false), snappedf(air.ambient_light_energy, 0.001)], ["e8eeff", 0.5], "the air")
	view.free()


func test_two_rows_of_four_back_on_the_lawn_and_front_on_the_road() -> void:
	var view := Scene.build(0)
	eq(view.render_target_update_mode, SubViewport.UPDATE_ONCE, "drawn one time")
	eq(view.own_world_3d, true, "a world of its own")
	var camera := view.get_node_or_null("Camera") as Camera3D
	eq(-1 if camera == null else camera.projection, Camera3D.PROJECTION_ORTHOGONAL, "all the same size")
	var road := view.get_node_or_null("Road") as MeshInstance3D
	var lawn := view.get_node_or_null("Lawn") as MeshInstance3D
	if road == null or lawn == null:
		check(false, "lawn and road")
		view.free()
		return
	var grounds: Array[MeshInstance3D] = [road, lawn]
	var colors: Array[String] = ["e9e2d2", "9ad58c"]
	for i in 2:
		var paint := (grounds[i].mesh as PlaneMesh).material as StandardMaterial3D
		eq(paint.albedo_color.to_html(false), colors[i], "ground color")
	var road_from := road.position.z - (road.mesh as PlaneMesh).size.y / 2.0
	for color in 8:
		var at := (view.get_node("Toy%d" % color) as Node3D).position
		eq(at.z > road_from, color >= 4, "toy %d in the front row" % color)
		eq(at.x, (view.get_node("Toy%d" % (color % 4)) as Node3D).position.x, "columns, toy %d" % color)
		if color % 4 > 0:
			check(at.x > (view.get_node("Toy%d" % (color - 1)) as Node3D).position.x, "left to right, %d" % color)
	view.free()


func test_drawing_the_sets_leaves_the_set_in_use_and_other_pictures_alone() -> void:
	ColorHelp.choose(1)
	ColorHelp.follow_host(2)
	var head := Heads.of(0)
	var toys := Toy.new(Kit.new())
	var before := toys.make(PlayerLook.new(0))
	for set_number in 3:
		Scene.ready_toy(set_number, 0)
		Scene.build(set_number).free()
		eq(PlayerColors.active(), 2, "the host's set after set %d" % set_number)
	var after := toys.make(PlayerLook.new(0))
	check(Heads.of(0) == head, "the same head picture")
	check((after.get_node("Body") as MeshInstance3D).mesh == (before.get_node("Body") as MeshInstance3D).mesh,
		"the same toy")
	check(_has_color((after.get_node("Body") as MeshInstance3D).mesh as ArrayMesh, "279af2"), "still the host's blue")
	eq(ColorHelp.saved(), 1, "the own choice")
	before.free()
	after.free()


func _check_picture(b: Button, least: int, what: String) -> void:
	var picture := b.get_node_or_null("Picture") as Control
	check(picture != null and picture.visible, "a picture, " + what)
	if picture == null:
		return
	var box := picture.get_global_rect()
	var frame_px := roundf(b.get_viewport_rect().size.y * Parts.FOCUS_SHARE)
	check(b.get_global_rect().grow(0.5 - frame_px).encloses(box), "%s is under the frame, %s" % [box, what])
	for part: String in ["Words", "Tick"]:
		var other := b.get_node(part) as Control
		check(not other.visible or not other.get_global_rect().intersects(box), "%s on the picture, %s" % [part, what])
	check(box.size.x >= least, "the picture is %.0f px wide, want %d, %s" % [box.size.x, least, what])
	# The scene is 1.75 as wide as high: stretched, a toy would be another shape.
	check(absf(box.size.x / box.size.y - 1.75) < 0.01, "%s keeps its shape, %s" % [box.size, what])


func test_the_pictures_are_large_and_whole_with_any_number_of_switches() -> void:
	_fake_renderer()
	for form: Array in BIG_FORMS:
		for screen in BIG_SCREENS:
			for switches in 3:
				await _open(form, screen, switches)
				await _wait_for_pictures()
				var what := "%s at %s, %d switches" % [form[0], screen, switches]
				var card := _page.find_child("Row_color_help", true, false) as Control
				for name: String in ["Motion", "Upscale"]:
					var other := _seen(name)
					check(other == null or not other.get_global_rect().intersects(card.get_global_rect()),
						"%s under the card, %s" % [name, what])
				eq(int(_seen("Motion") != null) + int(_seen("Upscale") != null), switches, "switches, " + what)
				for choice in CHOICES:
					_check_picture(_seen(choice), LEAST_WIDE[screen.x][switches], "%s, %s" % [choice, what])
				unmount()
