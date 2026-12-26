## The trial's pictures of the animal toys, each a viewport of its own at the TV's size.
extends RefCounted

const Stand := preload("res://scripts/toys_trial/stand.gd")
const GamePage := preload("res://scripts/toys_trial/game_page.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Today := preload("res://scripts/shape/worker_faces.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SIZE := Vector2i(1920, 1080)
const NAMES: Array[String] = ["faces", "hats", "moments", "views", "game"]
## The animals on the faces and hats pages; the moments are shown on the two hardest heads.
const ANIMALS: Array[String] = ["bear", "elephant", "frog"]
const BUILT: Array[String] = ["elephant", "frog"]
## Each animal's color number.
const COLOR: Dictionary[String, int] = {"bear": 0, "elephant": 3, "frog": 2}
const HATS: Array[String] = ["", "antenna", "bow", "cap", "tuft", "party"]
## The hats shown once more under the angel's halo: none, and the highest one.
const HALO_HATS: Array[String] = ["", "party"]
const MOMENTS: Array[int] = [Today.Face.FOCUSED, Today.Face.STRAINING, Today.Face.TURNING, Today.Face.DELIGHTED,
	Today.Face.OOPS, Today.Face.CURIOUS, Today.Face.CHEERING]
const MOMENT_NAMES: Array[String] = ["focused", "straining", "turning", "delighted", "oops", "curious", "cheering"]
## A head is turned down a little, so that the camera sees it from a little above, as the game's does.
const HEAD_DOWN_DEG := 8.0


static func look_of(animal: String, hat := "") -> PlayerLook:
	return PlayerLook.new(COLOR[animal], hat)


static func make(page: String) -> SubViewport:
	match page:
		"faces":
			return _faces()
		"hats":
			return _hats()
		"moments":
			return _moments()
		"views":
			return _views()
		_:
			return GamePage.make()


## A page of heads in a grid: cell, the size of one in pixels; units, how many units high it is.
static func _grid(cell: Vector2, units: float) -> SubViewport:
	var out := Stand.view(SIZE)
	out.set_meta(&"cell", cell)
	out.set_meta(&"unit_px", cell.y / units)
	Stand.level_camera(out, SIZE.y * units / cell.y)
	return out


static func _put(view: SubViewport, at: Vector2i, head: Node3D, words: String) -> void:
	var cell: Vector2 = view.get_meta(&"cell")
	var unit_px: float = view.get_meta(&"unit_px")
	var middle := (Vector2(at) + Vector2(0.5, 0.5)) * cell
	var on_page := middle - Vector2(SIZE) / 2.0
	head.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(HEAD_DOWN_DEG)),
		Vector3(on_page.x / unit_px, -on_page.y / unit_px - 0.3, 0))
	view.add_child(head)
	Stand.label(view, words, Vector2(middle.x, (at.y + 1) * cell.y - 16))


## A row an animal, its eight faces.
static func _faces() -> SubViewport:
	var view := _grid(Vector2(240, 360), 4.6)
	for row in ANIMALS.size():
		var animal := ANIMALS[row]
		for i in Faces.NAMES.size():
			var face := Faces.NAMES[i]
			var head := Stand.head(look_of(animal), animal, face == "angel", Faces.mesh(animal, face))
			_put(view, Vector2i(i, row), head, "%s, %s" % [animal, face])
	return view


## A row an animal: its six hats, and two of them under the angel's halo.
static func _hats() -> SubViewport:
	var view := _grid(Vector2(240, 360), 4.6)
	for row in ANIMALS.size():
		for i in HATS.size():
			_hat_head(view, Vector2i(i, row), HATS[i], "smile")
		for i in HALO_HATS.size():
			_hat_head(view, Vector2i(HATS.size() + i, row), HALO_HATS[i], "angel")
	return view


static func _hat_head(view: SubViewport, at: Vector2i, hat: String, face: String) -> void:
	var animal := ANIMALS[at.y]
	var head := Stand.head(look_of(animal, hat), animal, face == "angel", Faces.mesh(animal, face))
	var words := "none" if hat == "" else hat
	_put(view, at, head, "%s, %s" % [words, face])


## Today's faces of a moment on both heads, without the sunglasses and with them.
static func _moments() -> SubViewport:
	var view := _grid(Vector2(1920.0 / 7.0, 270), 3.5)
	for row in BUILT.size() * 2:
		var animal := BUILT[row / 2]
		var face := "cool" if row % 2 == 1 else "smile"
		for i in MOMENTS.size():
			var head := Stand.head(look_of(animal), animal, false, Faces.moment(animal, face, MOMENTS[i]))
			_put(view, Vector2i(i, row), head, "%s, %s" % [MOMENT_NAMES[i], face])
	return view


## Front, three quarters and side of each whole toy, beside today's bear.
static func _views() -> SubViewport:
	var view := Stand.view(SIZE)
	var unit_px := 360.0 / 14.5
	Stand.level_camera(view, SIZE.y / unit_px)
	var animals: Array[String] = ["bear", "elephant", "frog"]
	var turns: Array[float] = [0.0, -45.0, -90.0]
	var words: Array[String] = ["front", "three quarters", "side"]
	for row in animals.size():
		var animal := animals[row]
		for i in turns.size():
			var face := "angel" if animal != "bear" and i == 1 else "smile"
			var toy := Stand.toy(look_of(animal), animal, face, Faces.mesh(animal, face))
			var at := Vector2((i + 0.5) * 640.0, (row + 1) * 360.0 - 40.0) - Vector2(SIZE) / 2.0
			toy.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(HEAD_DOWN_DEG))
				* Basis(Vector3.UP, deg_to_rad(turns[i])), Vector3(at.x / unit_px, -at.y / unit_px, 0))
			view.add_child(toy)
			Stand.label(view, "%s, %s" % [animal, words[i]], Vector2((i + 0.5) * 640.0, (row + 1) * 360.0 - 18.0))
	return view
