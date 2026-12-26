## A finished model on the big screen, with every puzzle: from the moment it is up until the results it stays in the
## winner's half, under the words and off the toys that cheer in the tray. Nothing of it is cut off or covered.
extends "res://tests/shape_page_case.gd"

const Loader := preload("res://scripts/shape/shape_loader.gd")
const Reveal := preload("res://scripts/shape/shape_reveal.gd")

## Up and full-grown from here on; the turn ends at 5.25 s.
const FROM_PICTURES := 22
const STEP_MS := 760
const LOOKS := 6


## A library of one puzzle, so that the game has no other to pick.
class OneLoader extends Loader:
	var only := ""

	func library_ids() -> Array[String]:
		return [only] as Array[String]


func test_left_wins() -> void:
	await _every([0, 1], 0)


func test_right_wins() -> void:
	await _every([0, 1], 1)


func test_one_board() -> void:
	await _every([0, 0], 0)


## A model that fits is as big as when playing alone, and none gets small.
func test_no_model_gets_small() -> void:
	for id: String in ["house", "rocket", "train", "boat", "sun", "windmill"]:
		if not await _finish([0, 1], 0, id):
			return
		var size := page.ahead.celebration.reveal.size_up
		check(size <= Reveal.FULL and size >= Reveal.FULL * 0.6, "%s: %.2f" % [id, size])
		unmount()


func _every(sides: Array, winner: int) -> void:
	for id in Loader.new().library_ids():
		if not await _finish(sides, winner, id):
			return
		pictures(FROM_PICTURES, 100)
		var room := _room(winner, shape.game_match.boards.size())
		for i in LOOKS:
			var seen := _on_screen()
			check(room.encloses(seen), "%s, look %d: %s in %s" % [id, i, seen, room])
			picture(STEP_MS)
		unmount()


func _finish(sides: Array, winner: int, id: String) -> bool:
	await open_host(sides, TV, winner == 0 and sides[1] == 0)
	var one := OneLoader.new()
	one.only = id
	shape.loader = one
	await put_up(TV)
	if start() == null:
		return false
	play()
	page.ahead.celebration.job.join()
	fill(winner, shape.game_match.boards[winner].lies.size())
	picture(100)
	var there := page.ahead.celebration.reveal != null and page.ahead.celebration.reveal.model != null
	check(there, id + ": its model comes to life")
	return there


## The winner's half in screen px: from the words down to the toys.
func _room(winner: int, sides: int) -> Rect2:
	var half := TV.x / float(sides)
	var top := shape.layout.words[winner].end.y
	var view := page.ahead.view
	var low := TV.y * 1.0
	for player in view.hands.size():
		if view.hands[player].get_parent() == view.boards[winner] and shape.layout.shelf_below:
			for part in view.hands[player].toy.covers():
				if part.size != Vector2.ZERO:
					low = minf(low, shape.layout.at_field(winner, part.position).y)
	return Rect2(winner * half, top, half, low - top)


## Where the model is drawn, by the corners of its mesh, those of the spinning parts turned as the toy shader does.
func _on_screen() -> Rect2:
	var reveal := page.ahead.celebration.reveal
	var toy := reveal.model.find_child("Toy", false, false) as Node3D
	var camera := page.ahead.view.camera
	var data := reveal.model.data
	var corners: PackedVector3Array = data.arrays[Mesh.ARRAY_VERTEX]
	if data.spin_parts != 0:
		var parts: PackedVector2Array = data.arrays[Mesh.ARRAY_TEX_UV]
		var turn := Basis(data.axle.normalized(), reveal.model.sail_angle)
		for i in corners.size():
			if (data.spin_parts >> int(parts[i].x + 0.5)) & 1 == 1:
				corners[i] = data.hub + turn * (corners[i] - data.hub)
	var to_eye := camera.global_transform.affine_inverse() * toy.global_transform
	var least := Vector2(INF, INF)
	var most := -least
	for corner in to_eye * corners:
		least = least.min(Vector2(corner.x, corner.y))
		most = most.max(Vector2(corner.x, corner.y))
	var middle := Vector2(TV) / 2.0
	var px := TV.y / camera.size
	return Rect2(middle.x + least.x * px, middle.y - most.y * px, (most.x - least.x) * px, (most.y - least.y) * px)
