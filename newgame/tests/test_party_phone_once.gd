## Each thing once on the phone (players as young as 6): the lot's own small card is never shown, the board and the end
## say the name and the points once on one large card and show no flat head, and the freed room goes to the lot: the
## toy is large, the newest reward is whole in view and nothing lies over either. Against a real party host.
extends "res://tests/party_phone_case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

## The job's floors, as shares of the safe height (name, star and points) and of the screen's height (the toy).
const NAME_SHARE := 0.06
const POINTS_SHARE := 0.09
const TOY_SHARE := 0.28
## The two small phones the toy's height is asked for: 956x440 and 844x390.
const PHONES: Array = [0, 1]
## Far more pictures than one lot's steps.
const PICTURES := 400


func _stand() -> void:
	var lot := _phone().pages.lot
	for i in PICTURES:
		if lot.is_standing():
			return
		await tree.process_frame
	check(false, "the lot never stood")


## The running Rally ends with this phone's player first.
func _finish(leads: bool) -> void:
	var result := Result.new()
	var mine := 1 if leads else 2
	result.places = [mine, 3 - mine] as Array[int]
	check(hosting.party.game_done(result), "the game is done")
	await _heard()


## A won game, then the board (or the end, when the party has one game).
func _after_game(screen: Array, games: int, leads := true) -> void:
	await _to_game(screen, games, leads)
	await _finish(leads)
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()
	await _watch_moment()
	await _heard()
	await _stand()


## A node's vertices as the lot's camera sees them; the lot's picture fills the screen, so these are screen px.
func _on_screen(part: Node3D) -> Rect2:
	var camera: Camera3D = _phone().pages.lot.view.camera
	var meshes: Array[Node] = part.find_children("*", "MeshInstance3D", true, false)
	if part is MeshInstance3D:
		meshes.append(part)
	var out := Rect2()
	var first := true
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree():
			continue
		for surface in mesh.mesh.get_surface_count():
			for at: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var seen := camera.unproject_position(mesh.global_transform * at)
				out = Rect2(seen, Vector2.ZERO) if first else out.expand(seen)
				first = false
	return out


func _part(path: String) -> Node3D:
	return _phone().pages.lot.view.get_node_or_null("Built/" + path) as Node3D


func _card_seen() -> bool:
	var card := _phone().pages.lot.view.signs.get_node_or_null("Card0") as Control
	return card != null and card.visible and card.modulate.a > 0.0


## The boxes of the page's things over the lot: every seen button, card and line.
func _controls() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for node: Node in _phone().pages.find_children("*", "Control", true, false):
		var control := node as Control
		if not (control is Button or control is Label or control is Panel or control is TextureRect):
			continue
		# The lot's own picture and its signs are under the page; the "+2" sign is looked at apart.
		if _phone().pages.lot.is_ancestor_of(control) or control == _phone().pages.lot:
			continue
		if control.is_visible_in_tree():
			out.append(control.get_global_rect())
	return out


func _check_toy(toy: Rect2, screen: Vector2i, what: String) -> void:
	var share := toy.size.y / screen.y
	print("toy share %.3f %s" % [share, what])
	check(share >= TOY_SHARE, "%s: the toy is %.3f of the height, under %.2f" % [what, share, TOY_SHARE])


## The face is the upper half of the toy's body and head, without the arms. Neither it nor the newest reward has
## anything over it, and both are on the screen.
func _check_clear(toy_path: String, reward: Node3D, screen: Vector2i, what: String) -> void:
	var body := _on_screen(_part(toy_path + "/Body"))
	var face := Rect2(body.position, Vector2(body.size.x, body.size.y * 0.5))
	var won := _on_screen(reward) if reward != null else Rect2()
	for box in _controls():
		check(not box.intersects(face), "%s: %s over the toy's face %s" % [what, box, face])
		if reward != null:
			check(not box.intersects(won), "%s: %s over the newest reward %s" % [what, box, won])
	check(Rect2(Vector2.ZERO, screen).encloses(face), "%s: the face is off the screen %s" % [what, face])
	if reward != null:
		check(Rect2(Vector2.ZERO, screen).encloses(won), "%s: the reward is off the screen %s" % [what, won])


## One card: name at least 0.06 of the safe height, star and points at least 0.09, points and star under the name.
func _check_card(safe: Rect2, points: String, what: String) -> void:
	var card := _seen("MyCard")
	var name_label := _seen("CardName") as Label
	var score := _seen("Points") as Label
	var star := _seen("Star")
	if card == null or name_label == null or score == null or star == null:
		check(false, "%s: no card with name, star and points" % what)
		return
	eq([name_label.text, score.text], ["WWWWWWWWWW", points], what + ": says")
	var name_px := name_label.get_theme_font_size("font_size")
	var points_px := score.get_theme_font_size("font_size")
	check(name_px >= safe.size.y * NAME_SHARE, "%s: name %d px" % [what, name_px])
	check(points_px >= safe.size.y * POINTS_SHARE, "%s: points %d px" % [what, points_px])
	check(star.size.y >= safe.size.y * POINTS_SHARE, "%s: star %.0f px" % [what, star.size.y])
	check(star.get_global_rect().position.y >= name_label.get_global_rect().end.y - 0.5, what + ": star under the name")
	check(score.get_global_rect().position.y >= name_label.get_global_rect().end.y - 0.5, what + ": points under it")
	check(safe.grow(0.5).encloses(card.get_global_rect()), what + ": the card in the safe area")
	for part: Control in [name_label, score, star]:
		check(card.get_global_rect().grow(0.5).encloses(part.get_global_rect()), "%s: %s in the card" % [what, part.name])


