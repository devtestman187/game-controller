// The pale floors over a tower (house_pale.gd): colored by vertex, unshaded and see-through by the albedo's alpha.
// UV2 is a corner's mark: which floor it belongs to and that floor's foot. A floor that has grown only partly is
// squashed to its foot by that share, one not yet begun to a point.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

uniform vec4 albedo = vec4(1.0);
// How many floors stand, the last one part grown.
uniform float grown = 0.0;
// The middle of a shine that crosses the floors, as a height over their foot; far below them for none.
uniform float glint = -100.0;
// How far it reaches over and under its middle (house_last.gd SHINE_HALF), and how much of it is the shine's color.
const float GLINT_HALF = 0.7;
const float GLINT_MIX = 0.75;
const vec3 GLINT_COLOR = vec3(1.0, 0.98, 0.9);
varying float height;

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
	height = VERTEX.y;
}

void fragment() {
	float shine = (1.0 - smoothstep(0.0, GLINT_HALF, abs(height - glint))) * GLINT_MIX;
	ALBEDO = mix(COLOR.rgb, GLINT_COLOR, shine);
	ALPHA = mix(COLOR.a, 1.0, shine) * albedo.a;
}
