## One join message as typed data. Only the fields of its type mean anything; the codec decides which those are.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const JOIN := "join"
const WELCOME := "welcome"
const REFUSED := "refused"
const INPUT := "input"
const STATE := "state"
const PING := "ping"
const RACE := "race"
## The party: a phone says its name and asks for something; the host tells where the party is, and says goodbye.
const HELLO := "hello"
const ASK := "ask"
const PARTY := "party"
const BYE := "bye"
## The town: a phone says the color and hat it wishes, the host answers with what it got and who holds which color,
## and tells what a player has won.
const LOOK := "look"
const LOOKS := "looks"
const LOT := "lot"
## A hand, for a phone that has one in a Shape Race: the host says it when it changed.
const HAND := "hand"
## Play stats, from a phone only: whether its player shares, and with a yes what it counted, in pieces.
const SHARE := "share"
const TALLY := "tally"
## A hand's side, and how heavy the piece it holds is.
const SIDE_LEFT := 0
const SIDE_RIGHT := 1
const HEAVY_LIGHT := 0
const HEAVY_MIDDLE := 1
const HEAVY_HEAVY := 2
## One character of "picks" stands for one color: what its player picked, "0" to "3", or this.
const PICK_NONE := "-"
const NO_PICKS := "--------"
const NO_COLOR := -1
## One character of "heads" stands for one color: the holder's hat as its place in the pickable hats, or this.
const HEAD_FREE := "-"
const NO_HEADS := "--------"
## The three kinds of reward; the game follows from the kind. "won" joins them with WON_MARK, oldest first, and a
## statue is followed by PUZZLE_MARK and its puzzle id. "floors" is every entry's text (party_entry.gd) joined with
## WON_MARK too, oldest first.
const REWARD_CUP := "cup"
const REWARD_CAR := "car"
const REWARD_STATUE := "statue"
const WON_MARK := ","
const PUZZLE_MARK := ":"
## In an entry's text: DOUBLE_MARK ends one that counted double (it follows the stars' digit, so no puzzle's id can end
## in it), and NO_PUZZLE stands where the puzzle would, for a Rally.
const DOUBLE_MARK := "x"
const NO_PUZZLE := "-"

## What a phone can ask for. It is only a request: who asks comes from the connection. In the order of
## party_asks.gd's What, and PARTY_PHASES and KINDS in that of party.gd's Phase and party_result.gd's Game
## (test_party_words.gd).
const WHAT_READY := "ready"
const WHAT_UNREADY := "unready"
const WHAT_START := "start"
const WHAT_NEXT := "next"
const WHAT_PAUSE := "pause"
const WHAT_GO_ON := "go_on"
const WHAT_SKIP := "skip"
const WHAT_END := "end"
const WHAT_AGAIN := "again"
const WHAT_FRESH := "fresh"
## With the side's number.
const WHAT_PICK := "pick_%d"
const WHATS: Array[String] = [WHAT_READY, WHAT_UNREADY, WHAT_START, WHAT_NEXT, WHAT_PAUSE, WHAT_GO_ON, WHAT_SKIP,
	WHAT_END, WHAT_AGAIN, WHAT_FRESH, WHAT_PICK % 0, WHAT_PICK % 1, WHAT_PICK % 2, WHAT_PICK % 3]
const PARTY_LOBBY := "lobby"
const PARTY_CARD := "card"
const PARTY_GAME := "game"
const PARTY_RESULTS := "results"
const PARTY_BOARD := "board"
const PARTY_END := "end"
const PARTY_REWARD := "reward"
const PARTY_GOAL := "goal"
const PARTY_TEAMS := "teams"
const PARTY_PHASES: Array[String] = [PARTY_LOBBY, PARTY_CARD, PARTY_GAME, PARTY_RESULTS, PARTY_BOARD, PARTY_END,
	PARTY_REWARD, PARTY_GOAL, PARTY_TEAMS]
