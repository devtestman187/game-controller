## The hats of a toy car's driver, and where the driver and the wheels sit on the car.
extends RefCounted

## The hats a player can pick, all different. A hat is changed here and nowhere else.
const PICKABLE_HATS: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "crown"]
## The sign for being in the lead: its own name, so that a change to the pickable hats never changes it.
const LEADER_SIGN := "crown"
## The hat each color starts with, by car number; the last two colors wear the cap and the bow again.
const DEFAULT_HAT_BY_COLOR: Array[String] = [PICKABLE_HATS[0], PICKABLE_HATS[1], PICKABLE_HATS[2],
	PICKABLE_HATS[3], PICKABLE_HATS[4], PICKABLE_HATS[5], PICKABLE_HATS[3], PICKABLE_HATS[2]]
## The cap with its peak to the side, for a camera that looks down on the face.
const CAP_SIDE := "cap_side"
## The bow over one ear, for a head with the leader's crown on it.
const BOW_SIDE := "bow_side"
const WHEEL_RADIUS := 0.55
const WHEEL_AT: Array[Vector3] = [Vector3(-0.97, 0.55, -1.25), Vector3(0.97, 0.55, -1.25),
	Vector3(-0.97, 0.55, 1.25), Vector3(0.97, 0.55, 1.25)]
const DRIVER_AT := Vector3(0, 1.05, 0.25)


## The hat as it is worn under the leader's crown, which nothing may stick out from over the face: the bow goes over
## one ear; the cap, whose dome covers the forehead and cuts through the crown, and the small crown come off. Every
## other hat stays: ears, antenna and tuft keep back from the face, and a pointed hat goes up inside the crown.
static func under_crown(hat: String) -> String:
	match hat:
		"bow":
			return BOW_SIDE
		"cap", CAP_SIDE, "crown":
			return ""
		_:
			return hat
