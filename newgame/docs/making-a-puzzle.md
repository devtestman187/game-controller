# Making a puzzle

A Shape Race puzzle is data, not code: one JSON file in `newgame/data/shape/`, listed in that folder's `index.json`. The app loads the whole library from those files, so a new picture needs no GDScript change. This page covers what a file's fields mean, the rules the library keeps, and the commands that carry a puzzle from nothing to a picture to a commit.

Run the tool from the repository root:

```bash
GODOT="/path/to/Godot_v4.8-stable_win64_console.exe" newgame/tools/puzzle.sh <command>
```

`GODOT` must name the Godot 4.8 console program. The tool stops after 60 seconds; `PUZZLE_LIMIT_S` can set a shorter limit.

## What is different in the new game

- **Renders** go to `newgame/build/render/`, not to a docs folder. Nothing is copied into the repository for you.
- **No night look yet.** The night picture uses a stand-in color, so a Night check of a color tells you little until the night look lands.
- **Size floor.** A phone zooms each puzzle: it shows the finished picture and a tray just big enough for every deal at the starts 0 to 199, as large as the screen allows. So the pixels per board unit differ between puzzles, and so does the smallest piece that passes. `check` asks the game's own layout code for the narrowest phone (640 × 356 px) and measures the 8.5 mm floor there. "Across" is twice the piece's outline radius (its farthest point from its origin), not its width: a 10 × 8 rectangle measures 12.8 units and a 16 × 16 square 22.6. Today's 18 puzzles get 3.99 to 6.34 px per unit, so their floor is between about 8.5 and 13.5 units; all 18 meet it and pass every other rule. A puzzle that no zoom can hold is refused.
- **Two-board layout.** The split-screen layout is not checked yet. Only the one-board layout is.

## The file and the folder

Each puzzle is one file in `newgame/data/shape/`. A file is a puzzle when its name does not start with `_`: `_template.json` is what `new` copies, and `puzzle.schema.json` is not a puzzle either. Every puzzle is listed in `index.json`, in the order the players see them:

```json
{"puzzles": ["house", "rocket", "tree", "sun"]}
```

An id is the file's name without `.json`, and it is also its line in `index.json`. `check` reports a listed id with no file, and a file that no line lists.

## The template

`new` copies `_template.json`, so a new puzzle starts as a valid file with every field in place. Its notes still name the old tool; for this game, use `newgame/tools/puzzle.sh`. Edit the pieces of the copy. The template itself never changes as you work.

## Colors

A piece's `color` is a named token or `"#RRGGBB"`. The tokens are [in their section](#color-tokens).

## The workflow

```bash
newgame/tools/puzzle.sh new cat-face --level easy --name "Cat Face"   # file from the template, id in index.json
# edit newgame/data/shape/cat-face.json
newgame/tools/puzzle.sh check cat-face     # the rules; no id checks the whole library
newgame/tools/puzzle.sh render cat-face    # writes four pictures into newgame/build/render/
# look at the pictures: start (pieces in the tray) and finished picture
# commit the puzzle file, its line in index.json and anything the picture needed
```

The commands are `new <id> --level easy|medium|hard [--name "Name"]`, `check [id]` and `render <id>`. `render` needs a window, so it does not run headless; `new` and `check` do.

## Reading a check message

`check` prints one line per rule the puzzle breaks. A line names the puzzle (and the part, `sun/window`) and says what to change:

```
sun: an Easy puzzle has 4 to 5 pieces, this one has 6. Add or remove a piece, or make it Medium.
```

The rules are in `scripts/shape/rules/`, and the same message is used for every check, so a message is worded once.

## The board and its coordinates

Board units: the board is **80 wide and 72 high**, `(0, 0)` at its top left, x to the right and y downwards. The board sits in the game's 160 × 90 field, with room round it for the players' dots.

