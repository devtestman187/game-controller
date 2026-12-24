## How the party pages look: the main button filled in ink with white words, the others white with a thin ink frame,
## frames and corners that grow with the screen like the text does, and short names large in their place.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PlayerRow := preload("res://scripts/party/screens/player_row.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")

const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
]
const INK := Color("241c3a")
const WHITE := Color("ffffff")
const ORANGE := Color("e4572e")
const GREY := Color("666666")
const PAPER := Color("fff6e4")
## The size every name had before, at each of SCREENS, taken from the commit before this look: it stays the floor.
const OLD_NAME_PX: Array[int] = [17, 17, 27, 40]

var _page_made: Page
var _old: Array = []


func unmount() -> void:
	for client in clients:
		client.socket.close(-1)
	clients.clear()
	if _page_made != null:
		_page_made = null
		HostPage.default_bind = _old[0]
		HostPage.default_port = _old[1]
		HostPage.default_save_path = _old[2]
		SetupFile.default_path = _old[3]
	server = null
	super()


func _page(screen: Array = SCREENS[1]) -> Page:
	_old = [HostPage.default_bind, HostPage.default_port, HostPage.default_save_path, SetupFile.default_path]
	HostPage.default_bind = "127.0.0.1"
	HostPage.default_port = 0
	HostPage.default_save_path = "res://build/probe/party_look.json"
	SetupFile.default_path = "res://build/probe/party_look_choices.json"
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = screen[1]
	await mount(page, screen[0])
	_page_made = page
	return page


func _find(from: Node, name: String) -> Control:
	return from.find_child(name, true, false) as Control


func _box(c: Control, state: String) -> StyleBoxFlat:
	return c.get_theme_stylebox(state) as StyleBoxFlat


func _hosting(screen: Array = SCREENS[1]) -> Page:
	var page := await _page(screen)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	await settle()
	return page


func _join_one(page: Page) -> void:
	var p := page.host.party_host.party.join(1, 1)
	p.name = "Leo"
	p.ready = true
	page.lobby.refresh()
	await settle()


func _check_main(b: Button, at: String) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		eq(_box(b, state).bg_color, INK, "%s fill, %s" % [at, state])
	for color: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		eq(b.get_theme_color(color), WHITE, "%s %s" % [at, color])
	eq(_box(b, "focus").border_color, ORANGE, at + " focus frame")
	# Twice the edge at the least, so the focus is seen on the filled button.
	check(_box(b, "focus").border_width_left >= 8, at + " focus frame is thick")


func _check_plain(b: Button, at: String) -> void:
	eq(_box(b, "normal").bg_color, WHITE, at + " fill")
	eq(_box(b, "normal").border_color, INK, at + " frame")
	# 0.5% of a 390 px height.
	eq(_box(b, "normal").border_width_left, 2, at + " thin frame")
	eq(b.get_theme_color("font_color"), INK, at + " words")
	eq(_box(b, "focus").border_color, ORANGE, at + " focus frame")


func test_the_main_button_is_filled_and_the_others_white() -> void:
	var page := await _page()
	_check_main(page.title.main, "title main")
	for name: String in ["Join", "Play", "TestPages"]:
		_check_plain(_find(page.title, name) as Button, name)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	await _join_one(page)
	_check_main(_find(page.lobby, "Start") as Button, "lobby Start")
	_check_plain(_find(page.lobby, "Back") as Button, "lobby Back")
	(_find(page.lobby, "Start") as Button).pressed.emit()
	await settle()
	_check_main(_find(page.setup, "Start") as Button, "setup Start")
	for name: String in ["Back", "More"]:
		_check_plain(_find(page.setup, name) as Button, "setup " + name)


func test_a_start_that_cannot_be_used_is_pale_and_grey_and_keeps_the_focus() -> void:
	var page := await _hosting()
	var start := _find(page.lobby, "Start") as Button
	check(start.disabled, "nobody in")
	eq(page.get_viewport().gui_get_focus_owner(), start, "it has the focus")
	eq(_box(start, "disabled").bg_color, PAPER, "pale fill")
	eq(_box(start, "disabled").border_color, GREY, "grey frame")
	eq(_box(start, "focus").border_color, GREY, "grey focus frame, no orange")
	check(_box(start, "focus").border_width_left >= 8, "the focus is still seen")
	await _join_one(page)
	check(not start.disabled, "one is ready")
	eq(page.get_viewport().gui_get_focus_owner(), start, "the focus did not move")
	eq(_box(start, "focus").border_color, ORANGE, "orange again")
	page.host.party_host.party.players[0].here = false
	page.lobby.refresh()
	check(start.disabled, "the only player is away")
	eq(_box(start, "focus").border_color, GREY, "grey focus frame when greyed again")


