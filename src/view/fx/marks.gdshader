shader_type spatial;
// Signs drawn on the ground: target, charge lanes, landing circles, arrows, rings of light. Each is
// a distance to a line, so edges stay sharp at any size. A dark seam under every line keeps it
// readable on pale floors. The copy's scale is the size of the sign in tiles; -Z is its far end.
// INSTANCE_CUSTOM: x = kind, y = progress 0..1, z = clock in seconds, w = free.
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;

varying flat vec4 v_data;
varying flat vec2 v_half;
varying vec2 v_p;
varying vec2 v_room;   // where in the room, in tiles

const float LINE = 0.032;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

void vertex() {
	v_data = INSTANCE_CUSTOM;
	v_room = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_half = 0.5 * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	v_p = (UV - 0.5) * 2.0 * v_half;
}

float cover(float d) {
	return clamp(0.5 - d / max(fwidth(d), 0.0001), 0.0, 1.0);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

vec2 turned(vec2 p, float a) {
	return vec2(cos(a) * p.x - sin(a) * p.y, sin(a) * p.x + cos(a) * p.y);
}

// four corners closing on the target; w = 1 when they are still far, 0 when locked
vec2 bracket(vec2 p) {
	float r = v_half.x - 0.16;
	p = turned(p, v_data.z);
	float a = atan(p.y, p.x);
	float cell = mod(a + PI * 0.25, PI * 0.5) - PI * 0.25;
	vec2 q = vec2(cos(cell), sin(cell)) * length(p);
	float half_arc = 0.47;
	vec2 end = vec2(cos(half_arc), sin(half_arc)) * r;
	float arc = abs(cell) < half_arc ? abs(length(q) - r) : length(vec2(q.x, abs(q.y)) - end);
	float hook = segment(vec2(q.x, abs(q.y)), end, end * (1.0 + 0.11 / r));
	float beat = 0.02 * sin(v_data.y * 6.0);
	vec2 t = q - vec2(r - 0.13 + beat, 0.0);
	float tip = max(abs(t.y) * 0.86 + t.x * 0.5 - 0.035, -t.x - 0.055);
	return vec2(min(min(arc, hook) - LINE, tip), 1.0);
}

// distance to the outline of a lane with a pointed end, from z = +half (start) to -half (end)
float lane_shape(vec2 p, float w, float tip) {
	float y = p.y + v_half.y;
	float side = min(w, y * w / tip);
	return max((abs(p.x) - side) * (y < tip ? tip / length(vec2(tip, w)) : 1.0), p.y - v_half.y);
}

void fragment() {
	int kind = int(v_data.x + 0.5);
	float k = v_data.y;
	float clock = v_data.z;
	vec2 p = v_p;
	float line = 0.0;      // the drawing itself
	float seam = 0.0;      // dark border around it
	float fill = 0.0;      // see-through area
	float shine = 0.0;     // light added, no seam
	if (kind == 0) {
		float d = bracket(p).x;
		line = cover(d);
		seam = cover(d - 0.03);
	} else if (kind == 1 || kind == 3) {
		// charge lane; kind 3 has the broad head of an arrow
		float along = clamp((v_half.y - p.y) / (2.0 * v_half.y), 0.0, 1.0);
		float w = v_half.x - 0.07;
		float d = lane_shape(p, w, kind == 3 ? w * 1.5 : w * 0.95);
		if (kind == 3) {
			float neck = step(-v_half.y + w * 1.5, p.y);
			d = max(d, mix(d, abs(p.x) - w * (0.34 + 0.24 * along), neck));
		}
		float born = smoothstep(0.0, 0.16, along);
		line = cover(abs(d + LINE) - LINE) * born;
		seam = cover(abs(d + LINE) - LINE - 0.03) * born;
		float inside = cover(d + 0.05);
		float run = (v_half.y - p.y) - clock * 2.4 + abs(p.x) * 0.9;
		float wide = kind == 3 ? 0.5 : 0.62;
		float notch = abs(fract(run / wide) - 0.5) * wide;
		float front = smoothstep(k + 0.02, k - 0.05, along);
		fill = inside * born * (0.12 + 0.3 * front + 0.34 * cover(notch - 0.075) * (0.35 + 0.65 * front));
	} else if (kind == 2) {
		// circle that fills up to its edge: when it is full the blow lands
		float r = v_half.x - 0.07;
		float len = length(p);
		float d = abs(len - r + LINE) - LINE;
		line = cover(d);
		seam = cover(d - 0.03);
		float inner = r * k;
		fill = cover(len - r) * 0.09 + cover(len - inner) * (0.05 + 0.3 * smoothstep(inner - 0.8, inner, len));
		float a = atan(p.y, p.x) + clock * 0.5;
		float ticks = floor(r * 7.0);
		float t = abs(fract(a / TAU * ticks) - 0.5) * TAU / ticks * len;
		line = max(line, cover(max(t - 0.028, abs(len - r + 0.17) - 0.055)) * 0.8);
	} else if (kind == 4) {
		// dive line: a running dash on each side and a cross where it ends
		float y = v_half.y - p.y;
		float w = v_half.x - 0.09;
		vec2 at = vec2(p.x, -v_half.y + v_half.x);
		vec2 q = vec2(p.x, p.y + v_half.y - v_half.x);
		float body = step(0.0, q.y - w * 0.8);
		float dash = abs(fract((y - clock * 3.0) / 0.55) - 0.5) * 0.55 - 0.17;
		float rail = max(abs(abs(p.x) - w * 0.42) - LINE, dash);
		float ring = abs(length(q) - w * 0.72) - LINE;
		float cross_d = max(min(abs(q.x), abs(q.y)) - LINE, abs(length(q) - w * 0.72) - 0.14);
		float born = smoothstep(0.0, 0.8, y);
		float d = min(mix(1.0, rail, body), min(ring, cross_d));
		line = cover(d) * born;
		seam = cover(d - 0.03) * born;
		float front = step(1.0 - y / (2.0 * v_half.y), 1.0) * step(y / (2.0 * v_half.y), k);
		fill = cover(abs(p.x) - w * 0.42) * body * born * (0.06 + 0.22 * front) + cover(length(q) - w * 0.72 * k) * 0.3;
	} else if (kind == 5) {
		// a ring of light, sharp outside and trailing inside; w = its depth in tiles
		float r = v_half.x - 0.05;
		float d = length(p) - r;
		float tail = smoothstep(-v_data.w, 0.0, d) * cover(d);
		shine = tail * tail * 0.55 + cover(abs(d + 0.03) - 0.03) * 0.75;
	} else {
		// a wave of light: soft on both sides
		float d = (length(p) - v_half.x + v_data.w) / v_data.w;
		shine = exp(-d * d * 7.0) * (1.0 - smoothstep(0.75, 1.0, d));
	}
	vec3 c = lin(COLOR.rgb);
	// signs stop at the walls instead of showing in the passages behind the doors
	vec2 out_by = abs(v_room - vec2(8.5, 4.5)) - vec2(8.5, 4.5);
	float a = COLOR.a * smoothstep(0.35, 0.0, max(out_by.x, out_by.y));
	float solid = max(line, fill) * a;
	float under = seam * (1.0 - line) * 0.55 * a;
	vec3 hot = mix(c, vec3(1.0, 0.92, 0.8), line * 0.18);
	ALBEDO = hot * solid + c * shine * a;
	ALPHA = clamp(solid + under * (1.0 - solid), 0.0, 1.0);
}
