// Shape Race's fireworks (shape_fireworks.gd), in an evening sky.
// All fireworks in one draw. Each instance is one spark; this shader works out where it is and how it looks from its own
// numbers and one time, "now". The script sets nothing else while they burn.
// The mesh (shape_spark_mesh.gd) is an octagon for the head, four thin arms for the glint and a narrow strip for the
// tail, whose rows lie on the way the spark came along, so that a tail bends with its path. Each is only as large as
// what adds a step of brightness: empty sky costs a TV as much as light does.
// INSTANCE_CUSTOM: direction (a point on a ball), speed. COLOR: kind, firework * 2 + second color, own chance, size.
// UV2.x: the part; UV: the way along a side of the head.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;

const float STAR = 0.0;
const float ROCKET = 1.0;
const float LITTER = 2.0;
const float CRACKLE = 3.0;
const float CORE = 4.0;

uniform float now = -1.0;
// Each firework: middle (x, y), when it opens, how far it reaches.
uniform vec4 place[3];
// Each firework: brake of the air, weight, length of the tail in seconds, life in seconds.
uniform vec4 air[3];
// Each firework: how grainy its tails are, when its crackle starts, seconds of climb, where the rocket starts (y).
uniform vec4 more[3];
uniform vec3 paint_a[3];
uniform vec3 paint_b[3];
uniform vec3 ember[3];
// Blinks a second, slowest and fastest: of the trails' grains and of the stars.
uniform vec2 grain_hz;
uniform vec2 star_hz;

const float ROWS = 6.0;
const float TAU_ = 6.2831853;
const float HALO = 1.35;
// The parts of the mesh, as shape_spark_mesh.gd numbers them.
const float CORNER = 0.0;
const float FOOT = 1.0;
const float TIP = 2.0;
const float TAIL = 3.0;
// One step of brightness: less adds nothing to the picture.
const float LEAST = 1.0 / 255.0;
// tan(22.5 degrees): half an octagon's side over its distance from the middle.
const float OCTAGON = 0.41421356;
// What lies behind the sparks at dusk, as the screen shows it. Shape Race's is between the sky (#1d2657) and the board
// (#29387f); the party's end has a lighter evening and says so.
uniform vec3 behind = vec3(0.137, 0.184, 0.420);

varying flat float trail; // 1 on the tail's strip
varying vec2 at;         // across, and how far behind the spark, in units
varying float back;       // 0 at the spark, 1 at the end of its tail
varying flat vec3 paint;
varying flat vec4 light;  // spark, tail, glint, white heat
varying flat vec4 shape;  // radius of the spark, half width of its card, tail width, grain
varying flat vec4 own;    // kind, chance, tail seconds, own time
varying flat vec2 ahead;

float dice(float n) {
	return fract(sin(n * 12.9898 + 4.137) * 43758.5453);
}

vec3 any_way(float n) {
	float z = dice(n) * 2.0 - 1.0;
	float a = dice(n + 0.37) * TAU_;
	return vec3(sqrt(1.0 - z * z) * vec2(cos(a), sin(a)), z);
}

// Pops out, is braked hard, creeps on; and sinks, faster and faster.
vec2 star_way(vec4 aim, vec4 where, vec4 wind, float t) {
	float gone = 0.76 * (1.0 - exp(-wind.x * t)) + 0.24 * (1.0 - exp(-1.7 * t));
	float reach = where.w * aim.w * gone;
	float fall = wind.y * (t - (1.0 - exp(-1.3 * t)) / 1.3) / 1.3;
	return where.xy + aim.xy * reach * (1.0 + 0.1 * aim.z) - vec2(0.0, fall);
}

// Climbs fast and slows down before it opens. u: 0 start, 1 opens.
vec2 rocket_way(vec4 where, vec4 extra, float u) {
	float v = 1.0 - u;
	float lean = sin(where.x * 3.7) * 5.0;
	return vec2(where.x + lean * v * v + sin(u * 23.0 + where.x) * 0.22 * v, mix(where.y, extra.w, v * v * 0.93 + v * 0.07));
}

// How far from the head its dot and halo still add a step.
float head_reach(float fine) {
	if (own.x == CORE) {
		return max(1.7, shape.y * (1.0 - sqrt(min(1.0, LEAST / max(0.6 * light.x, LEAST)))));
	}
	float most = 0.42 * min(light.x, 1.4) * max(paint.r, max(paint.g, paint.b));
	float out_ = HALO * (1.0 - sqrt(min(1.0, LEAST / max(most, LEAST))));
	out_ = max(out_, shape.x + 0.9 * fine);
	// A glint's arms start on the head's sides, which have to be wide enough for them.
	if (light.z > 0.05) {
		out_ = max(out_, 0.8);
	}
	return min(out_, shape.y);
}

