// The Rally's ending's show light: as the evening falls (show), what wears this goes over from the race's light to its
// own day color, lit from the front and a little above whatever the sky does. The same in both renderers: the sums are
// made in linear light and only encoded for the renderer that wants it (Compatibility).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform float show = 0.0;
// How much of the day's color the show light gives: 1 for what stands on the podium, less for the whale.
uniform float strength = 1.0;
uniform vec3 light_way;
// What a face turned from the light keeps.
uniform float side_shade = 0.6;
uniform vec3 tint = vec3(1.0);

varying vec3 world_normal;

vec3 to_linear(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, vec3(lessThan(c, vec3(0.04045))));
}

vec3 to_srgb(vec3 c) {
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, vec3(lessThan(c, vec3(0.0031308))));
}

void vertex() {
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 day = to_linear(COLOR.rgb);
	float facing = smoothstep(-0.2, 0.6, dot(normalize(world_normal), light_way));
	vec3 lit = day * (1.0 - show);
	vec3 own = day * mix(side_shade, 1.0, facing) * tint * strength * show;
	ALBEDO = OUTPUT_IS_SRGB ? to_srgb(lit) : lit;
	EMISSION = OUTPUT_IS_SRGB ? to_srgb(own) : own;
	ROUGHNESS = 1.0;
}
