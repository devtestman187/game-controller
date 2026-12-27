## The store drops driver meshes one by one, so one pose of a look can be gone while its plain mesh and outlines are
## kept. The pose built anew has no outline yet: it gets one before the race, not never.
extends "res://tests/case.gd"

const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Kit := preload("res://scripts/speed_kit.gd")

const ID := RaceSession.PLAYER_ID


func _look() -> CarLook:
	return CarLook.of(ID, _player().look)


func _player() -> Player:
	var player := Player.new()
	player.number = 1
	player.seat = 1
	player.look.animal = "frog"
	return player


# What the store does when it runs full; no public way drops one mesh.
func _drop(slot: int) -> void:
	DriverMesh._built.drop(DriverMesh._key(_look(), slot))


## The outline each pose's mesh is dressed with, by a new race of this look.
func _dressed() -> Array[PackedVector3Array]:
	var node := MeshInstance3D.new()
	var nodes: Dictionary[String, MeshInstance3D] = {ID: node}
	var meshes := DriverMesh.new(Kit.new(), [_look()] as Array[CarLook])
	var poses := Poses.new(meshes, RaceSession.new(Options.new(), 1), nodes)
	var out: Array[PackedVector3Array] = []
	for pose in Poses.POSES:
		var state := poses.of(ID)
		state.kind = pose.x as DriverState.Kind
		state.side = pose.y
		poses.dress()
		out.append(poses.shown_outline(ID))
	node.free()
	return out


func test_every_pose_can_be_dressed_after_one_was_dropped_from_the_store() -> void:
	DriverMesh.forget()
	Poses.forget()
	var before := _dressed()
	# Slot 0 is the plain pose, which the outlines are kept by; 1 to 6 are the others.
	for slot in range(1, DriverMesh.SLOTS):
		_drop(slot)
		check(_dressed() == before, "slot %d dropped: every pose with its outline" % slot)


func test_a_look_with_a_dropped_pose_is_worked_out_ahead_again() -> void:
	DriverMesh.forget()
	Poses.forget()
	var players: Array[Player] = [_player()]
	var ahead := RaceAhead.new(false, true, players)
	while ahead.left() > 0:
		ahead.step()
	eq(RaceAhead.new(false, true, players).left(), 0, "nothing to do with everything kept")
	_drop(DriverState.Kind.WIN)
	# Built anew by somebody else, without its outline.
	DriverMesh.new(Kit.new(), [_look()] as Array[CarLook])
	check(RaceAhead.new(false, true, players).left() > 0, "the dropped pose's outline is work to do ahead")