// A corner of the head or of a glint's arm, from the head, in stage units.
vec2 head_corner(float part, vec2 side, vec2 along, float fine) {
	float radius = head_reach(fine);
	// The rocket's litter keeps the square it always had.
	float corner = shape.y < HALO ? 1.0 : OCTAGON;
	float long_ = shape.y * (0.45 + 0.55 * light.z);
	float foot = min(0.05 + 0.13 * max(1.0 - radius / long_, 0.0) + fine, radius * corner);
	float tip = light.z > 0.05 ? max(radius, long_ * (1.0 - sqrt(min(1.0, LEAST / light.z)))) : radius;
	if (part == CORNER) {
		return side * radius + along * radius * corner;
	}
	if (part == FOOT) {
		return side * radius + along * foot;
	}
	float end = tip > radius ? min(0.05 + 0.13 * max(1.0 - tip / long_, 0.0) + fine, foot) : foot;
	return side * tip + along * end;
}

// Half the tail's width where it still adds a step: the line, or the golden grains, which stray farther.
float tail_half(float fine) {
	if (light.y < LEAST) {
		return 0.0;
	}
	float out_ = shape.z * (1.0 - 0.8 * back) + 1.1 * fine;
	if (shape.w > 0.0) {
		out_ = max(out_, 0.375 * (0.25 + back) + 0.16 + 1.6 * fine);
	}
	return min(out_, shape.y);
}

