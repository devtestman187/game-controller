# Godot feed

The feed is how a Dart host (the TV, or a hosting phone or tablet) drives a Godot renderer.

## Purpose and rules

- **Host only.** Joined phones never see it.
- **Loopback only.** The Dart host listens on `127.0.0.1` on a free port. Nothing on the LAN can reach it.
- **The Dart host stays the authority.** It decides what is on screen, when, and for how long. Godot draws what it is
  told and reports back.
- **Godot never sends flow commands.** Godot may say hello, say it is ready, report that a screen is shown, and report
  frame stats. It never asks for a screen, a vote, or a change of state. It may report a tap (`input`); Dart checks
  that against the rules of the same tap on the host screen and does nothing if it would not work there.

## Connection

The host starts a `FeedServer` and gets a port and a token. Each run has a new token: 32 lowercase hex characters from
a secure random source.

Godot connects to `ws://127.0.0.1:<port>/feed`.

### How the port and token reach Godot (Android)

The Flutter app calls the platform channel `thumbparty/godot_host`, method `launch`, with `{port: int, token: String}`
and, only for a measuring night, `look`: a list of Godot project look switches such as `--lightsper=2`.
`MainActivity` starts `HostGodotActivity` with a plain `startActivity` and the intent extras `port` (int) and `token`
(String). `HostGodotActivity.getCommandLine()` adds them as Godot user arguments, after the `--` separator that the
Godot Android library passes through to the engine:

```
--feed-port=<n> --feed-token=<32 hex characters>
```

`look` travels as the intent extra `look` (a string array) and `HostGodotActivity` appends each entry after the two
arguments above. The app picks them with `--dart-define=GODOT_LOOK=<name>` (empty, the default: none, today's
behavior): `night` is `--lightsper=2 --headlights=0`, `pools` is `--lamps=pools`, `off` is `--lights=none`, and `day`
adds none but sets the feed `init` look to `day`. With no choice the `init` look follows the night, day or night per
game as the 2D map does; a choice given always wins. These are the Godot project's own switches (its `look.gd`); they win
over the `init` values there. `tools/godot-tv-night.sh` passes the choice.

In GDScript, read them with `OS.get_cmdline_user_args()` and split each entry on the first `=`. Arguments before the
`--` belong to the engine; these two are only for the project. If either is missing, the project must not connect.
Other channel methods: `front` and `back` (activity swap with `FLAG_ACTIVITY_REORDER_TO_FRONT`) and `finish`. A
build without the Godot module answers `not available`. Not run on a device yet: the form follows the existing
`args` handling that the Step 0 probe proved.

Only one client may be connected at a time. The first frame from a client must be a `hello` with the token.

## Envelope and version

Every frame is a JSON text frame:

```json
{"v": 1, "t": "<type>", ...}
```

- `v` is the feed version. This is version **1**.
- `t` is the message type.
- Other fields depend on the type.

**Version rule:** a receiver ignores any frame whose `v` is not the version it speaks. It also ignores a frame whose `t`
is unknown, or whose fields are missing or of the wrong type. Nothing in these cases closes the connection. A change
that alters the meaning of a field, or removes one, raises `v`. Adding an optional field does not.

## Messages from the Dart host to Godot

| `t` | Fields | Meaning |
|---|---|---|
| `init` | `look`, `lightsPer`, `headlights`, `players`, `districts`?, `still`? | Sets up the table. It can come again in a night: whenever its content differs from the one last sent (a phone joined late, or the next game's board is the other time of day), it is sent before the next `home`; an unchanged one is never sent twice. `look` is `day` or `night`. `players` lists `{id, name, color, seat}`; `color` is an ARGB int. `districts` is `{roadId: name}` for the four corner districts, the names the 2D map paints on its pills (`cog-hill` is "Cog Hill", `candy-harbour` is "Candy Harbor", `lantern-ridge` is "Lantern Ridge", `pepper-park` is "Pepper Park"). `still` is `true` when the 2D map stands still now (no map life, the system asks for reduced motion, or Effects is off); Godot then stops its clouds, smoke, walkers, sparkles and sway. It is sent only when true: absent means moving, and `false` or any other type drops the frame. The phone recomputes it at each change of Effects and at each sync, so a change mid-night arrives in the next init, before the next `home`. |
| `home` | `seq`, `city`, `vote`?, `wait`?, `title`, `line`?, `startWords`?, `voteHere`?, `myPick`?, `lastGame`?, `lastRound`?, `standings`?, `me`?, `next`?, `structures`?, `bridge`? | The city picture and what is written with it. `city` is the map from the city state encoder, passed through as is. `vote` is `{options, counts, leftMs}`. `wait` is `{totalMs, leftMs}`. `title`, `line` and the fields after `myPick` are what the 2D map home says (see "What the 2D map home says"). `startWords`, `voteHere` and `myPick` are for a hosting phone or tablet only (see below). |
| `show` | `seq` | Shows the screen named by `seq`. Godot answers with `shown`. |
| `hide` | `seq` | Hides the screen named by `seq`. |
| `bye` | none | The host is closing the feed. Godot quits, unless it was started with `--keep-running=1` (see "Keep running"): then it hides if shown and waits for the close. |

`startWords`, `voteHere` and `myPick` follow the rule "show = accept": a button is on screen exactly when a tap on it
would be accepted. A receiver that does not know them ignores them, and a missing field means "no button".

- `startWords` (string): the words of the 2D Start/Next button, the same words the 2D screen shows. Present only at the
  next game's how-to card, in a night that picks its next game itself, not over, with no stop running: exactly when a
  `start` or `next` input would be accepted. Absent means no button.
- `voteHere` (bool): true while the hosting device's own player may vote now (the vote is open and shown at the
  scoreboard, the device plays here, and the device's own check says a vote would land): exactly when a `vote` input
  would be accepted. False or absent: no vote buttons.
- `myPick` (int): the index, in the vote's `options` list, of the device's own player's current pick (the same `i` as
  in `input {what:"vote", i}`). It is not a card id. Sent only while the vote shows and when it is known. Absent
  means none.

