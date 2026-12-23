shader_type spatial;
// Translucent things: wings, bubbles, jelly, honey, water. Same lighting as solid, alpha from COLOR.a.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;

uniform vec4 l_pos[24];
uniform vec4 l_col[24];
uniform int l_count = 0;
uniform vec3 key_dir = vec3(0.35, 0.85, 0.4);
uniform vec3 key_col = vec3(0.6);
uniform vec3 sky_col = vec3(0.3);
uniform vec3 ground_col = vec3(0.15);
uniform vec3 fog_col = vec3(0.05);
uniform vec2 fog_range = vec2(11.0, 22.0);
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D sheen : filter_linear, repeat_disable;
uniform vec2 scroll = vec2(0.0);
uniform float ripple = 0.0;

instance uniform vec4 flash = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec4 tint = vec4(1.0);

varying vec3 v_light;
varying vec4 v_paint;
varying vec2 v_env;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 light = mix(ground_col, sky_col, n.y * 0.5 + 0.5) + key_col * abs(dot(n, normalize(key_dir)));
	for (int i = 0; i < l_count; i++) {
		vec3 d = l_pos[i].xyz - wp;
		float len = length(d);
		float a = clamp(1.0 - len / l_pos[i].w, 0.0, 1.0);
		light += l_col[i].rgb * a * a * (0.4 + 0.6 * abs(dot(n, d / max(len, 0.001))));
	}
	v_paint = vec4(lin(COLOR.rgb), COLOR.a) * tint;
	v_light = mix(light, vec3(1.0), UV2.y);
	vec3 vn = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	v_env = vn.xy * vec2(0.49, -0.49) + 0.5;
}

void fragment() {
	vec2 uv = UV + scroll * TIME;
	float d = texture(detail, uv).r;
	float d2 = texture(detail, UV * 1.3 - scroll * TIME * 0.7 + 0.4).r;
	vec3 c = v_paint.rgb * v_light;
	vec3 env = texture(sheen, v_env + (vec2(d, d2) - 0.5) * 0.35 * ripple).rgb;
	c += env * env * UV2.x;
	c += vec3(smoothstep(0.62, 0.8, d * 0.5 + d2 * 0.5)) * ripple * 0.35 * v_light;
	ALBEDO = mix(c, lin(flash.rgb), flash.a);
	ALPHA = clamp(v_paint.a + dot(env, vec3(0.33)) * UV2.x * 0.5, 0.0, 1.0);
}
