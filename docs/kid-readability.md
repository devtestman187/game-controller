# Kid readability rule

Players can be as young as 6. Every player-facing screen must be readable by a six-year-old reader. This rule sets the
text sizes and the four checks, and names the tests that measure them.

## Sizes (logical px, after the text scaler)

| Surface | Player text | Place labels and seat badges | Never below |
|---|---|---|---|
| Phone, hosting or joined (640x360 to 852x393) | 14 | 12 | 12 |
| TV (1280x800 and 1920x1080) | 2.5% of screen height (27 at 1080) | 2% of screen height | 2% of screen height |

## Faces and status icons (logical px)

A face (`CityFace`) stands in for a player's name; a status icon (`CityStatusIcon`: star, hourglass, check, tile, bolt)
stands in for a word.

| Surface | Face | Status icon |
|---|---|---|
| Phone (640x360 to 852x393) | at least 28 | at least 18 |
| TV (1280x800 and 1920x1080) | at least 4% of screen height (43 at 1080) | at least 2.5% of screen height (27 at 1080) |

An icon that means something has the same contrast as text: at least 4.5:1 against its background. Each icon is an ink
outline around a fill, so the fill must have 4.5:1 against the ink. `packages/party_host/test/icon_floor_test.dart`
measures both floors and the contrast. A player's name stays in the face's semantics label.

## Four checks (both surfaces)

1. Contrast is at least 4.5:1. This includes the reason shown on a greyed-out button.
2. Text takes at most 2 lines.
3. Text never breaks in the middle of a phrase.
4. No text is cut off or covered by another element.

## Tests that measure it

- `packages/party_host/test/city/readability_test.dart`: phone sizes, City Rush screens.
- `packages/party_host/test/city/readability_tv_test.dart`: TV sizes, City Rush screens.
- `controller_app/test/readability_test.dart`: controller app screens.

Each test builds a table of rows (screen, size, text). A row that fails and is not listed in the known-failures set fails
the test. The known-failures sets are `packages/party_host/test/support/readability_known.dart` (the shared list) and the
controller app's own list in its readability test. A listed row must still fail, or the test reports it as stale.

## Changing text or layout

- Text that cannot fit at the floor size is a stop, not a cut. Words are changed only with the owner's approval.
- A new player-facing screen adds rows to the readability tables, so the four checks run on it.
