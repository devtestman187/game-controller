// The trophy house's paint: the town's (colored by vertex, rough, no shine) plus the movement of prizes and flags.
// UV2 is a corner's mark: its height over its prize's foot (a flag: its distance from the pole) and the code that says
// what moves it. CUSTOM0 is a prize's corner's spin: the axis it turns about and the lift of its hop, in 4 bytes.
// The sums are house_motion.gd's, which says what every number means; house_paint.gd sets them.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_disabled;

uniform float clock = 0.0;
// 1 moves, 0 rests; in between while the street comes to rest or starts again.
uniform float moving = 1.0;
// The id of the hopping prize and the clock at its start.
uniform vec2 hop = vec2(-1.0, 0.0);

uniform float id_color;
uniform float kind_step;
uniform float gleam_step;
uniform float share_span;
uniform float sway_slope;
uniform float bob_squash;
uniform float period_least_s;
uniform float period_spread_s;
uniform vec2 period_per;
uniform vec2 phase_per;
uniform float depth_kept;
uniform float turn_flat;
uniform float light_depth;
uniform float turn_most;
uniform float shown_most;
uniform float turn_period_least_s;
uniform float turn_period_spread_s;
uniform vec2 turn_period_per;
uniform vec2 turn_phase_per;
uniform float pivot_reach;
uniform float pivot_steps;
uniform float lift_steps;
uniform float hop_lift_most;
uniform float hop_seconds;
uniform float hop_crouch;
uniform float hop_squash;
uniform float hop_tuck;
uniform float hop_land;
uniform float hop_spring;
uniform float gleam_every_s;
uniform float gleam_seconds;
uniform float gleam_slant;
uniform float gleam_reach;
uniform float gleam_wide;
uniform float gleam_strength;
uniform float flag_wave;
uniform float flag_deep;
uniform float flag_hz;
uniform float flag_waves;
uniform float flag_long;

// Where a cup's corner lies along the gleam's way, and where the gleam is now; -100 on everything else.
varying float along;
varying flat float gleam_at;

// A number from 0 to 1 that differs from prize to prize.
float each(float id, vec2 per) {
	return fract(floor(id / id_color) * per.x + mod(id, id_color) * per.y);
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// How far into the air time, and the share of its height a hopping prize has lost, u into its hop.
float air_part(float u) {
	return clamp((u - hop_crouch) / (1.0 - 2.0 * hop_crouch), 0.0, 1.0);
}

float squash(float u) {
	if (u < hop_crouch) {
		return hop_squash * sin(PI / 2.0 * u / hop_crouch);
	}
	if (u > 1.0 - hop_crouch) {
		return hop_land * sin(PI * (u - 1.0 + hop_crouch) / hop_crouch);
	}
	float air = air_part(u);
	return hop_squash * (1.0 - smoothstep(0.0, hop_spring, air)) + hop_tuck * sin(PI * air);
}

void vertex() {
	// The iPhone's renderer takes vertex colors as linear light; the other one takes them as they are.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
	along = 0.0;
	gleam_at = -100.0;
	float code = floor(UV2.y);
	float share = (UV2.y - code) / share_span;
	bool cup = code >= gleam_step;
	code = mod(code, gleam_step);
	float kind = floor(code / kind_step);
	float id = mod(code, kind_step);
	float far = UV2.x;
	if (kind > 0.5 && moving > 0.0) {
		if (kind > 2.5) {
			float out_there = far / flag_long;
			float wave = TAU * (flag_hz * clock - flag_waves * out_there + each(id, phase_per));
			VERTEX += vec3(0.0, flag_wave * sin(wave), flag_deep * cos(wave)) * out_there * moving;
		} else {
			if (cup) {
				float since = fract(clock / gleam_every_s + each(id, phase_per)) * gleam_every_s;
				if (since < gleam_seconds) {
					along = VERTEX.x + gleam_slant * far;
					gleam_at = mix(-gleam_reach, gleam_reach, since / gleam_seconds);
				}
			}
			vec4 spin = floor(CUSTOM0 * 255.0 + 0.5);
			vec2 axis = (vec2(spin.r * 16.0 + floor(spin.g / 16.0), mod(spin.g, 16.0) * 256.0 + spin.b)
					* 2.0 / pivot_steps - 1.0) * pivot_reach;
			float turn_period = turn_period_least_s + turn_period_spread_s * each(id, turn_period_per);
			float angle = turn_most * sin(TAU * (clock / turn_period + each(id, turn_phase_per))) * moving;
			float u = (clock - hop.y) / hop_seconds;
			bool hopping = abs(hop.x - id) < 0.5 && u > 0.0 && u < 1.0;
			float wide = 1.0;
			if (hopping) {
				// Once round; coming to rest, the short way.
				float full = TAU * smoothstep(0.0, 1.0, air_part(u));
				angle += full < PI ? full * moving : TAU - (TAU - full) * moving;
				wide -= hop_tuck * sin(PI * air_part(u)) * moving;
			}
			// Turned away, the front half shows again (shown_rad): the statues have no back.
			angle = clamp(mod(angle + PI / 2.0, PI) - PI / 2.0, -shown_most, shown_most);
			float c = cos(angle);
			float s = sin(angle);
			float across = VERTEX.x - axis.x;
			float back = (VERTEX.z - axis.y) / depth_kept;
			VERTEX.x = axis.x + wide * (across * c + back * s);
			VERTEX.z = axis.y + wide * depth_kept * (back * c - turn_flat * across * s);
			float back_way = NORMAL.z * light_depth;
			NORMAL = normalize(vec3(NORMAL.x * c + back_way * s, NORMAL.y, (back_way * c - NORMAL.x * s) / light_depth));
			float period = period_least_s + period_spread_s * each(id, period_per);
			float swing = TAU * (clock / period + each(id, phase_per));
			if (kind < 1.5) {
				VERTEX.x += far * sway_slope * share * sin(swing) * moving;
			} else {
				VERTEX.y -= far * bob_squash * (0.5 - 0.5 * cos(swing)) * moving;
			}
			if (hopping) {
				float lift = spin.a * hop_lift_most / lift_steps;
				VERTEX.y += (lift * sin(PI * air_part(u)) - far * squash(u)) * moving;
			}
		}
	}
}

void fragment() {
	float gleam = clamp(1.0 - abs(along - gleam_at) / gleam_wide, 0.0, 1.0);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), gleam * gleam_strength * moving);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
