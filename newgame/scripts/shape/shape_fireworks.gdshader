// Shape Race's fireworks (shape_fireworks.gd), in an evening sky.
// All fireworks in one draw. Each instance is one spark; this shader works out where it is and how it looks from its own
// numbers and one time, "now". The script sets nothing else while they burn.
// The mesh is a strip: its first row lies ahead of the spark, the other rows lie on the way the spark came along, so
// that a tail bends with its path.
// INSTANCE_CUSTOM: direction (a point on a ball), speed. COLOR: kind, firework * 2 + second color, own chance, size.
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

varying vec2 at;          // across, and how far behind the spark, in units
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
	float row = floor(UV.y * ROWS + 0.5);
	back = max(row - 1.0, 0.0) / (ROWS - 1.0);
	float side = UV.x * 2.0 - 1.0;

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
	if (row < 0.5) {
		here = head;
	}
	float beyond = row < 0.5 ? -card : card * back;
	at = vec2(side * card, distance(here, head) + beyond);
	vec2 spot = here - way * beyond + vec2(way.y, -way.x) * side * card;
	VERTEX = alive ? vec3(spot, 0.6 + 0.4 * aim.z) : vec3(0.0, 0.0, -1000.0);
}

void fragment() {
	float card = shape.y;
	float fine = max(fwidth(at.x), 0.0001);
	float r = length(at);
	float dot_ = 1.0 - smoothstep(shape.x - fine * 0.7, shape.x + fine * 0.9, r);
	float halo = pow(max(1.0 - r / HALO, 0.0), 2.2);
	float glint = 0.0;
	if (light.z > 0.05) {
		// A thin star with four points, upright on the screen.
		vec2 p = abs(at.x * vec2(ahead.y, -ahead.x) - at.y * ahead);
		float long_ = card * (0.45 + 0.55 * light.z);
		vec2 rays = max(vec2(1.0) - p / long_, vec2(0.0));
		vec2 thin = 1.0 - smoothstep(vec2(0.0), vec2(0.05) + 0.13 * rays.yx + fine, p);
		glint = max(rays.x * rays.x * thin.y, rays.y * rays.y * thin.x) * light.z;
	}
	float tail = 0.0;
	if (light.y > 0.0 && at.y > 0.0) {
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
	float body = dot_ * min(light.x, 1.0);
	vec3 hot = mix(paint, vec3(1.0, 0.97, 0.88), clamp(light.w + 0.6 * (1.0 - smoothstep(0.0, shape.x * 0.8, r)), 0.0, 1.0));
	vec3 rgb;
	float cover;
	if (own.x == CORE) {
		float glow = pow(max(1.0 - r / card, 0.0), 2.0) * light.x;
		float heart = 1.0 - smoothstep(0.5, 1.7, r);
		rgb = mix(paint, vec3(1.0, 0.96, 0.85), 0.55) * glow * 0.6 + vec3(1.0, 0.97, 0.9) * heart * light.x;
		cover = heart * light.x;
	} else {
		rgb = hot * (body + glint) + paint * halo * 0.42 * min(light.x, 1.4) + mix(paint, vec3(1.0, 0.95, 0.8), light.w * 0.4) * tail;
		cover = max(body, glint);
	}
	// Unshaded colors reach the screen as they are in this renderer: no change to linear light.
	ALBEDO = clamp(rgb, 0.0, 1.0);
	// Light added to the dusky sky, with a little of it covered.
	ALPHA = clamp(cover * 0.6, 0.0, 1.0);
}
