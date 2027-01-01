## The flat heads: every animal with every face and hat stays inside its picture, mouths sit in the middle, hats leave
## the eyes clear, eyes and mouths stand out from the face, and painting stays within its time.
extends "res://tests/case.gd"

const Head := preload("res://scripts/toys/head_picture.gd")
const Look := preload("res://scripts/toys/head_picture_look.gd")
const Shape := preload("res://scripts/toys/head_picture_shape.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Raster := preload("res://scripts/toys/head_picture_raster.gd")

const ANIMALS: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]
const FACES: Array[String] = ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"]
const HATS: Array[String] = ["none", "antenna", "bow", "cap", "tuft", "party"]
const BLUE := Color("#3494f3")
## The brief's limit for a head at its own size, and for one step of a large one.
const LIMIT_MS := 8.0
const WHOLE_LIMIT_MS := 12.0
const LARGE := 5
## The brief's contrast between eyes or mouth and the face.
const CONTRAST := 3.0


func _looks() -> Array[Look]:
	var out: Array[Look] = []
	for animal in ANIMALS:
		for face in FACES:
			for hat in HATS:
				out.append(Look.new(animal, face, hat))
	return out


## The box round the parts with this tag, or an empty one when there are none.
func _box(parts: Array[Shape], tag: StringName) -> Rect2:
	var box := Rect2()
	for part in parts:
		if part.tag == tag:
			box = part.bounds() if box.size == Vector2.ZERO else box.merge(part.bounds())
	return box


func _name(look: Look, happy: bool) -> String:
	return "%s %s %s%s" % [look.animal, look.face, look.hat, " happy" if happy else ""]


func test_no_head_touches_the_edge_of_its_picture() -> void:
	eq(_looks().size(), 384, "8 animals, 8 faces, 6 hats")
	var touching: Array[String] = []
	var empty := 0
	for happy: bool in [false, true]:
		for look in _looks():
			Head.forget()
			var image := Head.paint(BLUE, look, happy).get_image()
			var used := image.get_used_rect()
			if used.size.x < 64 or used.size.y < 64:
				empty += 1
			elif used.position.x < 1 or used.position.y < 1 or used.end.x > 127 or used.end.y > 127:
				touching.append(_name(look, happy))
	eq(empty, 0, "heads smaller than half their picture")
	eq(touching.slice(0, 5), [] as Array[String], "%d heads touch the edge" % touching.size())


func test_every_mouth_is_in_the_middle_of_the_picture() -> void:
	var off: Array[String] = []
	for happy: bool in [false, true]:
		for look in _looks():
			var mouth := _box(Head.shapes(BLUE, look, happy), &"mouth")
			# The picture is 128 wide, so its middle is at 64; the brief allows 1 point.
			if mouth.size.x < 8.0 or absf(mouth.get_center().x - 64.0) > 1.0:
				off.append("%s: %s" % [_name(look, happy), mouth])
	eq(off.slice(0, 5), [] as Array[String], "%d mouths off the middle" % off.size())


func test_the_elephants_mouth_is_under_its_trunk() -> void:
	for face in FACES:
		var parts := Head.shapes(BLUE, Look.new("elephant", face, "none"))
		var trunk := _box(parts, &"nose")
		var mouth := _box(parts, &"mouth")
		check(absf(trunk.get_center().x - 64.0) <= 1.0, "%s: the trunk is in the middle: %s" % [face, trunk])
		check(mouth.size.y > 0.0 and mouth.position.y >= trunk.end.y - 1.0,
			"%s: the mouth %s is under the trunk %s" % [face, mouth, trunk])