## By name: [frame width, corner radius] of each framed thing of the lobby and setup at this screen.
func _frames(screen: Array) -> Dictionary[String, Vector2]:
	var page := await _hosting(screen)
	await _join_one(page)
	var out: Dictionary[String, Vector2] = {}
	var buttons: Array = [["main", "Start", "normal"], ["focus", "Start", "focus"], ["corner", "Back", "normal"]]
	for spec: Array in buttons:
		var box := _box(_find(page.lobby, spec[1]), spec[2])
		out[spec[0]] = Vector2(box.border_width_left, box.corner_radius_top_left)
	for spec: Array in [["join card", "JoinCard"], ["player box", "Place0"]]:
		var box := _box(_find(page.lobby, spec[1]), "panel")
		out[spec[0]] = Vector2(box.border_width_left, box.corner_radius_top_left)
	(_find(page.lobby, "Start") as Button).pressed.emit()
	await settle()
	# 5 games are chosen: Short is unmarked, Medium marked.
	for spec: Array in [["setup card", "Short"], ["chosen card", "Medium"]]:
		var box := _box(_find(page.setup, spec[1]), "normal")
		out[spec[0]] = Vector2(box.border_width_left, box.corner_radius_top_left)
	unmount()
	return out


func test_frames_and_corners_grow_with_the_screen_like_the_text() -> void:
	var small := await _frames(SCREENS[1])
	var large := await _frames(SCREENS[3])
	# Text is a share of the height: 1080 / 390 = 2.77 times as large. Whole pixels leave 2.3 to 3.2.
	for name: String in small:
		for i in 2:
			var ratio: float = large[name][i] / small[name][i]
			check(ratio >= 2.3 and ratio <= 3.2, "%s %s grows %.2f times: %s to %s"
				% [name, ["frame", "corner"][i], ratio, small[name], large[name]])


func _row(screen: Array, names: Array[String], free: bool) -> PlayerRow:
	var page := Control.new()
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	page.add_child(paper)
	var row := PlayerRow.new()
	page.add_child(row)
	await mount(page, screen[0])
	row.lay_out(Parts.players_rect(screen[1]), screen[1])
	var players: Array[RowPlayer] = []
	for i in names.size():
		var p := RowPlayer.new(i + 1, names[i], RowPlayer.Mark.GAIN)
		p.points = 999
		p.gain = 2
		players.append(p)
	row.show_players(players, free)
	await settle()
	return row


func _name(row: PlayerRow, place: int) -> Label:
	return row.get_node("Place%d/Name" % place) as Label


func test_a_short_name_is_large_and_a_long_one_keeps_the_old_size() -> void:
	for n in SCREENS.size():
		var screen: Array = SCREENS[n]
		var row := await _row(screen, ["Leo", "WWWWWWWWWW", "Maximilian", "Ava"], false)
		var at := "at %s" % screen[0]
		var short_px := _name(row, 0).get_theme_font_size("font_size")
		check(short_px >= ceili(OLD_NAME_PX[n] * 4.0 / 3.0),
			"Leo is %d px, old %d, %s" % [short_px, OLD_NAME_PX[n], at])
		eq(_name(row, 1).get_theme_font_size("font_size"), OLD_NAME_PX[n], "ten W " + at)
		var middle := _name(row, 2).get_theme_font_size("font_size")
		check(middle >= OLD_NAME_PX[n] and middle <= short_px, "Maximilian %d px %s" % [middle, at])
		var r: Dictionary = Readability.check(row.get_parent(), Vector2(screen[0]))
		eq(r.faults, [] as Array[String], "readability " + at)
		for i in 4:
			var box: Control = row.get_node("Place%d" % i)
			check(box.get_global_rect().grow(0.5).encloses(_name(row, i).get_global_rect()), "name %d in %s" % [i, at])
			var under := (row.get_node("Place%d/Points" % i) as Control).get_global_rect()
			check(not under.intersects(_name(row, i).get_global_rect()), "points on name %d %s" % [i, at])
			check(box.get_global_rect().grow(0.5).encloses(under), "points %d in %s" % [i, at])
		unmount()


func test_a_new_name_takes_its_own_size() -> void:
	var row := await _row(SCREENS[1], ["Leo"], false)
	var short_px := _name(row, 0).get_theme_font_size("font_size")
	row.show_players([RowPlayer.new(1, "WWWWWWWWWW", RowPlayer.Mark.NONE)] as Array[RowPlayer], false)
	eq(_name(row, 0).get_theme_font_size("font_size"), OLD_NAME_PX[1], "longer: the old size")
	row.show_players([RowPlayer.new(1, "Leo", RowPlayer.Mark.NONE)] as Array[RowPlayer], false)
	eq(_name(row, 0).get_theme_font_size("font_size"), short_px, "shorter again: large")


func test_the_lobby_has_air_over_the_row_and_over_the_faces() -> void:
	var page := await _hosting()
	await _join_one(page)
	var card := _find(page.lobby, "JoinCard").get_global_rect()
	var place := _find(page.lobby, "Place0")
	# 4% of the 390 px height between the card and the row.
	check(place.get_global_rect().position.y - card.end.y >= 15.0,
		"gap %.1f" % (place.get_global_rect().position.y - card.end.y))
	var face := _find(place, "Face")
	check(face.position.y >= place.size.y * 0.06, "face %.1f down a box %.1f high" % [face.position.y, place.size.y])
