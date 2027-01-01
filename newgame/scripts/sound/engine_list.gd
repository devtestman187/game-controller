## The racers' engines: which animal has which, each one's revs at every step, and the sums that place a speed among
## its six loops. The numbers are those of the sound trial the owner heard.
extends RefCounted

const FOLDER := "res://assets/sounds"

const TYPE_OF: Dictionary[String, String] = {
	"bear": "truck", "cat": "electric", "bunny": "f1", "dog": "car", "frog": "boat", "elephant": "tractor",
	"lion": "moto", "dino": "jet",
}
## An animal this list does not know has this one.
const ANY_TYPE := "car"
## Where the six loops stand: 0 standing, 1 cruising, 2 boosting.
const STEPS: Array[float] = [0.0, 1.0 / 3.0, 2.0 / 3.0, 1.0, 1.5, 2.0]
## Each engine's revs at its six steps, 1 at cruising.
const REVS: Dictionary[String, Array] = {
	"truck": [0.55, 0.6713, 0.8193, 1.0, 1.1832, 1.4],
	"electric": [0.3, 0.4481, 0.6694, 1.0, 1.3038, 1.7],
	"f1": [0.5, 0.63, 0.7937, 1.0, 1.1832, 1.4],
	"car": [0.36, 0.5061, 0.7114, 1.0, 1.245, 1.55],
	"boat": [0.5, 0.63, 0.7937, 1.0, 1.2042, 1.45],
	"tractor": [0.55, 0.6713, 0.8193, 1.0, 1.2247, 1.5],
	"moto": [0.42, 0.5608, 0.7489, 1.0, 1.2247, 1.5],
	"jet": [0.72, 0.8033, 0.8963, 1.0, 1.118, 1.25],
}
## The first, second, third and fourth of one animal in a race, by seat: the same engine is then told apart.
const SEAT_PITCH: Array[float] = [1.0, 1.06, 0.94, 1.12]
## Above its cruise speed a car climbs the steps twice as fast: half again as fast is all boost.
const BOOST_STRETCH := 2.0
const PLACE_MOST := 2.0
## How long a change of speed takes to be heard, and an engine to go.
const EASE_S := 0.12
const FADE_S := 0.4
## Loops that may start in one picture, over all cars; the rest start in the next.
const STARTS_A_PICTURE := 2


static func type_of(animal: String) -> String:
	return TYPE_OF.get(animal, ANY_TYPE)


static func paths(type: String) -> Array[String]:
	var out: Array[String] = []
	for number in range(1, STEPS.size() + 1):
		out.append(FOLDER.path_join("engine-%s-%d.ogg" % [type, number]))
	return out


## `share` is a car's speed over its cruise speed.
static func place_of(share: float) -> float:
	var place := share if share <= 1.0 else 1.0 + BOOST_STRETCH * (share - 1.0)
	return clampf(place, 0.0, PLACE_MOST)


## The lower of the two steps a place lies between.
static func step_of(place: float) -> int:
	var step := 0
	while step < STEPS.size() - 2 and place >= STEPS[step + 1]:
		step += 1
	return step


## How far from step `step` towards the next a place lies, 0 to 1.
static func part_of(place: float, step: int) -> float:
	return clampf((place - STEPS[step]) / (STEPS[step + 1] - STEPS[step]), 0.0, 1.0)


## The revs at that spot, on a log scale between the two steps; `revs` are a type's, by step.
static func revs_at(revs: Array[float], step: int, part: float) -> float:
	var low := revs[step]
	return low * pow(revs[step + 1] / low, part)
