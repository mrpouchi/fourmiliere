shader_type spatial;
// Dust and smoke: a lumpy ball with a ragged outline, lit from above. COLOR.a = 1 when fresh; it
// thins from the edges and through its holes as that falls to 0.
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;

varying float v_up;
varying vec3 v_at;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

void vertex() {
	v_up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	v_at = VERTEX;
}

void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float n = texture(detail, v_at.xy * 0.5 + v_at.z * 0.45).r * 0.6 + texture(detail, v_at.zy * 1.1).r * 0.4;
	float left = COLOR.a;
	float body = smoothstep(0.05, 1.05, face + (n - 0.5) * 2.0 - (1.0 - left) * 0.45);
	ALBEDO = lin(COLOR.rgb) * mix(0.62, 1.12, smoothstep(-0.6, 0.9, v_up + (n - 0.5) * 0.8));
	ALPHA = body * 0.6 * smoothstep(0.0, 0.55, left);
}
