## The flat signs of the town: who gets a card, a "+2", a tick and, away, the gray head and words in the card, and
## that nothing is written again when nothing changed.
extends "res://tests/case.gd"

const Layout := preload("res://scripts/town/town_layout.gd")
const Signs := preload("res://scripts/town/town_signs.gd")
const SignData := preload("res://scripts/town/town_sign_data.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Places := preload("res://scripts/town/town_sign_places.gd")

const SCREEN := Vector2i(1280, 800)

var _eye: Camera3D
var _layout: Layout


func _mounted_signs(lot_count: int, screen := SCREEN) -> Signs:
	var root := Node3D.new()
	_eye = Camera3D.new()
	_layout = Layout.new(lot_count)
	_eye.fov = Layout.FOV_DEG
	_eye.transform = _layout.camera(Vector2(screen), 0.0, 0.0)
	var signs := Signs.new()
	root.add_child(_eye)
	root.add_child(signs)
	await mount(root, screen)
	_eye.make_current()
	return signs


func _show(signs: Signs, data: Array[SignData]) -> void:
	signs.show_signs(data, _layout, _eye, 0.0, 0.0)


func _three() -> Array[SignData]:
	var ada: SignData = SignData.of("Ada", 0, 12)
	ada.more = 2
	var ben: SignData = SignData.of("Ben", 1, 12)
	ben.ready = true
	var cy: SignData = SignData.of("Cy", 2, 3)
	cy.away = true
	return [ada, ben, cy, SignData.new()]


# The shown node of that name, or null: a hidden one is not shown.
func _shown(signs: Signs, path: String) -> Control:
	var node := signs.get_node_or_null(path) as Control
	return node if node != null and node.is_visible_in_tree() else null


func _text(signs: Signs, path: String) -> String:
	var label := _shown(signs, path) as Label
	return label.text if label != null else "(none)"


func test_each_taken_lot_has_a_card_with_name_and_points_and_a_free_lot_none() -> void:
	var signs := await _mounted_signs(4)
	_show(signs, _three())
	eq(_text(signs, "Card0/Name"), "Ada", "the first name")
	eq(_text(signs, "Card0/Points"), "12", "the first points")
	eq(_text(signs, "Card2/Name"), "Cy", "the third name")
	check(_shown(signs, "Card2/Points") == null, "the third is away: no points")
	check(_shown(signs, "Card3") == null, "a free lot has no card")


func test_the_card_is_white_and_edged_in_the_players_color() -> void:
	var signs := await _mounted_signs(4)
	_show(signs, _three())
	for i in 3:
		var card := _shown(signs, "Card%d" % i) as Panel
		check(card != null, "card %d is there" % i)
		if card == null:
			continue
		var box := card.get_theme_stylebox("panel") as StyleBoxFlat
		eq(box.bg_color, Color.WHITE, "card %d is white" % i)
		eq(box.border_color, PlayerColors.of(i), "card %d's edge" % i)


func test_the_plus_sign_says_how_many_rewards_have_no_room() -> void:
	var signs := await _mounted_signs(4)
	_show(signs, _three())
	eq(_text(signs, "More0/Text"), "+2", "two more")
	check(_shown(signs, "More1") == null, "none more has no sign")


func test_only_a_ready_player_has_a_tick_and_only_an_away_one_the_away_sign() -> void:
	var signs := await _mounted_signs(4)
	_show(signs, _three())
	check(_shown(signs, "Card1/Tick") != null, "the ready one is ticked")
	check(_shown(signs, "Card0/Tick") == null, "not ready, no tick")
	# The name is on the card; the game's own words for it stand after the gray head.
	eq(_text(signs, "Card2/AwayWords"), "is away", "the away one")
	check(_shown(signs, "Card2/AwayFace") != null, "the gray head")
	check(_shown(signs, "Card0/AwayFace") == null and _shown(signs, "Card0/AwayWords") == null, "here, no away sign")
	check(signs.get_node_or_null("Away2") == null, "no sign of its own")


func test_an_away_player_has_the_head_and_no_tick() -> void:
	var signs := await _mounted_signs(4)
	var data := _three()
	data[1].away = true
	_show(signs, data)
	check(_shown(signs, "Card1/AwayFace") != null, "the head")
	check(_shown(signs, "Card1/Tick") == null, "ready but away: no tick")
	data[1].away = false
	_show(signs, data)
	check(_shown(signs, "Card1/AwayFace") == null and _shown(signs, "Card1/Tick") != null, "back again")


# A star and a number before "is away" read as "3 is away".
func test_an_away_card_is_the_name_over_the_gray_head_and_is_away_and_the_points_come_back() -> void:
	var signs := await _mounted_signs(4)
	var data := _three()
	_show(signs, data)
	check(_shown(signs, "Card2/Points") == null and _shown(signs, "Card2/Star") == null, "no star, no points")
	var name_label := _shown(signs, "Card2/Name")
	var head := _shown(signs, "Card2/AwayFace")
	var words := _shown(signs, "Card2/AwayWords")
	check(name_label != null and head != null and words != null, "name, head and words")
	if name_label != null and head != null and words != null:
		eq(head.position.x, name_label.position.x, "the head starts where the name does")
		check(head.position.y >= name_label.position.y + name_label.size.y - 4.0, "under the name")
		check(words.position.x >= head.position.x + head.size.x, "then the words")
	data[2].away = false
	_show(signs, data)
	eq(_text(signs, "Card2/Points"), "3", "back: the points")
	check(_shown(signs, "Card2/Star") != null, "back: the star")


func test_the_plus_sign_stands_in_the_cards_row_not_on_the_rewards() -> void:
	var signs := await _mounted_signs(2)
	_show(signs, _three().slice(0, 2))
	var more := _shown(signs, "More0")
	var card := _shown(signs, "Card0")
	check(more != null and card != null, "both to look at")
	if more == null or card == null:
		return
	var middle := more.get_rect().get_center()
	check(absf(middle.y - card.get_rect().get_center().y) < 2.0, "as high as the card: %s against %s" % [
		middle.y, card.get_rect().get_center().y])
	var spot := _eye.unproject_position(_layout.lots[0].more)
	check(absf(middle.x - spot.x) < 2.0, "across where the layout says: %s against %s" % [middle.x, spot.x])


func test_the_away_head_and_words_are_inside_their_card() -> void:
	var signs := await _mounted_signs(8)
	var data := _three()
	data[2].name = "WWWWWWWWWW"
	_show(signs, data)
	var card := _shown(signs, "Card2")
	for part: String in ["AwayFace", "AwayWords"]:
		var node := _shown(signs, "Card2/" + part)
		check(card != null and node != null and card.get_global_rect().encloses(node.get_global_rect()),
			part + " in its card")


func test_a_sign_that_leaves_goes_away() -> void:
	var signs := await _mounted_signs(4)
	_show(signs, _three())
	check(_shown(signs, "Card0") != null and _shown(signs, "More0") != null, "they were there")
	var empty: Array[SignData] = [SignData.new(), SignData.new(), SignData.new(), SignData.new()]
	_show(signs, empty)
	check(_shown(signs, "Card0") == null and _shown(signs, "More0") == null, "the lot is free now")


func test_nothing_is_written_again_when_nothing_changed() -> void:
	var signs := await _mounted_signs(4)
	var data := _three()
	_show(signs, data)
	_show(signs, data)
	_show(signs, _three())
	eq(signs.writes, 1, "three times the same is written once")
	data[2].points = 4
	_show(signs, data)
	eq(signs.writes, 2, "a point more is written")
	_eye.position += Vector3(0, 1, 0)
	_show(signs, data)
	eq(signs.writes, 3, "a moved camera is written")


# The phone's floor is 14 px: a lone lot has room for half as much again, 14 * 1.5 = 21.
func test_a_lone_lot_on_a_phone_has_large_text() -> void:
	var signs := await _mounted_signs(1, Vector2i(844, 390))
	var one: Array[SignData] = [SignData.of("Ada", 0, 12)]
	_show(signs, one)
	var label := _shown(signs, "Card0/Name") as Label
	eq(label.get_theme_font_size("font_size") if label != null else 0, 21, "the name's size")


# A sign that moves far sideways looks like the neighbor's. The box is 23 past the card's right end and 43 under the
# place above it (100 - 30 - 3 = 67): it goes up.
func test_a_small_sign_moves_up_off_a_card_rather_than_into_the_next_lot() -> void:
	var taken: Array[Rect2] = [Rect2(0, 100, 200, 50)]
	var got := Places.clear_of(Rect2(180, 110, 30, 30), taken, Rect2(0, 0, 800, 600))
	eq(got, Rect2(180, 67, 30, 30), "above the card")
