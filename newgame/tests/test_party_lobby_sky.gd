## The lobby before the first game, through the real shell: the big crown is all there with its rays, in free sky and
## over no toy, and a foundation says the name and the check mark only, both large.
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const TownState := preload("res://tests/town_state.gd")

const TV: Array = [Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)]
const TABLET: Array = [Vector2i(1280, 800), Rect2(0, 0, 1280, 800)]
const PHONE: Array = [Vector2i(956, 440), Rect2(62, 0, 832, 419)]
## The least the golden crown itself may be, px of a picture 1920 wide: a child sees it at a glance.
const CROWN_LEAST_PX := 90.0
## With four places the two middle toys stand well apart (6.5 town units, a standing toy is 2.9 wide), so it is larger.
const CROWN_FOUR_PX := 150.0
## The middle of the crown from the middle of the picture, px: an even number of places has a gap right there.
const MIDDLE_PX := 4.0
## A short name on a TV foundation, px of text: clearly larger than the 40 of a page with counts.
const NAME_LEAST_PX := 52

var page: Page
var _port := 0
var _save := ""


func unmount() -> void:
	super()
	if page != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		page = null
	server = null


func _open(screen: Array, players: int) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_lobby_sky.json")
	NetSavedJson.remove(HostPage.default_save_path)
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.TV
	page.safe = screen[1]
	await mount(page, screen[0])
	page.host.set_process(false)
	for i in players:
		var player := page.host.party_host.party.join(i + 1, i + 1)
		player.name = "Sam"
		player.ready = true
		page.lobby.refresh()
	await settle()
	TownState.run(page.town.view)
	await settle()


# The vertices of a mesh as the town's camera sees them.
func _seen(part: MeshInstance3D) -> Rect2:
	var camera: Camera3D = page.town.view.camera
	var out := Rect2()
	var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var at := camera.unproject_position(part.global_transform * points[i])
		out = Rect2(at, Vector2.ZERO) if i == 0 else out.expand(at)
	return out


func _taken() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for called: String in ["JoinCard", "Settings", "Back"]:
		out.append((page.lobby.find_child(called, true, false) as Control).get_global_rect())
	for i in 8:
		var toy: Node3D = page.town.view.toy_of(i)
		if toy != null:
			for part: MeshInstance3D in toy.find_children("*", "MeshInstance3D", true, false):
				out.append(_seen(part))
	return out


func _check_crown(screen: Array, players: int) -> void:
	await _open(screen, players)
	var what := "%s, %d players" % [screen[0], players]
	var holder := page.town.view.get_node("Built/Surroundings/Crown") as Node3D
	check(holder.visible, "%s: a crown" % what)
	var whole := Rect2(Vector2.ZERO, Vector2(screen[0]))
	var rays := _seen(holder.get_node("Light") as MeshInstance3D)
	var gold := _seen(holder.get_node("Crown") as MeshInstance3D)
	var all := rays.merge(gold)
	check(whole.encloses(all), "%s: the crown and its rays are all there, %s" % [what, all])
	var view: Vector2i = screen[0]
	var least := CROWN_LEAST_PX * view.x / 1920.0
	check(gold.size.x >= least, "%s: the crown is %.0f px wide, under %.0f" % [what, gold.size.x, least])
	check(rays.size.x > gold.size.x and rays.size.y > gold.size.y, "%s: the rays %s show around %s" % [what, rays, gold])
	var card := (page.lobby.find_child("JoinCard", true, false) as Control).get_global_rect()
	check(gold.position.y >= card.end.y, "%s: the crown's top %.0f is under the card %.0f"
		% [what, gold.position.y, card.end.y])
	# Five players make five places, with a toy in the middle one: the crown hangs in the gap beside it.
	var off := absf(gold.get_center().x - view.x * 0.5)
	if players == 5:
		check(off > gold.size.x * 0.5, "%s: the crown %s is over the middle toy" % [what, gold])
		check(off < view.x * 0.15, "%s: the crown is %.0f px from the middle" % [what, off])
	else:
		check(off <= MIDDLE_PX, "%s: the crown is %.0f px from the middle" % [what, off])
	if players == 4 and view == TV[0]:
		check(gold.size.x >= CROWN_FOUR_PX, "%s: the crown is only %.0f px wide" % [what, gold.size.x])
	for taken in _taken():
		check(not taken.intersects(all), "%s: the crown %s covers %s" % [what, all, taken])
	unmount()


func test_the_crown_is_whole_in_free_sky_on_a_tv() -> void:
	for players: int in [0, 1, 4, 5, 8]:
		await _check_crown(TV, players)


func test_the_crown_is_whole_in_free_sky_on_a_tablet_and_a_phone() -> void:
	for screen: Array in [TABLET, PHONE]:
		for players: int in [0, 4, 5, 8]:
			await _check_crown(screen, players)


func test_before_the_first_game_a_foundation_says_the_name_and_the_check_mark_large() -> void:
	await _open(TV, 2)
	var writing: Control = page.town.view.writing_of(0)
	var shown := ["Name", "Tick", "Star", "Count"].map(
		func(part: String) -> bool: return (writing.get_node(part) as CanvasItem).visible)
	eq(shown, [true, true, false, false], "name, tick, star, count")
	var px := (writing.get_node("Name") as Label).get_theme_font_size("font_size")
	check(px >= NAME_LEAST_PX, "the name is %d px of text" % px)


func test_a_plate_keeps_no_room_for_a_count_that_is_not_there() -> void:
	await _open(TV, 1)
	page.host.party_host.party.player(1).ready = false
	page.lobby.refresh()
	TownState.run(page.town.view)
	await settle()
	var writing: Control = page.town.view.writing_of(0)
	var plate := (writing.get_node("Plate") as Control).size.x
	var named := (writing.get_node("Name") as Control).size.x
	# Only the little room beside the text, a quarter of its size at each side, and no count's.
	var px := (writing.get_node("Name") as Label).get_theme_font_size("font_size")
	check(plate <= named + px * 0.5 + 1.0, "the plate is %.0f px wide, the name %.0f" % [plate, named])
