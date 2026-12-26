## The trial's pictures of the animal toys, each a viewport of its own at the TV's size.
extends RefCounted

const Stand := preload("res://scripts/toys_trial/stand.gd")
const GamePage := preload("res://scripts/toys_trial/game_page.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Today := preload("res://scripts/shape/worker_faces.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SIZE := Vector2i(1920, 1080)
const NAMES: Array[String] = ["faces", "faces2", "hats", "hats2", "moments", "views", "behind", "game"]
## The animals of the faces and hats pages, four to a page; the moments are shown on the two hardest heads.
const FIRST: Array[String] = ["bear", "cat", "bunny", "dog"]
const SECOND: Array[String] = ["frog", "elephant", "lion", "dino"]
const BUILT: Array[String] = ["elephant", "frog"]
## The pages of whole toys, three rows each: how far each row is turned from facing the camera and how far it is
## tipped toward it, in degrees, its face and what it is called.
const FRONT_ROWS: Array[Vector2] = [Vector2(0, 8), Vector2(-45, 8), Vector2(-90, 8)]
const FRONT_WORDS: Array[String] = ["front", "turned", "side"]
const FRONT_FACES: Array[String] = ["smile", "angel", "smile"]
## From behind, from behind and above as Rally's camera looks, and half behind with the wings.
const BACK_ROWS: Array[Vector2] = [Vector2(180, 8), Vector2(180, 36), Vector2(140, 28)]
const BACK_WORDS: Array[String] = ["behind", "above", "wings"]
const BACK_FACES: Array[String] = ["smile", "smile", "angel"]
## Each animal's color number.
const COLOR: Dictionary[String, int] = {"bear": 0, "cat": 1, "bunny": 4, "dog": 5, "frog": 2, "elephant": 3,
	"lion": 6, "dino": 7}
## How far under a cell's middle a head of the faces and hats pages sits, so that ears and halo fit over it.
const LOW := 0.6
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
			return _faces(FIRST)
		"faces2":
			return _faces(SECOND)
		"hats":
			return _hats(FIRST)
		"hats2":
			return _hats(SECOND)
		"moments":
			return _moments()
		"views":
			return _views(FRONT_ROWS, FRONT_WORDS, FRONT_FACES)
		"behind":
			return _views(BACK_ROWS, BACK_WORDS, BACK_FACES)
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
		Vector3(on_page.x / unit_px, -on_page.y / unit_px - LOW, 0))
	view.add_child(head)
	Stand.label(view, words, Vector2(middle.x, (at.y + 1) * cell.y - 16))


## A row an animal, its eight faces.
static func _faces(animals: Array[String]) -> SubViewport:
	var view := _grid(Vector2(240, 270), 4.4)
	for row in animals.size():
		var animal := animals[row]
		for i in Faces.NAMES.size():
			var face := Faces.NAMES[i]
			var head := Stand.head(look_of(animal), animal, face == "angel", Faces.mesh(animal, face))
			_put(view, Vector2i(i, row), head, "%s, %s" % [animal, face])
	return view


## A row an animal: its six hats, and two of them under the angel's halo.
static func _hats(animals: Array[String]) -> SubViewport:
	var view := _grid(Vector2(240, 270), 4.8)
	for row in animals.size():
		for i in HATS.size():
			_hat_head(view, Vector2i(i, row), animals[row], HATS[i], "smile")
		for i in HALO_HATS.size():
			_hat_head(view, Vector2i(HATS.size() + i, row), animals[row], HALO_HATS[i], "angel")
	return view


static func _hat_head(view: SubViewport, at: Vector2i, animal: String, hat: String, face: String) -> void:
	var head := Stand.head(look_of(animal, hat), animal, face == "angel", Faces.mesh(animal, face))
	var words := "none" if hat == "" else hat
	_put(view, at, head, "%s, %s" % [words, face])


## Today's faces of a moment on both heads, without the sunglasses and with them.
static func _moments() -> SubViewport:
	var view := _grid(Vector2(1920.0 / 7.0, 270), 4.2)
	for row in BUILT.size() * 2:
		var animal := BUILT[row / 2]
		var face := "cool" if row % 2 == 1 else "smile"
		for i in MOMENTS.size():
			var head := Stand.head(look_of(animal), animal, false, Faces.moment(animal, face, MOMENTS[i]))
			_put(view, Vector2i(i, row), head, "%s, %s" % [MOMENT_NAMES[i], face])
	return view


## Every animal's whole toy a column, seen three ways (rows: turn and tip, words, faces).
static func _views(rows: Array[Vector2], words: Array[String], faces: Array[String]) -> SubViewport:
	var view := Stand.view(SIZE)
	var unit_px := 360.0 / 17.0
	Stand.level_camera(view, SIZE.y / unit_px)
	var animals: Array[String] = FIRST + SECOND
	var wide := float(SIZE.x) / animals.size()
	for column in animals.size():
		var animal := animals[column]
		for i in rows.size():
			var toy := Stand.toy(look_of(animal), animal, faces[i], Faces.mesh(animal, faces[i]))
			var at := Vector2((column + 0.5) * wide, (i + 1) * 360.0 - 60.0) - Vector2(SIZE) / 2.0
			toy.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(rows[i].y))
				* Basis(Vector3.UP, deg_to_rad(rows[i].x)), Vector3(at.x / unit_px, -at.y / unit_px, 0))
			view.add_child(toy)
			Stand.label(view, "%s, %s" % [animal, words[i]], Vector2((column + 0.5) * wide, (i + 1) * 360.0 - 18.0))
	return view
