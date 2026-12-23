shader_type spatial;
// Things painted on the ground: contact shadows, puddle stains, telegraph fills. Alpha-blended, never lit.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D shape : filter_linear, repeat_disable;
uniform bool use_shape = true;
instance uniform vec4 tint = vec4(1.0);
vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
void fragment() {
	float s = use_shape ? texture(shape, UV).r : 1.0;
	ALBEDO = lin(COLOR.rgb) * tint.rgb;
	ALPHA = s * COLOR.a * tint.a;
}
