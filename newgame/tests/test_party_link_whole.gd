## Whole parties over the real link: to the champion with 4 phones, and with 1, 2 and 3. The points are worked out here
## from the order of each race and the plan's table.
extends "res://tests/party_link_case.gd"

## Points for the places of a Rally (plan, "Points"); the last game counts double.
const TABLE: Array[int] = [3, 2, 1, 1]
const GAMES := 3


## What game number `game` of GAMES gives each player of this finishing order.
func _gains_of(order: Array[int], game: int) -> Dictionary[int, int]:
	var gains: Dictionary[int, int] = {}
	for place in order.size():
		if order[place] != 0:
			gains[order[place]] = TABLE[place] * (2 if game == GAMES else 1)
	return gains


## The name of the one with the most points, or "" when several share them.
func _champion_name(totals: Dictionary[int, int], names: Array[String]) -> String:
	var best := 0
	for number: int in totals:
		best = maxi(best, totals[number])
	var winners := totals.keys().filter(func(number: int) -> bool: return totals[number] == best)
	var first: int = winners[0]
	return names[first - 1] if winners.size() == 1 else ""


func test_a_party_of_three_games_with_four_phones_reaches_the_champion() -> void:
	var names: Array[String] = ["Ada", "Ben", "Cleo", "Dot"]
	open_party_of(names)
	check(hosting.party.set_length(GAMES), "3 games")
	start_by_phones()
	var totals: Dictionary[int, int] = {1: 0, 2: 0, 3: 0, 4: 0}
	for game in range(1, GAMES + 1):
		check(pictures_to(Party.Phase.RESULTS), "game %d over" % game)
		settle()
		var order := places_by_number()
		eq(order.size(), 4, "four cars, no computer")
		var gains := _gains_of(order, game)
		for i in phones.size():
			var number := i + 1
			totals[number] += gains.get(number, 0)
			var news := phones[i].party()
			eq([news.game, news.place, news.gain, news.points],
				[game, order.find(number) + 1, gains.get(number, 0), totals[number]], "phone %d told" % number)
			eq(news.who, Names.to_wire(names[order[0] - 1]), "the winner's name")
		tap(phones[0], "next")
		watch_moment()
		if game < GAMES:
			eq(phones[0].party().phase, "board", "the row between games")
			tap(phones[0], "next")
	eq(hosting.party.phase, Party.Phase.END, "the end")
	var champion := _champion_name(totals, names)
	for i in phones.size():
		var news := phones[i].party()
		eq([news.phase, news.points], ["end", totals[i + 1]], "phone %d at the end" % (i + 1))
		eq(news.who, "" if champion == "" else Names.to_wire(champion), "the champion")


func test_one_phone_races_three_computer_cars_and_wins_points_by_its_place() -> void:
	_party_of(1, 4)


func test_two_phones_race_each_other_alone() -> void:
	_party_of(2, 2)


func test_three_phones_race_each_other_alone() -> void:
	_party_of(3, 3)


# One game raced, the other two skipped: the champion is the one of that game.
func _party_of(count: int, cars: int) -> void:
	var names: Array[String] = ["Ada", "Ben", "Cleo"]
	names.resize(count)
	open_party_of(names)
	check(hosting.party.set_length(GAMES), "3 games")
	start_by_phones()
	check(pictures_to(Party.Phase.RESULTS), "raced")
	settle()
	var order := places_by_number()
	eq(order.size(), cars, "cars")
	eq(order.filter(func(number: int) -> bool: return number == 0).size(), cars - count, "computer cars")
	var gains := _gains_of(order, 1)
	for i in count:
		eq(phones[i].party().points, gains.get(i + 1, 0), "phone %d" % (i + 1))
	tap(phones[0], "next")
	watch_moment()
	for game in GAMES - 1:
		tap(phones[0], "next")
		tap(phones[0], "skip")
	eq(hosting.party.phase, Party.Phase.END, "the end")
	var champion := _champion_name(gains, names)
	eq(phones[0].party().who, "" if champion == "" else Names.to_wire(champion), "the champion")
