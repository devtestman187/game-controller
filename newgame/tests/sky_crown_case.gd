## The real shell brought to the board, the moment or the goal of a party, with houses as the test says, and what the
## big crown in the sky covers there.
extends "res://tests/end_case.gd"

const Result := preload("res://scripts/party/party_result.gd")

## The least the golden crown may be, as a share of the screen's height.
const LEAST_SHARE := 0.09
## The least a tower may keep of its height for the crown's sake.
## (0.09 of the screen and its air out of the towers' room is 0.82 of them where they leave no sky at all.)
const TOWERS_KEPT := 0.8
## Px of rounding in a projected box.
const NEAR_PX := 1.0
const EIGHT_NAMES: Array[String] = ["WWWWWWWWWW", "Ava", "Sam", "Mia", "Leo", "Zoe", "Max", "Eli"]

## The stars of the first games played, game by game; a game past the list has 3.
var earlier_stars: Array[int] = []


## The lobby's Start and the setup's: the goal page. `games` games are to be played by `players`.
func _to_goal(players: int, games: int, screen: Array) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_sky_crown.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = screen[1]
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	page.title.main.pressed.emit()
	page.host.set_process(false)
	for i in players:
		_party().join(i + 1, i + 1)
		_party().player(i + 1).name = EIGHT_NAMES[i]
	_party().length = games
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()


## `played` games behind the players, of earlier_stars each, without the last of them for whoever is about to earn it.
func _play(played: int) -> void:
	_party().games_played = played
	for player in _party().players:
		player.entries.clear()
		player.points = played * 3
		for game in played:
			player.entries.append(Entry.of("", earlier_stars[game] if game < earlier_stars.size() else 3))


## The board after `played` of `games`, its town standing.
func _to_board(players: int, played: int, games: int, screen: Array) -> void:
	await _to_goal(players, games, screen)
	_play(played - 1)
	_party().skip()
	await _picture()
	for player in _party().players:
		player.entries.append(Entry.of("", 3))
		player.points += 3
	await _picture()
	await _stand()
	eq(_party().phase, Party.Phase.BOARD, "the board")


## The moment after game `played` of `games`, its town standing, at time 0.
func _to_moment(players: int, played: int, games: int, screen: Array) -> void:
	await _to_goal(players, games, screen)
	_play(played - 1)
	past_goal(_party())
	_party().step(3000)
	await _picture()
	var result := Result.new()
	for i in players:
		result.places.append(i + 1)
	check(_party().game_done(result), "the game is taken")
	await _picture()
	await _stand()
	_party().next_step()
	await _picture()
	await _stand()
	eq(_party().phase, Party.Phase.REWARD, "the moment")


func _crown() -> Node3D:
	return _built("Surroundings/Crown")


func _seen_mesh(part: MeshInstance3D) -> Rect2:
	var camera: Camera3D = page.town.view.camera
	var out := Rect2()
	var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var at := camera.unproject_position(part.global_transform * points[i])
		out = Rect2(at, Vector2.ZERO) if i == 0 else out.expand(at)
	return out


func _gold_box() -> Rect2:
	return _seen_mesh(_crown().get_node("Crown") as MeshInstance3D)


## Every toy and pale floor, by name, as seen now.
func _solids() -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	for i in 8:
		var toy: Node3D = page.town.view.toy_of(i)
		if toy != null:
			for node in toy.find_children("*", "MeshInstance3D", true, false):
				var part := node as MeshInstance3D
				if part.mesh != null and part.is_visible_in_tree():
					out["%s of toy %d" % [part.name, i]] = _seen_mesh(part)
		var pale: MeshInstance3D = page.town.view.pale_of(i)
		if pale != null and pale.visible and pale.mesh != null:
			out["pale %d" % i] = _seen_mesh(pale)
		var writing: Control = page.town.view.writing_of(i)
		if writing != null and writing.is_visible_in_tree():
			for part: String in ["Plate", "Name"]:
				var piece := writing.get_node_or_null(part) as Control
				if piece != null and piece.is_visible_in_tree():
					out["%s %d" % [part, i]] = piece.get_global_rect()
	return out


func _controls(on: Control, names: Array) -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	for called: String in names:
		var node := on.find_child(called, true, false) as Control
		if node != null and node.is_visible_in_tree():
			out[called] = node.get_global_rect()
	return out


## Which of `taken` the golden crown lies on.
func _covered(taken: Dictionary[String, Rect2]) -> Array[String]:
	var gold := _gold_box().grow(-NEAR_PX)
	var out: Array[String] = []
	for what in taken:
		if gold.intersects(taken[what]):
			out.append(what)
	return out


# The crown is there, whole, large enough and on nothing.
func _check_sky_crown(screen: Array, what: String, taken: Dictionary[String, Rect2]) -> void:
	var crown := _crown()
	check(crown != null and crown.visible, what + ": a crown")
	if crown == null or not crown.visible:
		return
	var gold := _gold_box()
	var view := Vector2(screen[0])
	check(Rect2(Vector2.ZERO, view).encloses(gold), "%s: whole, %s" % [what, gold])
	check(gold.size.y >= LEAST_SHARE * view.y - NEAR_PX,
		"%s: %.0f px high, under %.0f" % [what, gold.size.y, LEAST_SHARE * view.y])
	eq(_covered(taken), [] as Array[String], what + ": covered")


# How high the house on lot `lot` is seen.
func _house_px(lot := 0) -> float:
	var house: Node3D = page.town.view.house_of(lot)
	var out := Rect2()
	var first := true
	for node in house.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh != null and part.is_visible_in_tree():
			var box := _seen_mesh(part)
			out = box if first else out.merge(box)
			first = false
	return out.size.y


# The tallest house as seen with the crown, and then with the crown taken away, which frees its room.
func _check_towers_kept(players: int, what: String) -> void:
	var kept := 0.0
	for lot in players:
		kept = maxf(kept, _house_px(lot))
	var gold := _gold_box().size.y
	page.town.view.show_crown(false)
	var bare := 0.0
	for lot in players:
		bare = maxf(bare, _house_px(lot))
	check(kept >= TOWERS_KEPT * bare, "%s: the tower is %.0f px, %.0f without the crown" % [what, kept, bare])
	print("MEASURE towers %s: tower %.0f of %.0f px, crown %.0f px" % [what, kept, bare, gold])
