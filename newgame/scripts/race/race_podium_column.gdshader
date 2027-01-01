// The stream of the Rally's ending: see-through, fading toward its sides so that it has no hard edge.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92,
			vec3(lessThan(COLOR.rgb, vec3(0.04045))));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * smoothstep(0.0, 0.75, abs(dot(normalize(NORMAL), normalize(VIEW))));
}
