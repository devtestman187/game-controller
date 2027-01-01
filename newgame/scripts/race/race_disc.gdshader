// What lies under a car, lit as the kit's one material lights the rest: matte, colored by vertex. A corner marked in
// UV.x shows its instance's color in place of its own, so that one mesh serves every seat: marked 1 that color as it
// is (the rim), marked 2 paled with white (the middle). The computer cars' shadow has no marks and keeps its own color.
shader_type spatial;
render_mode specular_disabled, world_vertex_coords;

// Over the road and all that is painted on it (the start line, the highest, is at 0.09). A car at a ramp's foot tips
// its ground's low end under the road: no point goes lower than this.
const float LOWEST = 0.1;
// What keeps two that are held there, and a disc's middle and its rim, at heights of their own, so that they don't
// flicker: a step for each instance, and one for the middle.
const float EACH_UP = 0.012;
const float FILL_UP = 0.006;

// How much of the instance's color the middle keeps over white (race_grounds.gd sets it).
uniform float pale_share = 1.0;

void vertex() {
	VERTEX.y = max(VERTEX.y, LOWEST + EACH_UP * float(INSTANCE_ID) + FILL_UP * step(1.5, UV.x));
	if (UV.x > 1.5) {
		COLOR.rgb = mix(vec3(1.0), INSTANCE_CUSTOM.rgb, pale_share);
	} else if (UV.x > 0.5) {
		COLOR.rgb = INSTANCE_CUSTOM.rgb;
	}
	// The colors are sRGB, as the kit's material reads them.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
