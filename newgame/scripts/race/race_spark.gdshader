// One spark burst: a single triangle that holds a circle of radius 1, with 14 pointed rays cut out of it. Each ray is a
// yellow point inside a dark edge, and everything else is thrown away, so no blending is needed.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// The yellow inside and the dark edge around the rays; race_sparks.gd sets the edge to the kit's ink.
uniform vec4 yellow_color : source_color = vec4(1.0, 0.8235, 0.2471, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1216, 0.1412, 0.1882, 1.0);

// The ray layout in the mesh's units (the circle has radius 1): rays start at 0.45, the even ones reach 1.0 and the
// odd ones 0.86. The yellow stops 0.1 short of each tip.
const float RAYS = 14.0;
const float RAY_FROM = 0.45;
const float RAY_TIP = 1.0;
const float RAY_SHORT_TIP = 0.86;
const float TOP_CUT = 0.1;
// Half the width at a ray's base: the dark edge is 0.12, the yellow inside it 0.07, so the edge shows at least 0.04.
const float EDGE_HALF = 0.12;
const float TOP_HALF = 0.07;

varying vec2 plane_at;

void vertex() {
	plane_at = VERTEX.xy;
}

// Along the ray's axis the point is `along` from the burst's middle, and `across` to one side of it.
void fragment() {
	float r = length(plane_at);
	float angle = atan(plane_at.y, plane_at.x);
	float step_angle = 6.2831853 / RAYS;
	float slot = floor(angle / step_angle + 0.5);
	float across = abs(r * sin(angle - slot * step_angle));
	float along = r * cos(angle - slot * step_angle);
	float tip = mod(mod(slot, RAYS), 2.0) < 0.5 ? RAY_TIP : RAY_SHORT_TIP;
	float edge_s = (along - RAY_FROM) / (tip - RAY_FROM);
	float top_s = (along - RAY_FROM) / (tip - TOP_CUT - RAY_FROM);
	bool in_edge = along >= RAY_FROM && along <= tip && across <= EDGE_HALF * (1.0 - edge_s);
	bool in_top = along >= RAY_FROM && along <= tip - TOP_CUT && across <= TOP_HALF * (1.0 - top_s);
	if (in_top) {
		ALBEDO = yellow_color.rgb;
	} else if (in_edge) {
		ALBEDO = edge_color.rgb;
	} else {
		discard;
	}
	ROUGHNESS = 1.0;
}
