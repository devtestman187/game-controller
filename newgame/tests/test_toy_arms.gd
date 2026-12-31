## A toy's two arms are one length (the owner, Dec 31: they looked odd to children). Thrown up, the town toy's are
## mirror images: as long, as high, at the same slant. A driver's two arms are as long as each other in every pose.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")

## A raised arm from shoulder to hand is about 2.0 long (the approved proposal).
const RAISED_LONG := 2.0
const ABOUT := 0.1
const SAME := 0.01


# Where the arm's hand is in the toy: the far end of its mesh along its own +Y, the hand's ball taken off.
func _hand(toy: Node3D, name: String) -> Vector3:
	var arm := toy.get_node(name) as MeshInstance3D
	var bounds := arm.mesh.get_aabb()
	# The ball round the hand reaches its radius past the hand, which is half its width.
	return arm.transform * Vector3(0, bounds.end.y - bounds.size.x * 0.5, 0)


func test_thrown_up_the_town_toy_s_arms_mirror_each_other() -> void:
	var toy := Toy.new(Kit.new()).make(PlayerLook.of_seat(1), true)
	var left := toy.get_node("ArmLeft") as Node3D
	var right := toy.get_node("ArmRight") as Node3D
	var one := _hand(toy, "ArmLeft")
	var other := _hand(toy, "ArmRight")
	var long := left.position.distance_to(one)
	var other_long := right.position.distance_to(other)
	check(absf(long - other_long) < SAME, "one length: left %.3f, right %.3f" % [long, other_long])
	check(absf(long - RAISED_LONG) < ABOUT, "about %.1f long: %.3f" % [RAISED_LONG, long])
	check(absf(one.y - other.y) < SAME, "as high: left %.3f, right %.3f" % [one.y, other.y])
	check(absf(one.x + other.x) < SAME and absf(one.z - other.z) < SAME, "mirrored: %s and %s" % [one, other])
	toy.free()


func test_on_the_way_up_the_town_toy_s_arms_stay_mirrored() -> void:
	for built_up: bool in [false, true]:
		for raised: float in [0.0, 0.3, 0.5, 0.8, 1.0]:
			var right := Toy.arm_at(0, raised, built_up)
			var left := Toy.arm_at(1, raised, built_up)
			var long := left.basis.y.length()
			check(absf(long - right.basis.y.length()) < SAME,
				"%s up, stretch: left %.3f, right %.3f" % [raised, long, right.basis.y.length()])
			check((left.basis.y * Vector3(-1, 1, 1)).distance_to(right.basis.y) < SAME,
				"%s up: %s and %s" % [raised, left.basis.y, right.basis.y])


func test_a_driver_s_two_arms_are_one_length_in_every_pose() -> void:
	for pose: DriverState.Kind in [DriverState.Kind.TURN, DriverState.Kind.BUMP, DriverState.Kind.BUMPED,
			DriverState.Kind.GAIN, DriverState.Kind.WIN]:
		var lengths: Array[float] = []
		var hands := DriverMesh._hands(pose)
		for hand in hands:
			lengths.append(hand.distance_to(DriverMesh.SHOULDER * Vector3(signf(hand.x), 1, 1)))
		# 2 cm of the driver's mesh: the hands are given to the hundredth.
		check(absf(lengths[0] - lengths[1]) < 0.02, "pose %s: %.3f and %.3f" % [pose, lengths[0], lengths[1]])


func test_the_winning_driver_s_hands_are_level() -> void:
	var hands := DriverMesh._hands(DriverState.Kind.WIN)
	check(absf(hands[0].y - hands[1].y) < SAME and absf(hands[0].x + hands[1].x) < SAME,
		"mirrored: %s and %s" % [hands[0], hands[1]])
