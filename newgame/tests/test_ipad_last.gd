## The last iPad layouts: race arrows under the hands, the data sharing page's small words, air in the title's side
## buttons, and the teams pages and messages that the walk through the pages does not reach.
extends "res://tests/ipad_pages_case.gd"

const RaceView := preload("res://scripts/join/phone_race_view.gd")
const SharingPage := preload("res://scripts/party/screens/sharing_page.gd")
const TitlePage := preload("res://scripts/party/screens/title_page.gd")
const TeamsPage := preload("res://scripts/party/screens/teams_page.gd")
const LostPage := preload("res://scripts/party/screens/lost_page.gd")
const Away := preload("res://scripts/party/screens/away_heads.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Stage := preload("res://tests/party_phone_stage.gd")
const PartyPlayer := preload("res://scripts/party/party_player.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## Phones of 19.5:9 and the 16:10 tablet.
const FLAT: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
]
## An iPhone of 844x390 points at 3 px a point, its notch 47 points and its home bar 21.
const IPHONE: Array = [Vector2i(2532, 1170), Rect2(141, 0, 2250, 1107)]
const TV: Array = [Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)]

var _stage: Stage


func unmount() -> void:
	super()
	if _stage != null:
		_stage.free_parts()
		_stage = null


## mount() lets the host's pictures run; most pages here have no host.
func settle(pictures := SETTLE_PICTURES) -> void:
	if hosting != null:
		super(pictures)


func _arrows(screen: Array) -> Array[Rect2]:
	var view := RaceView.new()
	await mount(view, screen[0])
	view.visible = true
	view.lay_out(screen[1])
	return view.arrow_rects()


func test_the_race_arrows_sit_low_and_near_the_side_edges_on_an_ipad() -> void:
	for screen: Array in IPADS:
		var safe: Rect2 = screen[1]
		var arrows := await _arrows(screen)
		var left: Rect2 = arrows[0]
		var right: Rect2 = arrows[1]
		var down := (left.get_center().y - safe.position.y) / safe.size.y
		check(absf(down - 0.68) < 0.01, "%s: middle at %.3f of the height, want 0.68" % [screen[0], down])
		# 6 % of the width at most between the circle and its side edge; it was 11 % before.
		var gaps := [(left.position.x - safe.position.x) / safe.size.x, (safe.end.x - right.end.x) / safe.size.x]
		for gap: float in gaps:
			check(gap > 0.02 and gap <= 0.06, "%s: gap to the side %.3f" % [screen[0], gap])


func test_the_race_arrows_are_where_they_were_on_phones_and_the_tablet() -> void:
	for screen: Array in FLAT:
		var safe: Rect2 = screen[1]
		var arrows := await _arrows(screen)
		for i in 2:
			# The middle of its half, 0.56 of the height down.
			var want := safe.position + safe.size * Vector2(0.25 + 0.5 * i, 0.56)
			check(arrows[i].get_center().distance_to(want) < 1.0, "%s: %s, want %s" % [screen[0],
				arrows[i].get_center(), want])


## `pt_px` is the screen's px to the point; the floors are the line's and the ID's in px.
func _check_sharing(screen: Array, pt_px: float, line_px: float, id_px: float) -> void:
	_at_ipad_floor()
	Parts.Limits.MIN_TOUCH_PX = Parts.Limits.touch_floor_px(pt_px)
	for from_settings: bool in [false, true]:
		var page := SharingPage.new(from_settings)
		await mount(page, screen[0])
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.lay_out(screen[1])
		page.show_page()
		await _frames()
		var what := "%s settings=%s" % [screen[0], from_settings]
		var wanted: Dictionary[String, float] = {"Adult": line_px}
		if from_settings:
			wanted["ControllerId"] = id_px
		for node_name: String in wanted:
			var label := page.find_child(node_name, true, false) as Label
			var px := label.get_theme_font_size("font_size")
			check(px >= wanted[node_name], "%s %s: %d px under %.0f" % [what, node_name, px, wanted[node_name]])
			check(label.get_line_count() <= 2, "%s %s: %d lines" % [what, node_name, label.get_line_count()])
			check(label.get_minimum_size().y <= label.size.y + 0.5, "%s %s: taller than its room" % [what,
				node_name])
			var box := label.get_global_rect()
			var safe: Rect2 = screen[1]
			check(safe.grow(0.5).encloses(box), "%s %s: outside %s" % [what, node_name, box])
			for card: Node in page.find_children("*_card", "Panel", true, false):
				check(not (card as Panel).get_global_rect().intersects(box), "%s %s: on a box" % [what, node_name])


