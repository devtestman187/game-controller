// The pale floors over a tower (house_pale.gd): colored by vertex, unshaded and see-through by the albedo's alpha.
// UV2 is a corner's mark: which floor it belongs to and that floor's foot. A floor that has grown only partly is
// squashed to its foot by that share, one not yet begun to a point.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

uniform vec4 albedo = vec4(1.0);
// How many floors stand, the last one part grown.
uniform float grown = 0.0;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	// The iPhone's renderer takes vertex colors as linear light; the other one takes them as they are.
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
	float share = clamp(grown - UV2.x, 0.0, 1.0);
	if (share > 0.0) {
		VERTEX.y = UV2.y + (VERTEX.y - UV2.y) * share;
	} else {
		VERTEX = vec3(0.0, UV2.y, 0.0);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * albedo.a;
}
