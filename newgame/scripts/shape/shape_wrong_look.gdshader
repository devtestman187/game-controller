// The one see-through paint of what lies wrong on a board (shape_wrong_look.gd): the pieces, lit as the board is, and
// the X badges on them, unlit. Each piece and each badge has its own share of the change, so one material does for all.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_disabled;

// A piece: 0 as its own paint, 1 see-through and reddish. Below 0 it is a badge, as strong as its copy's alpha.
instance uniform float gone = -1.0;
// Given as sRGB numbers, as the vertex colors are.
uniform vec3 red;
uniform float red_share;
uniform float opacity;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void fragment() {
	ROUGHNESS = 1.0;
	vec3 color = gone < 0.0 ? COLOR.rgb : mix(COLOR.rgb, red, red_share * gone);
	// The iPhone's renderer takes linear light; the other one takes the colors as they are.
	if (!OUTPUT_IS_SRGB) {
		color = to_linear(color);
	}
	if (gone < 0.0) {
		if (COLOR.a <= 0.0) {
			// It writes depth, and would hide a toy's ring.
			discard;
		}
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = color;
		ALPHA = COLOR.a;
	} else {
		ALBEDO = color;
		ALPHA = mix(1.0, opacity, gone);
	}
}
