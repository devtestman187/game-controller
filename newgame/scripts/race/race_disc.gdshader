// A player's disc, lit as the kit's one material lights the rest: matte, colored by vertex. A corner marked in UV.x
// shows its instance's color in place of its own, so that one mesh serves every seat and the rim stays white.
shader_type spatial;
render_mode specular_disabled;

void vertex() {
	if (UV.x > 0.5) {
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
