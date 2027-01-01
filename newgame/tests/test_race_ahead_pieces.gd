## What a race needs is made in pieces short enough to hide in a TV's picture, none while somebody has just joined, all
## of it by the end of the get-ready card, and as it came out when it was made whole.
extends "res://tests/case.gd"

const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const Player := preload("res://scripts/party/party_player.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The measured pieces are at most 1.7 ms on the PC this was written on; twice that, rounded.
const PIECE_LIMIT_MS := 3.5
## Somebody who joins is looked at this long.
const HOLD_MS := 1500
## The shortest way to a race: the goal's page, then the get-ready card.
const GOAL_MS := 5000
const CARD_MS := 3000

## Color, hat, animal, face; then as made before the pieces were cut (398ddb30b; the drivers again
## since their arms are one length, 33c96c91a): the md5 of the seven drivers' corners,
## normals and colors, of their outlines with the car's own, and of the happy face's picture.
const RECORDED := [
	[0, "party", "bear", "smile", "e6cd9c9974b9bb571666eff95175d827", "6b12dc3828d96bbc3428f4b1fe04c211",
		"48fe88f015d9e8bbaf7b777de3d495d9"],
	[1, "antenna", "elephant", "angel", "86147dcca4395f6d79a93dc737089086", "2048bd1119ed6ba5203d2983c0c36283",
		"1c02d6b38748b4a53c4342dbe194286b"],
	[2, "cap", "dino", "teeth", "640783c0ee50c6b0e26f126a0759c959", "b4426b650853ecfa6a7d2ec498bf2378",
		"2eff2a430b9b243b40843f6cc104c8e8"],
	[3, "bow", "frog", "tongue", "35fcd41d8bb63ede0baca146b965e19c", "620e8185c5a6ca0dc4ea1f1f55f505b0",
		"078d60f6365b4767db14ea8c1d680a36"],
]
## loop_b's town as made whole (398ddb30b, again since the new curb, the starting grid, the ramps' walls on the road's
## edge and the curb's runs that end in red): each node's name, arrays' md5 and instances, then the md5 of that.
const RECORDED_TOWN := "2cfca12132362946e41b62ab2d006682"

var _now_ms := 0


func _forget() -> void:
	Scenery.forget()
	Poses.forget()
	DriverMesh.forget()
	HeadPicture.forget()
	Kept.forget()


func _players(count: int) -> Array[Player]:
	var out: Array[Player] = []
	for i in count:
		var row: Array = RECORDED[i % RECORDED.size()]
		var player := Player.new()
		player.number = i + 1
		player.seat = i + 1
		player.look.color = row[0]
		player.look.hat = row[1]
		player.look.animal = row[2]
		player.look.face = row[3]
		out.append(player)
	return out


func _ahead(before_card: bool, players: Array[Player], for_one := false) -> RaceAhead:
	var out := RaceAhead.new(before_card, for_one, players)
	out.clock = func() -> int: return _now_ms
	return out


func _finish(ahead: RaceAhead) -> void:
	_now_ms += HOLD_MS
	while ahead.left() > 0:
		ahead.step()


static func _arrays_of(mesh: ArrayMesh) -> String:
	var a := mesh.surface_get_arrays(0)
	return var_to_bytes([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR]]).hex_encode().md5_text()


func test_drivers_outlines_and_faces_made_in_pieces_are_as_made_whole() -> void:
	_forget()
	# The card for one builds each driver in the look as it is; the faces are the card for many's.
	_finish(_ahead(false, _players(4), true))
	_finish(_ahead(false, _players(4)))
	var painted := HeadPicture.painted
	var built := DriverMesh.builds
	for row: Array in RECORDED:
		var look := CarLook.new("a", row[0], row[1])
		look.animal = row[2]
		look.face = row[3]
		check(DriverMesh.holds(look), "%s: the pieces made every pose" % row[2])
		var drawn := ""
		var outlines: Array = []
		for mesh in DriverMesh.kept_of(look):
			drawn += _arrays_of(mesh)
		eq(drawn.md5_text(), row[4], "%s: drivers" % row[2])
		check(Poses.worked_out(DriverMesh.kept_of(look)), "%s: the pieces worked out the outlines" % row[2])
		if not Poses.worked_out(DriverMesh.kept_of(look)):
			continue
		for mesh in DriverMesh.kept_of(look):
			var on: Array = mesh.get_meta(Poses.OUTLINE)
			outlines.append([on[1], on[2]])
		var head: Array = DriverMesh.kept_of(look)[0].get_meta(Poses.HEAD)
		outlines.append([head[1], head[2]])
		eq(var_to_bytes(outlines).hex_encode().md5_text(), row[5], "%s: outlines" % row[2])
		var picture := Heads.for_look(look, false, 1, true)
		eq(picture.get_image().get_data().hex_encode().md5_text(), row[6], "%s: happy face" % row[2])
	eq([HeadPicture.painted, DriverMesh.builds], [painted, built], "nothing left to make")