void vertex() {
	vec4 aim = INSTANCE_CUSTOM;
	float kind = COLOR.r;
	int n = int(floor(COLOR.g * 0.5 + 0.01));
	bool second = COLOR.g - float(n) * 2.0 > 0.5;
	float chance = COLOR.b;
	vec4 where = place[n];
	vec4 wind = air[n];
	vec4 extra = more[n];
	float t = now - where.z;
	float part = UV2.x;
	trail = part == TAIL ? 1.0 : 0.0;
	// The head's corners have no row: they lie at the spark.
	float row = part == TAIL ? VERTEX.y : 1.0;
	back = (row - 1.0) / (ROWS - 1.0);

	bool alive = false;
	vec2 head = where.xy;
	vec2 here = where.xy;
	vec2 way = vec2(0.0, 1.0);
	float card = HALO;
	paint = second ? paint_b[n] : paint_a[n];
	light = vec4(0.0);
	shape = vec4(0.27 * COLOR.a, card, 0.16 * COLOR.a, 0.0);
	own = vec4(kind, chance, 0.0, t);

	if (kind == STAR) {
		float life = wind.w * mix(0.62, 1.0, sqrt(dice(chance * 71.0)));
		alive = t > 0.0 && t < life;
		float u = clamp(t / life, 0.0, 1.0);
		// The tail is where it was a moment ago; it can't be older than the pop.
		float long_s = min(wind.z * mix(0.75, 1.15, dice(chance * 37.0)), t);
		head = star_way(aim, where, wind, t);
		here = star_way(aim, where, wind, max(t - long_s * back, 0.0));
		way = head - star_way(aim, where, wind, max(t - long_s, 0.0));
		// White hot, its own color, a dim ember.
		light.w = exp(-t * 11.0);
		paint = mix(paint, ember[n], smoothstep(0.6, 0.95, u));
		float glow = mix(1.0, 0.6, smoothstep(0.5, 1.0, u)) * (1.0 - smoothstep(0.95, 1.0, u));
		// Each twinkles at its own beat: a quick spark, then darker until the next one.
		float beat = t * mix(star_hz.x, star_hz.y, dice(chance * 91.0)) + chance * 17.0;
		float hit = step(0.42, dice(floor(beat) + chance * 53.0)) * exp(-fract(beat) * 3.2);
		float twinkles = smoothstep(0.34, 0.56, u + 0.12 * (chance - 0.5));
		light.x = glow * mix(1.0, 0.3 + 1.6 * hit, twinkles);
		light.y = glow * mix(1.0, mix(0.35, 0.9, extra.x), twinkles);
		light.z = hit * twinkles * step(0.35, dice(chance * 23.0));
		light.w = max(light.w, 0.6 * hit * twinkles);
		shape.x *= mix(0.8, 1.0, smoothstep(0.0, 0.1, t)) * mix(1.0, 0.82, u);
		shape.w = extra.x;
		own.z = long_s;
	} else if (kind == ROCKET) {
		float u = t / extra.z + 1.0;
		alive = u > 0.0 && u < 1.0;
		float long_u = min(0.2, u);
		head = rocket_way(where, extra, u);
		here = rocket_way(where, extra, max(u - long_u * back, 0.0));
		way = rocket_way(where, extra, u - long_u * back + 0.01) - rocket_way(where, extra, u - long_u * back - 0.01);
		paint = mix(paint_b[n], vec3(1.0, 0.8, 0.45), 0.6);
		light = vec4(1.0, 0.8, 0.0, 0.75) * smoothstep(0.0, 0.12, u) * mix(1.0, 0.45, smoothstep(0.75, 1.0, u));
		shape.x = 0.3;
		shape.z = 0.2;
	} else if (kind == LITTER) {
		// Left behind by the rocket: falls a little and goes out.
		float born = -extra.z * (1.0 - 0.94 * chance);
		float age = t - born;
		float life = mix(0.16, 0.42, dice(chance * 31.0));
		alive = age > 0.0 && age < life;
		float u = clamp(age / life, 0.0, 1.0);
		head = rocket_way(where, extra, born / extra.z + 1.0) + aim.xy * vec2(3.2, 2.0) * (1.0 - exp(-5.0 * age))
				- vec2(0.0, 14.0 * age * age + 3.0 * age);
		here = head;
		paint = vec3(1.0, 0.66, 0.25);
		light = vec4((1.0 - u) * (0.55 + 0.45 * step(0.5, dice(floor(age * 30.0) + chance * 9.0))), 0.0, 0.0, 0.5 * (1.0 - u));
		shape.x = 0.17;
		card = 0.8;
	} else if (kind == CRACKLE) {
		// Small glints that pop up between the sparks, each time somewhere else, fewer and fewer.
		float wait = mix(0.17, 0.3, dice(chance * 13.0));
		float from = extra.y + chance * wait;
		float turn = floor((t - from) / wait);
		float age = (t - from) - turn * wait;
		float seed = chance * 97.0 + turn * 1.618;
		float over = (wind.w * 1.02 - extra.y) / wait;
		alive = turn >= 0.0 && turn < over && age < 0.13 && dice(seed + 0.7) > 0.25 + 0.6 * turn / over;
		vec4 aim_2 = vec4(any_way(seed), mix(0.45, 1.08, sqrt(dice(seed + 0.11))));
		head = star_way(aim_2, where, wind, t - age);
		here = head;
		float u = clamp(age / 0.13, 0.0, 1.0);
		light = vec4(1.0 - u, 0.0, 1.0 - u, 1.0 - 0.7 * u);
		shape.x = 0.24;
	} else {
		// The small bright core of the pop.
		alive = t > -0.01 && t < 0.24;
		card = 4.7;
		light = vec4(smoothstep(-0.01, 0.02, t) * exp(-max(t - 0.03, 0.0) * 17.0), 0.0, 0.0, 1.0);
		shape.x = 1.0;
	}

	// One direction for the whole card: a tail that turns back on itself, at the top of its way, must not twist it.
	way = length(way) > 0.05 ? normalize(way) : vec2(0.0, 1.0);
	ahead = way;
	// Only a glint needs a larger card.
	if (light.z > 0.05) {
		card = 2.3;
	}
	shape.y = card;
	if (max(light.x, max(light.y, light.z)) < LEAST) {
		alive = false;
	}
	float depth = 0.6 + 0.4 * aim.z;
	// A pixel in stage units, and a little more: what the fragment stage's fwidth() comes to at most.
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(head, depth, 1.0);
	float fine = 3.0 * clip.w / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * length(MODEL_MATRIX[0].xyz));
	vec2 across = vec2(way.y, -way.x);
	vec2 spot;
	if (part == TAIL) {
		float beyond = card * back;
		// Where the path bends away from the card's one direction, at.x changes faster from pixel to pixel, so the
		// line's soft edge is wider there.
		float bend = abs(dot(here - head, across)) / max(beyond - dot(here - head, way), 0.1);
		float half_ = VERTEX.x * tail_half(fine * (1.0 + bend));
		at = vec2(half_, distance(here, head) + beyond);
		spot = here - way * beyond + across * half_;
	} else {
		vec2 offset = head_corner(part, VERTEX.xy, UV, fine);
		at = vec2(dot(offset, across), -dot(offset, way));
		spot = head + offset;
	}
	VERTEX = alive ? vec3(spot, depth) : vec3(0.0, 0.0, -1000.0);
}