func test_no_hat_covers_an_eye() -> void:
	var covered: Array[String] = []
	var eyeless := 0
	for happy: bool in [false, true]:
		for look in _looks():
			var parts := Head.shapes(BLUE, look, happy)
			var eyes: Array[Rect2] = []
			# Only a hat part painted after an eye can cover it: a frog's hats sit behind its eye bumps.
			for part in parts:
				if part.tag == &"eye" or part.tag == &"glasses":
					eyes.append(part.bounds())
				elif part.tag == &"hat" and eyes.any(part.bounds().intersects):
					covered.append(_name(look, happy))
					break
			if not parts.any(func(part: Shape) -> bool: return part.tag == &"eye" or part.tag == &"glasses"):
				eyeless += 1
	eq(eyeless, 0, "heads without eyes")
	eq(covered.slice(0, 5), [] as Array[String], "%d hats over eyes" % covered.size())


## The eyes' height on a frog, and how far above it a hat's lowest point may end: the bumps reach 20 points above it,
## so a hat that ends higher than 10 above hovers over them.
func test_a_frogs_hats_sit_down_between_its_eye_bumps() -> void:
	for hat: String in ["antenna", "bow", "cap", "tuft", "party"]:
		var parts := Head.shapes(BLUE, Look.new("frog", "smile", hat))
		var eyes := _box(parts, &"eye")
		var worn := _box(parts, &"hat")
		check(worn.end.y >= eyes.get_center().y - 10.0,
			"%s ends at %.1f, above the eyes' %.1f" % [hat, worn.end.y, eyes.get_center().y])


# The first row from `from` down that is as dark as the ink line in this column.
func _ink_top(image: Image, x: int, from: int) -> int:
	for y in range(from, image.get_height()):
		var color := image.get_pixel(x, y)
		if color.a > 0.9 and color.get_luminance() < 0.14:
			return y
	return -1


func test_the_plain_mouth_smiles() -> void:
	var parts := Head.shapes(BLUE, Look.new("bear", "smile", "none"))
	var mouth := _box(parts, &"mouth")
	var image := Head.paint(BLUE, Look.new("bear", "smile", "none")).get_image()
	var from := int(mouth.position.y) - 1
	var middle := _ink_top(image, 64, from)
	for x: int in [int(mouth.position.x) + 2, int(mouth.end.x) - 3]:
		var corner := _ink_top(image, x, from)
		check(corner > 0 and corner <= middle - 2, "mouth at x %d from y %d, middle from %d" % [x, corner, middle])


# The winner's laugh: eyes as arches, so lower than the plain ones, and an open mouth with a tongue in it.
func test_the_laughing_head_has_arched_eyes_and_an_open_mouth_with_a_tongue() -> void:
	var look := Look.new("bear", "smile", "bow")
	var plain := Head.shapes(BLUE, look)
	var happy := Head.shapes(BLUE, look, true)
	check(_box(happy, &"eye").size.y < _box(plain, &"eye").size.y, "arches are lower than round eyes")
	var mouth := _box(happy, &"mouth")
	check(mouth.size.y > _box(plain, &"mouth").size.y, "the laughing mouth is open")
	var image := Head.paint(BLUE, look, true).get_image()
	var pink := 0
	for y in range(int(mouth.position.y), int(mouth.end.y)):
		for x in range(int(mouth.position.x), int(mouth.end.x)):
			pink += 1 if image.get_pixel(x, y).is_equal_approx(Color("#f58c8c")) else 0
	check(pink > 40, "tongue pixels: %d" % pink)


func test_heads_of_one_size_look_about_equally_large() -> void:
	var smallest := INF
	var largest := 0.0
	for look in _looks():
		var skin := _box(Head.shapes(BLUE, look), &"skin").size.x
		smallest = minf(smallest, skin)
		largest = maxf(largest, skin)
	# The face is 72 points wide at full size; the tallest head may be drawn a fifth smaller.
	check(largest > 60.0 and smallest >= largest * 0.78, "faces from %.1f to %.1f points" % [smallest, largest])


