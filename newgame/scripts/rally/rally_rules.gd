## Every Wind-Up Rally rule number, with its unit in the name; no other rules file hard-codes one. The values are those
## of today's RallyRules, so that both games race the same. The board and road size live in rally_track_data.gd.
extends RefCounted

## The usual car speed; the race's speed setting multiplies it.
const CRUISE_TILES_PER_S := 1.4
## A boost multiplies the cruise speed by this (+50%).
const BOOST_SPEED_FACTOR := 1.5

## A turn begins at this share of the full steer rate, so a tap nudges the car only a little.
const STEER_RAMP_START_FACTOR := 0.6
## The steer rate reaches full after this long.
const STEER_RAMP_S := 0.3
## Full turn rate of a car at the usual speed.
const STEER_RATE_RAD_PER_S := 2.0

## A player's drifting car turns almost as tight as a gripping one (at 0.4 it ran wide into the gravel and players did
## not see why), and still a little wider, so level 2 stays within reach of a held bend.
const DRIFT_TURN_RATE_FACTOR := 0.85
## A computer-driven car keeps the wide drift its driving lines and release angles are made for.
const COMPUTER_DRIFT_TURN_RATE_FACTOR := 0.4
## Steer held this long starts a drift (the Normal drift setting).
const DRIFT_HOLD_S := 0.3
## Only a car faster than this share of its cruise speed drifts.
const DRIFT_MIN_SPEED_FACTOR := 0.6
## Drift time that reaches the first boost level (the Normal drift setting).
const DRIFT_TIER_1_S := 0.3
## Drift time that reaches the second boost level, for every drift setting.
const DRIFT_TIER_2_S := 1.2
## Boost earned by letting go at level 1.
const DRIFT_BOOST_TIER_1_S := 0.6
## Boost earned by letting go at level 2.
const DRIFT_BOOST_TIER_2_S := 1.2
## How far the nose points into the turn while drifting.
const DRIFT_NOSE_DEG := 25.0

## The "New" drift (rally_new_drift.gd). Its cars' base speed is this many times today's; they turn the same radii.
const NEW_BASE_SPEED_FACTOR := 1.2
## The share of the speed a car keeps at full turning, and in a drift.
const NEW_TURN_SPEED_SHARE := 0.8
const NEW_DRIFT_SPEED_SHARE := 0.95
## The turning is what the heading really did over this long; full turning is a bend of this radius or tighter.
const NEW_TURN_AVERAGE_S := 0.3
const NEW_FULL_LOSS_RADIUS_TILES := 1.7
## The speed falls to the full loss within this long, and comes back within this long.
const NEW_TURN_FALL_S := 0.4
const NEW_TURN_BACK_S := 0.6
## A bend to drift in turns this much; the road bends where it turns more than this per tile, read at every sample, and
## bends of one side with less than this between them are one.
const NEW_BEND_LEAST_DEG := 60.0
const NEW_BEND_CURVE_RAD_PER_TILE := 0.1
const NEW_BEND_SAMPLE_TILES := 0.05
const NEW_BEND_JOIN_TILES := 0.3
## A hold starts a drift when pressed from this long before the bend to this long into it.
const NEW_PRESS_EARLY_S := 0.5
const NEW_PRESS_LATE_S := 0.8
## Letting go pays with at most this much of the bend left.
const NEW_PAY_LEFT_DEG := 20.0
## The pay for a whole bend, how long it lasts, and the share of it lost by a drift that started at the bend's end.
const NEW_PAY_FACTOR := 1.25
const NEW_PAY_S := 0.6
const NEW_PAY_LATE_LOSS := 0.5
## After a bend's end the held button does nothing for this long.
const NEW_AFTER_END_S := 0.8
## No drift starts this long after gravel, a wall hit or a take-off.
const NEW_LOCK_S := 0.3
## A drifting car is pulled to the road's middle by this at the most.
const NEW_PULL_TILES_PER_S := 0.3
## The share of the speed left while leaning on a wall with the button held, and how long after the last touch.
const NEW_LEAN_SPEED_SHARE := 0.7
const NEW_LEAN_S := 0.3

## Share of the speed lost after touching a wall.
const WALL_SPEED_LOSS := 0.15
## How long the wall speed loss lasts.
const WALL_SLOW_S := 0.5

## Light and Strong help turn a wall-scraping car back at this rate; it beats the steer rate, so a car cannot stay stuck.
const WALL_TURN_RATE_RAD_PER_S := 3.0
## Strong help eases an unsteered car toward the road at this rate.
const STRONG_ALIGN_RATE_RAD_PER_S := 0.6
## A car this close to the road edge (or bumped last step) counts as scraping.
const WALL_SCRAPE_MARGIN_TILES := 0.05

