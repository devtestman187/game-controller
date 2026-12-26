## The home of what a player's toy car looks like: the 8 colors, the hats and where the driver and wheels sit. The
## values are written out by hand, so a move that changes one is seen.
extends "res://tests/case.gd"

const Colors := preload("res://scripts/player_colors.gd")
const Parts := preload("res://scripts/car_hats_and_places.gd")

## Blue, orange, purple, teal, pink, yellow, red, green.
const HEX: Array[String] = ["3494f3", "f58703", "8124bd", "1acfbe", "c8499d", "f6c924", "f20000", "2a8448"]
const PICKABLE: Array[String] = ["none", "antenna", "bow", "cap", "tuft", "party"]
const PlayerLook := preload("res://scripts/player_look.gd")


func test_the_eight_colors_in_car_order() -> void:
	var found: Array[String] = []
	for color in Colors.all():
		found.append(color.to_html(false))
	eq(found, HEX, "colors")


func test_a_player_can_pick_six_different_hats() -> void:
	eq(Parts.PICKABLE_HATS, PICKABLE, "pickable hats")


func test_the_sign_for_being_in_the_lead_is_a_crown() -> void:
	eq(Parts.LEADER_SIGN, "crown", "sign")


func test_each_color_s_animal_stands_in_with_the_color_s_old_hat() -> void:
	# The first six take the six drawings in turn; the seventh and eighth wear the cap and the bow again.
	eq(PlayerLook.STAND_IN_HATS, ["ears", "antenna", "bow", "cap", "tuft", "party", "cap", "bow"] as Array[String],
		"stand-in hats")


func test_the_cap_worn_to_the_side_has_its_own_name() -> void:
	eq(Parts.CAP_SIDE, "cap_side", "cap to the side")


func test_the_driver_and_the_wheels_sit_where_they_did() -> void:
	eq(Parts.DRIVER_AT, Vector3(0, 1.05, 0.25), "driver")
	eq(Parts.WHEEL_RADIUS, 0.55, "wheel radius")
	# Front left, front right, back left, back right: the car faces -Z.
	eq(Parts.WHEEL_AT, [Vector3(-0.97, 0.55, -1.25), Vector3(0.97, 0.55, -1.25), Vector3(-0.97, 0.55, 1.25),
		Vector3(0.97, 0.55, 1.25)] as Array[Vector3], "wheels")


## A player must be able to pick again the hat a color started them with; the ears are the bear's own.
func test_every_default_hat_can_be_picked() -> void:
	for color in 8:
		var hat := PlayerLook.of_color(color).hat
		check(PICKABLE.has(hat), "color %d starts with %s" % [color, hat])
		var drawn := PlayerLook.STAND_IN_HATS[color]
		check(drawn == "ears" or PICKABLE.has(drawn), "color %d is drawn with %s" % [color, drawn])
