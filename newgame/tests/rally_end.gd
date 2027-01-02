## Ends a party's Rally by its own rules in a given order, for tests of what comes after a race: one car after the other
## is set just before its last line and drives over it. The laps, the ticks, the last call, the race being over and the
## result are all the rules' own; only the race's times are those of no real race. test_party_rally_end.gd holds such a
## race against a driven one.
extends RefCounted

const HostRace := preload("res://scripts/join/host_race.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const Player := preload("res://scripts/party/party_player.gd")

## Less than the slowest car drives in one picture of 100 ms.
const BEFORE_LINE_TILES := 0.05
## 6 s of pictures: past the 3-2-1 at the start and the one after a pause.
const MOST_PICTURES := 60


## `places` reads as a result's: the players' numbers from first to last, 0 for the next computer car. `picture` lets
## 100 ms pass for the whole host. False when the race is not over after it, or in another order.
static func in_order(race: HostRace, places: Array[int], picture: Callable) -> bool:
	var session := race.session
	for i in MOST_PICTURES:
		if session.countdown_left_s() <= 0.0:
			break
		await picture.call()
	var order := _cars(race, places)
	for id in order:
		for i in MOST_PICTURES:
			if (session.sim.cars[id] as RallyCar).finished:
				break
			# Anew each time: the cars behind it may have pushed it back.
			_before_the_line(session.sim, id)
			await picture.call()
	return session.race_over() and session.places() == order


static func _cars(race: HostRace, places: Array[int]) -> Array[String]:
	var computers: Array[String] = []
	computers.assign(race.session.drivers.keys())
	var out: Array[String] = []
	for number in places:
		out.append(computers.pop_front() if number == Player.COMPUTER else race.car_of(number))
	return out


static func _before_the_line(sim: RallySim, id: String) -> void:
	var car := sim.cars[id]
	var track := sim.track
	var at := track.point_at(-BEFORE_LINE_TILES)
	var along := track.tangent_at(-BEFORE_LINE_TILES)
	car.land()
	car.x = at.x
	car.y = at.y
	car.heading = atan2(along.y, along.x)
	# Written here: the rules get a car this far only by the thousands of steps that are saved.
	car.lap.is_tracked = true
	car.lap.tracked = sim.settings.laps * track.length() - BEFORE_LINE_TILES