## The crash card's three texts stay whole, at two lines and over their floor, inside the card and off its buttons.
func _check_crash_card(screen: Array, pt_px: float, least_px: float) -> void:
	_at_ipad_floor()
	Parts.Limits.MIN_TOUCH_PX = Parts.Limits.touch_floor_px(pt_px)
	var page := SharingPage.new()
	await mount(page, screen[0])
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.lay_out(screen[1])
	page.show_page()
	await _frames()
	var card := page.find_child("Crash_card", true, false) as Panel
	check(card != null, "%s: a crash card" % [screen[0]])
	if card == null:
		return
	var texts: Array[Label] = []
	for node_name: String in ["Crash_question", "Crash_words", "Crash_details"]:
		var label := page.find_child(node_name, true, false) as Label
		check(label != null, "%s: %s is there" % [screen[0], node_name])
		if label == null:
			continue
		var what := "%s %s" % [screen[0], node_name]
		var px := label.get_theme_font_size("font_size")
		check(px >= least_px, "%s: %d px under %.0f" % [what, px, least_px])
		check(label.get_line_count() <= 2, "%s: %d lines" % [what, label.get_line_count()])
		check(label.get_minimum_size().y <= label.size.y + 0.5, "%s: taller than its room" % what)
		var box := label.get_global_rect()
		check(card.get_global_rect().grow(0.5).encloses(box), "%s: leaves its card" % what)
		for other: Label in texts:
			check(not other.get_global_rect().intersects(box), "%s: on %s" % [what, other.name])
		for answer: String in ["Crash_no", "Crash_yes"]:
			check(not (page.find_child(answer, true, false) as Button).get_global_rect().intersects(box),
				"%s: on %s" % [what, answer])
		texts.append(label)


func test_the_crash_card_is_readable_on_ipads_an_iphone_and_a_tv() -> void:
	for screen: Array in IPADS:
		# 13 pt at 2 px a point.
		await _check_crash_card(screen, 2.0, 26.0)
	# 14 pt at 3 px a point.
	await _check_crash_card(IPHONE, 3.0, 42.0)
	# 2.5 % of 1080.
	await _check_crash_card(TV, 1.0, 27.0)


func test_the_sharing_words_are_15_and_13_points_on_an_ipad() -> void:
	for screen: Array in IPADS:
		# 15 pt and 13 pt at 2 px a point.
		await _check_sharing(screen, 2.0, 30.0, 26.0)


func test_the_sharing_words_meet_the_phone_floors_on_an_iphone() -> void:
	# 14 pt at 3 px a point, the ID too: test_stats_page.gd holds it to the player's text floor.
	await _check_sharing(IPHONE, 3.0, 42.0, 42.0)


func test_the_sharing_words_meet_the_tv_floors() -> void:
	# 2.5 % and 2 % of 1080.
	await _check_sharing(TV, 1.0, 27.0, 21.6)


func test_the_titles_side_buttons_keep_air_on_each_side() -> void:
	_at_ipad_floor()
	for screen: Array in IPADS + FLAT:
		var page := TitlePage.new()
		await mount(page, screen[0])
		page.build(&"join", [&"play", &"host"] as Array[StringName])
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.refresh(screen[1])
		await _frames()
		_check_air(page, screen, ["Play", "Host"])
		var other := TitlePage.new()
		await mount(other, screen[0])
		other.build(&"host", [&"play", &"join"] as Array[StringName])
		other.refresh(screen[1])
		await _frames()
		_check_air(other, screen, ["Play", "Join"])