func _check_readable(screen: Array, what: String) -> void:
	var size_px: Vector2i = screen[0]
	var found: Dictionary = Readability.check(shell, Vector2(size_px))
	eq(found.faults, [] as Array[String], what + ": readable")


## The longest name there is, so that the card is at its widest.
func _long_name() -> void:
	my_name = "WWWWWWWWWW"


func test_the_lobby_shows_no_small_card_and_a_large_toy() -> void:
	for at: int in [0, 1, 2]:
		var screen: Array = SCREENS[at]
		await _in_lobby(screen)
		await _stand()
		check(not _card_seen(), "no lot card %s" % screen[0])
		check(_seen("Points") == null, "no points in the lobby")
		check(_seen("MyHead") != null and _seen("MyName") != null, "the head and name buttons stay")
		if at in PHONES:
			_check_toy(_on_screen(_part("Lot0/Toy")), screen[0], "lobby %s" % screen[0])
		_check_clear("Lot0/Toy", null, screen[0], "lobby %s" % screen[0])
		unmount()


func test_the_board_says_each_thing_once_on_one_large_card() -> void:
	for at: int in [0, 1, 2]:
		for leads: bool in [true, false]:
			var screen: Array = SCREENS[at]
			var what := "board %s %s" % [screen[0], leads]
			_long_name()
			await _after_game(screen, 5, leads)
			check(not _card_seen(), what + ": no lot card")
			check(_seen("Head") == null, what + ": no flat head")
			# First of two in a Rally wins 3 points.
			_check_card(screen[1], "3", what)
			if at in PHONES:
				_check_toy(_on_screen(_part("Lot0/Toy")), screen[0], what)
			check(_part("Lot0/Reward0") != null, what + ": the won cup")
			_check_clear("Lot0/Toy", _part("Lot0/Reward0"), screen[0], what)
			_check_readable(screen, what)
			unmount()


func test_the_champion_and_the_rest_see_the_end_with_one_card() -> void:
	for at: int in [0, 1, 2]:
		for leads: bool in [true, false]:
			var screen: Array = SCREENS[at]
			# The one who leads here is first in the only game, so the champion; with the other joined first this
			# phone is player 2 and wins too.
			var what := "champion's end %s %s" % [screen[0], leads]
			_long_name()
			await _after_game(screen, 1, leads)
			check(not _card_seen(), what + ": no lot card")
			check(_seen("Head") == null and _seen("Crown") == null, what + ": no flat head or crown")
			# The only game counts double: 3 * 2 = 6.
			_check_card(screen[1], "6", what)
			check(_part("Champ0") != null, what + ": the champion on the street")
			_check_clear("Champ0/Toy", null, screen[0], what)
			_check_readable(screen, what)
			unmount()


func test_an_end_without_the_crown_shows_a_large_toy() -> void:
	for at: int in PHONES:
		var screen: Array = SCREENS[at]
		var what := "other's end %s" % screen[0]
		_long_name()
		await _to_game(screen, 1, true)
		# The other phone wins: 6 points against 4 for second place.
		await _finish(false)
		hosting.ask(Asks.What.NEXT, hosting.party.turn)
		await _heard()
		await _watch_moment()
		await _heard()
		await _stand()
		check(not _card_seen(), what + ": no lot card")
		check(_seen("Head") == null, what + ": no flat head")
		_check_card(screen[1], "4", what)
		_check_toy(_on_screen(_part("Lot0/Toy")), screen[0], what)
		_check_clear("Lot0/Toy", null, screen[0], what)
		unmount()


## Nine won and the newest four told: the "+5" sign is not behind a button.
func test_the_more_sign_stays_clear_of_the_pages_buttons() -> void:
	for at: int in PHONES:
		var screen: Array = SCREENS[at]
		await _after_game(screen, 5)
		var told := Message.lot(9, "cup,car,statue:house,cup")
		_phone().pages.lot.show_lot(PhoneLot.lot_of(_phone().player.client.looks(), 1, "TWlh", 3, told))
		await _stand()
		var chip := _phone().pages.lot.view.signs.get_node_or_null("More0") as Control
		check(chip != null and chip.visible, "%s: the sign" % screen[0])
		if chip != null:
			var sign_box := chip.get_global_rect()
			print("sign %s %s" % [screen[0], sign_box])
			var whole: Vector2i = screen[0]
			check(Rect2(Vector2.ZERO, whole).encloses(sign_box), "%s: the sign off screen" % whole)
			check(not sign_box.intersects(_on_screen(_part("Lot0/Reward0"))), "%s: the sign on the reward" % screen[0])
			for box in _controls():
				check(not box.intersects(sign_box), "%s: %s over the sign %s" % [screen[0], box, sign_box])
		unmount()