## The phases whose game the leader may skip, as party_asks.gd has the rule.
const SKIP_PHASES: Array[String] = [PARTY_TEAMS, PARTY_CARD, PARTY_GAME]
## The next or present game's kind; empty when there is none.
const KIND_RALLY := "rally"
const KIND_SHAPE := "shape"
const KINDS: Array[String] = ["", KIND_RALLY, KIND_SHAPE]
## Why a host says goodbye on purpose, so a phone does not take it for a lost link.
const BYE_ENDED := "ended"
const BYE_CLOSING := "closing"
const BYE_REASONS: Array[String] = [BYE_ENDED, BYE_CLOSING]

## The race phases a host can show a phone: waiting for the next race, the countdown, the race, the places.
const PHASE_WAIT := "wait"
const PHASE_COUNT := "count"
const PHASE_RACE := "race"
const PHASE_DONE := "done"
const PHASES: Array[String] = [PHASE_WAIT, PHASE_COUNT, PHASE_RACE, PHASE_DONE]

## Why a host turns a player away.
const WRONG_CODE := "wrong_code"
const TOO_MANY_ATTEMPTS := "too_many_attempts"
const WRONG_VERSION := "wrong_version"
const FULL := "full"
const UNKNOWN_SECRET := "unknown_secret"
const BAD_MESSAGE := "bad_message"
## This device typed too many wrong codes: its codes are not looked at for a while.
const WAIT := "wait"
## A party is on: the phone gets in when a lobby opens.
const PARTY_ON := "party_on"
const REASONS: Array[String] = [WRONG_CODE, TOO_MANY_ATTEMPTS, WRONG_VERSION, FULL, UNKNOWN_SECRET, BAD_MESSAGE, WAIT,
	PARTY_ON]

var type := ""
## A join carries one of these two: the host's code the first time, the seat's secret to come back.
var code := ""
var secret := ""
var seat := 0
var reason := ""
## Counts a player's inputs, or a host's states, from 1.
var seq := 0
## The last input the host applied; 0 before the first.
var ack := 0
## How many inputs the host has got on this connection.
var got := 0
var x := 0.0
var y := 0.0
## One bit a button.
var buttons := 0
var id := 0
## False asks for an answer, true is the answer.
var reply := false
## A race message: the phase, this phone's place of how many, its lap of how many laps, its bolts, its seat color.
var phase := ""
var place := 0
var of := 0
var lap := 0
var laps := 0
var bolts := 0
var color := 0
## A hello's name, and a party's who (empty for nobody), in the wire form of scripts/party/party_names.gd.
var name := ""
var who := ""
## An ask: what, and the party's turn it was made in. A turn only goes up, and by 1000 on a restored save.
var what := ""
var turn := 0
## A party message. It also uses turn, phase (PARTY_PHASES), place (0 for none yet) and who.
var paused := false
## Whether this phone's player leads.
var lead := false
## In the lobby only, else false: whether this player said ready, and whether their Start would be taken now.
var ready := false
var can_start := false
## The big screen's "Colorblind mode": which of player_colors.gd's sets everyone in the party sees.
var colors := 0
## The game number of how many games; 0 before the first.
var game := 0
var games := 0
var kind := ""
## This player's points, and those of them gained in the last game.
var points := 0
var gain := 0
## A party message: the color of the player `who` names ("who color"), NO_COLOR for nobody. With the looks' heads it
## gives their toy. Its name and the next are short so that the longest message stays in 256 bytes.
var wc := NO_COLOR
## The seat of the player `who` names ("who seat"), 0 for nobody: a phone tells itself from the others by it, as two can
## hold one name.
var ws := 0
## A look and a looks carry a color, a hat (one of the pickable hats), an animal and a face; a looks also says every
## color's holder.
var hat := ""
var heads := ""
var animal := ""
var face := ""
var animals := ""
var faces := ""
## A looks also says what each color's player picked (Message.NO_PICKS while nobody has).
var picks := ""
## A hand also uses phase (PHASES). Whether it holds a piece, its side, and the held piece's color (0xRRGGBB) and
## weight, which mean something only while it holds one.
var holding := false
var side := SIDE_LEFT
var rgb := 0
var heavy := HEAVY_LIGHT
## A lot: how many rewards this player has, the newest few of them, and every floor of their house.
var count := 0
var won := ""
var floors := ""
## Which group of stars the phone's own floor falls in on the big screen, 0 the first; 0 without a moment.
var group := 0
## A share says yes or no. A tally has its number `n` (so that a double counts once), which part of the counts it is,
## the game's kind (KIND_*, "" for a part that belongs to no game) and that part's entries (stats_checks.gd).
var yes := false
var n := 0
var part := ""
var mode := ""
var data: Dictionary = {}