func test_the_town_made_in_pieces_is_as_made_whole() -> void:
	Scenery.forget()
	var scenery := Scenery.new(Kit.new(), RallyTrack.by_id("loop_b"))
	while scenery.pieces_left() > 0:
		scenery.keep_piece()
	var parent := Node3D.new()
	scenery.build(parent)
	var town := ""
	for node in parent.get_children():
		var many := node as MultiMeshInstance3D
		var mesh: Mesh = many.multimesh.mesh if many != null else (node as MeshInstance3D).mesh
		town += "%s %s %d;" % [node.name, _arrays_of(mesh as ArrayMesh),
			0 if many == null else many.multimesh.instance_count]
	parent.free()
	eq(town.md5_text(), RECORDED_TOWN, "the town: %s" % town)


# The furthest point in each of the 26 directions, the first of equals, each point once: the rule itself, on all points.
static func _furthest_by_the_rule(points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 27:
		@warning_ignore("integer_division")
		var way := Vector3(i % 3 - 1, i / 3 % 3 - 1, i / 9 - 1)
		if way == Vector3.ZERO:
			continue
		var best := points[0]
		for p in points:
			if way.dot(p) > way.dot(best):
				best = p
		if not out.has(best):
			out.append(best)
	return out


func test_the_furthest_points_are_the_rule_s_also_among_repeats_and_ties() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for go in 20:
		var points := PackedVector3Array()
		for i in 60:
			# Whole numbers from -2 to 2, so that many are equal and many are equally far.
			points.append(Vector3(random.randi_range(-2, 2), random.randi_range(-2, 2), random.randi_range(-2, 2)))
			points.append(points[random.randi_range(0, points.size() - 1)])
		eq(Frame.furthest(points), _furthest_by_the_rule(points), "go %d" % go)


# Four players with the four animals from `from` on, so that two lots cover all eight.
func _animals_from(from: int) -> Array[Player]:
	var out := _players(4)
	for i in 4:
		out[i].look.animal = PlayerLook.ANIMALS[from + i]
	return out


func test_no_piece_takes_longer_than_a_tv_can_hide() -> void:
	var bodies: Array[int] = []
	var took := await smallest(func() -> Array[float]:
		var out: Array[float] = []
		bodies.clear()
		for from: int in [0, 4]:
			_forget()
			var ahead := _ahead(true, _animals_from(from))
			_now_ms += HOLD_MS
			while ahead.left() > 0:
				var started := Time.get_ticks_usec()
				ahead.step()
				out.append((Time.get_ticks_usec() - started) / 1000.0)
			bodies.append(Kept.builds)
		return out, PIECE_LIMIT_MS)
	eq(bodies, [4, 4] as Array[int], "vehicle bodies among the pieces, for each four animals")
	var slowest: float = took.max()
	check(slowest <= PIECE_LIMIT_MS, "piece %d of %d took %.1f ms" % [took.find(slowest), took.size(), slowest])


func test_nothing_is_made_while_a_new_player_is_looked_at() -> void:
	_forget()
	var ahead := _ahead(true, [] as Array[Player])
	_now_ms = 10000
	ahead.follow(_players(1))
	var left := ahead.left()
	_now_ms += HOLD_MS - 1
	ahead.step()
	eq(ahead.left(), left, "1.499 s after the join")
	_now_ms += 1
	ahead.step()
	eq(ahead.left(), left - 1, "1.5 s after the join")
	ahead.follow(_players(2))
	left = ahead.left()
	ahead.step()
	eq(ahead.left(), left, "another join")


func _shortest_way(pictures_a_second: int) -> void:
	_forget()
	_now_ms = 0
	var players := _players(4)
	var lobby := _ahead(true, [] as Array[Player])
	# All four join, and Start is pressed at once.
	lobby.follow(players)
	for i in GOAL_MS * pictures_a_second / 1000:
		_now_ms = i * 1000 / pictures_a_second
		lobby.follow(players)
		lobby.step()
	var card := _ahead(false, players)
	for i in CARD_MS * pictures_a_second / 1000:
		_now_ms = GOAL_MS + i * 1000 / pictures_a_second
		card.follow(players)
		card.step()
	eq(card.left(), 0, "pieces left after the card at %d a second" % pictures_a_second)


func test_all_is_made_by_the_card_s_end_at_60_pictures_a_second() -> void:
	_shortest_way(60)


func test_all_is_made_by_the_card_s_end_at_30_pictures_a_second() -> void:
	_shortest_way(30)


func test_five_changes_of_look_leave_no_work_for_the_looks_nobody_wears() -> void:
	_forget()
	var players := _players(1)
	var ahead := _ahead(true, players)
	_finish(ahead)
	var animals: Array[String] = ["cat", "lion", "bunny", "dog", "elephant"]
	for animal in animals:
		players[0].look.animal = animal
		# A new hat too, which the pieces are told apart by.
		players[0].look.hat = "cap" if players[0].look.hat != "cap" else "bow"
		ahead.follow(players)
		# The new vehicle's two pieces, then some way into the face, whose picture is then half painted.
		for i in 4:
			ahead.step()
	var fresh := RaceAhead.new(true, false, players)
	# Two of the last look's face pieces are done by now; its body is kept, so the fresh one does not queue it.
	eq(ahead.left() + 2, fresh.left(), "only the last look's pieces wait")
	players[0].look.animal = "bear"
	players[0].look.hat = "party"
	ahead.follow(players)
	eq(ahead.left(), 0, "back to the look that is made")
	eq(HeadPicture.half_painted(), 0, "no half picture is held")
