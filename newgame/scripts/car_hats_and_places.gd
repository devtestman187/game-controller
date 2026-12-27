## The hats of a toy car's driver, and where the driver and the wheels sit on the car.
extends RefCounted

## The hats a player can pick, all different. A hat is changed here and nowhere else.
const NO_HAT := "none"
const PICKABLE_HATS: Array[String] = [NO_HAT, "antenna", "bow", "cap", "tuft", "party"]
## The sign for being in the lead: its own name, so that a change to the pickable hats never changes it.
const LEADER_SIGN := "crown"
## What a toy with no hat wears until the animals are drawn, in PlayerLook.ANIMALS' order.
const STAND_IN_HATS: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "party", "cap", "bow"]
## The cap with its peak to the side, for a camera that looks down on the face.
const CAP_SIDE := "cap_side"
## The bow over one ear, for a head with the leader's crown on it.
const BOW_SIDE := "bow_side"
## The party hat in the middle of the head, under the leader's crown.
const PARTY_CENTERED := "party_centered"
const WHEEL_RADIUS := 0.55
const WHEEL_AT: Array[Vector3] = [Vector3(-0.97, 0.55, -1.25), Vector3(0.97, 0.55, -1.25),
	Vector3(-0.97, 0.55, 1.25), Vector3(0.97, 0.55, 1.25)]
const DRIVER_AT := Vector3(0, 1.05, 0.25)


## The hat as it is worn under the leader's crown, which nothing may stick out from over the face: the bow goes over
## one ear; the cap, whose dome covers the forehead and cuts through the crown, comes off; the party hat, which an
## animal's head wears toward the forehead, goes back to the middle, to go up inside the crown.
## Every other hat stays: antenna and tuft keep back from the face.
static func under_crown(hat: String) -> String:
	match hat:
		"bow":
			return BOW_SIDE
		"cap", CAP_SIDE:
			return ""
		"party":
			return PARTY_CENTERED
		_:
			return hat


## The hat as the race and every head wear it. Seen from above, a peak over the eyes reads as a cross brow: the cap
## is worn peak to the side.
static func worn(hat: String) -> String:
	return CAP_SIDE if hat == "cap" else hat
