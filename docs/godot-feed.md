# Godot feed

The feed is how the TV's Dart host drives a Godot renderer. It is used on the TV only.

## Purpose and rules

- **TV only.** Phones never see it.
- **Loopback only.** The Dart host listens on `127.0.0.1` on a free port. Nothing on the LAN can reach it.
- **The Dart host stays the authority.** It decides what is on screen, when, and for how long. Godot draws what it is
  told and reports back.
- **Godot never sends flow commands.** Godot may say hello, say it is ready, report that a screen is shown, and report
  frame stats. It never asks for a screen, a vote, or a change of state.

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
adds none but sets the feed `init` look to `day`. These are the Godot project's own switches (its `look.gd`); they win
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
| `init` | `look`, `lightsPer`, `headlights`, `players` | Sets up the table. `look` is `day` or `night`. `players` lists `{id, name, color, seat}`; `color` is an ARGB int. |
| `home` | `seq`, `city`, `vote`?, `wait`?, `title`, `line`? | The city picture and what is written with it. `city` is the map from the city state encoder, passed through as is. `vote` is `{options, counts, leftMs}`. `wait` is `{totalMs, leftMs}`. |
| `show` | `seq` | Shows the screen named by `seq`. Godot answers with `shown`. |
| `hide` | `seq` | Hides the screen named by `seq`. |
| `bye` | none | The host is closing the feed. |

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

A client that closes ends the connection. The host then reports it as disconnected and keeps running.

## Size

A `home` message for a six-player night must stay under 4096 UTF-8 bytes. A test checks this.
