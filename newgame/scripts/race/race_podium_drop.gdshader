// A drop or puff of the Rally's ending: a card that faces the camera, round with a soft rim, sized by its instance.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]);
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92,
			vec3(lessThan(COLOR.rgb, vec3(0.04045))));
	}
}

void fragment() {
	float out_from_middle = length(UV * 2.0 - 1.0);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (1.0 - smoothstep(0.6, 1.0, out_from_middle));
}