The TV sends none of the three (its `input` is ignored).

### What the 2D map home says

Godot draws only the words and numbers it gets, so `home` carries everything the 2D map home shows between games. Every
value comes from the same function the 2D screen calls (`ui/map_home_words.dart`, `city_standing.dart`, `city_gate.dart`,
`city_marks.dart`), never from a copy of the words. Every field below is optional: a receiver that does not know one
ignores it, a field of the wrong type drops the frame, and the feed version stays 1. The flag `lastGame` is sent only
when true; `lastRound` is a string, sent only when the chip shows.

| Field | Sent | Value |
|---|---|---|
| `title` | always | The header's first line: `After game 3 of 5`; on the final map `Final scores`. |
| `line` | TV only | The header's second line with no stop running: the final map's reason (`Closest to the Plaza`, ...), else `Last game!` while a vote's state is on screen and the next game is the last, else `Closest to the Plaza leads`. |
| `lastGame` | TV only, only when true | The line is `Last game!`: the bolt and "x2" follow its words. |
| `lastRound` | TV only, only when the chip shows | The chip's banner words, `Last game!` (the text 2D's `NightLastRoundBanner(cityRush: true)` draws). Present when the next game is the night's last and no vote's state is on screen; absent otherwise. "x2" is the mark's own symbol, not part of the words. |
| `standings` | always | `[{id, rank, toGo, bolts}]`, best first, numbers only. Players level on both numbers share a rank (1, 1, 3). |
| `me` | hosting phone or tablet with its own player | `{id, words}`: the rail's Bolts tile words (`20 Bolts`, `1 Bolt`). |
| `next` | the next game's how-to card, in a night that picks its game | `{round, text, startsIn?}`. `round` is the small line (`Game 5`). `text` is the next-game line (`Next: Bumper Round`), or `Next: the vote winner` while no pick for that round is made. `startsIn` (`Starts in 6 s`) only on a hosting phone or tablet, counted down to the next whole second as the card does, so it changes each second. |
| `structures` | when there are any | `[{id, kind, gx, gy}]`, the winners' buildings, oldest first: `id` is the owner, `kind` the structure kind's name, `gx` and `gy` the ground tile. |
| `bridge` | when the gate's tag shows | `{open, words}` with the gate tag's own words (`Bridge open`). 2D draws the tag only for an open bridge, so a closed gate sends nothing. |
| `voteStrip` | TV only, whenever the night has a vote | One of two shapes. Open: `{words, seconds, games}`: `words` is `Vote on your phones!`, `seconds` the countdown (`24 s`), `games` the offered titles joined with ` or ` (`Pinball or Shapes Med`). Settled: `{result}`, `Pinball wins!` or `Pinball by luck!`, the same choice as 2D. Absent on a host with taps (phones and tablets keep their vote cards) and in how-to. Wrong types, or a shape with fields missing, drop the frame. |

The driver reads the night and never makes a pick or changes it; it listens to every provider it reads, so a change is
sent.

Examples:

```json
{"v": 1, "t": "init", "look": "night", "lightsPer": 3, "headlights": true,
 "players": [{"id": "p0", "name": "Ada", "color": 4293713204, "seat": 0}]}
```

```json
{"v": 1, "t": "home", "seq": 4, "city": {"...": "city state"},
 "vote": {"options": ["Riverside", "Hill"], "counts": [2, 1], "leftMs": 9000},
 "wait": {"totalMs": 30000, "leftMs": 12000},
 "title": "Pick a road", "line": "Two players want the ferry."}
```

```json
{"v": 1, "t": "home", "seq": 5, "city": {"...": "city state"}, "title": "Pick a road",
 "voteStrip": {"words": "Vote on your phones!", "seconds": "24 s", "games": "Pinball or Shapes Med"}}
```

```json
{"v": 1, "t": "home", "seq": 6, "city": {"...": "city state"}, "title": "Pick a road",
 "voteStrip": {"result": "Pinball wins!"}}
```

```json
{"v": 1, "t": "show", "seq": 4}
```

```json
{"v": 1, "t": "bye"}
```

## Messages from Godot to the Dart host

