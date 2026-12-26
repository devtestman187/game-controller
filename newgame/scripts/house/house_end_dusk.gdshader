// The evening behind the houses at the party's end: the dusk color over the picture, fading out toward the lawn.
// Compatibility mixes colors as the screen shows them, the mobile renderer mixes linear light and would leave the same
// sheet pale and gray. So on the mobile renderer the sheet works out what the mix on the screen comes to over the
// scene's middle tone, and gives that in linear light.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha, fog_disabled;

uniform vec3 dusk;
uniform float dark = 0.0;
// Down this share of the sheet the evening is full.
uniform float full_to = 0.6;
// The middle tone of what is behind the sheet: sky, hills and the far houses.
uniform vec3 behind;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void fragment() {
	float a = dark * clamp((1.0 - UV.y) / (1.0 - full_to), 0.0, 1.0);
	vec3 rgb = dusk * a;
	float covered = a;
	if (!OUTPUT_IS_SRGB) {
		covered = 1.0 - pow(1.0 - a, 2.2);
		rgb = max(to_linear(rgb + behind * (1.0 - a)) - to_linear(behind) * (1.0 - covered), vec3(0.0));
	}
	ALBEDO = rgb;
	ALPHA = covered;
}
