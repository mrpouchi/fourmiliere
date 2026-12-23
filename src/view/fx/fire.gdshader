shader_type spatial;
// A rolling ball of fire: white-gold heart, soft edge, eaten by holes as it burns out.
// COLOR.rgb = colour of the skin, COLOR.a = heat 1..0.
render_mode unshaded, cull_back, blend_premul_alpha, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;

varying vec3 v_at;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

void vertex() {
	v_at = VERTEX;
}

void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float heat = COLOR.a;
	float n = texture(detail, v_at.xy * 0.42 + v_at.z * 0.4).r * 0.55 + texture(detail, v_at.zx * 0.9 + v_at.y * 0.7).r * 0.45;
	float body = smoothstep(0.1, 0.62, face + (n - 0.5) * 1.9 - (1.0 - heat) * 0.3);
	body *= smoothstep(-0.1, 0.12, n - 0.74 + heat * 1.1);
	heat = sqrt(heat);  // the heart stays hot until late
	vec3 skin = lin(COLOR.rgb);
	float core = smoothstep(0.42, 1.08, face * (0.4 + 0.72 * heat) + (n - 0.5) * 1.1);
	vec3 c = mix(skin, vec3(1.0, 0.45, 0.05), core * smoothstep(0.1, 0.5, heat));
	c = mix(c, vec3(1.0, 0.74, 0.24), smoothstep(0.7, 1.0, core) * smoothstep(0.45, 0.9, heat));
	ALBEDO = c * body;
	ALPHA = body * mix(0.7, 0.95, heat);
}