| `t` | Fields | Meaning |
|---|---|---|
| `hello` | `token` | The first frame on a connection. Must carry the token. |
| `ready` | none | Godot is up and can take `show` and `home`. |
| `shown` | `seq`, `ms` | The screen `seq` is on the display, `ms` after the host's `show`. |
| `stats` | `fps`, `p95Ms`, `draws` | Frame numbers for the host to log. `p95Ms` is the 95th-percentile frame time in milliseconds. |
| `input` | `what`, `i`? | A tap on one of Godot's own buttons. `what` is `start`, `next`, `vote` or `leave`; `vote` also carries `i`, an integer from 0. |

### `input`

Godot only reports the tap; Dart decides. The host runs the same code the host screen's own tap runs, and only when
that tap would work now. Anything else is ignored, with nothing sent back, and the connection stays open.

- `start` and `next`: accepted only while the map home shows at the next game's how-to card, in a night that picks its
  next game itself (not the host-picks or rotating night), that is not over, with no stop running. It does what the
  map home's Start game button does. While the scoreboard shows, during a stop or once the round has begun, it is
  ignored.
- `vote` with `i`: accepted only for the hosting device's own player, only when that device plays here, only while the
  vote is open and shown at the scoreboard, and only when `i` is an index into the vote's `options` (0 to
  `options.length - 1`). It does what tapping that card does. Out of range, closed, at the how-to card, or a device that
  only shows the game: ignored.
- `leave` (Android Back, or Godot's dots icon, on a hosting phone or tablet only): Godot hides and goes to the back
  for the rest of this map-home visit, and the 2D map home (with its own Back dialog and menu) comes to the front. The
  next map home is 3D again. Ignored while no map home shows, and ignored on the TV.
- **Async rule.** An accepted `start`, `next` or `vote` runs the same callback the 2D tap runs, synchronously and
  fire-and-forget, as the 2D button does. Anything asynchronous inside it fails exactly as a 2D tap's would. A
  callback that throws is logged, and the next input is still handled.
- The map home stays 2D (Godot never comes to the front) where the night is picked by hand (`host`, `rotating`): on every
  device, the TV too. Otherwise a hosting phone or tablet stays 2D when the night is over; the TV, which has no taps,
  stays 2D only on the final map. The how-to bar is sent only with its Next card.
- A frame with an unknown `what`, a missing or non-integer `i`, a negative `i`, or the wrong `v` is dropped and logged.
  It never reaches the night.

```json
{"v": 1, "t": "input", "what": "start"}
```

```json
{"v": 1, "t": "input", "what": "vote", "i": 1}
```

Examples:

```json
{"v": 1, "t": "hello", "token": "0123456789abcdef0123456789abcdef"}
```

```json
{"v": 1, "t": "shown", "seq": 4, "ms": 120}
```

```json
{"v": 1, "t": "stats", "fps": 60, "p95Ms": 16.5, "draws": 412}
```

## Close codes

| Code | When |
|---|---|
| `4001` | The first frame is not a `hello` with the right token, or no `hello` arrives within the timeout (2 seconds by default). |
| `4009` | Another client is already connected. |
| `1000` | The host shuts the feed down. |

A client that closes ends the connection. The host then reports it as disconnected and keeps running. When Godot sees
the connection close (any code, or a first connect that fails), it quits, unless it was started with `--keep-running=1`.

## Keep running (`--keep-running=1`)

For iOS, where the engine can start only once per app run and must never quit. The project argument `--keep-running=1`
(a user argument like `--touch-ui=`; it is not a look option and does not change the `FEED init` log line) changes only
what happens on `bye` and on a close. Without it nothing changes: Godot quits on both.

With it, Godot never quits on its own:

- `bye`: hides if shown, then waits for the close.
- A close (any code, also a first connect that fails): hides if shown, ends the quality visit as a hide does, drops
  the night's board, pawns, players and state, and connects again with a fresh socket every 0.25 s (steady, one try at a
  time) until one opens. The log lines are `FEED closed code=<n>`, then `FEED waiting` once, then
  `FEED connected night=<n>` and `FEED ready`.
- The host keeps the same port and token for the whole app run, so a running engine needs no new address. A new socket
  sends `hello` with the token, then `ready` after one drawn frame, exactly as at first start; the next `init` and `home`
  are drawn as for a first night. The quality level, the loaded scenes and the fonts stay.
- A frame from an older socket is never heard, and a `ready` or `shown` still waiting for a drawn frame from the older
  night is dropped.

## Preparing before hosting (iOS)

On iOS the app prepares the map once per app run, before the host starts. The Dart side opens the feed on the run's
port, starts Godot, and sends a sample `init`, `home` (seq 1) and `show`. It waits for Godot's `shown` for that seq,
then sends `bye` and closes the feed. Godot keeps running (`--keep-running=1`), and the first real night joins the same
run on the same port and token. The pack is unchanged, so Godot's side needs no change.

## Size

A `home` message for a six-player night must stay under 4096 UTF-8 bytes, with every field above filled (twelve
structures, the vote, the wait). A test checks this: it measures 2163 bytes for six players and 2465 bytes for eight.
