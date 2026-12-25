## Every finished model fills its place alike: its stand comes to one width and it grows no higher than one height,
## whatever size its data is drawn at; and it stays between its lot's fences. The models are read from their folder,
## and three made-up ones stand for shapes that are not there yet.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const Rewards := preload("res://scripts/town/town_reward.gd")
const Fit := preload("res://scripts/town/town_fit.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Corners := preload("res://tests/town_corners.gd")

const FOLDER := "res://data/shape/models/"
## The round stand under a cup is 2 * 24.6 wide: a statue's stand comes to the same.
const STAND_WIDE := 49.2
## The greatest height of a statue from its foot.
const HIGHEST := 74.0
## Not lost in its place: at least this share of the common width or of the greatest height, fences and all.
const LEAST_SHARE := 0.6
## A tenth of a unit of the stand is under a hundredth of a world unit on any lot.
const NEAR := 0.1
## Vertices lower than this, in model units under the stand's top, belong to the stand.
const UNDER_TOP := -1.0
## How high the foot lies under the stand's top in the made-up models, as in the built ones.
const BASE := 4.6
## The most a statue on a lawn may cost to draw, by the job (town E, S3).
const MOST_TRIANGLES := 2500
## The puzzles with a finished model.
const MODELS := 18


func _models() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(FOLDER):
		# An exported game lists a resource as its remap file.
		var bare := file.trim_suffix(".remap")
		if bare.ends_with(".res"):
			out.append(bare.get_basename())
	return out


func _made(id: String) -> Node3D:
	return Rewards.new(Kit.new()).make(Reward.new(Message.REWARD_STATUE, id), PlayerLook.of_seat(1), true)


# A box's eight corners.
static func _box(wide: float, low: float, high: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for x: float in [-wide * 0.5, wide * 0.5]:
		for y: float in [low, high]:
			for z: float in [-10.0, 10.0]:
				out.append(Vector3(x, y, z))
	return out


# A stand `stand` wide with a block of `body` wide and `tall` high on it.
static func _made_up(stand: float, body: float, tall: float) -> ModelData:
	var points := _box(stand, -BASE, 0.0)
	points.append_array(_box(body, 0.0, tall))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var marks := PackedVector2Array()
	for i in points.size():
		normals.append(Vector3.BACK)
		colors.append(Color.WHITE)
		marks.append(Vector2.ZERO)
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_TEX_UV2] = marks
	var order := PackedInt32Array()
	for i in points.size() - 2:
		order.append_array([i, i + 1, i + 2])
	arrays[Mesh.ARRAY_INDEX] = order
	var data := ModelData.new()
	data.light_arrays = arrays
	data.parts = PackedStringArray([ModelData.STAND])
	data.middles = PackedVector3Array([Vector3.ZERO])
	data.base_height = BASE
	return data


# The stand's drawn width in the reward's units: its corners in the data, times the size the model is drawn at.
func _stand_wide(statue: Node3D, data: ModelData) -> float:
	var points: PackedVector3Array = data.light_arrays[Mesh.ARRAY_VERTEX]
	var span := Vector2(INF, -INF)
	for p in points:
		if p.y < UNDER_TOP:
			span = Vector2(minf(span.x, p.x), maxf(span.y, p.x))
	return (span.y - span.x) * (statue.get_node("Statue") as Node3D).scale.x


func _high(statue: Node3D) -> float:
	var out := -INF
	for p in Corners.of(statue):
		out = maxf(out, p.y)
	return out


# The common width, or less only where the height is at its limit; never higher than that.
func _fills(called: String, statue: Node3D, data: ModelData) -> void:
	var wide := _stand_wide(statue, data)
	var high := _high(statue)
	check(high <= HIGHEST + NEAR, "%s: %.2f high, most %.1f" % [called, high, HIGHEST])
	check(wide <= STAND_WIDE + NEAR, "%s: stand %.2f wide, common %.1f" % [called, wide, STAND_WIDE])
	check(wide >= STAND_WIDE - NEAR or high >= HIGHEST - NEAR,
		"%s: stand %.2f wide and %.2f high, neither %.1f nor %.1f" % [called, wide, high, STAND_WIDE, HIGHEST])


func _drawn(statue: Node3D, want: float) -> void:
	var got := (statue.get_node("Statue") as Node3D).scale.x
	check(absf(got - want) < 0.001, "drawn at %.4f, want %.4f" % [got, want])


# At every place of every lot, sized as the lot sizes it.
func _keeps_its_lot(called: String, statue: Node3D) -> void:
	for count: int in [1, 4, 8]:
		var layout := Layout.new(count)
		for lot in layout.lots:
			var places: Array[Vector3] = [lot.newest]
			places.append_array(lot.older)
			for n in places.size():
				var full := lot.newest_scale if n == 0 else lot.older_scale
				var at := places[n]
				var size := Fit.size_on_lot(statue, at.x, full, lot.middle_x, layout.apart)
				var span := Vector2(INF, -INF)
				var high := 0.0
				for p in Corners.of(statue):
					span = Vector2(minf(span.x, at.x + p.x * size), maxf(span.y, at.x + p.x * size))
					high = maxf(high, p.y * size)
				var half := layout.apart * 0.5
				check(span.x >= lot.middle_x - half and span.y <= lot.middle_x + half,
					"%s, %d lots, place %d: %.2f to %.2f, lot %.2f +- %.2f" % [called, count, n, span.x, span.y,
					lot.middle_x, half])
				var share := maxf((span.y - span.x) / (STAND_WIDE * full), high / (HIGHEST * full))
				check(share >= LEAST_SHARE, "%s, %d lots, place %d: fills %.2f" % [called, count, n, share])


func test_every_model_in_the_folder_comes_to_the_common_size() -> void:
	var ids := _models()
	check(ids.size() >= 3, "models found: %d" % ids.size())
	for id in ids:
		var statue := _made(id)
		_fills(id, statue, Rewards.load_model(id))
		statue.free()


# Everything a statue draws, its stand with it: three indices, or three corners without them, make a triangle.
static func _triangles(node: Node) -> int:
	var out := 0
	var part := node as MeshInstance3D
	if part != null:
		for surface in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(surface)
			# No index array is read as null.
			var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var count := corners.size()
			if typeof(arrays[Mesh.ARRAY_INDEX]) == TYPE_PACKED_INT32_ARRAY:
				var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				count = order.size()
			out += count / 3
	for child in node.get_children():
		out += _triangles(child)
	return out


func test_no_lawn_statue_has_more_triangles_than_the_limit() -> void:
	var ids := _models()
	eq(ids.size(), MODELS, "models found")
	for id in ids:
		var statue := _made(id)
		var count := _triangles(statue)
		check(count > 0 and count <= MOST_TRIANGLES, "%s: %d triangles, most %d" % [id, count, MOST_TRIANGLES])
		statue.free()


func test_every_model_in_the_folder_keeps_to_its_lot() -> void:
	for id in _models():
		var statue := _made(id)
		_keeps_its_lot(id, statue)
		statue.free()


# The snowman's kind: 0.74 of 49.2 is 36.41 wide and 0.74 of 60 is 44.4 high, so it is drawn 1 / 0.74 as large.
func test_a_model_drawn_small_is_drawn_up_to_the_common_stand() -> void:
	var data := _made_up(36.408, 30.0, 44.4 - BASE)
	var statue := Rewards.statue(data, PlayerLook.of_seat(1))
	_fills("small", statue, data)
	_keeps_its_lot("small", statue)
	_drawn(statue, 1.0 / 0.74)
	statue.free()


# Twice the common stand, 40 high: half size.
func test_a_model_on_a_very_wide_stand_is_drawn_down_to_the_common_one() -> void:
	var data := _made_up(98.4, 60.0, 40.0 - BASE)
	var statue := Rewards.statue(data, PlayerLook.of_seat(1))
	_fills("wide", statue, data)
	_keeps_its_lot("wide", statue)
	_drawn(statue, 0.5)
	statue.free()


# 148 high from its foot, twice the greatest: half size, though its stand then comes to half the common width.
func test_a_very_tall_model_is_held_to_the_greatest_height() -> void:
	var data := _made_up(49.2, 20.0, 148.0 - BASE)
	var statue := Rewards.statue(data, PlayerLook.of_seat(1))
	_fills("tall", statue, data)
	_keeps_its_lot("tall", statue)
	_drawn(statue, 0.5)
	statue.free()
