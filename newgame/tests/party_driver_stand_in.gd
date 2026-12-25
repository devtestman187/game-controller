## The stand-in game's result for the party driver: whoever crossed the line first, the rest by chance; away unless
## here at the finish. The seeded generator is passed in, and it is drawn from in the order the runs have always used.
extends RefCounted

const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")


static func make(players: Array[Player], crossed: Array[int], kind: int, rng: RandomNumberGenerator) -> Result:
	var result := Result.new()
	var numbers: Array[int] = []
	for player in players:
		numbers.append(player.number)
		if not player.here and not crossed.has(player.number):
			result.away.append(player.number)
	var rest := numbers.filter(func(n: int) -> bool: return not crossed.has(n))
	if numbers.size() == 1:
		for i in 3:
			rest.append(Player.COMPUTER)
	for i in range(rest.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: int = rest[i]
		rest[i] = rest[j]
		rest[j] = held
	result.kind = kind as Result.Game
	result.finished = rng.randi_range(0, 1) == 0
	# A Shape Race always says which puzzle it was; a statue is saved with its id.
	result.puzzle = "house" if result.kind == Result.Game.SHAPE_RACE else ""
	if result.kind == Result.Game.RALLY:
		result.places.assign(crossed + rest)
	elif numbers.size() == 1:
		result.places = numbers
	else:
		make_teams(result, numbers, rng)
	return result


static func make_teams(result: Result, numbers: Array[int], rng: RandomNumberGenerator) -> void:
	if rng.randi_range(0, 2) == 0:
		result.teams = Result.Teams.TOGETHER
		result.sides.append(PackedInt32Array(numbers))
		return
	result.teams = Result.Teams.SIDES
	result.sides.append(PackedInt32Array(numbers.slice(0, numbers.size() / 2)))
	result.sides.append(PackedInt32Array(numbers.slice(numbers.size() / 2)))
	result.winner = rng.randi_range(Result.DRAW, 1)
