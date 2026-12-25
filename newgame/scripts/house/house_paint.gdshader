// The trophy house's paint: the town's (colored by vertex, rough, no shine) plus the movement of prizes and flags.
// UV2 is a corner's mark: its height over its prize's foot (a flag: its distance from the pole) and the code that says
// what moves it. The sums are house_motion.gd's, which says what every number means; house_paint.gd sets them.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_disabled;

uniform float clock = 0.0;
// 0 holds everything where it rests.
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
uniform float hop_seconds;
uniform float hop_squash;
uniform float hop_lift;
uniform float hop_crouch;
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

float turn(float id, vec2 per) {
	return fract(floor(id / id_color) * per.x + mod(id, id_color) * per.y);
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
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
	if (kind > 0.5 && moving > 0.5) {
		vec3 moved = vec3(0.0);
		if (kind > 2.5) {
			float out_there = far / flag_long;
			float wave = TAU * (flag_hz * clock - flag_waves * out_there + turn(id, phase_per));
			moved = vec3(0.0, flag_wave * sin(wave), flag_deep * cos(wave)) * out_there;
		} else {
			float period = period_least_s + period_spread_s * turn(id, period_per);
			float at = TAU * (clock / period + turn(id, phase_per));
			if (kind < 1.5) {
				moved.x = far * sway_slope * share * sin(at);
			} else {
				moved.y = -far * bob_squash * (0.5 - 0.5 * cos(at));
			}
			float u = (clock - hop.y) / hop_seconds;
			if (abs(hop.x - id) < 0.5 && u > 0.0 && u < 1.0) {
				float air = clamp((u - hop_crouch) / (1.0 - 2.0 * hop_crouch), 0.0, 1.0);
				moved.y += hop_lift * sin(PI * air) - far * hop_squash * sin(PI * u);
			}
		}
		if (cup) {
			float since = fract(clock / gleam_every_s + turn(id, phase_per)) * gleam_every_s;
			if (since < gleam_seconds) {
				along = VERTEX.x + gleam_slant * far;
				gleam_at = mix(-gleam_reach, gleam_reach, since / gleam_seconds);
			}
		}
		VERTEX += moved;
	}
}

void fragment() {
	float gleam = clamp(1.0 - abs(along - gleam_at) / gleam_wide, 0.0, 1.0);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), gleam * gleam_strength);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
