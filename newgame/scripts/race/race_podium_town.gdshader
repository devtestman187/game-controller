// The town round the Rally's ending, in the meshes and draws the race has anyway: as the evening falls (show) the
// windows glow warm and the trees and houses keep a little of their own color, so that they can be told apart.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform float show = 0.0;
// The windows' color by day, as the houses are built, and what glows in it.
uniform vec3 window_day;
uniform vec3 window_warm;
// How much of its day color everything else gives off.
uniform float fill = 0.0;

vec3 to_linear(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, vec3(lessThan(c, vec3(0.04045))));
}

vec3 to_srgb(vec3 c) {
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, vec3(lessThan(c, vec3(0.0031308))));
}

void fragment() {
	vec3 day = to_linear(COLOR.rgb);
	// Colors are kept in 8 bits.
	float window = step(distance(COLOR.rgb, window_day), 0.02);
	vec3 lit = day * (1.0 - window * show);
	vec3 own = mix(day * fill, to_linear(window_warm), window) * show;
	ALBEDO = OUTPUT_IS_SRGB ? to_srgb(lit) : lit;
	EMISSION = OUTPUT_IS_SRGB ? to_srgb(own) : own;
	ROUGHNESS = 1.0;
}