## loop_b's help takes hold this far inside the road's edge, and on the grass points this far in toward the road: with
## the plain wall's margin and only along the road, computer cars spent longer at the edges than at that wall before.
const EDGE_HELP_MARGIN_TILES := 0.085
const EDGE_GRASS_HELP_IN_DEG := 25.0

## loop_b's edges (rally_edges.gd). The grass beside the road: how far a car's middle may pass the road's edge, at most,
## and as a share of the free ground up to the next road, so two stretches never share a strip.
const EDGE_GRASS_DEPTH_TILES := 0.45
const EDGE_GRASS_FREE_SHARE := 0.4
## Inside a corner the grass is shallower, so cutting it saves less.
const EDGE_INNER_DEPTH_TILES := 0.3
## A bend at least this sharp (radians of heading per tile) is a whole inner corner; the depth changes smoothly below it.
const EDGE_INNER_TURN_RAD_PER_TILE := 0.3
## The first bend of the notch is shallower still: the other bends lose time by a cut at 0.3, this one won time. It
## holds over this much road each side of the bend's middle and eases out over the ramp.
const EDGE_SHALLOW_DEPTH_TILES := 0.15
const EDGE_SHALLOW_HALF_TILES := 1.35
const EDGE_SHALLOW_RAMP_TILES := 0.75
## Below the whale's pool, on the side toward it: its stone ends 1.51 tiles from the road's middle, and a car at this
## depth reaches 1.50. It holds over this much road each side of the pool's middle (a car is 0.86 tiles long each way)
## and eases out like the shallow bend's.
const EDGE_POOL_DEPTH_TILES := 0.07
const EDGE_POOL_HALF_TILES := 1.5
## The grass goes down to nothing over this much road before a wall, so nothing sticks out at the hedge's end.
const EDGE_TAPER_TILES := 1.0
## Share of the speed on the grass: low enough that cutting does not pay, high enough to get back.
const EDGE_GRASS_SPEED_SHARE := 0.62
## Full speed returns this long after the car is back on the road.
const EDGE_GRASS_AFTER_S := 0.2
## A wall takes little speed, so it never feels like a stop.
const EDGE_WALL_SPEED_SHARE := 0.9
const EDGE_WALL_SLOW_S := 0.3
## The nose turns along the road this fast at a wall or at the grass's end.
const EDGE_NOSE_TURN_S := 0.15
## A wall sets the car this far back, over this long, so it is seen to bounce off and never jumps.
const EDGE_SET_BACK_TILES := 0.15
const EDGE_SET_BACK_S := 0.15
## A hit is over once the car is this far inside the edge, or has not touched it for this long with no steer into it.
const EDGE_CLEAR_TILES := 0.25
const EDGE_REARM_S := 0.5

## Start grid: how far each of the two lanes is from the middle.
const GRID_LANE_OFFSET_TILES := 0.4
## Start grid: how far behind the line the first row waits.
const GRID_FIRST_ROW_TILES := 0.5
## Start grid: distance from one row to the next.
const GRID_ROW_SPACING_TILES := 0.8

## The wide loop's start, one car a row (this game's own, not today's). The front car waits so far back that its nose and
## its grid box are behind the checkered line, and the rows are close enough that the fourth still stands on the straight;
## the lanes are wide, so that the closer rows bump into each other no more at the start than rows farther apart did.
const ONE_PER_ROW_FIRST_ROW_TILES := 1.02
const ONE_PER_ROW_SPACING_TILES := 1.07
const ONE_PER_ROW_LANE_OFFSET_TILES := 0.55

## Boost from driving over a pad.
const PAD_BOOST_S := 1.5
## Every this many bolts give a boost.
const BOLTS_PER_BOOST := 3
## Boost from a full set of bolts.
const BOLT_BOOST_S := 0.8
## Share of the speed lost in a puddle.
const PUDDLE_SPEED_LOSS := 0.4
## How long a puddle slows.
const PUDDLE_S := 1.0
## A drifting car loses only this share of the puddle's normal loss.
const PUDDLE_DRIFTING_FACTOR := 0.5
## Share of the speed lost on a cone.
const CONE_SPEED_LOSS := 0.25
## How long a cone slows.
const CONE_S := 0.6
## Share of the speed lost on hitting the rabbit.
const RABBIT_SPEED_LOSS := 0.25
## How long the rabbit slows.
const RABBIT_SLOW_S := 0.6
## Time from one rabbit crossing to the next.
const RABBIT_PERIOD_S := 12.0
## Warning shown this long before a crossing.
const RABBIT_WARN_S := 1.5
## How long one crossing lasts.
const RABBIT_CROSS_S := 0.8
## A car this close along the road to the rabbit's spot is hit.
const RABBIT_HIT_HALF_LENGTH_TILES := 0.4
## A car this close to an item picks it up or hits it.
const ITEM_PICKUP_RADIUS_TILES := 0.4
## Light catch-up: the back half picks up a shield from this far.
const SHIELD_RADIUS_BACK_HALF_TILES := 0.8

