## The town's signs are readable for a six year old at 1 to 8 lots on four screens, with ordinary names and with the
## widest ones, with room kept above and below and without it: the game's readability check, no card over another, no
## sign over a card.
extends "res://tests/case.gd"

const Readability := preload("res://tests/readability.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const Signs := preload("res://scripts/town/town_signs.gd")
const SignData := preload("res://scripts/town/town_sign_data.gd")

const SCREENS: Array[Vector2i] = [Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1920, 1080)]
const ORDINARY: Array[String] = ["Ada", "Benjamin", "Cleo", "Dot", "Elliot", "Fern", "Gus", "Hazel"]
const WIDEST := "WWWWWWWWWW"
## The shares of the height kept for a join card and a button; none as well.
const BARS: Array[Vector2] = [Vector2.ZERO, Vector2(0.3, 0.24)]

var _all_away := false


# Every sign at once: the fullest a lot can be.
func _data(lot_count: int, widest: bool) -> Array[SignData]:
	var out: Array[SignData] = []
	for i in lot_count:
		var one: SignData = SignData.of(WIDEST if widest else ORDINARY[i], i, 999 if widest else i)
		one.more = 2
		one.ready = true
		one.away = _all_away or i % 2 == 0
		out.append(one)
	return out


func _shown_controls(signs: Signs, prefix: String) -> Array[Control]:
	var out: Array[Control] = []
	for child in signs.get_children():
		if String(child.name).begins_with(prefix) and (child as Control).visible:
			out.append(child as Control)
	return out


func _faults(signs: Signs, screen: Vector2, bars: Vector2, lot_count: int) -> Array[String]:
	var out: Array[String] = []
	var read: Dictionary = Readability.check(signs.get_parent(), screen)
	out.assign(read.faults)
	var cards := _shown_controls(signs, "Card")
	if cards.size() != lot_count:
		out.append("%d cards for %d lots" % [cards.size(), lot_count])
	var free := Rect2(0.0, screen.y * bars.x, screen.x, screen.y * (1.0 - bars.x - bars.y))
	var floating := _shown_controls(signs, "More")
	if floating.size() != lot_count:
		out.append("%d plus signs" % floating.size())
	var faces := 0
	for card in cards:
		var face := card.get_node_or_null("AwayFace") as Control
		var words := card.get_node_or_null("AwayWords") as Control
		if face != null and words != null and face.visible and words.visible:
			faces += 1
			if not card.get_global_rect().encloses(face.get_global_rect()) \
					or not card.get_global_rect().encloses(words.get_global_rect()):
				out.append("%s: its away sign reaches out of it" % card.name)
	var away := lot_count if _all_away else (lot_count + 1) / 2
	if faces != away:
		out.append("%d away signs in cards for %d away" % [faces, away])
	var all := cards + floating
	for i in all.size():
		var box := all[i].get_rect()
		if not free.grow(0.5).encloses(box):
			out.append("%s outside the free part: %s" % [all[i].name, box])
		for j in range(i + 1, all.size()):
			if box.intersects(all[j].get_rect()):
				out.append("%s over %s" % [all[i].name, all[j].name])
	return out


func _run(widest: bool, screen: Vector2i) -> void:
	var root := Node3D.new()
	var eye := Camera3D.new()
	eye.fov = Layout.FOV_DEG
	var signs := Signs.new()
	root.add_child(eye)
	root.add_child(signs)
	await mount(root, screen)
	eye.make_current()
	var size := Vector2(screen)
	for bars in BARS:
		for lot_count in range(1, Layout.LOTS_MOST + 1):
			var layout := Layout.new(lot_count)
			eye.transform = layout.camera(size, size.y * bars.x, size.y * bars.y)
			signs.show_signs(_data(lot_count, widest), layout, eye, size.y * bars.x, size.y * bars.y)
			var faults := _faults(signs, size, bars, lot_count)
			check(faults.is_empty(), "%d lots at %s, kept %s: %s" % [lot_count, screen, bars, "; ".join(faults.slice(0, 4))])


func test_ordinary_names_on_a_phone() -> void:
	await _run(false, SCREENS[0])


func test_ordinary_names_on_a_tablet_and_tvs() -> void:
	for screen: Vector2i in SCREENS.slice(1):
		await _run(false, screen)


func test_the_widest_names_on_a_phone() -> void:
	await _run(true, SCREENS[0])


func test_the_widest_names_on_a_tablet_and_tvs() -> void:
	for screen: Vector2i in SCREENS.slice(1):
		await _run(true, screen)


func test_every_player_away_with_the_widest_names() -> void:
	_all_away = true
	for screen: Vector2i in SCREENS:
		await _run(true, screen)
