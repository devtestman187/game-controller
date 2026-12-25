## Each lot keeps its own things: no reward reaches over its lot's fences or into the toy's place, and the away sign
## stays on its own lot and covers no neighbor's toy or newest reward. Measured from the drawn corners of the town.
extends "res://tests/case.gd"

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")

const SCREEN := Vector2i(1920, 1080)
## Every finished model, a puzzle without one (its picture), the cup and the car.
const KINDS: Array[String] = ["statue:dragon", "statue:house", "statue:windmill", "statue:boat", "cup", "car"]
const WIDEST := "WWWWWWWWWW"


func _lot(seat: int, won: String, times: int, called := "Dash") -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = called
	lot.look = PlayerLook.of_seat(seat)
	for i in times:
		lot.rewards.append(Reward.of_text(won))
	return lot


func _view(lots: Array[ViewLot]) -> View:
	var view := View.new()
	await mount(view, SCREEN)
	view.show_town(lots, 0.0, 0.0)
	return view


# The drawn corners in the world, the windmill's sails turned as the model's shader turns them.
func _corners(node: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	if node is MeshInstance3D:
		var part := node as MeshInstance3D
		var paint := part.material_override as ShaderMaterial
		for surface in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in points.size():
				var at := points[i]
				if paint != null:
					var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
					var spins: int = paint.get_shader_parameter("spin_parts")
					if (spins >> int(marks[i].x + 0.5)) & 1 == 1:
						var hub: Vector3 = paint.get_shader_parameter("hub")
						var axle: Vector3 = paint.get_shader_parameter("axle")
						var turn: float = paint.get_shader_parameter("sail_angle")
						at = hub + (at - hub).rotated(axle.normalized(), turn)
				out.append(part.global_transform * at)
	for child in node.get_children():
		out.append_array(_corners(child))
	return out


func _span(points: PackedVector3Array) -> Vector2:
	var out := Vector2(INF, -INF)
	for p in points:
		out = Vector2(minf(out.x, p.x), maxf(out.y, p.x))
	return out


func _rewards(view: View, lot: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for child in view.find_child("Lot%d" % lot, true, false).get_children():
		if String(child.name).begins_with("Reward"):
			out.append(child as Node3D)
	return out


# Every kind at the newest place and all three older ones, `count` lots at a time.
func _towns(count: int) -> Array[Array]:
	var out: Array[Array] = []
	for from in range(0, KINDS.size(), count):
		var lots: Array[ViewLot] = []
		for i in count:
			lots.append(_lot(i + 1, KINDS[(from + i) % KINDS.size()], 4))
		out.append([from, lots])
	return out


func test_every_reward_stays_between_its_lots_fences() -> void:
	for count: int in [2, 4, 8]:
		var layout := Layout.new(count)
		for town: Array in _towns(count):
			var lots: Array[ViewLot] = town[1]
			var view := await _view(lots)
			for i in count:
				var middle := layout.lots[i].middle_x
				for reward in _rewards(view, i):
					var span := _span(_corners(reward))
					check(span.x >= middle - layout.apart * 0.5 and span.y <= middle + layout.apart * 0.5,
						"%d lots, %s %s: %.2f to %.2f, fences %.2f to %.2f" % [count, lots[i].rewards[0].text(),
						reward.name, span.x, span.y, middle - layout.apart * 0.5, middle + layout.apart * 0.5])


# 2 lots are wide enough for every kind, and a cup and a car fit the narrow lots too.
func test_a_reward_that_fits_keeps_its_size() -> void:
	for count: int in [2, 4]:
		var layout := Layout.new(count)
		for town: Array in _towns(count):
			var lots: Array[ViewLot] = town[1]
			var view := await _view(lots)
			for i in count:
				if count > 2 and not lots[i].rewards[0].text() in ["cup", "car"]:
					continue
				for reward in _rewards(view, i):
					var full := layout.lots[i].newest_scale if reward.name == "Reward0" else layout.lots[i].older_scale
					check(is_equal_approx(reward.scale.x, full), "%d lots, %s %s: %.4f, full %.4f" % [count,
						lots[i].rewards[0].text(), reward.name, reward.scale.x, full])


# The newest stands behind the toy: what of it comes forward of the toy stays to the right of it.
func test_the_newest_reward_does_not_reach_into_the_toys_place() -> void:
	for count: int in [2, 4]:
		var layout := Layout.new(count)
		for town: Array in _towns(count):
			var lots: Array[ViewLot] = town[1]
			var view := await _view(lots)
			for i in count:
				var toy := view.find_child("Lot%d" % i, true, false).get_node("Toy") as Node3D
				var edge := _span(_corners(toy)).y
				var least := INF
				for p in _corners(_rewards(view, i)[0]):
					if p.z > layout.lots[i].toy.z:
						least = minf(least, p.x)
				check(least >= edge, "%d lots, %s: reaches to %.2f, the toy to %.2f" % [count,
					lots[i].rewards[0].text(), least, edge])


func _on_screen(view: View, node: Node) -> Rect2:
	var points := _corners(node)
	var out := Rect2(view.camera.unproject_position(points[0]), Vector2.ZERO)
	for p in points:
		out = out.expand(view.camera.unproject_position(p))
	return out


func _away_faults(count: int, away: int, called: String) -> Array[String]:
	var lots: Array[ViewLot] = []
	for i in count:
		lots.append(_lot(i + 1, "statue:dragon", 1, called))
	lots[away].here = false
	var view := await _view(lots)
	var out: Array[String] = []
	var sign := view.signs.get_node("Away%d" % away) as Control
	var box := sign.get_rect()
	var layout := Layout.new(count)
	var lot := layout.lots[away]
	var chest := Vector3(lot.middle_x, lot.toy.y + 1.1 * lot.toy_scale, lot.toy.z)
	var left := view.camera.unproject_position(chest - Vector3(layout.apart * 0.5, 0, 0)).x
	var right := view.camera.unproject_position(chest + Vector3(layout.apart * 0.5, 0, 0)).x
	if box.position.x < left - 0.5 or box.end.x > right + 0.5:
		out.append("%.0f to %.0f, its lot %.0f to %.0f" % [box.position.x, box.end.x, left, right])
	for i in count:
		if i == away:
			continue
		var holder := view.find_child("Lot%d" % i, true, false)
		for thing: String in ["Toy", "Reward0"]:
			if box.intersects(_on_screen(view, holder.get_node(thing))):
				out.append("over lot %d's %s" % [i, thing])
	return out


func test_the_away_sign_stays_on_its_own_lot() -> void:
	for count: int in [4, 8]:
		for away in count:
			for called: String in ["Dash", WIDEST]:
				var faults := await _away_faults(count, away, called)
				check(faults.is_empty(), "%d lots, lot %d, %s: %s" % [count, away, called, "; ".join(faults)])


# Four lots on a TV have room for a short name's words.
func test_a_short_name_keeps_its_words_at_four_lots() -> void:
	var lots: Array[ViewLot] = []
	for i in 4:
		lots.append(_lot(i + 1, "statue:dragon", 1))
	lots[1].here = false
	var view := await _view(lots)
	check((view.signs.get_node("Away1/AwayName") as Control).visible, "the words are shown")