## The body that bumps (rally_contact.gd): a capsule along the car's nose, nine tenths of the car drawn on the big
## screen (0.61 x 1.33 tiles), so that what is seen to touch does.
const CAR_CONTACT_HALF_WIDE_TILES := 0.2765
const CAR_CONTACT_HALF_LONG_TILES := 0.5967
## The most one step's whole contact moves one car, however many push it: a quarter of a car's width, which is not seen
## as a jump, and enough to have two cars on one spot apart in two steps. In a fast race it is this many times the
## way the car drives in a step at its own pace: cars run into each other faster there, and would stay in each other.
const CONTACT_MOST_PER_STEP_TILES := 0.15
const CONTACT_MOST_OF_DRIVE := 1.3
## A car that runs into one ahead slides past it at this speed (both together), to the freer side; one this near the
## other's line (CONTACT_IN_LINE_TILES) takes the side the road has more of.
const SLIDE_PAST_TILES_PER_S := 2.6
## Times the pairs are parted again in a step, so that a car between two is out of both.
const CONTACT_MORE_PASSES := 2
const CONTACT_IN_LINE_TILES := 0.1
## A contact whose way apart is at least this much across the road counts as sideways, and parts at once.
const CONTACT_SIDEWAYS_SHARE := 0.7
## The hedge's face is 1.23 tiles from the middle and a wheel's outer face 0.39 from a car's: at a wall the middle
## stops this far inside the road's edge, so that the car's side is held, not its middle.
const EDGE_WALL_CAR_SIDE_TILES := 0.155
## Half the width of a car; cars closer than twice this overlap. The soft push alone (bump off) and the drivers'
## sight use it.
const CAR_RADIUS_TILES := 0.15
## Share of an overlap removed each step, split between the two cars.
const CONTACT_SEPARATION_SHARE := 0.5

## A touch closing faster than this is a bump; a slower, gentle one only gets the soft push.
const BUMP_MIN_CLOSING_TILES_PER_S := 0.4
## When the two cars' shares of the closing speed differ by no more than this, both are the bumper.
const BUMP_BOTH_WITHIN_TILES_PER_S := 0.3
## How much farther apart a bump takes the pair (half each), and how long that takes: a short hop.
const BUMP_APART_TILES := 0.1
const BUMP_SLIDE_S := 0.2
## The same pair bumps at most once in this long, and again only after being apart this long.
const BUMP_PAUSE_S := 0.9
const BUMP_APART_AGAIN_S := 0.15
## The most a bump moves a car forward along its own heading, so running into someone is no way to send them ahead.
const BUMP_MAX_GAIN_TILES := 0.05
## The kick of a hard bump (rally_kick.gd), at the setting 1. How hard a hit is grows with the closing speed from
## nothing at BUMP_MIN_CLOSING_TILES_PER_S to full here: a boosting car that runs into one at the usual pace, at speed 2.
const KICK_FULL_CLOSING_TILES_PER_S := 1.4
## How far the hardest hit moves a car, and how long that takes, fading.
const KICK_TILES := 0.6
const KICK_S := 0.4
## The most of it along the car's own way, so that a hit from behind hands out little ground, and across it.
const KICK_MOST_AHEAD_TILES := 0.2
const KICK_MOST_ASIDE_TILES := 0.35
## No kick for either car of a pair for this long after one.
const KICK_REST_S := 1.0
## A car slowed by gravel, a cone or a puddle is kicked this share as far.
const KICK_SLOWED_SHARE := 0.5
## What the hardest hit costs the one who runs in: this share of the speed from behind and from the side, for this long.
const KICK_LOSS_BEHIND := 0.1
const KICK_LOSS_SIDE := 0.2
const KICK_LOSS_S := 0.5
## A ramp's length before its lip, as it is drawn: no contact may move a car onto it from the side.
const BUMP_RAMP_LONG_TILES := 0.9375

## The shortest and longest jump the jump length setting can ask for.
const JUMP_TILES_MIN := 0.5
const JUMP_TILES_MAX := 2.0

## Laps of a normal race.
const LAPS_NORMAL := 5
## Cars stay frozen this long at the start.
const COUNTDOWN_S := 3
## Time the others get after the first car finishes.
const LAST_CALL_S := 20
## A race ends at the latest after this long, times the night's timer scale.
const HARD_STOP_S := 150


## The distance HARD_STOP_S was made for: 5 laps of loop_a (174.2 tiles). A longer race gets more time in proportion.
const HARD_STOP_TILES := 175.0


static func hard_stop_s(laps: int, lap_tiles: float) -> float:
	return HARD_STOP_S * maxf(1.0, laps * lap_tiles / HARD_STOP_TILES)

## Light catch-up: the back half charges drift this much faster.
const CATCH_UP_CHARGE_FACTOR := 1.25
