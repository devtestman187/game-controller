## The town and the drivers' outlines are the same for every race of a party: each is built once and kept, the town in
## pieces (test_party_still_ahead.gd says who builds them ahead).
extends "res://tests/join_net_case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")

const SIZE := Vector2i(956, 440)
## A screen's picture at 60 a second.
const FRAME_MS := 16
## A rally has one car of each of four colors.
const CARS := 4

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


func _forget() -> void:
	Scenery.forget()
	Poses.forget()
	DriverMesh.forget()


## A party of one player on its setup page, with nothing kept from before and no picture made there yet.
func _to_setup() -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_town.json")
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	await mount(page, SIZE)
	page.title.main.pressed.emit()
	page.host.set_process(false)
	_party().join(1, 1)
	page.lobby.refresh()
	(page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	_forget()
	await settle()
	check(page.setup != null, "setup is up")


func _party() -> Party:
	return page.host.party_host.party


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


func _to_race() -> void:
	for i in 300:
		if page.rally != null:
			break
		page.host.picture(100)
	check(page.rally != null, "the race is up")


func _built(kit: Kit, track: RallyTrack) -> Node3D:
	var board := Node3D.new()
	Scenery.new(kit, track).build(board)
	return board


func _mesh(board: Node3D, node_name: String) -> Mesh:
	var node := board.find_child(node_name, false, false)
	if node is MultiMeshInstance3D:
		return (node as MultiMeshInstance3D).multimesh.mesh
	return (node as MeshInstance3D).mesh


func test_a_second_town_is_the_first_one_s_meshes_in_the_race_s_own_material() -> void:
	_forget()
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var first := _built(Kit.new(), track)
	var kit := Kit.new()
	var second := _built(kit, track)
	eq(Scenery.builds, 1, "towns built")
	eq(Scenery.kept(), 1, "towns kept")
	eq(second.get_child_count(), first.get_child_count(), "the same things stand")
	for node_name: String in ["Standing", "Ramps", "Houses0", "Trees", "Bushes"]:
		check(_mesh(second, node_name) == _mesh(first, node_name), "%s is not built again" % node_name)
		check(_mesh(second, node_name).surface_get_material(0) == kit.material, "%s: the race's material" % node_name)
	first.free()
	second.free()


func test_a_kept_town_still_says_where_things_stand_and_returns_its_ramps() -> void:
	_forget()
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var first := Scenery.new(Kit.new(), track)
	var one := Node3D.new()
	first.build(one)
	var second := Scenery.new(Kit.new(), track)
	var two := Node3D.new()
	var ramps := second.build(two)
	check(not first.spots.is_empty(), "there are places")
	eq(second.spots, first.spots, "places")
	check(ramps != null and ramps == two.find_child("Ramps", false, false), "the ramps of this board")
	one.free()
	two.free()


func test_another_track_or_other_ramps_get_a_town_of_their_own() -> void:
	_forget()
	var other := RallyTrack.new("loop_a", Data.loop_a_waypoints(), Data.loop_a_items(), Data.loop_a_corners(),
		Data.LOOP_A_RABBIT_PROGRESS_TILES)
	other.ramps = Data.loop_a_ramps()
	var boards: Array[Node3D] = []
	for track: RallyTrack in [RallyTrack.by_id("loop_b"), RallyTrack.by_id("loop_a"), other]:
		boards.append(_built(Kit.new(), track))
	eq(Scenery.builds, 3, "towns built")
	check(_mesh(boards[0], "Standing") != _mesh(boards[1], "Standing"), "another track")
	check(_mesh(boards[1], "Ramps") != _mesh(boards[2], "Ramps"), "another track object")
	for board in boards:
		board.free()


func test_a_car_s_outlines_are_made_once_and_another_look_gets_its_own() -> void:
	_forget()
	var looks: Array[CarLook] = [CarLook.new("a", 0, "ears"), CarLook.new("b", 1, "ears")]
	Poses.keep(DriverMesh.new(Kit.new(), looks), "a")
	Poses.keep(DriverMesh.new(Kit.new(), looks), "a")
	eq(Poses.builds, 1, "one look")
	Poses.keep(DriverMesh.new(Kit.new(), looks), "b")
	eq(Poses.builds, 2, "two looks")
	# One entry for each of the seven poses of each look.
	eq(Poses.kept(), 14, "outlines kept")


func test_a_second_race_builds_neither_again() -> void:
	await _to_setup()
	_party().offered = [0, 0]
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	await settle()
	_to_race()
	eq(Scenery.builds, 1, "towns for the first race")
	eq(Poses.builds, CARS, "outlines for the first race")
	_party().skip()
	_pictures(1)
	page.board.next.pressed.emit()
	await settle()
	check(page.rally == null, "the second card first")
	_to_race()
	eq(Scenery.builds, 1, "towns after the second race")
	eq(Poses.builds, CARS, "outlines after the second race")


## The town begun in pieces and left is finished by the next who asks, not begun again.
func test_a_town_left_half_built_is_finished_by_the_next_race() -> void:
	_forget()
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var first := Scenery.new(Kit.new(), track)
	first.keep_piece()
	first.keep_piece()
	eq(Scenery.kept(), 0, "not kept yet")
	var board := _built(Kit.new(), track)
	eq(Scenery.builds, 1, "towns begun")
	eq(first.pieces_left(), 0, "nothing left for the first")
	check(board.find_child("Standing", false, false) != null, "the town stands")
	board.free()


## While the card and the race are up the shell makes nothing.
func test_the_shell_makes_nothing_during_a_game() -> void:
	await _to_setup()
	(page.setup.find_child("Start", true, false) as Button).pressed.emit()
	past_goal(_party())
	_pictures(1)
	await settle()
	check(page.card != null, "the card is up")
	_forget()
	var left: int = page.ahead.left()
	await settle()
	eq(page.ahead.left(), left, "nothing under the card")
	_to_race()
	_forget()
	left = page.ahead.left()
	await settle()
	eq(page.ahead.left(), left, "nothing under the race")
