## A change of the player color set reaches everything that says which player someone is: nothing kept from before shows
## the old color. Colors that are only borrowed as paint stay. No script holds a set's color or reads a set itself.
extends "res://tests/case.gd"

const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Cup := preload("res://scripts/town/town_cup.gd")
const Reward := preload("res://scripts/town/town_reward.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const LookPage := preload("res://scripts/party/screens/look_page.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerRow := preload("res://scripts/party/screens/player_row.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const Player := preload("res://scripts/party/party_player.gd")
const TitlePage := preload("res://scripts/party/screens/title_page.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const SpeedTown := preload("res://scripts/speed_town.gd")
const TownView := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## Seat 1's blue in the everyone set and in the red-green set, from the job's lines.
const FIRST := "3096f9"
const SECOND := "4199fe"
## Vertex colors are kept in 8 bits a channel.
const COLOR_SLACK := 0.005
## The head's ring, left of the skin: a point of the 128 px picture.
const RING_AT := Vector2i(23, 76)


func _has(mesh: Mesh, hex: String) -> bool:
	var want := Color(hex)
	for color: Color in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		if absf(color.r - want.r) < COLOR_SLACK and absf(color.g - want.g) < COLOR_SLACK \
				and absf(color.b - want.b) < COLOR_SLACK:
			return true
	return false


## A driver's torso is the player's color this much darker (speed_cars.gd).
const TORSO_SHADE := 0.15


func _torso(hex: String) -> String:
	return Color(hex).darkened(TORSO_SHADE).to_html(false)


## The mesh shows the first set's blue, and after a change of set the second's. `torso`: a driver, whose torso is the
## color a shade darker.
func _follows(build: Callable, what: String, torso := false) -> void:
	var first := _torso(FIRST) if torso else FIRST
	var second := _torso(SECOND) if torso else SECOND
	var before: Mesh = build.call()
	check(_has(before, first), what + " has the first set's blue")
	PlayerColors.use(1)
	var after: Mesh = build.call()
	check(_has(after, second), what + " has the new set's blue")
	check(not _has(after, first), what + " keeps the old blue")
	PlayerColors.use(0)


func test_a_races_driver_mesh_follows_the_set() -> void:
	var drivers := DriverMesh.new(Kit.new(), [] as Array[CarLook])
	var look := CarLook.new("a", 0, "cap")
	_follows(func() -> Mesh: return drivers.mesh_in(look, 0), "the driver", true)


func test_the_towns_car_and_cups_follow_the_set() -> void:
	var cup := Cup.new(Kit.new())
	var look := PlayerLook.of_seat(1)
	_follows(cup.car.bind(look), "the car")
	_follows(cup.light.bind(look), "the light cup")
	_follows(cup.full.bind(look), "the full cup")


func test_the_towns_stands_and_champion_cup_follow_the_set() -> void:
	var reward := Reward.new(Kit.new())
	var look := PlayerLook.of_seat(1)
	_follows(reward.champion_cup_mesh.bind(look), "the champion's cup")
	_follows(func() -> Mesh:
		var stand := reward.stand(look)
		var mesh := (stand.get_node("Mesh") as MeshInstance3D).mesh
		stand.free()
		return mesh, "the stand")


func test_the_towns_toy_follows_the_set() -> void:
	var toys := Toy.new(Kit.new())
	var look := PlayerLook.of_seat(1)
	for part: String in ["Body", "ArmLeft"]:
		var mesh_of := func() -> Mesh:
			var toy := toys.make(look)
			var mesh := (toy.get_node(part) as MeshInstance3D).mesh
			toy.free()
			return mesh
		# An arm is the color a quarter darker.
		if part == "Body":
			_follows(mesh_of, "the body")
		else:
			var before: Mesh = mesh_of.call()
			PlayerColors.use(1)
			check(mesh_of.call() != before, "the arm is built anew")
			PlayerColors.use(0)


func test_a_painted_head_follows_the_set() -> void:
	var look := PlayerLook.of_seat(1)
	var before := Heads.for_look(look).get_image()
	PlayerColors.use(1)
	var after := Heads.for_look(look).get_image()
	eq(before.get_pixelv(RING_AT).to_html(false), FIRST, "the first ring")
	eq(after.get_pixelv(RING_AT).to_html(false), SECOND, "the new ring")


func test_the_picking_pages_cells_follow_the_set() -> void:
	var page := LookPage.new()
	await mount(page, SIZES[1])
	page.lay_out(Rect2(Vector2.ZERO, Vector2(SIZES[1])))
	var looks := Message.looks(0, "cap", "0.......")
	page.tell(looks)
	eq(_swatch(page), FIRST, "the first swatch")
	PlayerColors.use(1)
	page.tell(looks)
	eq(_swatch(page), SECOND, "the new swatch")


func _swatch(page: LookPage) -> String:
	var box := (page.get_node("Color0/Swatch") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	return box.bg_color.to_html(false)


func test_a_row_already_shown_takes_the_new_set() -> void:
	var row := PlayerRow.new(false)
	await mount(row, SIZES[1])
	var players: Array[RowPlayer] = [RowPlayer.new(1, "Ada", RowPlayer.Mark.NONE)]
	row.lay_out(Rect2(0, 300, 1280, 300), Rect2(Vector2.ZERO, Vector2(SIZES[1])))
	row.show_players(players, false)
	eq(_edge(row), FIRST, "the first edge")
	PlayerColors.use(1)
	row.show_players(players, false)
	eq(_edge(row), SECOND, "the new edge")


func _edge(row: PlayerRow) -> String:
	var box := (row.get_node("Place0") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
	return box.border_color.to_html(false)


func test_what_is_made_ahead_of_a_race_is_made_again_for_a_new_set() -> void:
	var player := Player.new()
	player.look.color = 0
	var players: Array[Player] = [player]
	var ahead := RaceAhead.new(false, false, players)
	while ahead.left() > 0:
		ahead.step()
	ahead.follow(players)
	eq(ahead.left(), 0, "nothing new while the set stays")
	PlayerColors.use(1)
	ahead.follow(players)
	check(ahead.left() > 0, "no job for the new set")


func test_the_titles_heads_follow_the_set_when_it_is_shown_again() -> void:
	var page := TitlePage.new()
	page.build(&"host", [] as Array[StringName])
	await mount(page, SIZES[1])
	var face := page.get_node("Face0") as TextureRect
	eq(face.texture.get_image().get_pixelv(RING_AT).to_html(false), FIRST, "the first head")
	page.visible = false
	PlayerColors.use(1)
	page.visible = true
	eq(face.texture.get_image().get_pixelv(RING_AT).to_html(false), SECOND, "the new head")


func test_the_shape_races_own_marker_follows_the_set() -> void:
	PlayerColors.use(1)
	var marks := Marks.new()
	check(_has(marks.head.mesh, _torso(SECOND)), "the marker's head is not the new blue")
	check(_has(marks.ring.mesh, SECOND), "the marker's ring is not the new blue")
	marks.free()


## A lot and a champion that stand already are built again, and their card's edge is written again.
func test_a_town_that_stands_takes_the_new_set() -> void:
	for champion: bool in [false, true]:
		PlayerColors.use(0)
		var lot := ViewLot.new()
		lot.seat = 1
		lot.name = "Ada"
		lot.look = PlayerLook.of_seat(1)
		lot.champion = champion
		var lots: Array[ViewLot] = [lot]
		var view := TownView.new()
		await mount(view, SIZES[1])
		var path := "Champ0/Toy/Body" if champion else "Lot0/Toy/Body"
		view.show_town(lots, 0.0, 0.0)
		check(_has(_town_mesh(view, path), FIRST), path + " at first")
		eq(_card_edge(view), FIRST, "the card at first")
		PlayerColors.use(1)
		view.show_town(lots, 0.0, 0.0)
		check(_has(_town_mesh(view, path), SECOND), path + " after the change")
		eq(_card_edge(view), SECOND, "the card after the change")


func _town_mesh(view: TownView, path: String) -> Mesh:
	var holder := view.find_child(path.get_slice("/", 0), true, false)
	return (holder.get_node(path.substr(path.find("/") + 1)) as MeshInstance3D).mesh


func _card_edge(view: TownView) -> String:
	var box := (view.signs.get_node("Card0") as Control).get_theme_stylebox("panel") as StyleBoxFlat
	return box.border_color.to_html(false)


## Houses borrow a toy color as paint: today's purple, whatever the set says.
func test_a_houses_paint_does_not_change_with_the_set() -> void:
	for set_number in 3:
		PlayerColors.use(set_number)
		var m := Models.Mesher.new()
		SpeedTown.town(m)
		check(_has(m.mesh(null), "8e5cc9"), "no purple house under set %d" % set_number)


func test_no_script_holds_a_sets_color_or_reads_a_set_itself() -> void:
	var found: Array[String] = []
	var files := _scripts("res://scripts")
	check(files.size() > 50, "too few scripts read: %d" % files.size())
	var values := RegEx.create_from_string("(?i)#?\\b(3096f9|e78e1f|8034a4|1d8675|fb31b0|f3c704|b21f07|82eba0|"
		+ "4199fe|db7600|754cc2|23eefc|e85ea0|fdfb40|c02534|78d987|"
		+ "2f99f3|fca44c|a15dc5|027569|ef378d|f6ec5b|a2050d|4df286)\\b")
	var reads := RegEx.create_from_string("\\b(PlayerColors|Colors|Kit)\\.(COLORS|_SETS)\\b|\\._SETS\\b")
	for path in files:
		if path == "res://scripts/player_colors.gd":
			continue
		var text := FileAccess.get_file_as_string(path)
		for pattern: RegEx in [values, reads]:
			var hit := pattern.search(text)
			# The puzzle pieces' own Colors.COLORS are theirs, not the players'.
			if hit != null and not (hit.get_string().begins_with("Colors.") and text.contains("rules_colors.gd")):
				found.append("%s: %s" % [path, hit.get_string()])
	eq(found, [] as Array[String], "scripts with a set's color or a direct read")


func _scripts(folder: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		out.append_array(_scripts(folder.path_join(sub)))
	return out
