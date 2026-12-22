## The words the race's flat screens show (placeholders).
extends RefCounted

const PLACES: Array[String] = ["1st", "2nd", "3rd", "4th"]
## The computer cars go by their color; see race_cars.gd COLOR_OF_CAR.
const NAMES: Dictionary[String, String] = {"you": "You", "cpu1": "Orange", "cpu2": "Purple", "cpu3": "Teal"}


## place: from 1 to the number of cars.
static func ordinal(place: int) -> String:
	return PLACES[place - 1]
