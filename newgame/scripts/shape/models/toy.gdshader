// Painted wood and stone: colors by vertex, baked soft shade in the color's alpha, a soft shine and a light edge.
// It also places the twelve parts and turns the sails, so that the whole model stays one mesh and one draw.
// The fireworks color it through burst_at and burst_light (no light nodes, so no extra drawing).
shader_type spatial;

uniform vec3 hub;
uniform vec3 axle = vec3(0.0, 0.0, 1.0);
uniform float sail_angle = 0.0;
// Three rows of each part's own place, twelve parts.
uniform vec4 rows[36];
// The winner's color; an alpha of 0 is the finished model in its own colors.
uniform vec4 winner = vec4(0.0);
// The lit windows, and apart from them the light that comes through the sails' cloth.
uniform float window_light = 0.35;
uniform float cloth_light = 0.35;
// Dusk's light alone would leave the toy nearly black; this brightens what the sun and the sky light show of it.
uniform vec3 dusk_lift = vec3(1.0);
// Each firework's place in the world, and its color times its strength now; black is none.
uniform vec3 burst_at[3];
uniform vec3 burst_light[3];
// The toy's own soft light at dusk, 0 by day: a linear luminance of own_least and own_share of the paint's own.
uniform float own_light = 0.0;
uniform float own_least = 0.0;
uniform float own_share = 0.0;
// How much of the windows' paint the sun and sky still light; 0 leaves only their own warm light.
uniform float window_paint = 1.0;

const float WRAP = 0.2;
const float SHINE = 0.1;
const float SHINE_SIZE = 24.0;
const float EDGE_LIGHT = 0.12;

varying float accent;
varying float glow;
varying vec3 at_world;

vec3 around_axle(vec3 p, float angle) {
	return p * cos(angle) + cross(axle, p) * sin(angle) + axle * dot(axle, p) * (1.0 - cos(angle));
}

void vertex() {
	int part = int(UV.x + 0.5);
	accent = UV.y;
	glow = UV2.y;
	vec4 a = rows[part * 3];
	vec4 b = rows[part * 3 + 1];
	vec4 c = rows[part * 3 + 2];
	vec4 p = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(a, p), dot(b, p), dot(c, p));
	// The normal's own matrix: right for a part that is still flat, too.
	NORMAL = normalize(vec3(dot(cross(b.xyz, c.xyz), NORMAL), dot(cross(c.xyz, a.xyz), NORMAL),
			dot(cross(a.xyz, b.xyz), NORMAL)));
	if (part >= 2 && part <= 6) {
		VERTEX = hub + around_axle(VERTEX - hub, sail_angle);
		NORMAL = around_axle(NORMAL, sail_angle);
	}
	if (UV2.x > 0.5 && winner.a < 0.5) {
		VERTEX = hub - axle * 8.0;
	}
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (accent > 0.0 && winner.a > 0.5) {
		paint = accent > 1.0 ? mix(winner.rgb, vec3(1.0), accent - 1.0) : winner.rgb * accent;
	}
	ALBEDO = paint * COLOR.a;
	ROUGHNESS = 0.6;
	SPECULAR = 0.0;
	// The sky is over the model's own head, however its stand is turned toward the camera.
	vec3 up = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[1].xyz, 0.0)).xyz);
	float sky = 0.5 + 0.5 * dot(NORMAL, up);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * edge * sky * EDGE_LIGHT + paint * (glow > 0.9 ? window_light : glow * cloth_light);
	for (int i = 0; i < 3; i++) {
		vec3 way = burst_at[i] - at_world;
		float near = 1.0 / (1.0 + dot(way, way) * 0.0011);
		// Bent toward the camera, so that a burst behind the model still tints what is seen.
		vec3 toward = normalize((VIEW_MATRIX * vec4(way + INV_VIEW_MATRIX[2].xyz * 52.0, 0.0)).xyz);
		float facing = clamp(dot(NORMAL, toward) * 0.8 + 0.2, 0.0, 1.0);
		EMISSION += (ALBEDO * 0.8 + 0.2) * burst_light[i] * facing * facing * near;
	}
	// Not on the windows, which stay the brightest. The baked shade stays in it.
	if (own_light > 0.0 && glow <= 0.9) {
		vec3 linear = mix(paint / 12.92, pow((paint + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), paint));
		float own = max(dot(linear, vec3(0.2126, 0.7152, 0.0722)), 0.001);
		vec3 shine = min(linear * ((own_least + own_share * own) / own), vec3(1.0)) * COLOR.a * own_light;
		// Compatibility takes EMISSION as sRGB, like ALBEDO.
		if (OUTPUT_IS_SRGB) {
			shine = mix(shine * 12.92, 1.055 * pow(shine, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), shine));
		}
		EMISSION += shine;
	}
	// Last, so that the edge, the windows and the bursts glow as before.
	ALBEDO *= dusk_lift * (glow > 0.9 ? window_paint : 1.0);
	// Less of the all-around light from below than from the sky.
	AO = mix(0.7, 1.0, sky);
}

void light() {
	float facing = clamp((dot(NORMAL, LIGHT) + WRAP) / (1.0 + WRAP), 0.0, 1.0);
	vec3 arriving = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += facing * arriving;
	float shine = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), SHINE_SIZE);
	SPECULAR_LIGHT += shine * SHINE * facing * arriving;
}
