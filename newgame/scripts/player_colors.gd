## The 8 colors a player's toy can have, by color number, and the one place they come from. There are three sets:
## one for everyone and a stronger one each for red-green and blue-yellow color blindness. The sets are apart under
## the simulations of color_vision.gd (tests). Whatever keeps a picture or mesh in a player's color keys it by active().
## A color that is only paint and says nothing about who a player is comes from toy_paint.gd instead.
extends RefCounted

## The sets, also the numbers that are saved and sent.
enum { EVERYONE, RED_GREEN, BLUE_YELLOW }

## Each set in color number order: blue, orange, purple, teal, pink, yellow, red, green.
const _SETS: Array[Array] = [
	[Color("#3494f3"), Color("#f58703"), Color("#8124bd"), Color("#1acfbe"),
		Color("#c8499d"), Color("#f6c924"), Color("#f20000"), Color("#2a8448")],
	[Color("#3899f9"), Color("#ff9625"), Color("#764dbd"), Color("#1cddee"),
		Color("#ec5da3"), Color("#fdf540"), Color("#96110c"), Color("#3e8a4c")],
	[Color("#279af2"), Color("#fe984f"), Color("#a15dc8"), Color("#0e7666"),
		Color("#f7348d"), Color("#f0d724"), Color("#a92d2f"), Color("#52f278")]]

static var _active := EVERYONE


## Switches the set for everything drawn or built from now on. A number that is no set means EVERYONE.
static func use(set_number: int) -> void:
	_active = set_number if set_number >= 0 and set_number < _SETS.size() else EVERYONE


static func active() -> int:
	return _active


## The color with this color number (0 to 7) in the set in use.
static func of(color: int) -> Color:
	return _SETS[_active][color]


## The color in a set that need not be the one in use: for showing the choices of "Colorblind mode" side by side.
static func of_set(set_number: int, color: int) -> Color:
	return _SETS[set_number][color]


## The 8 colors of the set in use, by color number; a copy.
static func all() -> Array[Color]:
	var out: Array[Color] = []
	out.assign(_SETS[_active])
	return out
