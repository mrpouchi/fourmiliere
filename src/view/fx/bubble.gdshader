shader_type spatial;
// The glass shell around the queen: clear in the middle, bright at the rim, crossed by a slow band
// of light. COLOR = tint and strength; INSTANCE_CUSTOM: x = clock, y = shine of a blow 0..1.
render_mode unshaded, cull_back, blend_premul_alpha, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D sheen : filter_linear, repeat_disable;

varying flat vec2 v_data;
varying vec3 v_at;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

void vertex() {
	v_data = INSTANCE_CUSTOM.xy;
	v_at = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float face = clamp(dot(n, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - face, 2.6);
	// six-sided plates, only seen near the rim and under the band of light
	vec2 h = v_at.xz / max(length(v_at.xz), 0.001) * acos(clamp(v_at.y, -1.0, 1.0)) * 2.6;
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(h, s) - s * 0.5;
	vec2 b = mod(h - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	g = abs(g);
	float cell = max(g.x, dot(g, vec2(0.5, 0.8660254)));
	float joint = smoothstep(0.43, 0.485, cell);
	float band = v_at.y * 0.8 + v_at.x * 0.5 - (fract(v_data.x * 0.45) * 3.4 - 1.7);
	float sweep = exp(-band * band * 18.0);
	vec3 c = lin(COLOR.rgb);
	vec3 env = texture(sheen, n.xy * vec2(0.49, -0.49) + 0.5).rgb;
	float shine = v_data.y;
	vec3 light = c * (rim * 1.15 + joint * (0.1 + 0.55 * sweep + 0.25 * rim + shine * 0.6) + sweep * 0.1 + shine * 0.3) + env * env * 0.55;
	ALBEDO = light * COLOR.a;
	ALPHA = clamp(rim * 0.4 + 0.05, 0.0, 1.0) * COLOR.a;
}
