## The home of what a player's toy car looks like: the 8 colors, the hats and where the driver and wheels sit. The
## values are written out by hand, so a move that changes one is seen.
extends "res://tests/case.gd"

const Colors := preload("res://scripts/player_colors.gd")
const Parts := preload("res://scripts/car_hats_and_places.gd")

## Blue, orange, purple, teal, pink, yellow, red, green.
const HEX: Array[String] = ["2e86de", "f08a24", "8e5cc9", "1aa59a", "e84393", "f2c230", "d63031", "7cc242"]
const PICKABLE: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "party"]


func test_the_eight_colors_in_car_order() -> void:
	var found: Array[String] = []
	for color in Colors.COLORS:
		found.append(color.to_html(false))
	eq(found, HEX, "colors")


func test_a_player_can_pick_six_different_hats() -> void:
	eq(Parts.PICKABLE_HATS, PICKABLE, "pickable hats")


func test_the_sign_for_being_in_the_lead_is_a_crown() -> void:
	eq(Parts.LEADER_SIGN, "crown", "sign")


func test_each_color_starts_with_its_own_hat() -> void:
	# The first six take the six hats in turn; green and red wear the cap and the bow again.
	eq(Parts.DEFAULT_HAT_BY_COLOR, ["ears", "antenna", "bow", "cap", "tuft", "party", "cap", "bow"] as Array[String],
		"default hats")


func test_the_cap_worn_to_the_side_has_its_own_name() -> void:
	eq(Parts.CAP_SIDE, "cap_side", "cap to the side")


func test_the_driver_and_the_wheels_sit_where_they_did() -> void:
	eq(Parts.DRIVER_AT, Vector3(0, 1.05, 0.25), "driver")
	eq(Parts.WHEEL_RADIUS, 0.55, "wheel radius")
	# Front left, front right, back left, back right: the car faces -Z.
	eq(Parts.WHEEL_AT, [Vector3(-0.97, 0.55, -1.25), Vector3(0.97, 0.55, -1.25), Vector3(-0.97, 0.55, 1.25),
		Vector3(0.97, 0.55, 1.25)] as Array[Vector3], "wheels")


## A player must be able to pick again the hat a color started them with.
func test_every_default_hat_can_be_picked() -> void:
	for color in Parts.DEFAULT_HAT_BY_COLOR.size():
		var hat := Parts.DEFAULT_HAT_BY_COLOR[color]
		check(PICKABLE.has(hat), "color %d starts with %s" % [color, hat])