func _check_air(page: Control, screen: Array, names: Array[String]) -> void:
	for node_name in names:
		var b := page.find_child(node_name, true, false) as Button
		var words := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			b.get_theme_font_size("font_size")).x
		# 5 % free on each side leaves 90 % for the words.
		check(words <= b.size.x * 0.9, "%s %s: words %.0f in %.0f" % [screen[0], node_name, words, b.size.x])


## The paper the phone's shell lays behind these pages, for the contrast of their words.
func _paper_under(page: Control, screen: Array) -> void:
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	page.add_child(paper)
	page.move_child(paper, 0)


func test_the_big_teams_page_at_ipad_sizes() -> void:
	_at_ipad_floor()
	for screen: Array in IPADS:
		var host := HostPage.new()
		var port := HostPage.default_port
		HostPage.default_port = 0
		await mount(host, Vector2i(16, 16))
		HostPage.default_port = port
		check(host.start(), "hosting")
		host.open_party()
		host.set_process(false)
		host.party_host.party = Party.new([Party.Result.Game.RALLY, Party.Result.Game.SHAPE_RACE] as Array[int],
			host.rng)
		for i in 4:
			host.party_host.party.join(i + 1, i + 1)
			host.party_host.party.player(i + 1).name = "WWWWWWWWWW" if i == 0 else "Leo"
		var page := TeamsPage.new()
		page.finger = true
		await mount(page, screen[0])
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		page.lay_out(screen[1])
		page.show_host(host)
		await _look(page, screen, "big-teams")
	_report(3)


func test_the_phones_teams_page_at_ipad_sizes() -> void:
	_at_ipad_floor()
	for screen: Array in IPADS:
		_stage = Stage.new()
		await mount(_stage.page, screen[0])
		_paper_under(_stage.page, screen)
		_stage.enter(screen[1])
		_stage.page.teams.set_process(false)
		var said := Message.party()
		said.phase = "teams"
		said.kind = "shape"
		said.lead = true
		said.can_start = true
		_stage.client.said = said
		_stage.client.seen = Message.looks(PlayerLook.new(0, "cap"), "--------", "0101----")
		_stage.page.show_told(said)
		await _look(_stage.page, screen, "phone-teams")
		_stage.free_parts()
		_stage = null
	_report(3)


func test_the_lost_line_and_away_messages_at_ipad_sizes() -> void:
	_at_ipad_floor()
	for screen: Array in IPADS:
		var lost := LostPage.new()
		await mount(lost, screen[0])
		_paper_under(lost, screen)
		lost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lost.show_seat(1)
		lost.lay_out(screen[1])
		await _look(lost, screen, "phone-lost")
		var away := Away.new()
		await mount(away, screen[0])
		var safe: Rect2 = screen[1]
		away.lay_out(safe, safe.size.y)
		var gone := PartyPlayer.new()
		gone.number = 1
		gone.seat = 1
		gone.name = "WWWWWWWWWW"
		gone.here = false
		away.show_players([gone] as Array[PartyPlayer])
		await _look(away, screen, "big-away")
	_report(6)


func test_the_update_message_at_ipad_sizes() -> void:
	_at_ipad_floor()
	for screen: Array in IPADS:
		NameFile.new().keep("Mia")
		shell = Shell.new()
		shell.kind = Shell.Kind.PHONE
		shell.safe = screen[1]
		await mount(shell, screen[0])
		shell.title.main.pressed.emit()
		await _frames()
		var phone := _phone()
		phone.set_process(false)
		phone.player.set_process(false)
		# No other version is on the wire here (test_party_version.gd has that); the page, which was never seated as
		# on a phone that is turned away, is asked for its words.
		phone._show(PhonePage.VERSION_WORDS)
		await _look(shell, screen, "phone-update")
		super.unmount()
		_at_ipad_floor()
	_report(3)
