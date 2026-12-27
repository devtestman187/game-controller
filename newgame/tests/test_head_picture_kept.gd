## The painted heads keep a limited room however long a child taps, a tap back is still served from it, and nothing
## half painted is left when the page turns to something else.
extends "res://tests/look_page_case.gd"

const Builder := preload("res://scripts/party/screens/look_builder.gd")

## 24 MB of pictures with their smaller copies.
const MOST_BYTES := 24000000
const PICKS := 200
const COUNTS: Array[int] = [8, 8, 8, 6]


# The page on a small phone: its heads are small, and there are still far more looks than room.
func _page() -> bool:
	HeadPicture.forget()
	await _open(Vector2i(667, 375))
	await _tell(2, "bow", "--2-----", "bunny", "tongue")
	return _built()


func _pick(kind: int, index: int) -> void:
	page._pick(index, kind)
	while page.building():
		page.build_frame()


func test_200_picks_keep_the_pictures_under_24_mb() -> void:
	if not await _page():
		return
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var most := 0
	for i in PICKS:
		var kind := random.randi_range(0, 3)
		_pick(kind, random.randi_range(0, COUNTS[kind] - 1))
		most = maxi(most, HeadPicture.kept_bytes())
	check(most <= MOST_BYTES, "kept at most %d bytes, want %d" % [most, MOST_BYTES])
	check(most > MOST_BYTES / 2, "enough was painted to tell: %d" % most)


func test_a_tap_back_to_the_look_before_paints_nothing() -> void:
	if not await _page():
		return
	var random := RandomNumberGenerator.new()
	random.seed = 7
	# Fill the room first, so that keeping the look before is a matter of what is dropped.
	for i in PICKS / 2:
		_pick(random.randi_range(1, 2), random.randi_range(0, 7))
	_pick(1, 3)
	_pick(1, 4)
	page._pick(3, 1)
	check(not page.building(), "the look before is served from what is kept")


func test_a_cleared_builder_leaves_nothing_half_painted() -> void:
	HeadPicture.forget()
	var builder := Builder.new()
	# Five times a head's own size: many bands, so one picture's share does not finish it.
	builder.want(PlayerLook.new(1, "party", "lion", "angel"), 5, func(_texture: Texture2D) -> void: pass,
		Builder.Turn.LATER)
	builder.run()
	eq(HeadPicture.half_painted(), 1, "one is being painted")
	builder.clear()
	eq(HeadPicture.half_painted(), 0, "after clear")
