// Painted wood and stone: colors by vertex, baked soft shade in the color's alpha, a soft shine and a light edge.
// It also places the twelve parts and turns the sails, so that the whole model stays one mesh and one draw.
// The fireworks color it through burst_at and burst_light (no light nodes, so no extra drawing).
shader_type spatial;

uniform vec3 hub;
uniform vec3 axle = vec3(0.0, 0.0, 1.0);
uniform float sail_angle = 0.0;
// Bit i set: part i turns around the hub and the axle.
uniform int spin_parts = 0;
// Three rows of each part's own place, twelve parts.
uniform vec4 rows[36];
// A one-color animal: bit i set, part i comes in its piece's color and its own paint runs down over it.
uniform int paint_parts = 0;
// Per part: the piece's color, and in w the height (the part's own, unmoved) the own paint has run down to.
uniform vec4 part_paint[12];
// How high the running paint's soft edge is.
uniform float run_soft = 1.0;
// The same for the marked face (eyes, smile), which keeps the piece's color until the end of it all.
uniform float face_paint = 0.0;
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
// Only for the mobile renderer at dusk (shape_evening.gd, passes): Compatibility's sun and sky light, then the ones
// this renderer is lit with, all linear; and the way to the sun.
uniform vec3 passes[4];
uniform vec3 sun_to = vec3(0.0, 1.0, 0.0);

const float WRAP = 0.2;
const float SHINE = 0.1;
const float EDGE_LIGHT = 0.12;

// Everything that comes from the vertex colors and the lights we place ourselves is worked out here, at the corners:
// the pixels are many, and with shadows each is drawn twice (the sun's second pass).
varying vec3 base;
varying vec3 shines;
varying float open_to_sky;

vec3 around_axle(vec3 p, float angle) {
	return p * cos(angle) + cross(axle, p) * sin(angle) + axle * dot(axle, p) * (1.0 - cos(angle));
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 to_srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

void vertex() {
	int part = int(UV.x + 0.5);
	float accent = UV.y;
	float glow = UV2.y;
	vec4 a = rows[part * 3];
	vec4 b = rows[part * 3 + 1];
	vec4 c = rows[part * 3 + 2];
	vec4 p = vec4(VERTEX, 1.0);
	float unmoved_y = VERTEX.y;
	VERTEX = vec3(dot(a, p), dot(b, p), dot(c, p));
	// The normal's own matrix: right for a part that is still flat, too.
	NORMAL = normalize(vec3(dot(cross(b.xyz, c.xyz), NORMAL), dot(cross(c.xyz, a.xyz), NORMAL),
			dot(cross(a.xyz, b.xyz), NORMAL)));
	if (((spin_parts >> part) & 1) == 1) {
		VERTEX = hub + around_axle(VERTEX - hub, sail_angle);
		NORMAL = around_axle(NORMAL, sail_angle);
	}
	if (UV2.x > 0.5 && winner.a < 0.5) {
		VERTEX = hub - axle * 8.0;
	}
	vec3 at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// The normal and the way to the eye as the pixels will see them.
	vec3 normal = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec3 view = -normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 paint = COLOR.rgb;
	if (accent > 0.0 && winner.a > 0.5) {
		paint = accent > 1.0 ? mix(winner.rgb, vec3(1.0), accent - 1.0) : winner.rgb * accent;
	}
	if (((paint_parts >> part) & 1) == 1) {
		float own = UV2.x < -0.5 ? face_paint
				: clamp((unmoved_y - part_paint[part].w) / run_soft + 0.5, 0.0, 1.0);
		paint = mix(part_paint[part].rgb, paint, own);
	}
	base = paint * COLOR.a;
	// The sky is over the model's own head, however its stand is turned toward the camera.
	vec3 up = normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[1].xyz, 0.0)).xyz);
	float sky = 0.5 + 0.5 * dot(normal, up);
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0);
	shines = base * edge * sky * EDGE_LIGHT + paint * (glow > 0.9 ? window_light : glow * cloth_light);
	for (int i = 0; i < 3; i++) {
		vec3 way = burst_at[i] - at_world;
		float near = 1.0 / (1.0 + dot(way, way) * 0.0011);
		// Bent toward the camera, so that a burst behind the model still tints what is seen.
		vec3 toward = normalize((VIEW_MATRIX * vec4(way + INV_VIEW_MATRIX[2].xyz * 52.0, 0.0)).xyz);
		float facing = clamp(dot(normal, toward) * 0.8 + 0.2, 0.0, 1.0);
		shines += (base * 0.8 + 0.2) * burst_light[i] * facing * facing * near;
	}
	// Not on the windows, which stay the brightest. The baked shade stays in it.
	if (own_light > 0.0 && glow <= 0.9) {
		vec3 linear = to_linear(paint);
		float own = max(dot(linear, vec3(0.2126, 0.7152, 0.0722)), 0.001);
		vec3 shine = min(linear * ((own_least + own_share * own) / own), vec3(1.0)) * COLOR.a * own_light;
		// The rest of the shine is sRGB, so this is too.
		shines += to_srgb(shine);
	}
	// Last, so that the edge, the windows and the bursts glow as before.
	base *= dusk_lift * (glow > 0.9 ? window_paint : 1.0);
	// Less of the all-around light from below than from the sky.
	open_to_sky = mix(0.7, 1.0, sky);
	// Everything above is sRGB, which is what Compatibility takes as ALBEDO and EMISSION. The mobile renderer (the
	// iPhone's) takes both as linear light.
	if (!OUTPUT_IS_SRGB) {
		base = to_linear(base);
		shines = to_linear(shines);
		// Compatibility shows the sky light with the toy's own shine, and the sun's pass added to that as the screen
		// shows both. A lit corner gets as much more shine here as brings this one sum to that.
		float facing = clamp((dot(normal, normalize((VIEW_MATRIX * vec4(sun_to, 0.0)).xyz)) + WRAP) / (1.0 + WRAP),
				0.0, 1.0);
		if (dot(passes[0], passes[0]) > 0.0) {
			vec3 both = to_srgb(base * passes[1] * open_to_sky + shines) + to_srgb(base * passes[0] * facing);
			shines = max(to_linear(both) - base * (passes[3] * open_to_sky + passes[2] * facing), vec3(0.0));
		}
	}
}

// The sun's added pass runs this too; the compiler drops what that pass does not use.
void fragment() {
	ALBEDO = base;
	ROUGHNESS = 0.6;
	SPECULAR = 0.0;
	EMISSION = shines;
	AO = open_to_sky;
}

void light() {
	float facing = clamp((dot(NORMAL, LIGHT) + WRAP) / (1.0 + WRAP), 0.0, 1.0);
	vec3 arriving = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += facing * arriving;
	// The 24th power (the shine's size) by multiplying: 8th, 16th, then both.
	float d = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	float d2 = d * d;
	float d4 = d2 * d2;
	float d8 = d4 * d4;
	float shine = d8 * d8 * d8;
	SPECULAR_LIGHT += shine * SHINE * facing * arriving;
}