func test_the_cool_glasses_and_the_halo_stay_on_a_happy_head() -> void:
	for animal in ANIMALS:
		var cool := Head.shapes(BLUE, Look.new(animal, "cool", "none"), true)
		check(_box(cool, &"glasses").size.x > 20.0, animal + ": happy and cool keeps the glasses")
		var angel := Head.shapes(BLUE, Look.new(animal, "angel", "party"), true)
		var halo := _box(angel, &"halo")
		check(halo.size.x > 20.0 and halo.get_center().y < _box(angel, &"hat").position.y + 4.0,
			animal + ": happy and angel keeps the halo above the hat")


func test_unknown_names_give_bear_smile_and_no_hat() -> void:
	Head.forget()
	var plain := Head.paint(BLUE, Look.new("bear", "smile", "none"))
	eq(Head.paint(BLUE, Look.new("yak", "frown", "crown")) == plain, true, "unknown names, the plain picture")
	check(plain.get_image().get_used_rect().size.x > 64, "the plain picture shows a head")


func test_no_two_looks_share_a_kept_picture() -> void:
	Head.forget()
	var base := Look.new("cat", "wink", "cap")
	var pictures: Array[Texture2D] = [Head.paint(BLUE, base), Head.paint(Color("#f20000"), base),
		Head.paint(BLUE, Look.new("dog", "wink", "cap")), Head.paint(BLUE, Look.new("cat", "star", "cap")),
		Head.paint(BLUE, Look.new("cat", "wink", "bow")), Head.paint(BLUE, base, true),
		Head.paint(BLUE, base, false, 2)]
	var different: Dictionary[Texture2D, bool] = {}
	for picture in pictures:
		different[picture] = true
	eq(different.size(), 7, "pictures for 7 different looks")
	eq(Head.kept(), 7, "kept")
	eq(Head.paint(BLUE, base) == pictures[0], true, "the same look again is the same picture")
	eq(pictures[6].get_width(), 256, "2 times 128")


func _channel(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


## WCAG's relative luminance.
func _light(c: Color) -> float:
	return 0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b)


## The best contrast against `skin` of any solid point in the box.
func _best(image: Image, box: Rect2, skin: Color) -> float:
	var best := 1.0
	for y in range(int(box.position.y), int(box.end.y)):
		for x in range(int(box.position.x), int(box.end.x)):
			var c := image.get_pixel(x, y)
			if c.a > 0.99:
				var high := maxf(_light(c), _light(skin))
				var low := minf(_light(c), _light(skin))
				best = maxf(best, (high + 0.05) / (low + 0.05))
	return best


func test_eyes_and_mouths_stand_out_from_every_color() -> void:
	var faint: Array[String] = []
	for set_number in 3:
		for number in 8:
			var color := PlayerColors.of_set(set_number, number)
			for face in FACES:
				var look := Look.new("bear", face, "none")
				var image := Head.paint(color, look).get_image()
				var parts := Head.shapes(color, look)
				var face_box := _box(parts, &"skin")
				# The forehead, where no part of a face lies.
				var skin := image.get_pixel(64, int(face_box.position.y) + 4)
				for tag: StringName in [&"eye", &"mouth"]:
					if face == "cool" and tag == &"eye":
						tag = &"glasses"
					if _best(image, _box(parts, tag), skin) < CONTRAST:
						faint.append("set %d color %d %s %s" % [set_number, number, face, tag])
	eq(faint.slice(0, 5), [] as Array[String], "%d faint parts" % faint.size())


## The longest of the steps of one head, in ms.
func _longest_step_ms(look: Look, times: int) -> float:
	return (await smallest(_go_ms.bind(look, times), LIMIT_MS))[0]


## One go: a head painted anew, and its longest step in ms.
func _go_ms(look: Look, times: int) -> Array[float]:
	Head.forget()
	var longest := 0
	for step in Head.steps(BLUE, look, false, times):
		var started := Time.get_ticks_usec()
		step.run.call()
		longest = maxi(longest, Time.get_ticks_usec() - started)
	return [longest / 1000.0]


