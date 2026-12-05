# tune6: the seating share S

After seating 5-8, every Shape Race game in a 5-8 player City Rush night is a team round, so the team chance there is
Shape Race's share S of the night's games. This note derives S from the night picker's pool (code at commit 26af60a4).

## The pool, from code

- `night_pick_provider.dart:117-120` (`_pool`): `variantPool(_launch(), settings)` filtered to `nightPlayableGames`.
- `night_pick.dart:8`: `nightPlayableGames = {VariantGame.shapeRace, VariantGame.bumperRound}` (Arena Race is never picked).
- `variant.dart:48-56` (`launchVariants`): Shape Race on 3 tiers (easy, medium, hard); Bumper Round on the maps in
  `variant.dart:9` (`pinball`, `block-castle`, `toy-factory`, `spinning-tops`), each at its map's tier.
- Map tiers, from the map files (`packages/test_game/maps/<id>.json`, line 9): pinball easy, toy-factory medium,
  spinning-tops medium, block-castle hard. (`night_pick.dart:12-15` reads them; an unrated map plays as medium.)
- `variant.dart:59-67` (`variantPool`): keeps variants with `difficultyMin <= tier <= difficultyMax`; an empty pool
  setting allows all games. The pool does not depend on the player count.
- Defaults: `night_settings.dart:40-41` easy to hard, `:45` picker = director.

## S per case (Shape Race variants / variants in the filtered pool)

| difficulty range | pool | S |
| --- | --- | --- |
| Medium to Hard | shapeRace:medium, shapeRace:hard, bumperRound toy-factory, spinning-tops (medium), block-castle (hard) = 5 | 2/5 = 0.4 |
| Easy to Hard (default) | 3 Shape Race + 4 Bumper = 7 | 3/7 = 0.4286 |
| Medium only | shapeRace:medium + toy-factory + spinning-tops = 3 | 1/3 = 0.3333 |
| Hard only | shapeRace:hard + block-castle = 2 | 1/2 = 0.5 |
| Easy only (Kids range) | shapeRace:easy + pinball = 2 | 1/2 = 0.5 |

## Pick and why

The run uses S = 0.4 (Medium and harder, the case the study names: 2 of 5 variants are Shape Race).

Even drawing: S counts variants, so it is the share only if the picker draws variants evenly. The Shuffle does, almost
exactly: `shuffle_picker.dart:5-6,13-22` draws only unplayed variants until all were played, so a 5-game night over this
5-variant pool plays each variant once and has exactly 2 Shape Race games (S = 0.4). The Playlist plays the pool in order
(first 5 of the pool: 2 Shape Race). The default director does not draw evenly: it aims at a tier by how close the table
is (`night_director.dart:58-72,133-151`: tier first, then an unplayed variant, then random), so its Shape Race share
depends on the night and is not derived here. The Vote offers up to a card limit and follows the players. So 0.4 is the
share of the pool, and the exact share under the shuffle; it is not a measured rate of the director's play.

A higher team chance only shrinks the V6/V7 gap (team rounds never pay places 5-8), so the table's other cases
(0.33-0.5) bracket 0.4 closely; the run may be repeated at 0.5 if main wants the upper bracket.
