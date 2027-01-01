## The Rally's ending costs less than it did and looks the same. The fixture holds, as they were at 940c14fd4, the water's
## and the confetti's places, sizes and colors, where everything on the podium stands, and how many trees the camera
## sees, at a few times of the ending. It goes with the next change to the ending that is meant to be seen.
## The numbers are what the scripts of that commit, loaded out of git, handed to the engine. A piece of confetti that does
## not fall yet has no size; its place, which the old code still gave, is recorded as zero. The script that recorded them
## is not in the repo.
extends "res://tests/case.gd"

const Ahead := preload("res://scripts/race/race_podium_ahead.gd")
const Water := preload("res://scripts/race/race_podium_water.gd")
const SkyShow := preload("res://scripts/race/race_podium_sky.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")

const FIXTURE := "res://tests/fixtures/podium.json"
## The stream half out, whole and going down again: its time and its length.
const STREAMS: Array[Vector2] = [Vector2(0.9, 0.4), Vector2(3.0, 2.3), Vector2(5.3, 1.1)]
const BLOWHOLE := Vector3(0.4, 3.1, -0.2)
## The confetti just begun, in full fall and at the end.
const CONFETTI_S: Array[float] = [1.9, 3.0, 5.2]
const STAGE_S: Array[float] = [0.4, 1.1, 3.0, 5.4]
## The camera's way from the race's place (0) to the pond (1).
const CAMERA_AT: Array[float] = [0.0, 0.5, 1.0]
## The fixture's numbers are whole floats; another PC's sine may differ in the last place.
const CLOSE := 0.00001
const PLACE_NUMBERS := 12


## Counts how often a tree is looked at, and how many pieces were run.
class Counted extends Ahead:
	const ENDLESS := 500
	var looks := 0
	var steps := 0

	func _sees(eye: Camera3D, at: Transform3D) -> bool:
		looks += 1
		return super(eye, at)

	func step(drawing := true) -> void:
		steps += 1
		super(drawing)
		if steps == ENDLESS:
			drop()


static func session(count := 4) -> RaceSession:
	var players: Array[RacePlayer] = []
	for i in count:
		players.append(RacePlayer.new("s%d" % i, i))
	var options := Options.new()
	options.track_id = "loop_b"
	return RaceSession.new(options, 1, players)


static func numbers_of(at: Transform3D) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for row in 3:
		out.append_array([at.basis.x[row], at.basis.y[row], at.basis.z[row], at.origin[row]])
	return out


# Whale, raft, pad, then for each toy its holder, itself, its arms and its vehicle.
static func standing(stage: Node3D) -> PackedFloat32Array:
	var nodes: Array[Node3D] = [stage.get("whale"), stage.get("raft"), stage.get("pad")]
	var toys: Array[Node3D] = stage.get("toys")
	for toy in toys:
		nodes.append_array([toy.get_parent(), toy, toy.get_node("ArmRight"), toy.get_node("ArmLeft")])
	# They have no public name: the stage only shows them.
	var vehicles: Dictionary[String, Node3D] = stage.get("_vehicles")
	nodes.append_array(vehicles.values())
	var out := PackedFloat32Array()
	for node in nodes:
		out.append_array(numbers_of(node.transform))
	return out


## The pond's camera, `there` of the way from the race's.
static func stand_camera(eye: Camera3D, view: PartyView, there: float) -> void:
	var fountain := view.find_child("Fountain", true, false) as Node3D
	var basis := Basis(Vector3.RIGHT, -deg_to_rad(8.0))
	var pond := Transform3D(basis, fountain.global_transform * Vector3(0, 6.35, 0) + basis.z * 25.6)
	eye.transform = view.camera.global_transform.interpolate_with(pond, there)
	eye.fov = lerpf(view.camera.fov, 30.0, there)


func _view(count := 4) -> PartyView:
	var view := PartyView.new()
	await mount(view, Vector2i(1280, 720))
	view.show_session(session(count))
	return view


func _same(part: String, at: String, got: PackedFloat32Array) -> void:
	var whole: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var held: Dictionary = whole[part]
	var text: String = held[at]
	var want := Marshalls.base64_to_raw(text).to_float32_array()
	eq(got.size(), want.size(), "%s at %s: numbers" % [part, at])
	var wrong := 0
	for i in mini(got.size(), want.size()):
		wrong += 0 if absf(got[i] - want[i]) <= CLOSE else 1
	eq(wrong, 0, "%s at %s: numbers that moved" % [part, at])


func test_the_water_is_as_it_was() -> void:
	var water := Water.new()
	await mount(water, Vector2i(64, 64))
	var balls := (water.get_node("Balls") as MultiMeshInstance3D).multimesh
	for stream in STREAMS:
		water.pose(BLOWHOLE, stream.y, stream.x)
		_same("water", str(stream.x), balls.buffer)


func test_the_confetti_is_as_it_was() -> void:
	var sky := SkyShow.new(30.0, [Color.WHITE])
	sky.build_confetti()
	await mount(sky, Vector2i(64, 64))
	var many := sky.get_child(1) as MultiMeshInstance3D
	for t_s in CONFETTI_S:
		sky.pose(t_s, 16.0 / 9.0)
		check(many.visible, "shown at %.1f s" % t_s)
		_same("confetti", str(t_s), many.multimesh.buffer)


func _stands_as_it_did(part: String, ids: Array[String]) -> void:
	var view: PartyView = await _view(ids.size())
	var ahead := Ahead.new(view, view, view._session, 30.0)
	ahead.finish()
	ahead.stage.arrange(ids)
	for t_s in STAGE_S:
		ahead.stage.pose(t_s)
		_same(part, str(t_s), standing(ahead.stage))
	ahead.drop()


func test_all_on_the_podium_stands_as_it_did() -> void:
	await _stands_as_it_did("stage", ["s2", "s0", "s3", "s1"])


## Two players get two steps and no pad.
func test_two_players_on_the_podium_stand_as_they_did() -> void:
	await _stands_as_it_did("stage of two", ["s1", "s0"])


func test_the_camera_sees_the_same_trees_and_they_are_picked_only_as_it_moves() -> void:
	var view: PartyView = await _view()
	var ahead := Counted.new(view, view, view._session, 30.0)
	ahead.finish()
	var trees := view.find_child("Trees", true, false) as MultiMeshInstance3D
	for there in CAMERA_AT:
		stand_camera(ahead.camera, view, there)
		ahead.trim_trees(ahead.camera)
		_same("trees", str(there), PackedFloat32Array([trees.multimesh.visible_instance_count]))
	var looked := ahead.looks
	check(looked > 0, "trees looked at")
	for i in 60:
		ahead.trim_trees(ahead.camera)
	eq(ahead.looks - looked, 0, "looks at trees in 60 pictures of a standing camera")
	ahead.camera.fov += 1.0
	ahead.trim_trees(ahead.camera)
	check(ahead.looks > looked, "another opening picks anew")
	ahead.restore_trees()
	looked = ahead.looks
	ahead.trim_trees(ahead.camera)
	check(ahead.looks > looked, "after the race's own trees were back, they are picked anew")
	ahead.drop()


## The get-ready card builds the ending with no view to draw in: finish() must still end.
func test_finishing_without_a_view_ends_with_only_the_first_drawings_left() -> void:
	var view: PartyView = await _view()
	var ahead := Counted.new(null, view, view._session, 30.0)
	ahead.finish()
	check(ahead.steps < Counted.ENDLESS, "%d pieces run" % ahead.steps)
	check(ahead.stage != null and not ahead.building() and ahead.left() > 0, "built, and the drawings wait")
	ahead.drop()