func _heavy() -> Array[Look]:
	return [Look.new("lion", "googly", "party"), Look.new("elephant", "angel", "party"),
		Look.new("bunny", "star", "bow"), Look.new("dino", "teeth", "tuft")]


## What painting one head anew takes, in ms, as one part for smallest().
func _paint_ms(look: Look) -> Array[float]:
	Head.forget()
	var started := Time.get_ticks_usec()
	var picture := Head.paint(BLUE, look)
	var took: Array[float] = [(Time.get_ticks_usec() - started) / 1000.0]
	check(picture.get_image().get_used_rect().size.x > 64, "a head is painted")
	return took


## Longer than a step's 8 ms: a whole head at once is painted only where no picture is being built a step at a time
## (the big head in a tap, head pictures without steps), and takes up to 8.2 ms on a busy PC.
func test_a_whole_head_is_painted_within_12_ms() -> void:
	for look in _heavy():
		var best: float = (await smallest(_paint_ms.bind(look), WHOLE_LIMIT_MS))[0]
		check(best <= WHOLE_LIMIT_MS, "%s: %.2f ms, limit %.0f" % [_name(look, false), best, WHOLE_LIMIT_MS])


## Two halves, so that each step stays well under the 8 ms that one band of all 128 rows came close to or passed.
func test_a_head_at_its_own_size_is_painted_in_two_steps() -> void:
	var look := Look.new("frog", "tongue", "cap")
	Head.forget()
	var whole := Head.paint(BLUE, look).get_image()
	Head.forget()
	var steps := Head.steps(BLUE, look)
	# Two bands of 64 rows, and the step that puts them together.
	eq(steps.size(), 3, "steps")
	for i in range(steps.size() - 2, -1, -1):
		steps[i].run.call()
	steps[-1].run.call()
	check(whole.get_data() == Head.paint(BLUE, look).get_image().get_data(), "the same picture")
	# The same as all its rows painted in one go: no seam where the halves meet.
	var one := Image.create_empty(Head.SIDE, Head.SIDE, false, Image.FORMAT_RGBA8)
	for part in Head.shapes(BLUE, look):
		Raster.fill(one, part, 0)
	one.generate_mipmaps()
	check(one.get_data() == whole.get_data(), "the same as painted in one band")
	for heavy in _heavy():
		var longest := await _longest_step_ms(heavy, 1)
		check(longest <= LIMIT_MS, "%s: a step of %.2f ms, limit %.0f" % [_name(heavy, false), longest, LIMIT_MS])


func test_each_step_of_a_large_head_is_within_8_ms() -> void:
	for look in _heavy():
		var longest := await _longest_step_ms(look, LARGE)
		check(longest <= LIMIT_MS, "%s: a step of %.2f ms, limit %.0f" % [_name(look, false), longest, LIMIT_MS])
		check(Head.steps(BLUE, look, false, LARGE).is_empty(), "a painted head has no steps left")
		check(Head.kept() == 1, "the steps leave the picture kept")


func test_steps_in_any_order_and_twice_give_the_same_picture() -> void:
	var look := Look.new("frog", "tongue", "cap")
	Head.forget()
	var whole := Head.paint(BLUE, look, false, 2).get_image()
	Head.forget()
	var steps := Head.steps(BLUE, look, false, 2)
	check(steps.size() > 2, "a large head has several steps, got %d" % steps.size())
	for i in range(steps.size() - 2, -1, -1):
		steps[i].run.call()
		steps[i].run.call()
	eq(Head.kept(), 0, "nothing is kept before the last step")
	if not steps.is_empty():
		steps[-1].run.call()
	var parts := Head.paint(BLUE, look, false, 2).get_image()
	check(whole.get_data() == parts.get_data(), "the same picture")
	check(whole.get_used_rect().size.x > 128, "a head is painted")
