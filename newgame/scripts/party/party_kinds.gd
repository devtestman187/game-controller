## What the party knows of each kind of game, one row each, so that no rule of the party asks which kind it is. A
## further kind is one row here, its number in party_result.gd and its word in join/message.gd.
extends RefCounted

const Result := preload("res://scripts/party/party_result.gd")
const Limits := preload("res://scripts/limits.gd")

## Two boards need a big screen: below this the smallest piece is too small to see from a sofa (the plan).
const SHAPE_LEAST_SCREEN := Vector2i(1280, 720)


class Kind:
	## Its Result.Game number, which the save holds.
	var id: int
	## The approved name.
	var title: String
	## The prize word of a floor whose result names none; "" is the Rally's plain floor.
	var prize := ""
	var fewest := 1
	var most := Limits.SEATS
	var teams := false
	## A result with places: it gives a cup, not statues, and fits as the last game.
	var places := false
	var phones := false
	## With phones, the least big screen in px; a phone as the big screen never has it. Zero asks for none.
	var least_screen := Vector2i.ZERO
	## The word of More's "Games" that picks this kind alone (party_setup_file.gd).
	var choice := ""
	## Pieces already in place for a side of one.
	var head_start := 0
	## The path of the party_game.gd script the host runs; "" for a game only a page plays, which hands in its result.
	## A host with such a page names the kind as page-played (party_games.gd); any other passes the game over.
	## A path, so that a game loads only with a host.
	var game := ""


static var table: Array[Kind] = [_rally(), _shape_race()]


## Null for a number no kind has.
static func row(id: int) -> Kind:
	for kind in table:
		if kind.id == id:
			return kind
	return null


## The ids a host can offer, in the table's order.
static func offered(with_phones: bool) -> Array[int]:
	var ids: Array[int] = []
	for kind in table:
		if kind.phones or not with_phones:
			ids.append(kind.id)
	return ids


## Of these, the ids a big screen of this size can run with phones; `phone`: the big screen is a phone.
static func on_screen(ids: Array[int], px: Vector2i, phone: bool) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		var least := row(id).least_screen
		if least == Vector2i.ZERO or (not phone and px.x >= least.x and px.y >= least.y):
			out.append(id)
	return out


## The ids More's "Games" picks: the kind of this word, or none, which stands for all.
static func chosen(word: String) -> Array[int]:
	var out: Array[int] = []
	for kind in table:
		if kind.choice == word:
			out.append(kind.id)
	return out


static func fits(id: int, players: int) -> bool:
	var kind := row(id)
	return kind != null and players >= kind.fewest and players <= kind.most


static func has_places(id: int) -> bool:
	var kind := row(id)
	return kind != null and kind.places


## What the floors and statues of this result are called; "" for the plain floor.
static func prize_word(result: Result) -> String:
	var kind := row(result.kind)
	if kind == null:
		return result.puzzle
	# The Rally's floor stays plain whatever a result carries.
	return result.puzzle if result.puzzle != "" and kind.prize != "" else kind.prize


static func _rally() -> Kind:
	var kind := Kind.new()
	kind.id = Result.Game.RALLY
	kind.title = "Rally"
	kind.places = true
	kind.phones = true
	kind.choice = "rally"
	kind.game = "res://scripts/party/party_rally_game.gd"
	return kind


static func _shape_race() -> Kind:
	var kind := Kind.new()
	kind.id = Result.Game.SHAPE_RACE
	kind.title = "Shape Race"
	# Its results name their puzzle; a floor without one would pass for a Rally's.
	kind.prize = "present"
	kind.teams = true
	kind.phones = true
	kind.least_screen = SHAPE_LEAST_SCREEN
	kind.choice = "shape"
	kind.game = "res://scripts/party/party_shape_game.gd"
	return kind
