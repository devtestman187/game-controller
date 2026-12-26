## What happens on the title's street when: nothing but the time and the turn go in. First the show of the app's start
## (the name, the race past the towers, the prize that flies in as a new floor, the cheer), then a calm street with one
## small thing every CALM_EVERY_S. The strong things come one after the other, never two at once.
extends RefCounted

const TitleActs := preload("res://scripts/title/title_acts.gd")
const TitleName := preload("res://scripts/title/title_name.gd")
const TitleCars := preload("res://scripts/title/title_cars.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")

const SHOW_S := 8.5
## The pack sets off when the name is whole, and the prize when the pack is gone.
const CARS_AT_S := TitleName.JOINED_S
const FLY_AT_S := CARS_AT_S + TitleCars.LASTS_S
const LANDS_S := FLY_AT_S + 1.1
## The roof lifts and is up this long before the prize is in.
const RISE_S := Vector2(0.75, 0.25)
## The arms go up this fast and are down again when the show ends.
const ARMS_S := 0.35
## The wave while the pack passes: from and to, seconds after it set off.
const SHOW_WAVE := Vector2(0.2, 3.0)
const WAVE_EASE_S := 0.4
const CALM_EVERY_S := 12.0
const CALM_WAVE_S := 2.5
## The prizes by turn; the first one of all is the dragon.
const PRIZES: Array[String] = ["dragon", "robot", "windmill", "rocket", "dinosaur", "train", "boat", "castle",
	"butterfly", "lighthouse", "tower"]
## The floors of the towers when the winner is the third one (purple); the pattern turns with the winner.
const FLOORS_BEFORE: Array[int] = [2, 2, 2, 3]
const FIRST_WINNER := 2
const TOWERS := 4
const NEW_STARS := 2

## Seconds since the pack set off; -1 while there is none.
var cars_s := -1.0
## How far the waving toy's arm is up, 0 to 1.
var wave := 0.0
## The prize's way to its tower, 0 to 1; -1 while none flies.
var fly := -1.0
## How far the winner's roof is up for the new floor, 0 to 1, and whether the floor is in.
var rise := 0.0
var landed := false
## The winner's arms, 0 to 1, and seconds since the cheer began; -1 while there is none.
var cheer := 0.0
var cheer_s := -1.0
## Nothing but breathing and looking around.
var calm := false


static func at(time_s: float) -> TitleActs:
	var out := TitleActs.new()
	out.landed = time_s >= LANDS_S
	out.rise = smoothstep(LANDS_S - RISE_S.x, LANDS_S - RISE_S.y, time_s)
	if time_s < SHOW_S:
		out._show(time_s)
	else:
		out._calm(time_s - SHOW_S)
	return out


static func winner(turn: int) -> int:
	return posmod(FIRST_WINNER + turn, TOWERS)


## The toy that waves: the first tower's, but never the one that wins this time.
static func waver(turn: int) -> int:
	return 1 if winner(turn) == 0 else 0


static func prize(turn: int) -> String:
	return PRIZES[posmod(turn, PRIZES.size())]


## The towers' colors and hats from left to right. The waving toy is the own one; a tower that had its color takes the
## color that is left free.
static func looks(turn: int, own: PlayerLook) -> Array[PlayerLook]:
	var out: Array[PlayerLook] = []
	for i in TOWERS:
		out.append(PlayerLook.of_color(i))
	if own == null:
		return out
	var me := waver(turn)
	for i in TOWERS:
		if i != me and out[i].color == own.color:
			out[i] = PlayerLook.of_color(out[me].color)
	out[me] = PlayerLook.new(own.color, own.hat)
	return out


## Each tower's floors (Array[HouseFloor]), oldest first; the winner's last one is the floor that comes.
static func floors(turn: int) -> Array[Array]:
	var rest := PRIZES.duplicate()
	rest.erase(prize(turn))
	var next := posmod(turn, rest.size())
	var out: Array[Array] = []
	for i in TOWERS:
		var own: Array[HouseFloor] = []
		var count := FLOORS_BEFORE[posmod(i - winner(turn) + FIRST_WINNER, TOWERS)]
		for level in count:
			own.append(HouseFloor.of(rest[next % rest.size()], 1 + (i + level) % 2))
			next += 1
		if i == winner(turn):
			own.append(HouseFloor.of(prize(turn), NEW_STARS, true))
		out.append(own)
	return out


func _show(t: float) -> void:
	var race := t - CARS_AT_S
	if race >= 0.0 and race < TitleCars.LASTS_S:
		cars_s = race
	wave = _bump(race, SHOW_WAVE)
	if t > FLY_AT_S and t < LANDS_S:
		fly = (t - FLY_AT_S) / (LANDS_S - FLY_AT_S)
	var age := t - LANDS_S - 0.1
	if age >= 0.0:
		cheer_s = age
		cheer = smoothstep(0.0, ARMS_S, age) * (1.0 - smoothstep(SHOW_S - ARMS_S, SHOW_S, t))


func _calm(since: float) -> void:
	var beat := int(since / CALM_EVERY_S)
	var into := since - beat * CALM_EVERY_S
	if beat % 2 == 1 and into < TitleCars.LASTS_S:
		cars_s = into
	elif beat > 0 and beat % 2 == 0 and into < CALM_WAVE_S:
		wave = _bump(into, Vector2(0.0, CALM_WAVE_S))
	calm = cars_s < 0.0 and wave == 0.0


# Up at span.x, down again by span.y, each over WAVE_EASE_S.
static func _bump(t: float, span: Vector2) -> float:
	return smoothstep(span.x, span.x + WAVE_EASE_S, t) * (1.0 - smoothstep(span.y - WAVE_EASE_S, span.y, t))
