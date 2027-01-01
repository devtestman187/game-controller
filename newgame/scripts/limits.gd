## The game's limits, one home each. Every other script reads a limit from here instead of writing the number again.
## Imports nothing: the lowest level, so any script may use it.
extends RefCounted

## Seats at a party: eight phones or players, numbered 1 to 8.
const SEATS := 8
## Cars in a race: the Rally has four cars, the colors 0 to 3.
const RACE_CARS := 4
## Player colors, the colors 0 to 7: one for each seat.
const PLAYER_COLORS := 8
## Players of a party today: the plan's "four for now", one more is a later step.
const PARTY_PLAYERS := 4
## Games of the longest party.
const MOST_GAMES := 7
## How long a lobby keeps the place of a player who is gone: a short Wi-Fi drop must not swap players, and a player who
## walked off must not hold up the party. The link's seat and the party's player go by the same time.
const LOBBY_KEPT_MS := 30000
## A connection that sends nothing for longer than this is gone, on both of its ends; each answers the other's pings.
const SILENCE_MS := 4000
## The least height a finger can hit, in px.
const MIN_TOUCH_PX := 48.0
## The rules' step: one picture at 60 pictures a second, in seconds. The rules run at this step whatever the screen's rate.
const STEP_S := 1.0 / 60.0