```
(0,0) x ──────────────▶
  ┌──────────────────────────────┐
y │                              │
│ │         80 × 72 board        │
▼ │                              │
  └──────────────────────────────┘
            y 72 at the bottom
```

A piece's `at` is where its outline's **origin** goes on the board. The origin is the shape's `(0, 0)`, the point the players' dot pushes and the piece turns about, so it must lie strictly inside the shape: draw the points round it, not from a corner.

## Pieces

### The file

```json
{
  "$schema": "puzzle.schema.json",
  "format": 1,
  "id": "sun",
  "name": "Sun",
  "level": "easy",
  "notes": "Anything for the next developer; the app ignores it.",
  "pieces": [ … ]
}
```

`$schema` points the editor at `puzzle.schema.json`, so an editor can complete the fields. `format` is the file format's version, `1` today. A missing `format` means 1; a file with a higher number is refused with a message saying to update the app.

| Field | What it is |
| --- | --- |
| `id` | The file's name without `.json`, and its line in `index.json`. |
| `name` | What the players read in the puzzle list. |
| `level` | `"easy"`, `"medium"` or `"hard"`: which list it is in and which rules below it keeps. |
| `notes` | Optional, free text, ignored by the app. |
| `pieces` | The pieces, in drawing order (below). |

### A piece

```json
{"id": "roof", "shape": {"polygon": [[-20, 8], [20, 8], [0, -14]]}, "color": "red", "at": [40, 20], "rotated": true}
```

