shader_type spatial;
// The look of the game: 1996 console lighting. Light is computed per vertex and interpolated,
// surfaces carry vertex colours and a tiny blurry texture, shells reflect a painted sphere map.
// UV2.x = gloss, UV2.y = glow (self-lit), COLOR = paint.
render_mode unshaded, cull_back, shadows_disabled, ambient_light_disabled, fog_disabled;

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
uniform float detail_strength = 0.5;
uniform sampler2D sheen : filter_linear, repeat_disable;

instance uniform vec4 flash = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec4 tint = vec4(1.0);
instance uniform float dissolve = 0.0;

varying vec3 v_light;
varying vec3 v_paint;
varying vec2 v_env;
varying float v_fog;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 light = mix(ground_col, sky_col, n.y * 0.5 + 0.5);
	light += key_col * max(dot(n, normalize(key_dir)), 0.0);
	for (int i = 0; i < l_count; i++) {
		vec3 d = l_pos[i].xyz - wp;
		float len = length(d);
		float a = clamp(1.0 - len / l_pos[i].w, 0.0, 1.0);
		light += l_col[i].rgb * a * a * (0.3 + 0.7 * max(dot(n, d / max(len, 0.001)), 0.0));
	}
	v_paint = lin(COLOR.rgb) * tint.rgb;
	v_light = mix(light, vec3(1.0), UV2.y);
	vec3 vn = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	v_env = vn.xy * vec2(0.49, -0.49) + 0.5;
	float dist = length((VIEW_MATRIX * vec4(wp, 1.0)).xyz);
	v_fog = clamp((dist - fog_range.x) / (fog_range.y - fog_range.x), 0.0, 1.0);
}

void fragment() {
	vec3 d = texture(detail, UV).rgb * 2.0;
	if (dissolve > 0.0 && texture(detail, UV * 1.7 + vec2(0.31)).r < dissolve) discard;
	vec3 c = v_paint * mix(vec3(1.0), d, detail_strength * (1.0 - UV2.y)) * v_light;
	vec3 env = texture(sheen, v_env).rgb;
	c += env * env * UV2.x * (0.35 + 0.65 * v_light) ;
	c = mix(c, lin(flash.rgb), flash.a);
	ALBEDO = mix(c, fog_col, v_fog);
}