// sRGB to linear light within a step of the picture, without a pow() for every pixel.
vec3 to_linear(vec3 c) {
	return c * c * (0.7 + 0.3 * c);
}

// The tail's strip pays for the tail alone, the core for its glow and heart, the head for its dot, halo and glint.
// The strip lies over the head where they meet and only adds its light there.
void fragment() {
	float fine = max(fwidth(at.x), 0.0001);
	vec3 rgb = vec3(0.0);
	float cover = 0.0;
	if (trail > 0.5) {
		float tail = 0.0;
		if (at.y > 0.0) {
			float wide = shape.z * (1.0 - 0.8 * back);
			float line = 1.0 - smoothstep(wide - fine * 0.5, wide + fine * 1.1, abs(at.x));
			tail = line * (1.0 - back) * smoothstep(0.0, 0.8, at.y);
			if (shape.w > 0.0) {
				// Grains that the spark left behind: each stays where it is, glitters and goes out.
				float left = (own.w - own.z * back) * 62.0 + own.y * 7.0;
				float grain = floor(left);
				float chance = dice(grain + own.y * 311.0);
				// Each swells and fades softly at its own pace and time, and never goes out.
				float flick = 0.5 + 0.5 * sin(TAU_ * (now * mix(grain_hz.x, grain_hz.y, dice(grain * 1.7 + own.y * 77.0)) + chance));
				vec2 off = vec2(at.x - (chance - 0.5) * 0.75 * (0.25 + back), (fract(left) - 0.5) * 0.42);
				float bit = 1.0 - smoothstep(0.1, 0.1 + fine * 1.6 + 0.06, length(off));
				tail = mix(tail, tail * 0.25 + bit * pow(1.0 - back, 0.6) * mix(0.45, 1.3, flick), shape.w);
			}
			tail *= light.y;
		}
		rgb = mix(paint, vec3(1.0, 0.95, 0.8), light.w * 0.4) * tail;
	} else if (own.x == CORE) {
		float r = length(at);
		float fall = max(1.0 - r / shape.y, 0.0);
		float heart = 1.0 - smoothstep(0.5, 1.7, r);
		rgb = mix(paint, vec3(1.0, 0.96, 0.85), 0.55) * fall * fall * light.x * 0.6
				+ vec3(1.0, 0.97, 0.9) * heart * light.x;
		cover = heart * light.x;
	} else {
		float r = length(at);
		float dot_ = 1.0 - smoothstep(shape.x - fine * 0.7, shape.x + fine * 0.9, r);
		float body = dot_ * min(light.x, 1.0);
		float glint = 0.0;
		if (light.z > 0.05) {
			// A thin star with four points, upright on the screen.
			vec2 p = abs(at.x * vec2(ahead.y, -ahead.x) - at.y * ahead);
			float long_ = shape.y * (0.45 + 0.55 * light.z);
			vec2 rays = max(vec2(1.0) - p / long_, vec2(0.0));
			vec2 thin = 1.0 - smoothstep(vec2(0.0), vec2(0.05) + 0.13 * rays.yx + fine, p);
			glint = max(rays.x * rays.x * thin.y, rays.y * rays.y * thin.x) * light.z;
		}
		// Within one step of the 2.2th power it replaced, at a fraction of its price.
		float near = max(1.0 - r / HALO, 0.0);
		float halo = near * near * (0.8 + 0.2 * near);
		vec3 hot = mix(paint, vec3(1.0, 0.97, 0.88),
				clamp(light.w + 0.6 * (1.0 - smoothstep(0.0, shape.x * 0.8, r)), 0.0, 1.0));
		rgb = hot * (body + glint) + paint * halo * 0.42 * min(light.x, 1.4);
		cover = max(body, glint);
	}
	// Light added to the dusky sky, with a little of it covered.
	float covered = clamp(cover * 0.6, 0.0, 1.0);
	rgb = clamp(rgb, 0.0, 1.0);
	// Compatibility adds these colors to the picture as the screen shows it. The mobile renderer adds linear light: it
	// gets what that sum over the dusk comes to, less what is already there.
	if (!OUTPUT_IS_SRGB) {
		vec3 there = behind * (1.0 - covered);
		rgb = max(to_linear(min(rgb + there, vec3(1.0))) - to_linear(behind) * (1.0 - covered), vec3(0.0));
	}
	ALBEDO = rgb;
	ALPHA = covered;
}