| Field | What it is |
| --- | --- |
| `id` | The piece's name in `check`'s messages and in the code; unique in the puzzle. |
| `shape` | `{"circle": radius}`, `{"rect": [width, height]}`, `{"regular": [corners, radius]}` (first corner straight up) or `{"polygon": [[x, y], …]}` with at least 3 corners, all around the origin. |
| `color` | A color token (`"red"`, `"sky"`, `"silver"`) or `"#RRGGBB"`. |
| `at` | Where the origin goes on the board: `[x, y]`. |
| `angle` | Optional: the angle the piece belongs at, in degrees clockwise, when the shape is drawn sideways. Default 0. |
| `rotated` | Optional: the piece starts at a random angle, so it must be turned before it fits. Every puzzle has at least 2; an Easy one exactly 2. |
| `big` | Optional: a big piece, which two players carry together. Medium has 1 or 2. |
| `kind` | Optional: pieces of one kind are interchangeable, so they must have the same shape and size (the boat's two waves). |

Pieces are drawn in the order they are written: a later piece lies over an earlier one (a window over a wall).

### Turning and symmetry

A piece needs turning when `rotated` is set, and it then starts at a random angle at least **30°** from any correct one on Easy, **60°** on Medium and **90°** on Hard, or as far as its shape allows where that is closer (a square 45°, a triangle 60°), since no piece can look further off than half its turn symmetry. A square comes back onto itself every quarter turn, a rectangle every half turn, a regular polygon every `360° / corners`, and a circle at any angle, so a circle can't be turned and must not be `rotated`. The app starts a `rotated` piece at a random angle only when its shape is not a circle, so a circle marked `rotated` is not turned. No `check` rule refuses it yet, so leave `rotated` unset on a circle yourself.

Every puzzle starts at least 2 pieces turned, an Easy one no more than 2, a Medium one at least 4 and a Hard one every piece that is not a circle. A circle doesn't count, since it can't be turned.

## Rules by level

| | Easy | Medium | Hard |
| --- | --- | --- | --- |
| Pieces | 4 to 5 | 8 to 10 | 10 to 12 |
| Turned pieces (`rotated`, not circles) | exactly 2 | at least 4 | at least 6 (every non-circle piece) |
| Big pieces (`big`) | any | 1 or 2 | 3 or 4 |
| Pieces of one shape and size | none | at most 1 pair | at most 2 pairs |

The turned row's "not circles" applies to Medium and Hard. On Easy, `check` counts every piece marked `rotated`, a circle too, so an Easy circle marked `rotated` uses one of the two turned places.

A Medium or Hard puzzle is harder by its pieces, not by its clock. A Medium one has 8 to 10 pieces and at least four of them start turned, so there is more to turn back; a Hard one starts every piece that is not a circle turned, so there are at least six to turn back, and three or four of them are big, carried by two players together (Medium has one or two). The counts above are ceilings the picture still has to earn: the **8.5 mm floor** and the tray rules decide the real count, and a picture whose smallest piece is under the floor is refused whatever its level. The numbers are the constants at the top of [`rules_levels.gd`](../scripts/shape/rules/rules_levels.gd), and a test checks this table against them.

Every puzzle, whatever its level, also keeps these: each piece's outline lies on the board; the pieces fit the tray on one board, at every one of the tray's starts (seeds 0 to 199), where no piece may leave the tray or overlap another; every piece stands out from the board in Day and Night; two pieces of one puzzle keep their colors at least 0.08 apart (OKLab distance) unless they share a shape; the finished picture spans at least 60% of the board's width or height, so it reads as one picture rather than a few pieces in a corner.

### Fitting the tray

The tray beside the board is **54 wide and 72 high** (a zoomed phone cuts it smaller, to what the puzzle's deals need). At the start the pieces are laid in it in rows, tallest first, each at its starting angle. So the biggest piece and the next row together have to fit in 72 units of height, and a row's pieces in 54 of width. Some things that help:

- A big piece that is wider than tall fits better than a round one of the same span: the tray's rows stack downwards.
- A turned piece takes the room of its widest angle, so a long bar that starts turned needs more room than one that doesn't.
- Pieces may share a center (the sun's face sits on its rays); the later one is drawn on top.
- The picture must still span 60% of the board's width or height. If the tray and the span pull against each other, make the big piece wider and shorter rather than smaller.

`check` lays the tray out at every start from seed 0 to 199, not just one: a turned piece's random angles decide its box, so a piece that fits at one start can crowd the tray at another. The message names the piece and the start that first shows it.

## Color tokens

A `color` is a token or `"#RRGGBB"`. Every token should stand out from the board in both looks (Day and Night). The numbers below are measured against the day board, `#FFF1D6`, and the Night stand-in, `#30297A`; a test in `test_puzzle_guide.gd` compares them with the code.

| Token | Hex | Day | Night |
| --- | --- | --- | --- |
| `red` | #C0392B | 0.446 | 0.321 |
| `orange` | #E9762B | 0.306 | 0.437 |
| `yellow` | #F2C200 | 0.185 | 0.575 |
| `green` | #27AE60 | 0.335 | 0.415 |
| `sky` | #85C1E9 | 0.214 | 0.451 |
| `blue` | #2E86C1 | 0.399 | 0.267 |
| `purple` | #A66CFF | 0.387 | 0.332 |
| `brown` | #8E5B3A | 0.445 | 0.265 |
| `slate` | #546E7A | 0.446 | 0.213 |
| `silver` | #9FB8CE | 0.207 | 0.440 |
| `steel` | #7EA6C9 | 0.274 | 0.376 |
| `sand` | #B3A285 | 0.243 | 0.416 |

The two numbers are the OKLab distance from the board in each look; a piece is seen when it keeps 0.15 or more. A color the table has no name for is written as a hex code, and `check` asks for more distance if it sits too close to the board. The Night numbers are for the night look that is not in the new game yet, so treat them as provisional.

## The finished model (later)

A finished picture can come to life as a toy model. Nothing about that goes in the puzzle file, and a new puzzle needs no model: without one it gets a plain version made from its own pieces. `check` names the puzzles without their own model in a `note:` line, which is not an issue.

A model is three files of its own, found by the puzzle's id; there is no list to add it to:

- `newgame/tools/models/<id>.gd`: the builder. `static func build()` returns the data ([`model_data.gd`](../scripts/shape/models/model_data.gd) says what each field means); [`windmill.gd`](../tools/models/windmill.gd) is the example. It is not in the app.
- `newgame/data/shape/models/<id>.res`: the data the game loads. Build it again after every change to the builder: `godot --headless --path newgame --script res://tools/build_model.gd -- <id>`
- `newgame/tests/test_model_<id>.gd`: extends `model_case.gd` and returns the id in `_id()`.

The same data holds a light size (at most 2,500 triangles) for where the model stands small; `data.light()` gives it. The builder writes nothing for it: the kit builds the same shapes with fewer triangles.

### Limits and marks

- Both sizes are one mesh in one draw: at most **5,000 triangles**, light **2,500**, and at most 12 parts (each piece and the stand, `extra`), so a puzzle of 12 pieces has no room for one yet.
- The builder stays at 300 lines or fewer (`test_shape_model.gd` checks `tools/models/`).
- One unit is one unit of the puzzle; y = 0 is the top of the stand, the front is +z. `bounds` holds every light-size corner.
- The mesher's marks, set before a shape and back to 0 after: `accent` (the winner's color), `glow` (over 0.9 a window), `trophy_only`, and `face` (eyes and smile).
- A one-color animal sets `from_piece_colors` in `build()`: each part swells out in its piece's color, its own paint runs over it, and the shapes built with `face = true` are painted last. It needs such a face.

### What the kit offers

All in [`tools/models/kit/`](../tools/models/kit/). The caller sets `part` first.

- `block_mesher.gd`: the shapes (`prism`, `bar`, `block`, `lathe`, `rod`, `quad`, `tri`, `ring_points`).
- `palette.gd`: the shared colors.
- `stand.gd`: `ring_and_grass(m)`, the round stand, and `grass_middle(m)` when the model does not cover its middle.
- `shapes.gd`: `relief` and `box` (blocks without and with a back face), `ball`.
- `props.gd`: `sun` and its `stalk`, `daisy`, lit `window`, the trophy's `pennant`.
- `carved_skin.gd`, for an animal's skin: give it `limb`s and `egg`s, set `most_faces`, then `lay(m, low, high, cell)`. The light size thins to fewer faces by itself; `touch` finds a spot on the skin for eyes.
- `piece_split.gd`, once the whole animal is in `m` and before the stand: `split(m, 0)` gives each face to the piece with the nearest outline, and `parts_into(data)` fills `parts`, `middles` and `back_thick`. Model at the puzzle's size, its picture centered on x = 0 with the foot at y = 0, or pass the shift. Set `data.from_piece_colors`, and `m.face = true` around any face shape of the builder's own.
- `carved_bits.gd`: `stone`, `horn`, `leaf`, `collar`, `claws`, flat `mark`; `face_bits.gd`: `eye` and `smile`, which the kit marks as the face (`on` gives the eye's place on the skin).

### Traps

- Keep every part's middle at z >= 0: the stay-in-picture test counts parts that are not seen.
- A part swells to 1.1 of its size around its middle, so keep tops near y 63.
- Single-sided shingles show holes from below: add an underside face.

## Before you commit

Run `newgame/tools/puzzle.sh check` on the whole library, not only your puzzle, so a broken neighbor is caught too. Three rules are the ones a new picture most often breaks:

- **At least 2 turned pieces** (an Easy puzzle exactly 2; circles don't count).
- **Big enough to see on a phone:** every piece is at least 8.5 mm across on the narrowest phone, at that puzzle's own zoom (see the first section). The message gives the piece's size in mm. A thin bar or a small dot is the usual failure.
- **The tray at every start:** over the starts 0 to 199, no two pieces' boxes overlap and none leaves the tray.

Then commit the puzzle file, its line in `index.json` and anything else the picture needed. `new` makes an Easy 4-piece picture from the template, and that picture passes `check` as it is. Run `check` again after your edits, since a change to any piece can change the zoom. Files whose names start with `_` are never puzzles.
