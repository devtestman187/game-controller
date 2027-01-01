## The Rally's ending in the evening: the show light keeps every player's color and the steps' metals, and the one
## stream holds the raft well clear of the whale on foam that is the same on both sides.
extends "res://tests/case.gd"

const Look := preload("res://scripts/race/race_podium_look.gd")
const Cast := preload("res://scripts/race/race_podium_cast.gd")
const Stage := preload("res://scripts/race/race_podium.gd")
const Water := preload("res://scripts/race/race_podium_water.gd")
const Shapes := preload("res://scripts/race/race_whale_mesh.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The largest difference from the day's color, in CIE Lab units (about 2 is just seen, blue to purple is over 30).
const SAME := 6.0
const COLORS := 8
const FRONT := Vector3(0, 0, 1)


# CIE Lab under D65, worked here and not by the code under test.
static func _lab(color: Color) -> Vector3:
	var l := color.srgb_to_linear()
	var x := (0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b) / 0.95047
	var y := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var z := (0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / 1.08883
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	var fx: float = f.call(x)
	var fy: float = f.call(y)
	var fz: float = f.call(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


static func _apart(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


# What the screen shows of this color on a face looking along `normal`, at full evening and full strength: the sum of
# race_podium_show.gdshader, which no test without a screen can run.
static func _shown(ink: Color, normal: Vector3) -> Color:
	var facing := smoothstep(-0.2, 0.6, normal.normalized().dot(Look.LIGHT_WAY.normalized()))
	var light := lerpf(Look.SIDE_SHADE, 1.0, facing)
	var day := ink.srgb_to_linear()
	return Color(day.r * light * Look.TINT.x, day.g * light * Look.TINT.y, day.b * light * Look.TINT.z).linear_to_srgb()


func test_every_players_color_is_its_day_color_under_the_show_light_in_all_sets() -> void:
	for set_number in 3:
		PlayerColors.use(set_number)
		for i in COLORS:
			var ink := PlayerColors.of_set(set_number, i)
			# What faces the camera and what faces up.
			for normal: Vector3 in [FRONT, Vector3.UP]:
				var off := _apart(_shown(ink, normal), ink)
				check(off <= SAME, "set %d color %d facing %s: %.1f off" % [set_number, i, normal, off])


func test_a_side_is_darker_but_keeps_its_color() -> void:
	var ink := Color("#3494f3")
	var side := _shown(ink, Vector3.LEFT)
	check(side.get_luminance() < _shown(ink, FRONT).get_luminance(), "darker at the side")
	check(side.b > side.g and side.g > side.r, "still blue: %s" % side)


func test_the_steps_read_gold_silver_and_bronze() -> void:
	var gold := _shown(Cast.BLOCKS[0], FRONT)
	var silver := _shown(Cast.BLOCKS[1], FRONT)
	var bronze := _shown(Cast.BLOCKS[2], FRONT)
	check(gold.r > 0.9 and gold.g > 0.7 and gold.b < 0.35, "gold: %s" % gold)
	# Silver is a light gray: hardly any color of its own.
	check(silver.s < 0.12 and silver.v > 0.75, "silver: %s" % silver)
	check(bronze.r > bronze.g and bronze.g > bronze.b and bronze.r > 0.7 and bronze.g < 0.62, "bronze: %s" % bronze)


static func _foam(t_s: float) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in Water.FOAM:
		out.append(Water.puff(i, t_s))
	return out


func test_the_foam_is_the_same_on_both_sides() -> void:
	var foam := _foam(3.0)
	check(foam.size() >= 8, "foam")
	for one: Vector4 in foam:
		var mirrored := false
		for other: Vector4 in foam:
			mirrored = mirrored or other.is_equal_approx(Vector4(-one.x, one.y, one.z, one.w))
		check(mirrored, "no mirror of %s" % one)


func test_a_third_of_the_whales_height_shows_between_whale_and_raft() -> void:
	# From the water to the top of the head: 2.2 + 2.55 - 0.55 = 4.2, a third is 1.4.
	var third := (Shapes.WHALE_HEIGHT + Shapes.WHALE_RADII.y - Shapes.WATER_Y) / 3.0
	# The foam's lowest edge over the blowhole, at the stream's full height and the bottom of its pulse.
	var high := Stage.STREAM_GAP - Stage.PULSE_UNITS
	var low := INF
	for one in _foam(3.0):
		low = minf(low, high + one.y - one.w * 0.5)
	check(low >= third, "clear stream %.2f of %.2f" % [low, third])