## The Result.Game of a party message's kind; -1 for none.
static func game_of(party_kind: String) -> int:
	return KINDS.find(party_kind) - 1


static func _of(of_type: String) -> Message:
	var message := Message.new()
	message.type = of_type
	return message


static func join_with_code(host_code: String) -> Message:
	var message := _of(JOIN)
	message.code = host_code
	return message


static func join_with_secret(seat_secret: String) -> Message:
	var message := _of(JOIN)
	message.secret = seat_secret
	return message


static func welcome(given_seat: int, seat_secret: String) -> Message:
	var message := _of(WELCOME)
	message.seat = given_seat
	message.secret = seat_secret
	return message


static func refused(why: String) -> Message:
	var message := _of(REFUSED)
	message.reason = why
	return message


static func input(number: int, axis_x: float, axis_y: float, pressed: int) -> Message:
	var message := _of(INPUT)
	message.seq = number
	message.x = axis_x
	message.y = axis_y
	message.buttons = pressed
	return message


static func state(number: int, applied: int, counted := 0) -> Message:
	var message := _of(STATE)
	message.seq = number
	message.ack = applied
	message.got = counted
	return message


static func ping(ping_id: int, is_reply: bool) -> Message:
	var message := _of(PING)
	message.id = ping_id
	message.reply = is_reply
	return message


static func hello(wire_name: String) -> Message:
	var message := _of(HELLO)
	message.name = wire_name
	return message


static func ask(request: String, in_turn: int) -> Message:
	var message := _of(ASK)
	message.what = request
	message.turn = in_turn
	return message


## The host fills in the fields, as it does for a race message.
static func party() -> Message:
	return _of(PARTY)


static func look(wished: PlayerLook) -> Message:
	var message := _of(LOOK)
	message._take(wished)
	return message


func _take(toy: PlayerLook) -> void:
	color = toy.color
	hat = toy.hat
	animal = toy.animal
	face = toy.face


## The look a look or looks message carries.
func own_look() -> PlayerLook:
	return PlayerLook.new(color, hat, animal, face)


## `all_heads`, `all_animals` and `all_faces` say for each color its holder's hat, animal and face as their places in
## the lists, or HEAD_FREE.
static func looks(own: PlayerLook, all_heads: String, all_picks := NO_PICKS, all_animals := NO_HEADS,
		all_faces := NO_HEADS) -> Message:
	var message := _of(LOOKS)
	message._take(own)
	message.heads = all_heads
	message.picks = all_picks
	message.animals = all_animals
	message.faces = all_faces
	return message


## The host fills in the fields, as it does for a race message.
static func hand() -> Message:
	return _of(HAND)


## Whether another hand message would tell a phone the same. It builds nothing, since it is asked in every picture.
func same_hand(other: Message) -> bool:
	return phase == other.phase and holding == other.holding and side == other.side and rgb == other.rgb \
			and heavy == other.heavy

static func lot(how_many: int, newest: String, all_floors := "", star_group := 0) -> Message:
	var message := _of(LOT)
	message.count = how_many
	message.won = newest
	message.floors = all_floors
	message.group = star_group
	return message


static func share(says_yes: bool) -> Message:
	var message := _of(SHARE)
	message.yes = says_yes
	return message


static func tally(number: int, of_part: String, game_kind: String, entries: Dictionary) -> Message:
	var message := _of(TALLY)
	message.n = number
	message.part = of_part
	message.mode = game_kind
	message.data = entries
	return message


static func bye(why: String) -> Message:
	var message := _of(BYE)
	message.reason = why
	return message
