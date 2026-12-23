shader_type spatial;
// What effects leave on the ground, under every shadow: acid splashes and pools, scorched earth,
// cracks. INSTANCE_CUSTOM: x = kind, y = age 0..1, z = seed, w = clock in seconds.
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;

varying flat vec4 v_data;
varying vec2 v_p;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

void vertex() {
	v_data = INSTANCE_CUSTOM;
	v_p = (UV - 0.5) * 2.0;
}

float cover(float d) {
	return clamp(0.5 - d / max(fwidth(d), 0.0001), 0.0, 1.0);
}

// union of two distances that melt into each other over [k]
float blend(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float hash(float n) {
	return fract(sin(n * 91.345 + 7.1) * 47453.55);
}

// smooth noise around the circle: [n] bumps, never the same twice
float bumps(float a, float n, float seed) {
	float x = min(a / TAU, 0.99999) * n;
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float j = i + 1.0 > n - 0.5 ? 0.0 : i + 1.0;
	return mix(hash(min(i, n - 1.0) + seed), hash(j + seed), f);
}

void fragment() {
	int kind = int(v_data.x + 0.5);
	float age = v_data.y;
	float seed = v_data.z;
	float clock = v_data.w;
	vec2 p = v_p;
	float len = length(p);
	float a = atan(p.y, p.x) + PI;
	vec3 c = lin(COLOR.rgb);
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	if (kind == 0) {
		// a splash: uneven star with loose drops, drying from the edge
		// arms of liquid run out of a middle puddle, each ending in a bead
		float dry = 1.0 - 0.25 * age * age;
		float d = len - (0.3 + 0.07 * bumps(a, 6.0, seed)) * dry;
		for (float i = 0.0; i < 8.0; i += 1.0) {
			float way = (i + 0.75 * hash(i + seed)) / 8.0 * TAU;
			vec2 u = vec2(cos(way), sin(way));
			float far = (0.42 + 0.4 * hash(i * 3.0 + seed)) * dry;
			float s = clamp(dot(p, u), 0.0, far);
			float thick = mix(0.1, 0.022, smoothstep(0.15, far, s));
			d = blend(d, length(p - u * s) - thick, 0.09);
			d = min(d, length(p - u * far) - (0.03 + 0.045 * hash(i + seed * 2.0)) * dry);
			float loose = min(0.95, far + 0.16);
			d = min(d, length(p - u * loose) - 0.035 * step(0.55, hash(i * 7.0 + seed)) * dry);
		}
		float body = cover(d);
		float edge = smoothstep(-0.2, 0.0, d);
		float wet = smoothstep(0.13, 0.05, length(p + vec2(0.13, 0.15) + 0.05 * sin(seed))) * (1.0 - age);
		float lit = (1.0 - age) * (1.0 - age);
		col = c * mix(0.32, 0.75, lit) * mix(1.0, 0.55, edge) + vec3(1.0) * wet * 0.5;
		alpha = body * (0.8 - 0.35 * age) * (1.0 - smoothstep(0.6, 1.0, age));
	} else if (kind == 1) {
		// scorched earth, embers dying at the edge
		float n = texture(detail, p * 0.45 + seed).r;
		float reach = 0.72 + 0.26 * (n - 0.5) + 0.16 * bumps(a, 13.0, seed);
		float d = len - reach;
		float body = smoothstep(0.05, -0.55, d);
		float ember = smoothstep(0.17, 0.0, abs(d + 0.16)) * smoothstep(0.46, 0.7, texture(detail, p * 1.6 - seed).r) * (1.0 - smoothstep(0.0, 0.5, age));
		alpha = body * 0.62 * (1.0 - smoothstep(0.45, 1.0, age));
		col = vec3(0.012, 0.006, 0.012) + vec3(1.0, 0.24, 0.03) * ember * 1.4;
		alpha = max(alpha, ember * 0.6);
	} else if (kind == 2) {
		// cracks running out from the blow: age 0..0.12 they open, then they close
		float n = 9.0;
		float open = smoothstep(0.0, 0.1, age);
		float shut = 1.0 - smoothstep(0.45, 1.0, age);
		float best = 9.0;
		for (float i = 0.0; i < n; i += 1.0) {
			float dir = (i + 0.7 * hash(i + seed)) / n * TAU;
			vec2 d = vec2(cos(dir), sin(dir));
			float s = dot(p, d);
			float wob = 0.07 * sin(s * 13.0 + i * 2.0 + seed) + 0.035 * sin(s * 31.0 + i);
			float far = (0.5 + 0.38 * hash(i + seed + 9.0)) * open;
			float side = abs(dot(p, vec2(-d.y, d.x)) + wob * smoothstep(0.05, 0.3, s));
			float thick = 0.05 * (1.0 - s / far) * shut;
			best = min(best, s > 0.0 && s < far ? side - thick : 9.0);
		}
		best = min(best, len - 0.12 * shut * open);
		float line = cover(best);
		float lip = cover(best - 0.03) * (1.0 - line);
		alpha = max(line * 0.85, lip * 0.35) * smoothstep(0.0, 0.25, shut);
		col = mix(c * 0.6, vec3(0.01, 0.004, 0.01), line);
	} else {
		// a living pool of acid: slow edge, deeper middle, bubbles that rise and pop
		float grow = smoothstep(0.0, 0.1, age) * (1.0 - 0.45 * smoothstep(0.72, 1.0, age));
		float slow = clock * 1.4 + seed;
		float reach = (0.68 + 0.2 * bumps(a, 7.0, seed) + 0.03 * sin(a * 3.0 + slow) + 0.025 * sin(a * 5.0 - slow * 1.3)) * grow;
		float d = len - reach;
		float body = cover(d);
		float depth = clamp(-d / 0.4, 0.0, 1.0);
		float wave = texture(detail, p * 0.32 + vec2(clock * 0.05, seed)).r + texture(detail, p * 0.5 - vec2(seed, clock * 0.07)).r - 1.0;
		col = mix(c * 0.22, c * 0.8, smoothstep(0.0, 0.55, depth)) * (1.0 + wave * 1.1);
		// the wet lip catches the light on the far side
		float lip = smoothstep(0.12, 0.03, abs(d + 0.07)) * smoothstep(0.1, 0.9, -p.y / max(len, 0.01) * 0.8 - p.x * 0.4 + 0.2);
		col += vec3(0.9, 1.0, 0.7) * lip * 0.75;
		for (float i = 0.0; i < 5.0; i += 1.0) {
			float beat = clock * (0.7 + 0.35 * hash(i + seed)) + hash(i * 3.0 + seed);
			float turn = floor(beat);
			float grown = fract(beat);
			vec2 at = vec2(hash(i + turn * 7.0 + seed) - 0.5, hash(i * 5.0 + turn + seed) - 0.5) * 1.05 * grow;
			float size = 0.1 * smoothstep(0.0, 0.75, grown) * (0.6 + 0.6 * hash(i + seed));
			float b = length(p - at) - size;
			float skin = cover(abs(b) - 0.014) * (1.0 - smoothstep(0.86, 0.9, grown));
			float glint = smoothstep(0.045, 0.02, length(p - at + vec2(size * 0.35, size * 0.4))) * step(0.03, size) * (1.0 - step(0.88, grown));
			float pop = cover(abs(length(p - at) - size * (1.0 + (grown - 0.88) * 5.0)) - 0.01) * step(0.88, grown) * (1.0 - grown) * 6.0;
			col += (c * 0.7 + 0.25) * max(skin, pop) * step(size, 0.2) + vec3(1.0) * glint * 0.8;
		}
		alpha = body * mix(0.78, 0.9, depth) * (1.0 - smoothstep(0.86, 1.0, age));
	}
	alpha *= COLOR.a;
	ALBEDO = col * alpha;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
