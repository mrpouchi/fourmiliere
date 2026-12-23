shader_type spatial;
// Spider silk: threads drawn as distances, so they stay fine and clean. Works on a flat square and
// on the funnel. INSTANCE_CUSTOM: x = 0 enemy web, 1 silk trap; y = how much is woven 0..1; z = seed;
// w = clock in seconds.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;

varying flat vec4 v_data;
varying vec3 v_at;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

float hash(float n) {
	return fract(sin(n * 91.345 + 7.1) * 47453.55);
}

// spoke number wrapped into 0..n-1
float ring_index(float i, float n) {
	return i < -0.5 ? i + n : i > n - 0.5 ? i - n : i;
}

float lean(float i, float n, float seed, bool trap) {
	return trap ? 0.0 : (hash(ring_index(i, n) + floor(seed * 9.0)) - 0.5) * 0.5;
}

void vertex() {
	v_data = INSTANCE_CUSTOM;
	v_at = VERTEX;
}

// opacity of a thread of half width w at distance d, dimmed instead of broken when under a pixel
float thread(float d, float w, float px) {
	float shown = max(w, px * 0.75);
	return clamp(0.5 + (shown - d) / px, 0.0, 1.0) * min(1.0, w / shown + 0.25);
}

void fragment() {
	bool trap = v_data.x > 0.5;
	float woven = v_data.y;
	float seed = v_data.z;
	vec2 p = v_at.xz * (trap ? 1.0 : 2.0);
	float len = length(p);
	float px = max(length(fwidth(p)) * 0.6, 0.0001);
	float n = trap ? 9.0 : 11.0;
	float turn = min((atan(p.y, p.x) + PI) / TAU, 0.99999) * n;
	// each spoke leans a little, so that no two gaps are alike: find the two spokes around this point
	float i = floor(turn);
	float part = turn - i;
	if (part < lean(i, n, seed, trap)) {
		i -= 1.0;
		part += 1.0;
	} else if (part > 1.0 + lean(i + 1.0, n, seed, trap)) {
		i += 1.0;
		part -= 1.0;
	}
	float lean_a = lean(i, n, seed, trap);
	float lean_b = lean(i + 1.0, n, seed, trap);
	float f = clamp((part - lean_a) / (1.0 + lean_b - lean_a), 0.0, 1.0);
	float gap = min(f, 1.0 - f) * (1.0 + lean_b - lean_a) / n * TAU * len;
	float spoke_end = trap ? 1.02 : 0.93 + 0.07 * hash(ring_index(f < 0.5 ? i : i + 1.0, n) + seed);
	float spokes = thread(gap, trap ? 0.013 : 0.011, px) * step(len, spoke_end * woven);
	// the turns sag between two spokes
	float sag = len * (1.0 + (trap ? 0.1 : 0.17) * 4.0 * f * (1.0 - f));
	float count = trap ? 9.0 : 6.5;
	float row = pow(sag, trap ? 0.8 : 0.9) * count;
	float near = abs(fract(row) - 0.5) / count;
	float ring = thread(near, trap ? 0.009 : 0.0085, px) * step(sag, 0.9 * woven) * step(trap ? 0.1 : 0.08, len);
	float web = max(spokes, ring);
	// dew where threads cross
	float bead = smoothstep(0.045, 0.015, length(vec2(gap, near))) * step(0.62, hash(floor(row) * 3.0 + i + seed)) * step(sag, 0.88 * woven);
	float sheet;
	vec3 c = lin(COLOR.rgb);
	if (trap) {
		sheet = 0.34 * smoothstep(1.0, 0.25, len) + 0.1;
		sheet *= step(sag, 0.92 * woven);
		float hole = smoothstep(0.24, 0.13, len);
		c = mix(c, lin(vec3(0.16, 0.1, 0.18)), hole);
		sheet = max(sheet, hole * 0.85);
	} else {
		sheet = 0.12 * smoothstep(0.95, 0.1, len) * step(sag, 0.9 * woven) + 0.35 * smoothstep(0.13, 0.05, len);
	}
	float glint = 0.5 + 0.5 * sin(v_data.w * 1.6 + p.x * 5.0 - p.y * 4.0);
	ALBEDO = c * (0.78 + 0.3 * web * glint) + vec3(0.5) * bead * glint;
	ALPHA = clamp(max(max(web * (trap ? 0.95 : 0.8), sheet), bead * 0.9), 0.0, 1.0) * COLOR.a;
}
